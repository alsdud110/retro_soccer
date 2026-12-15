## 경기장 구조물(View 전용): 잔디·선, 광고판, 관중석, 골대·골망, 조명탑, 하늘.
## 모든 형상·질감을 코드로 만든다(외부 에셋 없음). 크기는 sim의 L·W에 맞춰 늘어난다.
class_name Stadium
extends Node3D

const PITCH_SHADER := preload("res://assets/shaders/pitch.gdshader")
const CROWD_SHADER := preload("res://assets/shaders/crowd.gdshader")
const NET_SHADER := preload("res://assets/shaders/net.gdshader")
const BRANDS: Array[String] = ["PIXEL COLA", "TURBO BOOTS", "RETRO KICK", "GOAL TV", "MEGA DRINK", "ARCADE FC", "STAR CHIPS", "HYPER JET"]
const BRAND_COLORS: Array[Color] = [Color(0.85, 0.1, 0.12), Color(0.1, 0.2, 0.7), Color(0.98, 0.8, 0.1), Color(0.1, 0.55, 0.25), Color(0.95, 0.45, 0.05), Color(0.2, 0.2, 0.25), Color(0.55, 0.1, 0.6), Color(0.05, 0.6, 0.8)]

var L: float = 64.0
var W: float = 40.0
var goal_hw: float = 3.66
var goal_h: float = 2.44
var box_depth: float = 12.0
var box_hw: float = 12.0
var crowd_mats: Array[ShaderMaterial] = []
var net_mats: Array[ShaderMaterial] = []   # [−x 골, +x 골]의 뒷그물
var _net_bulge: Array[float] = [0.0, 0.0]
var _excite: float = 0.0
var _excite_target: float = 0.1
var sun: DirectionalLight3D


func build(sim: MatchSim, team_colors: Array) -> void:
	L = sim.L
	W = sim.W
	goal_hw = sim.goal_hw
	goal_h = sim.goal_h
	box_depth = sim.box_depth
	box_hw = sim.box_hw
	_env()
	_pitch()
	_boards()
	_stands(team_colors)
	for sx in [-1.0, 1.0]:
		_goal(sx)
	_towers()


func _mat(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _box(size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = m
	add_child(mi)
	return mi


func _env() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.42, 0.78)
	sm.sky_horizon_color = Color(0.72, 0.8, 0.9)
	sm.ground_bottom_color = Color(0.2, 0.25, 0.2)
	sm.ground_horizon_color = Color(0.6, 0.65, 0.7)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.05
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.15
	e.adjustment_contrast = 1.05
	we.environment = e
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 25, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 0.6
	add_child(sun)


func _pitch() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(L + 16.0, W + 14.0)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = PITCH_SHADER
	m.set_shader_parameter("pitch_l", L)
	m.set_shader_parameter("pitch_w", W)
	m.set_shader_parameter("box_depth", box_depth)
	m.set_shader_parameter("box_hw", box_hw)
	mi.material_override = m
	add_child(mi)
	# 경기장 밖 바닥(트랙)
	var track := MeshInstance3D.new()
	var tp := PlaneMesh.new()
	tp.size = Vector2(L + 80.0, W + 80.0)
	track.mesh = tp
	track.position.y = -0.02
	track.material_override = _mat(Color(0.35, 0.32, 0.3))
	add_child(track)


## 광고판 질감: SubViewport에 브랜드 패널을 한 번 그려 쓴다(가상의 상표만).
func _board_texture() -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(2048, 128)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.transparent_bg = false
	add_child(vp)
	var n := BRANDS.size()
	for i in n:
		var bg := ColorRect.new()
		bg.color = BRAND_COLORS[i]
		bg.position = Vector2(i * 256, 0)
		bg.size = Vector2(256, 128)
		vp.add_child(bg)
		var lb := Label.new()
		lb.text = BRANDS[i]
		lb.position = Vector2(i * 256, 0)
		lb.size = Vector2(256, 128)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 40 if BRANDS[i].length() < 10 else 34)
		var light: bool = BRAND_COLORS[i].get_luminance() > 0.6
		lb.add_theme_color_override("font_color", Color(0.1, 0.1, 0.15) if light else Color.WHITE)
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
		lb.add_theme_constant_override("outline_size", 4)
		vp.add_child(lb)
	return vp.get_texture()


