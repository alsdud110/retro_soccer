## 경기장 구조물(View 전용): 잔디·선, 광고판, 계단식 2층 관중석, 골대·골망, 조명탑, 하늘·안개.
## 모든 형상·질감을 코드로 만든다(외부 에셋 없음). 크기는 sim의 L·W에 맞춰 늘어난다.
## 그리기 호출을 줄이려고 콘크리트·관중·광고·조명은 각각 하나의 메시로 합친다(그림자 없음).
class_name Stadium
extends Node3D

const PITCH_SHADER := preload("res://assets/shaders/pitch.gdshader")
const CROWD_SHADER := preload("res://assets/shaders/crowd.gdshader")
const NET_SHADER := preload("res://assets/shaders/net.gdshader")
const BRANDS: Array[String] = ["PIXEL COLA", "TURBO BOOTS", "RETRO KICK", "GOAL TV", "MEGA DRINK", "ARCADE FC", "STAR CHIPS", "HYPER JET"]
# 광고판 디자인: 남색 바탕 + 흰/금 글자, 가끔 금 바탕(HUD 색과 맞춤)
const NAVY := Color(0.04, 0.06, 0.16)
const NAVY2 := Color(0.09, 0.13, 0.29)
const GOLD := Color(0.95, 0.78, 0.2)
const OFFWHITE := Color(0.94, 0.93, 0.88)
const HAZE := Color(0.74, 0.78, 0.84)   # 먼 곳 대기색(안개·하늘 지평선과 맞춤)
const SEAT_W := 0.55   # 좌석 폭(m)
const ROW_D := 0.8     # 한 줄 깊이(m)
const STRIP_H := 0.9   # 앉은 사람 띠 높이(m)
# 관중 아틀라스: 칸 16×32px(좌석 0.55×0.9m), 64칸 × 4프레임 = 1024×128
const CELL_W := 16
const CELL_H := 32
const CROWD_COLS := 64
const CROWD_FRAMES := 4
const SEAT_COL := Color(0.12, 0.17, 0.34)
const SKINS: Array[Color] = [Color(0.96, 0.80, 0.66), Color(0.91, 0.71, 0.56), Color(0.80, 0.58, 0.42), Color(0.58, 0.40, 0.27), Color(0.38, 0.25, 0.17)]
const HAIRS: Array[Color] = [Color(0.07, 0.05, 0.04), Color(0.18, 0.11, 0.07), Color(0.40, 0.26, 0.14), Color(0.80, 0.64, 0.36), Color(0.62, 0.60, 0.58), Color(0.50, 0.22, 0.09)]
const NEUTRAL: Array[Color] = [Color(0.93, 0.93, 0.92), Color(0.62, 0.63, 0.65), Color(0.10, 0.10, 0.12), Color(0.14, 0.20, 0.42), Color(0.30, 0.45, 0.68), Color(0.16, 0.36, 0.22), Color(0.50, 0.14, 0.17), Color(0.90, 0.50, 0.16), Color(0.55, 0.75, 0.90), Color(0.78, 0.70, 0.55), Color(0.40, 0.25, 0.50), Color(0.22, 0.22, 0.24), Color(0.12, 0.14, 0.22), Color(0.36, 0.28, 0.20)]

var L: float = 64.0
var W: float = 40.0
var goal_hw: float = 3.66
var goal_h: float = 2.44
var box_depth: float = 12.0
var box_hw: float = 12.0
var crowd_mats: Array[ShaderMaterial] = []
var net_mats: Array[ShaderMaterial] = []   # [−x 골, +x 골]의 뒷그물
var sun: DirectionalLight3D
var quality: int = 2

var _net_bulge: Array[float] = [0.0, 0.0]
var _excite: float = 0.0
var _excite_target: float = 0.1
var _anim: bool = true
var _env_res: Environment
var _t: float = 0.0   # 0 = 소형(64×40) … 1 = 정규(105×68)
var _k: float = 1.0   # 관중석 크기 배율
var _solid := SurfaceTool.new()
var _crowd := SurfaceTool.new()
var _ads := SurfaceTool.new()
var _lamp := SurfaceTool.new()
# 배치 치수
var _board_side: float = 2.6
var _board_end: float = 3.4
var _stand_side: float = 5.0
var _stand_end: float = 5.6
var _main_back: float = 30.0   # 먼 쪽 본관 뒤 끝(z 거리)
var _roof_top: float = 20.0
# 관중석 좌표계: P(s, o, y) = out*(o0+o) + al*s + up*y
var _out := Vector3(0, 0, -1)
var _al := Vector3(1, 0, 0)
var _o0: float = 0.0
var _seat_ofs: float = 0.0


