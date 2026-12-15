## 선수 3D 모델(View 전용). Quaternius CC0 캐릭터 + 애니메이션 라이브러리 +
## 절차적 자세(킥·태클·다이빙) + 팀 유니폼 셰이더(번호·칼라·무늬는 셰이더가 그린다).
class_name PlayerModel
extends Node3D

const CHAR_PATH := "res://assets/third_party/quaternius/characters/Superhero_Male_FullBody.gltf"
const ANIM_PATH := "res://assets/third_party/quaternius/animations/UAL1_Standard.glb"
const KIT_SHADER := preload("res://assets/shaders/kit.gdshader")
const RIGHT := Vector3(-1, 0, 0)   # 모델 오른쪽(정면 +Z)
const SIDE := Vector3(1, 0, 0)     # 굽힘 축(옆)
const UP := Vector3(0, 1, 0)
const FWD_AX := Vector3(0, 0, 1)
const HIP := 0.95
const HAIR_DIR := "res://assets/third_party/quaternius/hair/"
const HAIR_FILES := {
	"buzzed": "Hair_Buzzed", "parted": "Hair_SimpleParted", "long": "Hair_Long", "beard": "Hair_Beard",
	"crop": "Hair_BuzzedFemale",
}
# 머리 모양 분포(누적 아님): 스타일 → 가중치
const HAIR_WEIGHTS := {"buzzed": 0.27, "parted": 0.23, "crop": 0.18, "long": 0.13, "bald": 0.19}
# 피부 톤(밝음 → 어두움)
const SKIN_TONES: Array[Color] = [
	Color(0.97, 0.82, 0.70), Color(0.93, 0.74, 0.58), Color(0.84, 0.63, 0.46),
	Color(0.70, 0.49, 0.33), Color(0.52, 0.34, 0.22), Color(0.36, 0.23, 0.15),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.05, 0.04, 0.035), Color(0.12, 0.08, 0.05), Color(0.25, 0.16, 0.09),
	Color(0.45, 0.31, 0.18), Color(0.78, 0.62, 0.36), Color(0.55, 0.24, 0.10),
]
# 축구화: [바탕, 액센트]
const BOOT_SETS: Array = [
	[Color(0.06, 0.06, 0.07), Color(0.95, 0.95, 0.95)],
	[Color(0.06, 0.06, 0.07), Color(0.95, 0.15, 0.12)],
	[Color(0.07, 0.07, 0.09), Color(1.0, 0.82, 0.1)],
	[Color(0.05, 0.08, 0.16), Color(0.2, 0.8, 1.0)],
	[Color(0.08, 0.08, 0.08), Color(1.0, 0.45, 0.05)],
	[Color(0.12, 0.12, 0.13), Color(0.55, 0.95, 0.2)],
]
# 애니메이션 갱신 간격(프레임): lod 0/1/2
const LOD_STEP: Array[int] = [1, 2, 4]
# 애니메이션 고유 지면 속도(m/s, 디딤발 평균 속도 실측) → speed_scale = 실제 속도 / 고유 속도
const WALK_V := 1.0
const JOG_V := 6.2
const SPRINT_V := 8.0
# 1회 동작 길이(초)와 공 접촉 시각(초)
const ONESHOT_LEN := {"shot": 0.55, "kick": 0.5, "pass": 0.42, "throw": 0.45, "special": 0.6}
const CONTACT_T := 0.035
const KICK_AMP := {"shot": 1.0, "kick": 0.85, "pass": 0.6, "special": 1.15}

static var _scene: PackedScene
static var _lib: AnimationLibrary
static var _kit_mesh: ArrayMesh
static var _hair: Dictionary = {}      # 스타일 → {mesh, skin, tex}
static var _hair_mats: Dictionary = {}  # 텍스처+색 → 재질(공유)
static var _seq: int = 0
static var _recent_looks: Array[String] = []