func _boards() -> void:
	var tex := _board_texture()
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.35
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var h := 0.9
	var gap := 2.6
	# 긴 쪽(앞·뒤)과 골대 뒤
	var runs := [
		[Vector3(0, h * 0.5, -(W * 0.5 + gap)), L + 8.0, 0.0],
		[Vector3(0, h * 0.5, W * 0.5 + gap), L + 8.0, PI],
		[Vector3(-(L * 0.5 + gap + 1.0), h * 0.5, 0), W + 2.0, PI * 0.5],
		[Vector3(L * 0.5 + gap + 1.0, h * 0.5, 0), W + 2.0, -PI * 0.5],
	]
	for r in runs:
		var len: float = r[1]
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(len, h)
		mi.mesh = qm
		var mm: StandardMaterial3D = m.duplicate()
		mm.uv1_scale = Vector3(len / 32.0, 1, 1)
		mi.material_override = mm
		mi.position = r[0]
		mi.rotation.y = r[2]
		add_child(mi)
		# 뒷판
		var back := _box(Vector3(len, h, 0.08), r[0], _mat(Color(0.15, 0.15, 0.18)))
		back.rotation.y = r[2]
		back.position += Vector3(sin(r[2]), 0, cos(r[2])) * -0.05


func _quad_mesh(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> ArrayMesh:
	# a(왼아래) b(오른아래) c(오른위) d(왼위), UV: 위가 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (b - a).cross(d - a).normalized()
	var pts := [[a, Vector2(0, 1)], [b, Vector2(1, 1)], [c, Vector2(1, 0)], [a, Vector2(0, 1)], [c, Vector2(1, 0)], [d, Vector2(0, 0)]]
	for p in pts:
		st.set_normal(n)
		st.set_uv(p[1])
		st.add_vertex(p[0])
	return st.commit()


func _stand(center: Vector3, along: Vector3, outward: Vector3, length: float, depth: float, rise: float, base_h: float, team_colors: Array, bias: float, roof: bool) -> void:
	var half := along * length * 0.5
	var a := center - half + Vector3(0, base_h, 0)
	var b := center + half + Vector3(0, base_h, 0)
	var c := b + outward * depth + Vector3(0, rise, 0)
	var d := a + outward * depth + Vector3(0, rise, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = _quad_mesh(a, b, c, d)
	var m := ShaderMaterial.new()
	m.shader = CROWD_SHADER
	m.set_shader_parameter("seats", Vector2(roundf(length / 0.55), roundf(depth / 0.75)))
	m.set_shader_parameter("team_a", team_colors[0])
	m.set_shader_parameter("team_b", team_colors[1])
	m.set_shader_parameter("side_bias", bias)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	crowd_mats.append(m)
	# 앞 벽
	var wall_c := center + Vector3(0, base_h * 0.5, 0)
	var wall := MeshInstance3D.new()
	wall.mesh = _quad_mesh(center - half, center + half, b, a)
	wall.material_override = _mat(Color(0.25, 0.27, 0.32))
	add_child(wall)
	# 뒤 벽
	var top_h := base_h + rise
	var back := MeshInstance3D.new()
	back.mesh = _quad_mesh(d, c, c + Vector3(0, 3.0, 0), d + Vector3(0, 3.0, 0))
	back.material_override = _mat(Color(0.3, 0.32, 0.38))
	add_child(back)
	if roof:
		var roof_center := center + outward * (depth * 0.6) + Vector3(0, top_h + 3.0, 0)
		var size := along.abs() * length + outward.abs() * (depth * 0.9) + Vector3(0, 0.3, 0)
		var r := _box(size, roof_center, _mat(Color(0.82, 0.84, 0.88), 0.5))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 5:
			var t := -0.5 + i / 4.0
			_box(Vector3(0.3, top_h + 3.0, 0.3), center + along * length * t + outward * (depth + 0.2) + Vector3(0, (top_h + 3.0) * 0.5, 0), _mat(Color(0.6, 0.6, 0.65)))
	var _unused := wall_c


func _stands(team_colors: Array) -> void:
	var d0 := W * 0.5 + 4.5
	_stand(Vector3(0, 0, -d0), Vector3(1, 0, 0), Vector3(0, 0, -1), L + 20.0, 16.0, 9.0, 1.3, team_colors, 0.5, true)
	_stand(Vector3(0, 0, d0), Vector3(-1, 0, 0), Vector3(0, 0, 1), L + 20.0, 12.0, 7.0, 1.3, team_colors, 0.5, false)
	var x0 := L * 0.5 + 5.5
	_stand(Vector3(-x0, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), W + 6.0, 10.0, 6.0, 1.3, team_colors, 0.1, false)
	_stand(Vector3(x0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0), W + 6.0, 10.0, 6.0, 1.3, team_colors, 0.9, false)


func _net_plane(size: Vector2, basis: Basis, pos: Vector3, sub: int) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = sub
	pm.subdivide_depth = sub
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = NET_SHADER
	m.set_shader_parameter("size", size)
	mi.material_override = m
	mi.transform = Transform3D(basis, pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return m


func _goal(sx: float) -> void:
	var gx := sx * L * 0.5
	var hw := goal_hw + 0.06
	var h := goal_h
	var depth := 1.8
	var white := _mat(Color(0.97, 0.97, 0.97), 0.35)
	for sy in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = h + 0.07
		cyl.radial_segments = 10
		post.mesh = cyl
		post.position = Vector3(gx, (h + 0.07) * 0.5, sy * hw)
		post.material_override = white
		add_child(post)
		# 뒤 지지대
		var st := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.035
		sc.bottom_radius = 0.035
		sc.height = h
		st.mesh = sc
		st.position = Vector3(gx + sx * depth, h * 0.5, sy * hw)
		st.material_override = white
		add_child(st)
	var bar := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.07
	bc.bottom_radius = 0.07
	bc.height = hw * 2.0 + 0.14
	bc.radial_segments = 10
	bar.mesh = bc
	bar.rotation_degrees = Vector3(90, 0, 0)
	bar.position = Vector3(gx, h, 0)
	bar.material_override = white
	add_child(bar)
	# 뒷그물(부풂용), 윗그물, 옆그물
	var back_basis := Basis(Vector3(0, 0, 1), Vector3(sx, 0, 0), Vector3(0, 1, 0))
	var bm := _net_plane(Vector2(hw * 2.0, h), back_basis, Vector3(gx + sx * depth, h * 0.5, 0), 14)
	bm.set_shader_parameter("bulge_dir", Vector3(0, 1, 0))
	net_mats.append(bm)
	_net_plane(Vector2(depth, hw * 2.0), Basis.IDENTITY, Vector3(gx + sx * depth * 0.5, h, 0), 1)
	for sy in [-1.0, 1.0]:
		_net_plane(Vector2(depth, h), Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(gx + sx * depth * 0.5, h * 0.5, sy * hw), 1)


func _towers() -> void:
	var grey := _mat(Color(0.55, 0.56, 0.6), 0.6)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1, 1, 0.92)
	lamp.emission_enabled = true
	lamp.emission = Color(1, 0.98, 0.85)
	lamp.emission_energy_multiplier = 2.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var base := Vector3(sx * (L * 0.5 + 16.0), 0, sz * (W * 0.5 + 18.0))
			var hgt := 26.0
			_box(Vector3(0.8, hgt, 0.8), base + Vector3(0, hgt * 0.5, 0), grey)
			var panel := _box(Vector3(5.0, 3.2, 0.5), base + Vector3(0, hgt + 1.2, 0), lamp)
			panel.look_at_from_position(panel.position, Vector3(0, 0, 0), Vector3.UP)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 0..1 관중 흥분도(득점·찬스)
func set_excite(x: float) -> void:
	_excite_target = clampf(x, 0.0, 1.0)


## 골: side = 골이 들어간 골대(+1: +x 골대), hit = 월드 좌표
func net_hit(side: float, hit: Vector3) -> void:
	var i := 1 if side > 0 else 0
	_net_bulge[i] = 0.9
	var m := net_mats[i]
	m.set_shader_parameter("hit_local", Vector3(hit.z, 0.0, hit.y - goal_h * 0.5) * Vector3(1, 1, 1))


func update(delta: float) -> void:
	_excite = lerpf(_excite, _excite_target, clampf(delta * 2.0, 0, 1))
	for m in crowd_mats:
		m.set_shader_parameter("excite", _excite)
	for i in 2:
		_net_bulge[i] = maxf(_net_bulge[i] - delta * 1.3, 0.0)
		net_mats[i].set_shader_parameter("bulge", sin(_net_bulge[i] * PI) * 0.8 * _net_bulge[i])