func build(sim: MatchSim, team_colors: Array) -> void:
	L = sim.L
	W = sim.W
	goal_hw = sim.goal_hw
	goal_h = sim.goal_h
	box_depth = sim.box_depth
	box_hw = sim.box_hw
	_t = clampf((L - 64.0) / 41.0, 0.0, 1.0)
	_k = _s(0.7, 1.0)
	_board_side = _s(2.6, 4.0)
	_board_end = _s(3.4, 5.0)
	_stand_side = _board_side + _s(2.4, 3.5)
	_stand_end = _board_end + _s(2.2, 3.0)
	for st: SurfaceTool in [_solid, _crowd, _ads, _lamp]:
		st.clear()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_env()
	_pitch()
	_boards()
	_stands()
	for sx: float in [-1.0, 1.0]:
		_goal(sx)
	_towers()
	_commit_meshes(team_colors)
	set_quality(quality)


func _s(small: float, big: float) -> float:
	return lerpf(small, big, _t)


func _mat(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


## 0 낮음(그림자·안개·관중 움직임 끔) / 1 중간(그림자 45m) / 2 높음(그림자 70m + 글로우)
func set_quality(level: int) -> void:
	quality = clampi(level, 0, 2)
	if sun == null:
		return
	sun.shadow_enabled = quality >= 1
	sun.directional_shadow_max_distance = 70.0 if quality >= 2 else 45.0
	_env_res.fog_enabled = quality >= 1
	_env_res.glow_enabled = quality >= 2
	_anim = quality >= 1
	if not _anim:
		for m in crowd_mats:
			m.set_shader_parameter("excite", 0.0)


func _env() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.3, 0.47, 0.76)
	sm.sky_horizon_color = Color(0.78, 0.8, 0.82)
	sm.ground_bottom_color = Color(0.2, 0.22, 0.2)
	sm.ground_horizon_color = Color(0.62, 0.64, 0.66)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# 그늘 = 살짝 차가운 중립색(검게 꺼지지 않게, 잔디는 그늘에서도 초록)
	e.ambient_light_energy = 0.62
	e.ambient_light_color = Color(0.60, 0.65, 0.72)
	e.ambient_light_sky_contribution = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_bloom = 0.02
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.02
	e.adjustment_contrast = 1.06
	# 옅은 거리 안개: 가까운 잔디는 그대로, 먼 관중석만 살짝 흐리게
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = HAZE
	e.fog_light_energy = 1.0
	e.fog_density = 0.25
	e.fog_depth_begin = 45.0
	e.fog_depth_end = 260.0
	e.fog_depth_curve = 1.0
	e.fog_sky_affect = 0.0
	we.environment = e
	_env_res = e
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 25, 0)
	sun.light_color = Color(1.0, 0.96, 0.89)   # 따뜻한 오후 햇빛(잔디가 누렇게 뜨지 않을 만큼만)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 0.6
	add_child(sun)


func _pitch() -> void:
	var regulation := L >= 90.0
	var gx := L * 0.5 + _stand_end + 1.0
	var gz := W * 0.5 + _stand_side + 1.0
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(gx * 2.0, gz * 2.0)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = PITCH_SHADER
	m.set_shader_parameter("pitch_l", L)
	m.set_shader_parameter("pitch_w", W)
	m.set_shader_parameter("box_depth", box_depth)
	m.set_shader_parameter("box_hw", box_hw)
	m.set_shader_parameter("six_depth", 5.5 if regulation else 4.0)
	m.set_shader_parameter("six_hw", 9.16 if regulation else 6.5)
	m.set_shader_parameter("circle_r", 9.15 if regulation else 6.0)
	m.set_shader_parameter("spot", 11.0 if regulation else 8.5)
	m.set_shader_parameter("arc_r", 9.15 if regulation else 5.0)
	m.set_shader_parameter("stripes", 18.0 if regulation else 12.0)
	m.set_shader_parameter("grass_half", Vector2(L * 0.5 + _board_end + 0.8, W * 0.5 + _board_side + 0.8))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# 관중석 밖 바닥(넓게, 콘크리트 메시에 합침)
	var g := 400.0
	_quad(_solid, Vector3(-g, -0.05, g), Vector3(g, -0.05, g), Vector3(g, -0.05, -g), Vector3(-g, -0.05, -g), Color(0.3, 0.32, 0.3))


# ---------------------------------------------------------------- 메시 조립