## 0 = 전체, 1 = 중간(2프레임마다), 2 = 원거리·화면 밖(4프레임마다, 절차 자세 생략)
var lod: int = 0
var pivot: Node3D
var anim: AnimationPlayer
var overlay: PoseOverlay
var mat: ShaderMaterial
var skeleton: Skeleton3D
var _cur: String = ""
var _oneshot: String = ""
var _oneshot_t: float = 0.0      # 경과 초
var _oneshot_len: float = 0.3
var _oneshot_power: float = 1.0
var _mood: String = ""
var _lean: float = 0.0
var _roll: float = 0.0
var _g_pitch: float = 0.0        # 발 기준 앞 기울기(가속)
var _g_roll: float = 0.0         # 발 기준 옆 기울기(회전)
var _flash: float = 0.0
var _hip: float = HIP
var _height: float = 1.0
var _py: float = HIP
var _phase: int = 0
var _acc: float = 0.0
var _set_flash: float = -1.0
var _set_ghost: float = -1.0
var _prev_speed: float = 0.0
var _acc_s: float = 0.0
var _yaw_rate: float = 0.0
var _snap: float = 0.0           # 킥 직후 몸 방향 빠르게 맞춤(초)
var _touch_cycle: int = 0
var _last_phase: float = 0.0
var _kb: Array[Dictionary] = []   # 킥 자세 버퍼(재사용)
var _pv := Vector4(INF, 0, 0, 0)  # 마지막으로 적용한 기울기(변화 없으면 pivot 갱신 생략)
var _pv_y: float = INF


static func _load_shared() -> void:
	if _scene != null:
		return
	_scene = load(CHAR_PATH)
	var src: Node = (load(ANIM_PATH) as PackedScene).instantiate()
	var ap: AnimationPlayer = src.find_children("*", "AnimationPlayer")[0]
	_lib = ap.get_animation_library("").duplicate(true)
	for n in ["Dance", "Idle", "Jog_Fwd", "Sprint", "Walk", "Crouch_Idle"]:
		if _lib.has_animation(n):
			_lib.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	src.free()


## 바인드 포즈 좌표(CUSTOM0)·법선(CUSTOM1)을 정점에 구워 둔 메시(전 선수 공유)
static func _baked(mesh: Mesh) -> ArrayMesh:
	if _kit_mesh != null:
		return _kit_mesh
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	c0.resize(verts.size() * 3)
	c1.resize(verts.size() * 3)
	for i in verts.size():
		var v := verts[i]
		var nv := norms[i] if i < norms.size() else Vector3.UP
		c0[i * 3] = v.x
		c0[i * 3 + 1] = v.y
		c0[i * 3 + 2] = v.z
		c1[i * 3] = nv.x
		c1[i * 3 + 1] = nv.y
		c1[i * 3 + 2] = nv.z
	arrays[Mesh.ARRAY_COLOR] = null
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	var flags := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	if weights.size() == verts.size() * 8:
		flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	_kit_mesh = am
	return am


## 머리 모양 메시·스킨(헤어 팩, 이름 바인드라 우리 스켈레톤에 그대로 붙는다)
static func _hair_data(style: String) -> Dictionary:
	if _hair.has(style):
		return _hair[style]
	var d: Dictionary = {}
	var path: String = HAIR_DIR + str(HAIR_FILES.get(style, "")) + ".gltf"
	if HAIR_FILES.has(style) and ResourceLoader.exists(path):
		var s: Node = (load(path) as PackedScene).instantiate()
		var found: Array[Node] = s.find_children("*", "MeshInstance3D")
		if not found.is_empty():
			var m := found[0] as MeshInstance3D
			var src_mat := m.mesh.surface_get_material(0) as BaseMaterial3D
			d = {"mesh": m.mesh, "skin": m.skin, "tex": src_mat.albedo_texture if src_mat else null}
		s.free()
	_hair[style] = d
	return d


static func _hair_mat(tex: Texture2D, c: Color) -> StandardMaterial3D:
	var key := "%s|%s" % [tex.get_rid() if tex else RID(), c.to_html()]
	if _hair_mats.has(key):
		return _hair_mats[key]
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = tex
	# 회색 텍스처(평균 ≈0.65)에 곱하므로 밝게 보정
	hm.albedo_color = Color(minf(c.r * 1.5, 1.0), minf(c.g * 1.5, 1.0), minf(c.b * 1.5, 1.0))
	hm.roughness = 0.75
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_hair_mats[key] = hm
	return hm


