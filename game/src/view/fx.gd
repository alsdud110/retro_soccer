## 연출 효과(View 전용): 공 궤적 리본, 파티클 폭발, 잔상(스켈레톤 자세를 구워 복제).
class_name Fx
extends Node3D

const TRAIL_N := 22

var cam: Camera3D
var _trail_pts: Array[Vector3] = []
var _trail_mesh := ImmediateMesh.new()
var _trail_mi := MeshInstance3D.new()
var _trail_mat := StandardMaterial3D.new()
var _trail_color := Color(1, 1, 1, 0.6)
var _trail_width := 0.18
var _echoes: Array[Dictionary] = []
var _echo_timer: float = 0.0


func _ready() -> void:
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.vertex_color_use_as_albedo = true
	_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_trail_mi.mesh = _trail_mesh
	_trail_mi.material_override = _trail_mat
	_trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail_mi)


## 공 궤적: active면 점을 쌓고, 아니면 줄어든다.
func update_trail(ball_pos: Vector3, active: bool, color: Color, width: float) -> void:
	if active:
		_trail_pts.push_front(ball_pos)
		_trail_color = color
		_trail_width = width
	elif not _trail_pts.is_empty():
		_trail_pts.pop_back()
	while _trail_pts.size() > TRAIL_N:
		_trail_pts.pop_back()
	_trail_mesh.clear_surfaces()
	if _trail_pts.size() < 2 or cam == null:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _trail_pts.size()
	for i in n:
		var p := _trail_pts[i]
		var nxt := _trail_pts[mini(i + 1, n - 1)]
		var prv := _trail_pts[maxi(i - 1, 0)]
		var dir := (prv - nxt).normalized()
		var to_cam := (cam.global_position - p).normalized()
		var side := dir.cross(to_cam).normalized()
		var k := 1.0 - float(i) / float(n)
		var w := _trail_width * k
		var c := Color(_trail_color, _trail_color.a * k)
		_trail_mesh.surface_set_color(c)
		_trail_mesh.surface_add_vertex(p + side * w)
		_trail_mesh.surface_set_color(c)
		_trail_mesh.surface_add_vertex(p - side * w)
	_trail_mesh.surface_end()


## 한 번 터지는 파티클
func burst(pos: Vector3, color: Color, amount: int = 24, speed: float = 6.0, size: float = 0.12, life: float = 0.6, gravity: float = -9.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _soft_tex()
	m.vertex_color_use_as_albedo = true
	qm.material = m
	p.mesh = qm
	var grad := Gradient.new()
	grad.set_color(0, Color(color, 1.0))
	grad.set_color(1, Color(color, 0.0))
	p.color_ramp = grad
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.2).timeout.connect(p.queue_free)


static var _soft: Texture2D


## 부드러운 원형 입자 질감(사각형 입자 대신)
static func _soft_tex() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.85))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_soft = t
	return _soft


## 골 축하: 관중석 위 불꽃 + 금빛 반짝이 + 팀색 리본(종이 띠)
func confetti(center: Vector3, colors: Array) -> void:
	for i in 5:
		var pos := center + Vector3(randf_range(-22, 22), randf_range(9, 15), randf_range(-38, -30))
		var c: Color = colors[i % colors.size()]
		var delay := i * 0.18
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			burst(pos, c.lightened(0.3), 60, 9.0, 0.5, 1.3, -2.5)
			burst(pos, Color(1, 0.9, 0.5), 20, 4.0, 0.35, 0.9, -1.0))
	streamers(center + Vector3(0, 5, 2), colors)


## 종이 리본: 가늘고 긴 조각이 회전하며 천천히 떨어진다
func streamers(center: Vector3, colors: Array) -> void:
	for c in colors:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.amount = 36
		p.lifetime = 3.0
		p.explosiveness = 0.9
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(9, 1, 5)
		p.direction = Vector3(0, 1, 0)
		p.spread = 60.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.0
		p.gravity = Vector3(0, -2.2, 0)
		p.damping_min = 1.0
		p.damping_max = 2.0
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		var qm := QuadMesh.new()
		qm.size = Vector2(0.045, 0.22)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_color = c
		qm.material = m
		p.mesh = qm
		p.position = center
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		p.emitting = true
		get_tree().create_timer(3.4).timeout.connect(p.queue_free)


## 잔상: 현재 스켈레톤 자세를 메시로 구워 반투명으로 잠시 남긴다.
func echo(model: PlayerModel, color: Color, life: float = 0.35) -> void:
	var src: MeshInstance3D = null
	for mi in model.skeleton.get_children():
		if mi is MeshInstance3D and mi.name == "SuperHero_Male":
			src = mi
	if src == null:
		return
	var baked := src.bake_mesh_from_current_skeleton_pose()
	if baked == null:
		return
	var e := MeshInstance3D.new()
	e.mesh = baked
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color, 0.55)
	e.material_override = m
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(e)
	e.global_transform = src.global_transform
	_echoes.append({"node": e, "mat": m, "t": life, "life": life})


func update(delta: float) -> void:
	for i in range(_echoes.size() - 1, -1, -1):
		var e: Dictionary = _echoes[i]
		e["t"] = float(e["t"]) - delta
		if float(e["t"]) <= 0.0:
			(e["node"] as Node).queue_free()
			_echoes.remove_at(i)
		else:
			var m: StandardMaterial3D = e["mat"]
			m.albedo_color.a = 0.55 * float(e["t"]) / float(e["life"])