## 사각형 a(아래왼) b(아래오른) c(위오른) d(위왼), UV 위가 0. Godot 앞면 = 시계방향.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uv: Rect2 = Rect2(0, 0, 1, 1)) -> void:
	var n := (b - a).cross(d - a).normalized()
	var ua := Vector2(uv.position.x, uv.end.y)
	var ub := uv.end
	var uc := Vector2(uv.end.x, uv.position.y)
	var ud := uv.position
	for v: Array in [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(v[1])
		st.add_vertex(v[0])


func _p(s: float, o: float, y: float) -> Vector3:
	return _out * (_o0 + o) + _al * s + Vector3(0, y, 0)


func _frame(outward: Vector3, o0: float) -> void:
	_out = outward
	_al = outward.cross(Vector3.UP)
	_o0 = o0


## 관중석 좌표계 안의 사각형(s0..s1, o0..o1, y0..y1)
func _fq(s0: float, s1: float, oa: float, ya: float, ob: float, yb: float, col: Color) -> void:
	_quad(_solid, _p(s0, oa, ya), _p(s1, oa, ya), _p(s1, ob, yb), _p(s0, ob, yb), col)


func _haze(c: Color, h: float) -> Color:
	return c.lerp(HAZE, clampf(h, 0.0, 1.0))


func _commit_meshes(team_colors: Array) -> void:
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.roughness = 0.95
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_mesh(_solid, sm)
	var cm := ShaderMaterial.new()
	cm.shader = CROWD_SHADER
	cm.set_shader_parameter("team_a", team_colors[0])
	cm.set_shader_parameter("team_b", team_colors[1])
	cm.set_shader_parameter("haze_col", HAZE)
	cm.set_shader_parameter("atlas", _crowd_atlas(team_colors[0], team_colors[1]))
	cm.set_shader_parameter("cols", float(CROWD_COLS))
	cm.set_shader_parameter("frames", float(CROWD_FRAMES))
	cm.set_shader_parameter("cell_px", Vector2(CELL_W, CELL_H))
	crowd_mats.append(cm)
	_add_mesh(_crowd, cm)
	var tex := _board_texture()
	var am := StandardMaterial3D.new()
	am.albedo_texture = tex
	am.emission_enabled = true
	am.emission_texture = tex
	am.emission_energy_multiplier = 0.3
	am.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	am.roughness = 0.6
	_add_mesh(_ads, am)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1, 0.98, 0.9)
	lm.emission_enabled = true
	lm.emission = Color(1, 0.96, 0.84)
	lm.emission_energy_multiplier = 2.2
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_mesh(_lamp, lm)


func _add_mesh(st: SurfaceTool, m: Material) -> void:
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- 관중 아틀라스

static var _crowd_cache: Dictionary = {}


## 픽셀 관중 아틀라스: 칸마다 다른 팬(피부·머리·옷·머플러·깃발), 프레임 4개.
## 팀 색을 구워 넣으므로 색 조합마다 한 번만 만든다(Image.fill_rect만 써서 빠름).
func _crowd_atlas(ta: Color, tb: Color) -> ImageTexture:
	var key := ta.to_html() + tb.to_html()
	if _crowd_cache.has(key):
		return _crowd_cache[key]
	if _crowd_cache.size() >= 6:
		_crowd_cache.clear()
	var img := Image.create(CROWD_COLS * CELL_W, CROWD_FRAMES * CELL_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.05, 0.05, 0.07, 0.0))   # 빈 곳: 어두운 색이라 밉맵 가장자리가 그늘처럼 보인다
	var rng := RandomNumberGenerator.new()
	rng.seed = 1998
	for c in CROWD_COLS:
		var fan := _fan_look(rng, c, ta, tb)
		for fr in CROWD_FRAMES:
			_draw_fan(img, c * CELL_W, fr * CELL_H, fan, fr)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_crowd_cache[key] = tex
	return tex


func _fan_look(rng: RandomNumberGenerator, c: int, ta: Color, tb: Color) -> Dictionary:
	var team := 0 if c < 24 else (1 if c < 48 else -1)
	var tc: Color = ta if team == 0 else tb
	var fan := {"empty": c >= CROWD_COLS - 2}
	fan["skin"] = SKINS[rng.randi() % SKINS.size()]
	fan["hair"] = HAIRS[rng.randi() % HAIRS.size()]
	fan["style"] = ["short", "short", "short", "long", "bald", "cap", "beanie"][rng.randi() % 7]
	if team >= 0:
		# 팀 색과 대비되는 보조색: 밝은 팀색이면 남색, 어두우면 흰색
		var trim := Color(0.08, 0.12, 0.3) if tc.get_luminance() > 0.55 else Color(0.95, 0.95, 0.93)
		var roll := rng.randf()
		fan["shirt"] = tc if roll < 0.7 else (Color(0.94, 0.94, 0.92) if roll < 0.85 else Color(0.1, 0.1, 0.12))
		fan["trim"] = trim
		fan["team"] = tc
		fan["stripes"] = roll < 0.7 and rng.randf() < 0.15
		fan["scarf"] = roll >= 0.7 or rng.randf() < 0.3
		fan["flag"] = rng.randf() < 0.14
		fan["cap"] = tc if rng.randf() < 0.6 else trim
	else:
		fan["shirt"] = NEUTRAL[rng.randi() % NEUTRAL.size()]
		fan["trim"] = Color(0.9, 0.9, 0.88)
		fan["team"] = fan["shirt"]
		fan["stripes"] = false
		fan["scarf"] = false
		fan["flag"] = false
		fan["cap"] = NEUTRAL[rng.randi() % NEUTRAL.size()]
	return fan