static func _pick_style(rng: RandomNumberGenerator) -> String:
	var r := rng.randf()
	for k: String in HAIR_WEIGHTS:
		r -= float(HAIR_WEIGHTS[k])
		if r <= 0.0:
			return k
	return "buzzed"


## 무작위 외형: 피부·머리색·머리 모양·수염·키·체격·축구화.
## 최근 외형과 머리 모양+머리색이 겹치면 다시 뽑는다(같은 얼굴 반복 방지, 결정적).
static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var st := rng.randf() * float(SKIN_TONES.size() - 1)
	var i := int(st)
	var skin_c: Color = SKIN_TONES[i].lerp(SKIN_TONES[mini(i + 1, SKIN_TONES.size() - 1)], st - float(i))
	# 어두운 피부일수록 검은 머리 쪽으로
	var dark := st / float(SKIN_TONES.size() - 1)
	var style := "buzzed"
	var hi := 0
	var beard := false
	for attempt in 4:
		hi = rng.randi_range(0, HAIR_COLORS.size() - 1)
		if rng.randf() < dark * 0.9:
			hi = rng.randi_range(0, 1)
		style = _pick_style(rng)
		beard = rng.randf() < 0.25
		var key := "%s|%d|%s" % [style, hi, beard]
		if not _recent_looks.has(key) or attempt == 3:
			_recent_looks.append(key)
			if _recent_looks.size() > 6:
				_recent_looks.pop_front()
			break
	# 머리색 개인차(명도·채도 흔들기) + 가끔 탈색
	var hair_c: Color = HAIR_COLORS[hi]
	var lighten := rng.randf() < 0.5 and hi <= 3
	hair_c = hair_c.lightened(rng.randf_range(0.0, 0.12)) if lighten else hair_c.darkened(rng.randf_range(0.0, 0.2))
	hair_c.s = clampf(hair_c.s * rng.randf_range(0.85, 1.15), 0.0, 1.0)
	if style != "bald" and rng.randf() < 0.06:
		hair_c = Color(0.8, 0.66, 0.42).darkened(rng.randf_range(0.0, 0.15))
	var boot: Array = BOOT_SETS[rng.randi_range(0, BOOT_SETS.size() - 1)]
	# 체격: -1 마름 … 0 보통 … +1 다부짐 (가운데가 흔하게)
	var build := clampf((rng.randf() + rng.randf() - 1.0) * 1.4, -1.0, 1.0)
	return {
		"skin": skin_c,
		"hair_color": hair_c,
		"hair_style": style,
		"beard": beard,
		"stubble": 0.0 if beard or rng.randf() < 0.55 else rng.randf_range(0.4, 1.0),
		"height": rng.randf_range(0.94, 1.06),
		"build": build,
		"boots": boot[0],
		"boot_accent": boot[1],
	}


static func _lum(c: Color) -> float:
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114


## base와 더 잘 구별되는 색
static func _contrast(base: Color, a: Color, b: Color) -> Color:
	var da := absf(_lum(a) - _lum(base)) + (Vector3(a.r, a.g, a.b) - Vector3(base.r, base.g, base.b)).length() * 0.5
	var db := absf(_lum(b) - _lum(base)) + (Vector3(b.r, b.g, b.b) - Vector3(base.r, base.g, base.b)).length() * 0.5
	return a if da >= db else b


