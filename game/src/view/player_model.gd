## 선수 3D 모델(View 전용). Quaternius CC0 캐릭터 + 애니메이션 라이브러리 +
## 절차적 자세(킥·태클·다이빙) + 팀 유니폼 셰이더.
class_name PlayerModel
extends Node3D

const CHAR_PATH := "res://assets/third_party/quaternius/characters/Superhero_Male_FullBody.gltf"
const ANIM_PATH := "res://assets/third_party/quaternius/animations/UAL1_Standard.glb"
const KIT_SHADER := preload("res://assets/shaders/kit.gdshader")
const RIGHT := Vector3(-1, 0, 0)   # 모델 오른쪽(정면 +Z)
const SIDE := Vector3(1, 0, 0)     # 굽힘 축(옆)
const HIP := 0.95
const HAIR_DIR := "res://assets/third_party/quaternius/hair/"
const HAIR_FILES := {"buzzed": "Hair_Buzzed", "parted": "Hair_SimpleParted", "long": "Hair_Long", "beard": "Hair_Beard"}
# 피부 톤(밝음 → 어두움)
const SKIN_TONES: Array[Color] = [
	Color(0.97, 0.82, 0.70), Color(0.93, 0.74, 0.58), Color(0.84, 0.63, 0.46),
	Color(0.70, 0.49, 0.33), Color(0.52, 0.34, 0.22), Color(0.36, 0.23, 0.15),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.05, 0.04, 0.035), Color(0.12, 0.08, 0.05), Color(0.25, 0.16, 0.09),
	Color(0.45, 0.31, 0.18), Color(0.78, 0.62, 0.36), Color(0.55, 0.24, 0.10),
]
# 애니메이션 갱신 간격(프레임): lod 0/1/2
const LOD_STEP: Array[int] = [1, 2, 4]

static var _scene: PackedScene
static var _lib: AnimationLibrary
static var _kit_mesh: ArrayMesh
static var _hair: Dictionary = {}      # 스타일 → {mesh, skin, tex}
static var _hair_mats: Dictionary = {}  # 텍스처+색 → 재질(공유)
static var _seq: int = 0

## 0 = 전체, 1 = 중간(2프레임마다), 2 = 원거리·화면 밖(4프레임마다, 절차 자세 생략)
var lod: int = 0
var pivot: Node3D
var anim: AnimationPlayer
var overlay: PoseOverlay
var mat: ShaderMaterial
var skeleton: Skeleton3D
var _cur: String = ""
var _oneshot: String = ""
var _oneshot_t: float = 0.0
var _oneshot_len: float = 0.3
var _oneshot_power: float = 1.0
var _mood: String = ""
var _lean: float = 0.0
var _roll: float = 0.0
var _flash: float = 0.0
var _hip: float = HIP
var _phase: int = 0
var _acc: float = 0.0
var _set_flash: float = -1.0
var _set_ghost: float = -1.0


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


## 바인드 포즈 좌표를 정점 색에 구워 둔 메시(전 선수 공유)
static func _baked(mesh: Mesh) -> ArrayMesh:
	if _kit_mesh != null:
		return _kit_mesh
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(verts.size())
	for i in verts.size():
		var v := verts[i]
		cols[i] = Color(clampf((v.x + 1.0) * 0.5, 0, 1), clampf(v.y * 0.5, 0, 1), clampf(v.z + 0.5, 0, 1), 1.0)
	arrays[Mesh.ARRAY_COLOR] = cols
	var flags := 0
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
	hm.roughness = 0.8
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_hair_mats[key] = hm
	return hm


## 무작위 외형: 피부·머리색·머리 모양·수염·키
static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var st := rng.randf() * float(SKIN_TONES.size() - 1)
	var i := int(st)
	var skin_c: Color = SKIN_TONES[i].lerp(SKIN_TONES[mini(i + 1, SKIN_TONES.size() - 1)], st - float(i))
	# 어두운 피부일수록 검은 머리 쪽으로
	var dark := st / float(SKIN_TONES.size() - 1)
	var hi := rng.randi_range(0, HAIR_COLORS.size() - 1)
	if rng.randf() < dark * 0.9:
		hi = rng.randi_range(0, 1)
	var hair_c: Color = HAIR_COLORS[hi]
	var r := rng.randf()
	var style := "buzzed" if r < 0.4 else ("parted" if r < 0.72 else ("long" if r < 0.88 else "bald"))
	return {
		"skin": skin_c,
		"hair_color": hair_c,
		"hair_style": style,
		"beard": rng.randf() < 0.25,
		"height": rng.randf_range(0.94, 1.06),
	}


func setup(kit: Dictionary, number: int, is_gk: bool, look: Dictionary = {}) -> void:
	_load_shared()
	_phase = _seq % 4
	_seq += 1
	var height: float = float(look.get("height", 1.0))
	_hip = HIP * height
	pivot = Node3D.new()
	add_child(pivot)
	var ch: Node3D = _scene.instantiate()
	pivot.add_child(ch)
	pivot.position.y = _hip
	pivot.scale = Vector3.ONE * height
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
				em.albedo_color = hair_c
				m.material_override = em
	if style != "" and style != "bald":
		_attach_hair(style, hair_c)
	if bool(look.get("beard", false)):
		_attach_hair("beard", hair_c)
	anim = AnimationPlayer.new()
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ch.add_child(anim)
	anim.add_animation_library("", _lib)
	overlay = PoseOverlay.new()
	skeleton.add_child(overlay)
	# 등번호
	var ba := BoneAttachment3D.new()
	ba.bone_name = "spine_03"
	skeleton.add_child(ba)
	var num := Label3D.new()
	num.text = str(number)
	num.font_size = 72
	num.pixel_size = 0.0042
	num.outline_size = 10
	num.modulate = kit.get("number", Color.WHITE)
	num.outline_modulate = Color(0, 0, 0, 0.8)
	num.position = Vector3(0, 0.02, -0.17)
	num.rotation_degrees = Vector3(0, 180, 0)
	num.double_sided = false
	ba.add_child(num)
	_play("Idle")
	anim.advance(0.0)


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