## 칸 안 사각형 칠하기(x0..x1, y0..y1 포함, 칸 밖은 잘라냄)
func _px(img: Image, ox: int, oy: int, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	if x1 < 0 or y1 < 0 or x0 >= CELL_W or y0 >= CELL_H:
		return
	var ax := clampi(x0, 0, CELL_W - 1)
	var ay := clampi(y0, 0, CELL_H - 1)
	var bx := clampi(x1, 0, CELL_W - 1)
	var by := clampi(y1, 0, CELL_H - 1)
	img.fill_rect(Rect2i(ox + ax, oy + ay, bx - ax + 1, by - ay + 1), c)


## 한 팬 한 프레임. 0 앉음, 1 박수, 2 일어나 팔 듦, 3 머플러 펼침·깃발·손 흔들기.
func _draw_fan(img: Image, ox: int, oy: int, fan: Dictionary, fr: int) -> void:
	# 의자 등받이(사람 양 옆으로 보임)
	_px(img, ox, oy, 0, 24, 15, 31, SEAT_COL)
	_px(img, ox, oy, 0, 24, 15, 24, SEAT_COL.lightened(0.3))
	if fan["empty"]:
		_px(img, ox, oy, 1, 17, 14, 31, SEAT_COL)
		_px(img, ox, oy, 1, 17, 14, 17, SEAT_COL.lightened(0.3))
		_px(img, ox, oy, 1, 18, 1, 31, SEAT_COL.lightened(0.12))
		return
	var skin: Color = fan["skin"]
	var hair: Color = fan["hair"]
	var shirt: Color = fan["shirt"]
	var trim: Color = fan["trim"]
	var tc: Color = fan["team"]
	var flag: bool = fan["flag"]
	var scarf: bool = fan["scarf"]
	var d := -4 if fr >= 2 else 0
	var lit := shirt.lightened(0.14)
	var dk := shirt.darkened(0.25)
	var pole := Color(0.25, 0.24, 0.22)
	# 팔(몸통 뒤)
	if fr == 0:
		for x: int in [1, 13]:
			_px(img, ox, oy, x, 15, x + 1, 20, dk if x > 8 else lit)
			_px(img, ox, oy, x, 21, x + 1, 25, skin)
	elif fr == 1:
		for x: int in [1, 13]:
			_px(img, ox, oy, x, 15, x + 1, 19, dk if x > 8 else lit)
	elif fr == 2 or (fr == 3 and not scarf and not flag):
		var wide := 1 if fr == 3 else 0
		for x: int in [1, 13]:
			var o := -wide if x < 8 else wide
			_px(img, ox, oy, x + o, 0, x + 1 + o, 5, skin)
			_px(img, ox, oy, x, 6, x + 1, 11, dk if x > 8 else lit)
	else:
		for x: int in [1, 13]:
			_px(img, ox, oy, x, 3, x + 1, 6, skin)
			_px(img, ox, oy, x, 7, x + 1, 11, dk if x > 8 else lit)
	# 몸통: 어깨 + 몸(왼쪽 밝게, 오른쪽 어둡게)
	_px(img, ox, oy, 2, 14 + d, 13, 15 + d, shirt)
	_px(img, ox, oy, 3, 16 + d, 12, 31, shirt)
	_px(img, ox, oy, 2, 14 + d, 4, 31, lit)
	_px(img, ox, oy, 11, 14 + d, 13, 31, dk)
	if fan["stripes"]:
		_px(img, ox, oy, 5, 14 + d, 6, 31, trim)
		_px(img, ox, oy, 9, 14 + d, 10, 31, trim.darkened(0.15))
	# 목·얼굴
	_px(img, ox, oy, 7, 13 + d, 8, 14 + d, skin.darkened(0.15))
	_px(img, ox, oy, 5, 6 + d, 10, 12 + d, skin)
	_px(img, ox, oy, 10, 6 + d, 10, 12 + d, skin.darkened(0.15))
	_px(img, ox, oy, 6, 9 + d, 6, 9 + d, skin.darkened(0.45))
	_px(img, ox, oy, 9, 9 + d, 9, 9 + d, skin.darkened(0.45))
	# 머리 모양
	var capc: Color = fan["cap"]
	match fan["style"]:
		"short":
			_px(img, ox, oy, 5, 5 + d, 10, 7 + d, hair)
			_px(img, ox, oy, 5, 8 + d, 5, 8 + d, hair)
			_px(img, ox, oy, 10, 8 + d, 10, 8 + d, hair)
		"long":
			_px(img, ox, oy, 5, 5 + d, 10, 7 + d, hair)
			_px(img, ox, oy, 4, 7 + d, 5, 14 + d, hair)
			_px(img, ox, oy, 10, 7 + d, 11, 14 + d, hair)
		"bald":
			_px(img, ox, oy, 6, 6 + d, 9, 6 + d, skin.lightened(0.15))
		"cap":
			_px(img, ox, oy, 5, 4 + d, 10, 7 + d, capc)
			_px(img, ox, oy, 4, 8 + d, 11, 8 + d, capc.darkened(0.3))
		"beanie":
			_px(img, ox, oy, 5, 3 + d, 10, 7 + d, capc)
			_px(img, ox, oy, 5, 7 + d, 10, 7 + d, trim)
			_px(img, ox, oy, 7, 2 + d, 8, 2 + d, trim)
	# 목 머플러(앉아 있을 때)
	if scarf and fr != 3:
		_px(img, ox, oy, 4, 13 + d, 11, 15 + d, tc)
		_px(img, ox, oy, 6, 13 + d, 7, 15 + d, trim)
		_px(img, ox, oy, 9, 16 + d, 10, 21 + d, tc)
		_px(img, ox, oy, 9, 18 + d, 10, 18 + d, trim)
	# 박수: 팔뚝·손이 몸 앞
	if fr == 1:
		_px(img, ox, oy, 3, 19, 6, 20, skin.darkened(0.08))
		_px(img, ox, oy, 9, 19, 12, 20, skin.darkened(0.15))
		_px(img, ox, oy, 7, 17, 8, 20, skin)
	# 머리 위로 펼친 머플러(이웃 칸과 이어져 띠처럼 보인다)
	if fr == 3 and scarf and not flag:
		_px(img, ox, oy, 0, 1, 15, 3, tc)
		for x in range(0, 16, 4):
			_px(img, ox, oy, x, 1, x + 1, 3, trim)
	# 깃발: 2·3 프레임에서 좌우로 흔든다
	if flag and fr >= 2:
		var right := fr == 3
		var px := 2 if right else 13
		_px(img, ox, oy, px, 0, px, 12, pole)
		var fx0 := 3 if right else 2
		var fx1 := 15 if right else 12
		_px(img, ox, oy, fx0, 0, fx1, 7, tc)
		_px(img, ox, oy, fx0, 3, fx1, 4, trim)


# ---------------------------------------------------------------- 광고판

## 광고판 질감: SubViewport에 브랜드 패널을 한 번 그려 쓴다(가상의 상표만).
func _board_texture() -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(2048, 128)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.transparent_bg = false
	add_child(vp)
	var n := BRANDS.size()
	# 바탕/글자 짝: 남색 위주, 금색은 강조로만
	var bgs: Array[Color] = [NAVY, NAVY2, GOLD, NAVY, NAVY2, NAVY, GOLD, NAVY2]
	var fgs: Array[Color] = [OFFWHITE, GOLD, NAVY, GOLD, OFFWHITE, OFFWHITE, NAVY, GOLD]
	for i in n:
		var x := i * 256
		_rect(vp, Vector2(x, 0), Vector2(256, 128), bgs[i])
		var rule: Color = NAVY if bgs[i] == GOLD else GOLD
		_rect(vp, Vector2(x, 10), Vector2(256, 5), rule)
		_rect(vp, Vector2(x, 113), Vector2(256, 5), rule)
		_rect(vp, Vector2(x + 254, 0), Vector2(2, 128), Color(0, 0, 0, 1))
		var lb := Label.new()
		lb.text = BRANDS[i]
		lb.position = Vector2(x, 0)
		lb.size = Vector2(256, 128)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 40 if BRANDS[i].length() < 10 else 34)
		lb.add_theme_color_override("font_color", fgs[i])
		vp.add_child(lb)
	return vp.get_texture()