func setup(kit: Dictionary, number: int, is_gk: bool, look: Dictionary = {}) -> void:
	_load_shared()
	_phase = _seq % 4
	_seq += 1
	_height = float(look.get("height", 1.0))
	_hip = HIP * _height
	_py = _hip
	pivot = Node3D.new()
	add_child(pivot)
	var ch: Node3D = _scene.instantiate()
	pivot.add_child(ch)
	pivot.position.y = _hip
	pivot.scale = Vector3.ONE * _height
	ch.position.y = -HIP
	skeleton = ch.find_children("*", "Skeleton3D")[0]
	var hair_c: Color = look.get("hair_color", kit.get("hair", Color(0.1, 0.07, 0.05)))
	var style: String = look.get("hair_style", "")
	for mi in ch.find_children("*", "MeshInstance3D"):
		var m := mi as MeshInstance3D
		if m.name == "SuperHero_Male":
			m.mesh = _baked(m.mesh)
			mat = ShaderMaterial.new()
			mat.shader = KIT_SHADER
			for k in kit.keys():
				mat.set_shader_parameter(k, kit[k])
			_kit_params(kit, number, is_gk, look)
			if look.has("skin"):
				var sk_c: Color = look["skin"]
				mat.set_shader_parameter("skin", sk_c)
				if not kit.has("gloves"):
					mat.set_shader_parameter("gloves", sk_c)
				# 대머리: 두피 = 피부보다 살짝 어둡게, 그 외: 두피 = 머리색
				mat.set_shader_parameter("hair", sk_c.darkened(0.08) if style == "bald" else hair_c)
			elif look.has("hair_color"):
				mat.set_shader_parameter("hair", hair_c)
			m.material_override = mat
		else:
			# 눈·눈썹: 그림자 생략(모바일)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if m.name == "Eyebrows":
				var em := StandardMaterial3D.new()
				em.albedo_color = hair_c.darkened(0.15)
				m.material_override = em
	if style != "" and style != "bald":
		_attach_hair(style, hair_c)
	if bool(look.get("beard", false)):
		_attach_hair("beard", hair_c.darkened(0.1))
	_apply_build(float(look.get("build", 0.0)))
	anim = AnimationPlayer.new()
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ch.add_child(anim)
	anim.add_animation_library("", _lib)
	overlay = PoseOverlay.new()
	skeleton.add_child(overlay)
	_play("Idle")
	anim.advance(0.0)


## 유니폼 세부(번호·칼라·트림·축구화) 셰이더 값
func _kit_params(kit: Dictionary, number: int, is_gk: bool, look: Dictionary) -> void:
	var shirt: Color = kit.get("shirt", Color(0.1, 0.3, 0.9))
	var shirt2: Color = kit.get("shirt2", Color.WHITE)
	var shorts: Color = kit.get("shorts", Color.WHITE)
	var socks: Color = kit.get("socks", shirt)
	var num_c: Color = kit.get("number", Color.WHITE)
	mat.set_shader_parameter("number_value", clampi(number, 0, 99))
	mat.set_shader_parameter("number_color", num_c)
	mat.set_shader_parameter("number_edge", Color(0.04, 0.04, 0.06) if _lum(num_c) > 0.5 else Color(0.96, 0.96, 0.94))
	mat.set_shader_parameter("shorts_trim", _contrast(shorts, shirt2, shirt))
	mat.set_shader_parameter("socks_trim", _contrast(socks, shirt2, shirt))
	mat.set_shader_parameter("collar", int(kit.get("collar", absi(shirt.to_html().hash()) % 2)))
	mat.set_shader_parameter("long_sleeves", 1 if is_gk else 0)
	mat.set_shader_parameter("stubble", float(look.get("stubble", 0.0)))
	if not kit.has("boots"):
		mat.set_shader_parameter("boots", look.get("boots", Color(0.06, 0.06, 0.07)))
	mat.set_shader_parameter("boot_accent", kit.get("boot_accent", look.get("boot_accent", Color(0.95, 0.95, 0.95))))