func _play(n: String, blend: float = 0.15, speed: float = 1.0) -> void:
	if n != _cur:
		anim.play(n, blend)
		_cur = n
	anim.speed_scale = speed


## 한 번만 재생하는 절차 동작: "kick", "shot", "pass", "throw"
func trigger(kind: String, power: float = 1.0) -> void:
	_oneshot = kind
	_oneshot_t = 0.0
	_oneshot_power = power
	_oneshot_len = {"shot": 0.36, "kick": 0.32, "pass": 0.28, "throw": 0.4, "special": 0.5}.get(kind, 0.3)


func set_mood(m: String) -> void:
	_mood = m


func set_flash(v: float) -> void:
	_flash = v


## 매 프레임: sim 선수 상태 → 애니메이션·자세
func update_from(p: SimPlayer, tick: int, delta: float, holding_ball: bool) -> void:
	visible = not p.sent_off
	position = Vector3(p.pos.x, 0, p.pos.y)
	if p.facing.length() > 0.01:
		var target := atan2(p.facing.x, p.facing.y)
		rotation.y = lerp_angle(rotation.y, target, clampf(delta * 14.0, 0, 1))
	var speed := p.vel.length()
	var active := tick < p.action_until
	var lean_t := 0.0
	var roll_t := 0.0
	var layers: Array[Dictionary] = []
	var drop := 0.0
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
	elif speed < 0.5:
		_play("Idle", 0.2)
	elif speed < 7.2:
		_play("Jog_Fwd", 0.15, clampf(speed / 4.6, 0.6, 1.7))
	else:
		_play("Sprint", 0.15, clampf(speed / 7.5, 0.8, 1.6))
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
	# 1회 동작(킥 등)
	if _oneshot != "":
		_oneshot_t += delta / _oneshot_len
		if _oneshot_t >= 1.0:
			_oneshot = ""
		else:
			layers.append_array(_kick_layers(_oneshot, _oneshot_t, _oneshot_power))
			if _oneshot == "shot":
				lean_t = -10.0 * sin(_oneshot_t * PI)
	_lean = lerpf(_lean, lean_t, clampf(delta * 18.0, 0, 1))
	_roll = lerpf(_roll, roll_t, clampf(delta * 14.0, 0, 1))
	pivot.rotation_degrees = Vector3(_lean, 0, _roll)
	pivot.position.y = lerpf(pivot.position.y, _hip - drop, clampf(delta * 14.0, 0, 1))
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
	var step: int = LOD_STEP[clampi(lod, 0, 2)]
	if visible and (step == 1 or (Engine.get_process_frames() + _phase) % step == 0):
		overlay.active = lod < 2   # 원거리: 절차 자세 생략
		overlay.layers = layers
		anim.advance(_acc)
		_acc = 0.0


static func _kick_layers(kind: String, t: float, power: float) -> Array[Dictionary]:
	# 뒤로 젖힘(0~0.4) → 차기(0.4~0.6) → 마무리
	var amp: float = {"shot": 1.0, "kick": 0.85, "pass": 0.6, "special": 1.15}.get(kind, 0.8) * clampf(power, 0.6, 1.3)
	if kind == "throw":
		var a := sin(t * PI)
		return [
			{"bone": "upperarm_l", "axis": SIDE, "deg": -150.0 * a},
			{"bone": "upperarm_r", "axis": SIDE, "deg": -150.0 * a},
		]
	var thigh := 0.0
	var calf := 0.0
	if t < 0.4:
		var u := smoothstep(0.0, 1.0, t / 0.4)
		thigh = 35.0 * u
		calf = 85.0 * u
	elif t < 0.6:
		var u2 := smoothstep(0.0, 1.0, (t - 0.4) / 0.2)
		thigh = lerpf(35.0, -75.0, u2)
		calf = lerpf(85.0, 5.0, u2)
	else:
		var u3 := smoothstep(0.0, 1.0, (t - 0.6) / 0.4)
		thigh = lerpf(-75.0, 0.0, u3)
		calf = lerpf(5.0, 0.0, u3)
	return [
		{"bone": "spine_01", "axis": Vector3(0, 1, 0), "deg": -12.0 * amp * sin(t * PI)},
		{"bone": "thigh_r", "axis": SIDE, "deg": thigh * amp},
		{"bone": "calf_r", "axis": SIDE, "deg": calf * amp},
		{"bone": "upperarm_l", "axis": SIDE, "deg": -35.0 * amp * sin(t * PI)},
		{"bone": "upperarm_r", "axis": Vector3(0, 0, 1), "deg": -25.0 * amp * sin(t * PI)},
	]