func _rect(vp: SubViewport, pos: Vector2, size: Vector2, c: Color) -> void:
	var r := ColorRect.new()
	r.color = c
	r.position = pos
	r.size = size
	vp.add_child(r)


## 광고 띠(관중석 좌표계): 길이 len, 높이 y0..y1, 위치 o
func _ad_strip(s0: float, s1: float, o: float, y0: float, y1: float) -> void:
	var h := y1 - y0
	var rep := 32.0 * h / 0.9   # 텍스처 한 바퀴 길이(m)
	_quad(_ads, _p(s0, o, y0), _p(s1, o, y0), _p(s1, o, y1), _p(s0, o, y1), Color.WHITE, Rect2(0, 0, (s1 - s0) / rep, 1))


func _boards() -> void:
	var h := 0.9
	var back := Color(0.08, 0.09, 0.14)
	for side: Array in [[Vector3(0, 0, -1), W * 0.5 + _board_side, L * 0.5 + _board_end], [Vector3(0, 0, 1), W * 0.5 + _board_side, L * 0.5 + _board_end], [Vector3(-1, 0, 0), L * 0.5 + _board_end, W * 0.5 + _board_side], [Vector3(1, 0, 0), L * 0.5 + _board_end, W * 0.5 + _board_side]]:
		_frame(side[0], side[1])
		var hl: float = side[2]
		_ad_strip(-hl, hl, 0.0, 0.0, h)
		_fq(-hl, hl, 0.08, 0.0, 0.08, h, back)
		_fq(-hl, hl, 0.0, h, 0.08, h, back)