## 체격: 몸통(spine_01)·위팔·허벅지 굵기만 바꾼다(길이 축 Y는 그대로 → 발은 지면, 키 불변).
## 자식 뼈는 역보정해 머리·손·발 크기는 유지. 애니메이션에 스케일 트랙이 없어 한 번 설정하면 유지된다.
func _apply_build(b: float) -> void:
	var sk := skeleton
	var torso := Vector3(0.955 + 0.075 * b, 1.0, 0.955 + 0.09 * b)
	var arm_s := 0.9 + 0.11 * b
	var fore_s := 0.95 + 0.06 * b
	var thigh_s := 0.95 + 0.085 * b
	var thigh := Vector3(thigh_s, 1.0, 1.0 + (thigh_s - 1.0) * 0.6)
	var calf_s := 0.97 + 0.05 * b
	_set_scale(sk, "spine_01", torso)
	for c in ["neck_01", "clavicle_l", "clavicle_r"]:
		_set_scale(sk, c, _counter(sk, "spine_01", torso, c))
	for s in ["_l", "_r"]:
		_set_scale(sk, "upperarm" + s, Vector3(arm_s, 1.0, arm_s))
		_set_scale(sk, "lowerarm" + s, Vector3(fore_s / arm_s, 1.0, fore_s / arm_s))
		_set_scale(sk, "hand" + s, Vector3(1.0 / fore_s, 1.0, 1.0 / fore_s))
		_set_scale(sk, "thigh" + s, thigh)
		_set_scale(sk, "calf" + s, Vector3(calf_s / thigh.x, 1.0, calf_s / thigh.z))
		_set_scale(sk, "foot" + s, Vector3(1.0 / calf_s, 1.0, 1.0 / calf_s))


static func _set_scale(sk: Skeleton3D, bone: String, s: Vector3) -> void:
	var i := sk.find_bone(bone)
	if i >= 0:
		sk.set_bone_pose_scale(i, s)


## parent 뼈의 비균등 스케일 s를 child 뼈 지역축 기준으로 상쇄하는 스케일(바인드 포즈 근사)
static func _counter(sk: Skeleton3D, parent: String, s: Vector3, child: String) -> Vector3:
	var p := sk.find_bone(parent)
	var c := sk.find_bone(child)
	if p < 0 or c < 0:
		return Vector3.ONE
	var r := sk.get_bone_global_rest(p).basis.inverse() * sk.get_bone_global_rest(c).basis
	var out := Vector3.ONE
	for k in 3:
		var col := r[k]
		out[k] = 1.0 / maxf((col * s).length() / maxf(col.length(), 1e-5), 1e-3)
	return out


func _attach_hair(style: String, c: Color) -> void:
	var d := _hair_data(style)
	if d.is_empty():
		return
	var hm := MeshInstance3D.new()
	hm.name = "Hair_" + style
	hm.mesh = d["mesh"]
	hm.skin = d["skin"]
	hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hm.material_override = _hair_mat(d["tex"], c)
	skeleton.add_child(hm)
	hm.skeleton = NodePath("..")


## sync = 주기 위상을 이어받아 전환(조깅 ↔ 질주: 발 위상 정렬)
func _play(n: String, blend: float = 0.15, speed: float = 1.0, sync: bool = false) -> void:
	if n != _cur:
		var ph := 0.0
		if sync and _cur != "" and anim.current_animation != "":
			var ln := anim.current_animation_length
			ph = anim.current_animation_position / ln if ln > 0.0 else 0.0
		anim.play(n, blend)
		if sync:
			anim.seek(ph * anim.current_animation_length, false)
		_cur = n
	anim.speed_scale = speed


## 한 번만 재생하는 절차 동작: "kick", "shot", "pass", "throw", "special"
## 호출 시점 = sim에서 공이 떠난 틱. 발은 CONTACT_T(≈2프레임) 안에 공 위치를 지난다.
func trigger(kind: String, power: float = 1.0) -> void:
	_oneshot = kind
	_oneshot_t = 0.0
	_oneshot_power = power
	_oneshot_len = ONESHOT_LEN.get(kind, 0.45)
	_snap = 0.12


func set_mood(m: String) -> void:
	_mood = m


func set_flash(v: float) -> void:
	_flash = v


