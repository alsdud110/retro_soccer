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

static var _scene: PackedScene
static var _lib: AnimationLibrary
static var _kit_mesh: ArrayMesh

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


func setup(kit: Dictionary, number: int, is_gk: bool) -> void:
	_load_shared()
	pivot = Node3D.new()
	add_child(pivot)
	var ch: Node3D = _scene.instantiate()
	pivot.add_child(ch)
	pivot.position.y = HIP
	ch.position.y = -HIP
	skeleton = ch.find_children("*", "Skeleton3D")[0]
	for mi in ch.find_children("*", "MeshInstance3D"):
		var m := mi as MeshInstance3D
		if m.name == "SuperHero_Male":
			m.mesh = _baked(m.mesh)
			mat = ShaderMaterial.new()
			mat.shader = KIT_SHADER
			for k in kit.keys():
				mat.set_shader_parameter(k, kit[k])
			m.material_override = mat
		elif m.name == "Eyebrows":
			var em := StandardMaterial3D.new()
			em.albedo_color = kit.get("hair", Color(0.1, 0.07, 0.05))
			m.material_override = em
	anim = AnimationPlayer.new()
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
	overlay.layers = layers
	_lean = lerpf(_lean, lean_t, clampf(delta * 18.0, 0, 1))
	_roll = lerpf(_roll, roll_t, clampf(delta * 14.0, 0, 1))
	pivot.rotation_degrees = Vector3(_lean, 0, _roll)
	pivot.position.y = lerpf(pivot.position.y, HIP - drop, clampf(delta * 14.0, 0, 1))
	_flash = maxf(_flash - delta * 2.0, 0.0)
	mat.set_shader_parameter("flash", _flash)
	mat.set_shader_parameter("ghost", 1.0 if (p.action == "ghost" and active) else 0.0)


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