# ---------------------------------------------------------------- 관중석

## 계단식 한 층: 디딤판·챌판(콘크리트) + 줄마다 앉은 관중 띠 + 통로 계단·난간.
## 반환: (뒤 끝 o, 뒤 끝 y)
func _tier(hl: float, o_start: float, y_start: float, rows: int, riser: float, haze0: float, haze1: float, shade_rows: int, bias: float, aisle_sp: float) -> Vector2:
	# 관중 사이로 보이는 디딤판·챌판은 어둡게(사람 틈이 그늘처럼 읽히게)
	var tread := Color(0.40, 0.40, 0.40)
	var rise_c := Color(0.22, 0.23, 0.27)
	var aisle_c := Color(0.66, 0.64, 0.6)
	var nose := Color(0.66, 0.58, 0.36)   # 통로 계단 끝 표시(바랜 노랑)
	var rail := Color(0.5, 0.51, 0.55)
	var aw := 0.6   # 통로 반폭
	var aisles: Array[float] = []
	var na := maxi(int(floorf(hl * 2.0 / aisle_sp)), 1)
	var sp := hl * 2.0 / float(na)
	for i in range(1, na):
		aisles.append(-hl + sp * i)
	for r in rows:
		var o := o_start + r * ROW_D
		var y := y_start + r * riser
		var hz := lerpf(haze0, haze1, float(r) / maxf(rows - 1, 1))
		var sh := 0.55 if r >= rows - shade_rows else 1.0
		var shade := Color(sh, sh, sh)
		_fq(-hl, hl, o, y, o + ROW_D, y, _haze(tread * shade, hz))
		_fq(-hl, hl, o + ROW_D, y, o + ROW_D, y + riser, _haze(rise_c * shade, hz))
		# 관중 띠(통로 사이 구간마다)
		var s0 := -hl
		var col := Color(bias, hz, 1.0 - sh, 0.0)
		var om := o + ROW_D * 0.5
		for k in aisles.size() + 1:
			var s1: float = aisles[k] - aw if k < aisles.size() else hl
			var u0 := (s0 + hl) / SEAT_W + _seat_ofs
			var u1 := (s1 + hl) / SEAT_W + _seat_ofs
			_quad(_crowd, _p(s0, om, y), _p(s1, om, y), _p(s1, om, y + STRIP_H), _p(s0, om, y + STRIP_H), col, Rect2(u0, float(r), u1 - u0, 1.0))
			if k < aisles.size():
				# 통로: 밝은 디딤판 + 반 칸 계단
				var a0: float = aisles[k] - aw
				var a1: float = aisles[k] + aw
				_quad(_solid, _p(a0, o, y + 0.01), _p(a1, o, y + 0.01), _p(a1, om, y + 0.01), _p(a0, om, y + 0.01), _haze(aisle_c * shade, hz))
				_quad(_solid, _p(a0, om, y), _p(a1, om, y), _p(a1, om, y + riser * 0.5), _p(a0, om, y + riser * 0.5), _haze(nose * shade, hz))
				_quad(_solid, _p(a0, om, y + riser * 0.5), _p(a1, om, y + riser * 0.5), _p(a1, o + ROW_D, y + riser * 0.5), _p(a0, o + ROW_D, y + riser * 0.5), _haze(aisle_c * shade, hz))
				s0 = a1
	var o_end := o_start + rows * ROW_D
	var y_end := y_start + rows * riser
	# 난간: 층 앞쪽 가로대 + 통로 손잡이(얇은 띠)
	_fq(-hl, hl, o_start + 0.05, y_start + 0.85, o_start + 0.05, y_start + 0.95, rail)
	_fq(-hl, hl, o_start + 0.05, y_start + 0.95, o_start + 0.15, y_start + 0.95, rail)
	for a in aisles:
		_quad(_solid, _p(a, o_start, y_start + 0.88), _p(a, o_end, y_end + 0.88), _p(a, o_end, y_end + 0.93), _p(a, o_start, y_start + 0.93), _haze(rail, haze0))
	_seat_ofs += 1000.0
	return Vector2(o_end, y_end)