## 매 프레임: sim 선수 상태 → 애니메이션·자세
func update_from(p: SimPlayer, tick: int, delta: float, holding_ball: bool) -> void:
	visible = not p.sent_off
	position = Vector3(p.pos.x, 0, p.pos.y)
	var prev_yaw := rotation.y
	if p.facing.length() > 0.01:
		var target := atan2(p.facing.x, p.facing.y)
		var rate := 40.0 if _snap > 0.0 else 14.0
		rotation.y = lerp_angle(rotation.y, target, clampf(delta * rate, 0, 1))
	_snap = maxf(_snap - delta, 0.0)
	var speed := p.vel.length()
	var active := tick < p.action_until
	var lean_t := 0.0
	var roll_t := 0.0
	var layers: Array[Dictionary] = []
	var drop := 0.0
	var locomotion := false
	if p.is_gk and (p.gk_diving or p.gk_state == "DOWN"):
		var side := signf(Vector2(p.gk_target - p.pos).dot(Vector2(cos(rotation.y), -sin(rotation.y))))
		if side == 0.0:
			side = 1.0
		roll_t = -side * 78.0
		drop = 0.4
		_play("Idle", 0.1)
		layers.append({"bone": "upperarm_l", "axis": Vector3(0, 0, 1), "deg": -side * 60.0})
		layers.append({"bone": "upperarm_r", "axis": Vector3(0, 0, 1), "deg": -side * 60.0})
	elif active and p.action in ["slide", "sweep"]:
		lean_t = -72.0
		drop = 0.6
		_play("Idle", 0.08)
		layers.append({"bone": "thigh_r", "axis": SIDE, "deg": -45.0})
		layers.append({"bone": "calf_r", "axis": SIDE, "deg": 80.0})
		layers.append({"bone": "spine_02", "axis": SIDE, "deg": 25.0})
		layers.append({"bone": "upperarm_l", "axis": SIDE, "deg": -40.0})
	elif active and p.action == "down" or p.action == "stumble" and active:
		_play("Death01" if p.action == "down" else "Hit_Chest", 0.1, 1.4)
	elif _mood == "celebrate":
		_play("Dance", 0.25)
	elif _mood == "sad":
		_play("Crouch_Idle" if _lib.has_animation("Crouch_Idle") else "Idle", 0.3)
	elif p.is_gk and holding_ball:
		_play("Idle", 0.2)
		layers.append({"bone": "upperarm_l", "axis": SIDE, "deg": -70.0})
		layers.append({"bone": "upperarm_r", "axis": SIDE, "deg": -70.0})
	else:
		locomotion = true
		_locomotion(speed)
	if p.is_gk and p.gk_wall_until > tick:
		layers.append({"bone": "upperarm_l", "axis": Vector3(0, 0, 1), "deg": 70.0})
		layers.append({"bone": "upperarm_r", "axis": Vector3(0, 0, 1), "deg": -70.0})
	if p.action == "shoulder" and active:
		lean_t = 14.0
		layers.append({"bone": "spine_02", "axis": Vector3(0, 0, 1), "deg": 18.0})
	if p.action == "comet" and active:
		lean_t = -8.0
		layers.append({"bone": "thigh_r", "axis": SIDE, "deg": 45.0})
		layers.append({"bone": "calf_r", "axis": SIDE, "deg": 80.0})
		layers.append({"bone": "upperarm_l", "axis": Vector3(0, 0, 1), "deg": 50.0})
	# 이번 프레임에 애니메이션을 진행하는가(LOD) / 절차 자세를 쓰는가
	var step: int = LOD_STEP[clampi(lod, 0, 2)]
	var adv := visible and (step == 1 or (Engine.get_process_frames() + _phase) % step == 0)
	var pose := adv and lod < 2
	# 1회 동작(킥 등)
	var kicking := false
	if _oneshot != "":
		_oneshot_t += delta
		if _oneshot_t >= _oneshot_len:
			_oneshot = ""
		else:
			kicking = true
			if pose:
				layers.append_array(_kick_layers(_oneshot, _oneshot_t, _oneshot_len, _oneshot_power))
			if _oneshot == "shot" or _oneshot == "special":
				lean_t = -9.0 * _bell(_oneshot_t, 0.03, 0.12, _oneshot_len)
	# 드리블 터치: 공을 가진 채 달리면 두 보폭마다 오른발로 살짝 민다
	if locomotion and holding_ball and not kicking and not p.is_gk and (_cur == "Jog_Fwd" or _cur == "Sprint"):
		var ln := anim.current_animation_length
		var ph := anim.current_animation_position / ln if ln > 0.0 else 0.0
		if ph < _last_phase - 0.5:
			_touch_cycle += 1
		_last_phase = ph
		if _touch_cycle % 2 == 0:
			var k := _bell(ph, 0.26, 0.42, 0.6)
			if k > 0.0 and pose:
				layers.append({"bone": "thigh_r", "axis": SIDE, "deg": -16.0 * k})
				layers.append({"bone": "calf_r", "axis": SIDE, "deg": -14.0 * k})
				layers.append({"bone": "foot_r", "axis": SIDE, "deg": 18.0 * k})
	# 가속·회전 기울기(발 기준): 가속하면 앞으로, 감속하면 뒤로, 돌면 안쪽으로
	var gp_t := 0.0
	var gr_t := 0.0
	if delta > 0.00001:
		var a := (speed - _prev_speed) / delta
		_acc_s = lerpf(_acc_s, clampf(a, -60.0, 60.0), clampf(delta * 12.0, 0, 1))
		var yr := angle_difference(prev_yaw, rotation.y) / delta
		_yaw_rate = lerpf(_yaw_rate, clampf(yr, -12.0, 12.0), clampf(delta * 10.0, 0, 1))
	_prev_speed = speed
	if locomotion and not kicking:
		gp_t = clampf(_acc_s * 0.2, -7.0, 8.0) + minf(speed, 9.0) * 0.35
		if speed > 1.5:
			gr_t = -clampf(rad_to_deg(atan(speed * _yaw_rate / 9.8)) * 0.6, -16.0, 16.0)
	_g_pitch = lerpf(_g_pitch, gp_t, clampf(delta * 9.0, 0, 1))
	_g_roll = lerpf(_g_roll, gr_t, clampf(delta * 8.0, 0, 1))
	_lean = lerpf(_lean, lean_t, clampf(delta * 18.0, 0, 1))
	_roll = lerpf(_roll, roll_t, clampf(delta * 14.0, 0, 1))
	_py = lerpf(_py, _hip - drop, clampf(delta * 14.0, 0, 1))
	# pivot: 발 기준 기울기 × 엉덩이 기준 기울기 × 키 (변화가 미미하면 생략)
	var pv := Vector4(_g_pitch, _g_roll, _lean, _roll)
	if (pv - _pv).length_squared() > 0.0004 or absf(_py - _pv_y) > 0.0005:
		_pv = pv
		_pv_y = _py
		var gb := Basis.from_euler(Vector3(deg_to_rad(_g_pitch), 0.0, deg_to_rad(_g_roll)))
		var hb := Basis.from_euler(Vector3(deg_to_rad(_lean), 0.0, deg_to_rad(_roll)))
		pivot.transform = Transform3D(gb * hb * Basis.from_scale(Vector3.ONE * _height), gb * Vector3(0.0, _py, 0.0))
	_flash = maxf(_flash - delta * 2.0, 0.0)
	# 셰이더 값은 바뀔 때만 쓴다
	if _flash != _set_flash:
		_set_flash = _flash
		mat.set_shader_parameter("flash", _flash)
	var g := 1.0 if (p.action == "ghost" and active) else 0.0
	if g != _set_ghost:
		_set_ghost = g
		mat.set_shader_parameter("ghost", g)
	# 애니메이션 수동 진행(LOD별 간격, 누적 delta 로 시간 유지)
	_acc += delta
	if adv:
		overlay.active = lod < 2   # 원거리: 절차 자세 생략
		overlay.layers = layers
		anim.advance(_acc)
		_acc = 0.0