## 관중석 하나. outward: 경기장 밖 방향, o0: 중심에서 앞 벽까지 거리.
func _stand(outward: Vector3, o0: float, hl: float, rows1: int, riser1: float, two_tier: bool, rows2: int, riser2: float, roof_frac: float, bias: float, haze_far: float) -> float:
	_frame(outward, o0)
	var wall := Color(0.2, 0.23, 0.3)
	var dark := Color(0.05, 0.05, 0.07)
	var back_c := Color(0.32, 0.33, 0.37)
	var base := 1.2
	var aisle_sp := 11.0 * _k
	var ov := 3.0 * ROW_D if two_tier else 0.0
	# 앞 벽
	_fq(-hl, hl, 0.0, 0.0, 0.0, base, wall)
	var shade1 := int(roundf(ov / ROW_D)) + 1 if two_tier else int(roundf(rows1 * roof_frac))
	var e1 := _tier(hl, 0.0, base, rows1, riser1, haze_far * 0.15, haze_far * 0.45, shade1, bias, aisle_sp)
	var o_back := e1.x
	var y_back := e1.y
	var o_u := e1.x - ov
	var y_u := e1.y
	if two_tier:
		var fh := 1.3
		y_u = e1.y + 3.2 * _k
		var yf := y_u - fh
		_fq(-hl, hl, e1.x, e1.y, e1.x, yf, dark)            # 어두운 틈(위층 아래)
		_fq(-hl, hl, o_u, yf, e1.x, yf, dark * 1.5)        # 처마 아랫면
		_ad_strip(-hl, hl, o_u, yf, y_u)                   # 층 사이 광고 띠
		var e2 := _tier(hl, o_u, y_u, rows2, riser2, haze_far * 0.5, haze_far, int(roundf(rows2 * roof_frac)), bias, aisle_sp)
		o_back = e2.x
		y_back = e2.y
	# 뒤 벽 + 지붕
	var roof := roof_frac > 0.0
	var wall_top := y_back + (2.6 * _k if roof else 1.0)
	_fq(-hl, hl, o_back, y_back, o_back, wall_top, _haze(back_c, haze_far))
	# 양 끝 막음 벽
	for sd: float in [-1.0, 1.0]:
		var s := hl * sd
		var cap := _haze(wall, haze_far * 0.3)
		if two_tier:
			_quad(_solid, _p(s, 0, 0), _p(s, o_u, 0), _p(s, o_u, base + (o_u / ROW_D) * riser1 + 0.4), _p(s, 0, base + 0.4), cap)
			_quad(_solid, _p(s, o_u, 0), _p(s, o_back, 0), _p(s, o_back, wall_top), _p(s, o_u, y_u + 0.4), cap)
		else:
			_quad(_solid, _p(s, 0, 0), _p(s, o_back, 0), _p(s, o_back, wall_top), _p(s, 0, base + 0.4), cap)
	if roof:
		var depth := o_back - (o_u if two_tier else 0.0)
		var o_f := o_back - depth * roof_frac * 1.25
		var yr := wall_top
		var yrf := yr + 1.0 * _k
		var th := 0.7
		var ext := 1.0
		var top_c := _haze(Color(0.74, 0.75, 0.77), haze_far)
		var under := Color(0.13, 0.14, 0.17)
		_fq(-hl - ext, hl + ext, o_f, yrf + th, o_back + 0.5, yr + th, top_c)
		_fq(-hl - ext, hl + ext, o_f, yrf, o_back + 0.5, yr, under)
		_fq(-hl - ext, hl + ext, o_f, yrf, o_f, yrf + th, _haze(Color(0.86, 0.86, 0.84), haze_far))
		for sd: float in [-1.0, 1.0]:
			var s := (hl + ext) * sd
			_quad(_solid, _p(s, o_f, yrf), _p(s, o_back + 0.5, yr), _p(s, o_back + 0.5, yr + th), _p(s, o_f, yrf + th), top_c)
		# 지붕 밑 들보(아래에서 보이는 줄)
		var nb := maxi(int(hl * 2.0 / (12.0 * _k)), 2)
		for i in nb + 1:
			var s := -hl + hl * 2.0 * i / nb
			_quad(_solid, _p(s - 0.25, o_f + 0.3, yrf - 0.05), _p(s + 0.25, o_f + 0.3, yrf - 0.05), _p(s + 0.25, o_back, yr - 0.05), _p(s - 0.25, o_back, yr - 0.05), Color(0.3, 0.31, 0.35))
		_roof_top = maxf(_roof_top, yrf + th)
	return o0 + o_back


func _stands() -> void:
	var k := _k
	var end_rows := int(roundf(11.0 * k / ROW_D))
	var end_depth := end_rows * ROW_D
	var main_hl := L * 0.5 + _stand_end + end_depth + 6.0 * k
	_seat_ofs = 0.0
	# 먼 쪽(−z) 본관: 2층 + 지붕
	_main_back = _stand(Vector3(0, 0, -1), W * 0.5 + _stand_side, main_hl, int(roundf(13.0 * k / ROW_D)), 0.4, true, int(roundf(12.0 * k / ROW_D)), 0.54, 0.55, 0.5, 0.12)
	# 가까운 쪽(+z): 낮은 단층(카메라 뒤, 카메라 높이보다 낮게)
	_stand(Vector3(0, 0, 1), W * 0.5 + _stand_side, main_hl, int(roundf(12.0 * k / ROW_D)), 0.3, false, 0, 0.0, 0.0, 0.5, 0.05)
	# 골대 뒤 스탠드: 단층 + 지붕
	var end_hl := W * 0.5 + _stand_side
	_stand(Vector3(-1, 0, 0), L * 0.5 + _stand_end, end_hl, end_rows, 0.46, false, 0, 0.0, 0.4, 0.15, 0.08)
	_stand(Vector3(1, 0, 0), L * 0.5 + _stand_end, end_hl, end_rows, 0.46, false, 0, 0.0, 0.4, 0.85, 0.08)


# ---------------------------------------------------------------- 골대

static var _net_tex: ImageTexture


## 그물 한 칸 질감(밉맵 포함): 멀어지면 평균 반투명 흰색으로 자연스럽게 섞인다.
func _net_texture() -> Texture2D:
	if _net_tex != null:
		return _net_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx := minf(absf(x + 0.5), absf(n - x - 0.5))
			var dy := minf(absf(y + 0.5), absf(n - y - 0.5))
			var d := minf(dx, dy)
			var a := clampf(4.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	_net_tex = ImageTexture.create_from_image(img)
	return _net_tex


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
	m.set_shader_parameter("net_tex", _net_texture())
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
	var white := _mat(Color(0.96, 0.96, 0.95), 0.35)
	for sy: float in [-1.0, 1.0]:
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
		sc.radial_segments = 6
		st.mesh = sc
		st.position = Vector3(gx + sx * depth, h * 0.5, sy * hw)
		st.material_override = white
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	# 뒷그물(부풂용), 윗그물, 옆그물 — 서로 겹치지 않게 조금씩 띄운다
	var e := 0.03
	var back_basis := Basis(Vector3(0, 0, 1), Vector3(sx, 0, 0), Vector3(0, 1, 0))
	var bm := _net_plane(Vector2(hw * 2.0 - e * 2.0, h - e), back_basis, Vector3(gx + sx * (depth + 0.02), (h - e) * 0.5, 0), 14)
	bm.set_shader_parameter("bulge_dir", Vector3(0, 1, 0))
	net_mats.append(bm)
	_net_plane(Vector2(depth - e, hw * 2.0 - e * 2.0), Basis.IDENTITY, Vector3(gx + sx * (depth * 0.5 + 0.06), h + 0.02, 0), 1)
	for sy: float in [-1.0, 1.0]:
		_net_plane(Vector2(depth - e, h - e), Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(gx + sx * (depth * 0.5 + 0.06), (h - e) * 0.5, sy * (hw + 0.02)), 1)


# ---------------------------------------------------------------- 조명탑

func _towers() -> void:
	var grey := Color(0.5, 0.52, 0.56)
	var hgt := _roof_top + 9.0 * _k
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bz := (_main_back + 4.0) if sz < 0.0 else (W * 0.5 + _stand_side + 14.0 * _k)
			var base := Vector3(sx * (L * 0.5 + _stand_end + 4.0), 0, sz * bz)
			var w := 0.5
			# 기둥(4면)
			for f in 4:
				var a := Vector3(-w, 0, -w).rotated(Vector3.UP, f * PI * 0.5)
				var b := Vector3(w, 0, -w).rotated(Vector3.UP, f * PI * 0.5)
				_quad(_solid, base + a, base + b, base + b + Vector3(0, hgt, 0), base + a + Vector3(0, hgt, 0), _haze(grey, 0.15))
			# 조명판: 경기장 가운데를 향함
			var c := base + Vector3(0, hgt + 1.4, 0)
			var dir := (Vector3(0, 0, 0) - c).normalized()
			var right := dir.cross(Vector3.UP).normalized()
			var up := right.cross(dir).normalized()
			var pw := 3.0 * _k + 1.0
			var ph := 1.8 * _k + 0.6
			_quad(_lamp, c - right * pw - up * ph, c + right * pw - up * ph, c + right * pw + up * ph, c - right * pw + up * ph, Color.WHITE)
			var bk := -dir * 0.15
			_quad(_solid, c - right * pw - up * ph + bk, c + right * pw - up * ph + bk, c + right * pw + up * ph + bk, c - right * pw + up * ph + bk, Color(0.2, 0.21, 0.24))


# ---------------------------------------------------------------- 실행 중

## 0..1 관중 흥분도(득점·찬스)
func set_excite(x: float) -> void:
	_excite_target = clampf(x, 0.0, 1.0)


## 골: side = 골이 들어간 골대(+1: +x 골대), hit = 월드 좌표
func net_hit(side: float, hit: Vector3) -> void:
	var i := 1 if side > 0 else 0
	_net_bulge[i] = 0.9
	var m := net_mats[i]
	m.set_shader_parameter("hit_local", Vector3(hit.z, 0.0, hit.y - goal_h * 0.5))


func update(delta: float) -> void:
	if _anim:
		_excite = lerpf(_excite, _excite_target, clampf(delta * 2.0, 0, 1))
		for m in crowd_mats:
			m.set_shader_parameter("excite", _excite)
	for i in 2:
		_net_bulge[i] = maxf(_net_bulge[i] - delta * 1.3, 0.0)
		net_mats[i].set_shader_parameter("bulge", sin(_net_bulge[i] * PI) * 0.8 * _net_bulge[i])