## 서기·걷기·조깅·질주: 히스테리시스로 고르고, 보폭을 지면 속도에 맞춘다(발 미끄러짐 방지)
func _locomotion(speed: float) -> void:
	var moving := _cur == "Walk" or _cur == "Jog_Fwd" or _cur == "Sprint"
	if speed < (0.3 if moving else 0.45):
		_play("Idle", 0.25)
	elif speed < (2.0 if _cur == "Walk" else 1.7):
		_play("Walk", 0.2, clampf(speed / WALK_V, 0.7, 2.0))
	elif speed > (7.0 if _cur == "Sprint" else 7.4):
		_play("Sprint", 0.22, clampf(speed / SPRINT_V, 0.75, 1.4), true)
	else:
		_play("Jog_Fwd", 0.2 if _cur == "Sprint" else 0.15, clampf(speed / JOG_V, 0.6, 1.45), _cur == "Sprint")


## t0까지 0 → t1에서 1 → t2에서 0 (부드러운 종 모양)
static func _bell(t: float, t0: float, t1: float, t2: float) -> float:
	if t <= t0 or t >= t2:
		return 0.0
	if t < t1:
		return smoothstep(t0, t1, t)
	return 1.0 - smoothstep(t1, t2, t)


## 킥: 오른발. 0 → CONTACT_T 짧은 스윙(공 접촉) → 팔로스루 → 복귀. 왼발은 디딤발로 고정.
## 다리는 절대 자세(w)로 섞어 달리기 보폭 위상과 무관하게 같은 궤적을 그린다.
## 매 프레임 사전을 새로 만들지 않도록 선수별 버퍼(_kb)의 값만 바꾼다.
func _kick_layers(kind: String, t: float, ln: float, power: float) -> Array[Dictionary]:
	var amp: float = float(KICK_AMP.get(kind, 0.8)) * clampf(power, 0.6, 1.3)
	if _kb.is_empty():
		for b in ["spine_01", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r", "upperarm_l", "upperarm_r", "thigh_r"]:
			_kb.append({"bone": b, "axis": SIDE, "deg": 0.0})
		_kb[0]["axis"] = UP
		_kb[7]["axis"] = FWD_AX
		_kb[9]["axis"] = UP
		for i in range(1, 7):
			_kb[i]["w"] = 0.0
	if kind == "throw":
		var a := sin(clampf(t / ln, 0.0, 1.0) * PI)
		_kb[7]["axis"] = SIDE
		_kb[7]["deg"] = -150.0 * a
		_kb[8]["deg"] = -150.0 * a
		return _kb.slice(7, 9)
	_kb[7]["axis"] = FWD_AX
	var pass_k := kind == "pass"
	var tf := CONTACT_T + 0.11 + 0.04 * amp     # 팔로스루 정점
	var th := 0.0
	var ca := 0.0
	if t < CONTACT_T:
		var u := smoothstep(0.0, CONTACT_T, t)
		th = lerpf(28.0, -28.0, u)
		ca = lerpf(85.0, 30.0, u)
	elif t < tf:
		var u2 := smoothstep(CONTACT_T, tf, t)
		th = lerpf(-28.0, -28.0 - 58.0 * amp, u2)
		ca = lerpf(30.0, 8.0, u2)
	else:
		var u3 := smoothstep(tf, ln * 0.85, t)
		th = lerpf(-28.0 - 58.0 * amp, -5.0, u3)
		ca = lerpf(8.0, 25.0, u3)
	var w := 1.0 - smoothstep(ln * 0.55, ln, t)
	var plant_w := 0.75 * (1.0 - smoothstep(ln * 0.4, ln * 0.8, t))
	var env := _bell(t, 0.0, tf, ln)
	_kb[0]["deg"] = -14.0 * amp * env
	_kb[1]["deg"] = -10.0
	_kb[1]["w"] = plant_w
	_kb[2]["deg"] = 22.0
	_kb[2]["w"] = plant_w
	_kb[3]["deg"] = -8.0
	_kb[3]["w"] = plant_w * 0.6
	_kb[4]["deg"] = th
	_kb[4]["w"] = w
	_kb[5]["deg"] = ca
	_kb[5]["w"] = w
	_kb[6]["deg"] = 12.0 if pass_k else -18.0 * amp
	_kb[6]["w"] = w * 0.8
	_kb[7]["deg"] = 45.0 * amp * env
	_kb[8]["deg"] = -30.0 * amp * env
	# 인사이드 패스: 허벅지를 바깥으로 돌려 발 안쪽으로 민다
	_kb[9]["deg"] = -28.0 * env if pass_k else 0.0
	return _kb
