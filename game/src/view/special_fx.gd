## 필살기 전용 연출(View 전용): 기술마다 고유한 기동·잔상/궤적·충격파·화면 속도선·효과음.
## comet = 불꽃 혜성 슛, ghost = 청록 유령 드리블, sweep = 진홍 회오리 태클, wall = 비취 육각 방패.
## 모든 효과는 짧고 사전곱 알파(가산~혼합)이며, 풀(pool)로 노드·재질을 재사용한다(모바일 드로우콜 절약).
##
## 사용(coordinator):
##   start(kind, actor_pos, team_color)        - special 이벤트 순간(기동 연출 + 기동음)
##   update_actor(kind, model, pos, delta)     - 기술이 지속되는 동안 매 프레임(멈추면 0.15초 뒤 자동 소멸)
##   impact(kind, pos)                         - 타격 순간(혜성 슛 발사, 회오리 적중, 방패 막기 등) + 타격음
##   ball_trail(kind, ball_pos, active)        - 매 프레임 공 궤적(현재 "comet"만 그린다)
##   camera_profile(kind) -> Dictionary        - 카메라·타격감 권장값
class_name SpecialFx
extends Node3D

const KINDS: PackedStringArray = ["comet", "ghost", "sweep", "wall"]
const COLORS: Dictionary = {
	"comet": Color(1.0, 0.5, 0.08),
	"ghost": Color(0.3, 0.85, 1.0),
	"sweep": Color(1.0, 0.12, 0.22),
	"wall": Color(0.25, 1.0, 0.5),
}
const HOT: Dictionary = {
	"comet": Color(1.0, 0.95, 0.75),
	"ghost": Color(0.85, 0.95, 1.0),
	"sweep": Color(1.0, 0.85, 0.8),
	"wall": Color(0.85, 1.0, 0.9),
}

## 사전곱 알파 가림 정도(0 = 빛처럼 가산, 1 = 색 그대로 덮음). 빨강·초록이 잔디 위에서 노랗게 바래지 않게.
const OCCL: Dictionary = {"comet": 0.45, "ghost": 0.2, "sweep": 0.85, "wall": 0.55}

const RING_SHADER := preload("res://assets/shaders/fx_ring.gdshader")
const TRAIL_SHADER := preload("res://assets/shaders/fx_trail.gdshader")
const ECHO_SHADER := preload("res://assets/shaders/fx_echo.gdshader")
const SHIELD_SHADER := preload("res://assets/shaders/fx_shield.gdshader")
const SLASH_SHADER := preload("res://assets/shaders/fx_slash.gdshader")

const RING_POOL: int = 8
const ECHO_POOL: int = 12
const FLARE_POOL: int = 6
const SLASH_POOL: int = 4
const SHIELD_POOL: int = 2
const TRAIL_MAX_LEN: float = 4.2
const TRAIL_HEAD_W: float = 0.42
const IDLE_STOP: float = 0.15
const SHIELD_W: float = 3.0
const SHIELD_H: float = 2.1

## 기술별 카메라·타격감 권장값(줌·흔들림은 일부러 약하게)
const PROFILES: Dictionary = {
	"comet": {"zoom_secs": 0.45, "zoom_fov": 32.0, "zoom_pull": 0.3, "shake": 0.0, "hitstop": 0.06,
		"slowmo_scale": 1.0, "slowmo_secs": 0.0,
		"impact_shake": 0.22, "impact_hitstop": 0.07, "impact_slowmo_scale": 0.55, "impact_slowmo_secs": 0.35},
	"ghost": {"zoom_secs": 0.35, "zoom_fov": 33.0, "zoom_pull": 0.25, "shake": 0.0, "hitstop": 0.04,
		"slowmo_scale": 0.8, "slowmo_secs": 0.25,
		"impact_shake": 0.0, "impact_hitstop": 0.03, "impact_slowmo_scale": 1.0, "impact_slowmo_secs": 0.0},
	"sweep": {"zoom_secs": 0.35, "zoom_fov": 33.0, "zoom_pull": 0.25, "shake": 0.06, "hitstop": 0.05,
		"slowmo_scale": 1.0, "slowmo_secs": 0.0,
		"impact_shake": 0.18, "impact_hitstop": 0.08, "impact_slowmo_scale": 0.6, "impact_slowmo_secs": 0.25},
	"wall": {"zoom_secs": 0.5, "zoom_fov": 32.0, "zoom_pull": 0.3, "shake": 0.0, "hitstop": 0.06,
		"slowmo_scale": 1.0, "slowmo_secs": 0.0,
		"impact_shake": 0.2, "impact_hitstop": 0.09, "impact_slowmo_scale": 0.5, "impact_slowmo_secs": 0.35},
}

## 효과음 재생용(선택). 넣으면 start/impact 에서 sp_<kind>_start / sp_<kind>_hit 를 직접 울린다.
var sfx: Sfx
## 효과 시간 배율(히트스톱 0 → 효과도 정지, 슬로모션 반영). coordinator 가 매 프레임 넣어도 되고 안 넣어도 된다.
var time_scale: float = 1.0

static var _plane: PlaneMesh
static var _quad: QuadMesh
static var _slash_mesh: ArrayMesh
static var _pmat_add: StandardMaterial3D
static var _pmat_mix: StandardMaterial3D
static var _pmeshes: Dictionary = {}   # "크기_가산" -> QuadMesh (재질 공유)

var _rings: Array[Dictionary] = []
var _echoes: Array[Dictionary] = []
var _flares: Array[Dictionary] = []
var _slashes: Array[Dictionary] = []
var _shields: Array[Dictionary] = []
var _ring_i: int = 0
var _echo_i: int = 0
var _flare_i: int = 0
var _slash_i: int = 0
var _shield_i: int = 0
var _cont: Dictionary = {}          # key -> 지속 상태
var _src_cache: Dictionary = {}     # model id -> MeshInstance3D(잔상 원본)

var _trail_pts: Array[Vector3] = []
var _trail_on: bool = false
var _trail_mesh: ImmediateMesh = ImmediateMesh.new()
var _trail_mi: MeshInstance3D = MeshInstance3D.new()
var _trail_mat: ShaderMaterial = ShaderMaterial.new()
var _ball_glow: MeshInstance3D
var _ball_glow_mat: StandardMaterial3D
var _embers: CPUParticles3D
var _lines: SpeedLines
var _clock: float = 0.0


func _ready() -> void:
	_shared_meshes()
	for i: int in RING_POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = _plane
		var m := ShaderMaterial.new()
		m.shader = RING_SHADER
		mi.material_override = m
		_prep(mi)
		_rings.append({"mi": mi, "mat": m, "busy": false, "t": 0.0, "life": 1.0, "mode": 0, "fin": 0.05, "fout": 0.2, "a": 1.0})
	for i: int in ECHO_POOL:
		var mi := MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = ECHO_SHADER
		var m2 := ShaderMaterial.new()
		m2.shader = ECHO_SHADER
		m.set_shader_parameter("seed", float(i))
		m2.set_shader_parameter("seed", float(i) + 0.5)
		mi.material_override = m
		_prep(mi)
		_echoes.append({"mi": mi, "mat": m, "mat2": m2, "mesh": ArrayMesh.new(), "busy": false, "t": 0.0, "life": 1.0, "a": 0.5})
	for i: int in FLARE_POOL:
		var fe := _make_flare()
		_flares.append({"mi": fe[0], "mat": fe[1], "busy": false, "t": 0.0, "life": 1.0, "s0": 1.0, "s1": 1.0, "c": Color.WHITE, "hold": false})
	for i: int in SLASH_POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = _slash_mesh
		var m := ShaderMaterial.new()
		m.shader = SLASH_SHADER
		mi.material_override = m
		_prep(mi)
		_slashes.append({"mi": mi, "mat": m, "busy": false, "t": 0.0, "life": 0.3})
	for i: int in SHIELD_POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = _quad
		var m := ShaderMaterial.new()
		m.shader = SHIELD_SHADER
		m.set_shader_parameter("aspect", SHIELD_W / SHIELD_H)
		m.set_shader_parameter("color", COLORS["wall"])
		m.set_shader_parameter("color2", HOT["wall"])
		m.set_shader_parameter("occlusion", OCCL["wall"])
		mi.material_override = m
		mi.scale = Vector3(SHIELD_W, SHIELD_H, 1.0)
		_prep(mi)
		_shields.append({"mi": mi, "mat": m, "busy": false, "t": 0.0, "life": 1.0, "rip": -1.0, "key": ""})
	# 공 궤적
	_trail_mat.shader = TRAIL_SHADER
	_trail_mat.set_shader_parameter("occlusion", OCCL["comet"])
	_trail_mi.mesh = _trail_mesh
	_trail_mi.material_override = _trail_mat
	_trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail_mi)
	var ge := _make_flare()
	_ball_glow = ge[0]
	_ball_glow_mat = ge[1]
	_embers = _make_stream(Color(1.0, 0.6, 0.15), Color(0.8, 0.15, 0.0), 24, 0.35, 0.1, true)
	_embers.initial_velocity_min = 0.5
	_embers.initial_velocity_max = 1.6
	_embers.gravity = Vector3(0, 1.5, 0)
	# 화면 속도선(가장자리만, 중앙은 비운다)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_lines = SpeedLines.new()
	layer.add_child(_lines)


func _process(delta: float) -> void:
	var dt := delta * maxf(time_scale, 0.0)
	_clock += dt
	_tick_rings(dt)
	_tick_echoes(dt)
	_tick_flares(dt)
	_tick_slashes(dt)
	_tick_shields(dt)
	_tick_cont(delta)
	_tick_trail()
	_lines.tick(delta)


# ---------------------------------------------------------------- 공개 API

## 기술 발동 순간: 기동 에너지 + 기동음
func start(kind: String, actor_pos: Vector3, team_color: Color = Color.WHITE) -> void:
	if _rings.is_empty():
		return  # _ready 전(트리 밖) 호출 무시
	var c: Color = COLORS.get(kind, Color.WHITE)
	var h: Color = HOT.get(kind, Color.WHITE)
	var o: float = OCCL.get(kind, 0.5)
	var g := Vector3(actor_pos.x, 0.04, actor_pos.z)
	_play("sp_%s_start" % kind, 0.0)
	match kind:
		"comet":
			# 발끝으로 빨려드는 충전 고리 + 불씨
			_ring(g, c, h, 2, 1.8, 0.32, 0.16, 0.3)
			_ring(g + Vector3(0, 0.01, 0), Color(1.0, 0.3, 0.05), h, 2, 1.2, 0.26, 0.12, 0.3)
			_flare(actor_pos + Vector3(0, 0.3, 0), Color(1.0, 0.45, 0.08), 0.5, 1.3, 0.32)
			_burst(actor_pos + Vector3(0, 0.45, 0), Color(1.0, 0.6, 0.2), Color(0.9, 0.2, 0.0), 20, 0.4, 0.1, 0.32, Vector3.ZERO, true, 1.5, -16.0)
			_lines.fire(0.3, Color(1.0, 0.55, 0.15, 0.3), team_color, 0.62)
		"ghost":
			_ring(g, c, h, 0, 2.2, 0.38, 0.07, o)
			_burst(actor_pos + Vector3(0, 1.0, 0), Color(0.3, 0.7, 1.0, 0.6), Color(0.15, 0.35, 0.9), 10, 1.4, 0.3, 0.6, Vector3(0, 1.2, 0), true, 0.5)
			_lines.fire(0.3, Color(0.5, 0.9, 1.0, 0.22), team_color, 0.66)
		"sweep":
			_ring(g, c, h, 0, 2.4, 0.3, 0.1, o)
			_slash(actor_pos + Vector3(0, 0.45, 0), randf() * TAU, 1.5, 0.28, 12.0)
			_dust(actor_pos, 12)
			_lines.fire(0.25, Color(0.9, 0.1, 0.2, 0.3), team_color, 0.64)
		"wall":
			_ring(g, c, h, 0, 2.8, 0.42, 0.07, o)
			_burst(actor_pos + Vector3(0, 0.2, 0), Color(0.3, 1.0, 0.55, 0.8), Color(0.05, 0.6, 0.3), 16, 2.5, 0.1, 0.55, Vector3(0, 4.0, 0), true, 0.9)
			var fwd := Vector3(-signf(actor_pos.x), 0, 0) if absf(actor_pos.x) > 0.1 else Vector3.FORWARD
			_shield_for("wall_start", actor_pos, fwd)


## 기술 지속 중 매 프레임 호출(잔상·소용돌이·방패가 배우를 따라간다)
func update_actor(kind: String, model: Node3D, pos: Vector3, delta: float) -> void:
	if _rings.is_empty():
		return  # _ready 전(트리 밖) 호출 무시
	var key := "%s_%d" % [kind, model.get_instance_id() if model != null else 0]
	var st: Dictionary = _cont.get(key, {})
	if st.is_empty():
		st = {"kind": kind, "idle": 0.0, "age": 0.0, "echo_t": 0.0, "slash_t": 0.25, "ring": -1, "stream": null, "flare": -1, "shield": -1}
		_cont[key] = st
	st["idle"] = 0.0
	st["age"] = float(st["age"]) + delta
	st["echo_t"] = float(st["echo_t"]) - delta
	var fwd := Vector3.FORWARD
	if model != null:
		fwd = model.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var c: Color = COLORS.get(kind, Color.WHITE)
	var h: Color = HOT.get(kind, Color.WHITE)
	match kind:
		"comet":
			if float(st["echo_t"]) <= 0.0:
				st["echo_t"] = 0.08
				_echo(model, Color(1.0, 0.4, 0.06), 0.22, 0.6, false, OCCL["comet"])
			var foot := pos + fwd * 0.35 + Vector3(0, 0.28, 0)
			var fi := _hold_flare(st, foot, Color(0.9, 0.42, 0.08), 0.7 + 0.18 * sin(_clock * 40.0))
			_flares[fi]["mi"].global_position = foot
			_stream_at(st, foot, kind)
		"ghost":
			if float(st["echo_t"]) <= 0.0:
				st["echo_t"] = 0.07
				_echo(model, c, 0.42, 0.85, true, OCCL["ghost"])
			_stream_at(st, pos + Vector3(0, 0.9, 0), kind)
		"sweep":
			if float(st["echo_t"]) <= 0.0:
				st["echo_t"] = 0.06
				_echo(model, c, 0.22, 0.6, false, OCCL["sweep"])
			var ri := _hold_ring(st, Vector3(pos.x, 0.05, pos.z), c, h, 1, 1.9, 14.0)
			_rings[ri]["mi"].global_position = Vector3(pos.x, 0.05, pos.z)
			st["slash_t"] = float(st["slash_t"]) - delta
			if float(st["slash_t"]) <= 0.0:
				st["slash_t"] = 0.22
				_slash(pos + Vector3(0, 0.4, 0), _clock * 9.0, 1.3, 0.24, randf_range(-18.0, 18.0))
			_stream_at(st, pos + Vector3(0, 0.1, 0), kind)
		"wall":
			var si := int(st["shield"])
			if si < 0 or String(_shields[si]["key"]) != key:
				si = _shield_for(key, pos, fwd)
				st["shield"] = si
			var sh: Dictionary = _shields[si]
			sh["life"] = float(sh["t"]) + 0.25
			_place_shield(sh, pos, fwd)
			_stream_at(st, pos + fwd * 1.1 + Vector3(0, 1.0, 0), kind)


## 타격 순간(혜성 슛 발사, 회오리 적중, 방패 막기, 유령 회피 등)
func impact(kind: String, pos: Vector3) -> void:
	if _rings.is_empty():
		return  # _ready 전(트리 밖) 호출 무시
	var c: Color = COLORS.get(kind, Color.WHITE)
	var h: Color = HOT.get(kind, Color.WHITE)
	var o: float = OCCL.get(kind, 0.5)
	var g := Vector3(pos.x, 0.05, pos.z)
	_play("sp_%s_hit" % kind, 1.0)
	match kind:
		"comet":
			_ring(g, c, h, 0, 3.8, 0.42, 0.1, o)
			_ring(g + Vector3(0, 0.01, 0), Color(1.0, 0.75, 0.4), h, 0, 1.8, 0.22, 0.14, 0.2)
			_flare(pos, Color(1.0, 0.7, 0.35), 0.6, 1.3, 0.14)
			_burst(pos, Color(1.0, 0.75, 0.35), Color(0.9, 0.2, 0.0), 26, 9.0, 0.08, 0.4, Vector3(0, -6.0, 0), true, 0.1)
			_lines.fire(0.45, Color(1.0, 0.6, 0.2, 0.5), Color(1.0, 0.95, 0.85, 0.4), 0.56)
		"ghost":
			_ring(g, c, h, 0, 1.6, 0.3, 0.06, o)
			_burst(pos + Vector3(0, 1.0, 0), Color(0.4, 0.8, 1.0, 0.6), Color(0.2, 0.4, 1.0), 10, 2.0, 0.22, 0.5, Vector3(0, 1.0, 0), true, 0.4)
		"sweep":
			_ring(g, c, h, 0, 2.6, 0.3, 0.1, o)
			_slash(pos + Vector3(0, 0.6, 0), _clock * 3.0, 1.2, 0.22, 35.0)
			_slash(pos + Vector3(0, 0.6, 0), _clock * 3.0 + PI * 0.5, 1.2, 0.22, -35.0)
			_burst(pos + Vector3(0, 0.4, 0), Color(0.95, 0.1, 0.18), Color(0.5, 0.0, 0.05), 16, 6.0, 0.09, 0.35, Vector3(0, -8.0, 0), false, 0.1)
			_dust(pos, 10)
			_lines.fire(0.2, Color(0.9, 0.1, 0.2, 0.35), Color(1, 1, 1, 0.2), 0.62)
		"wall":
			var best := -1
			var bd := 4.0
			for i: int in _shields.size():
				var s: Dictionary = _shields[i]
				if bool(s["busy"]):
					var d := (s["mi"] as Node3D).global_position.distance_to(pos)
					if d < bd:
						bd = d
						best = i
			if best >= 0:
				var sh: Dictionary = _shields[best]
				var mi: MeshInstance3D = sh["mi"]
				var lp := mi.global_transform.affine_inverse() * pos
				sh["rip"] = 0.0
				sh["life"] = maxf(float(sh["life"]), float(sh["t"]) + 0.5)
				(sh["mat"] as ShaderMaterial).set_shader_parameter("ripple_center", Vector2(clampf(lp.x + 0.5, 0.0, 1.0), clampf(lp.y + 0.5, 0.0, 1.0)))
			_ring(g, c, h, 0, 3.0, 0.38, 0.09, o)
			_flare(pos, Color(0.3, 0.9, 0.5), 0.5, 1.1, 0.14)
			_burst(pos, Color(0.4, 1.0, 0.6), Color(0.05, 0.6, 0.3), 18, 6.0, 0.08, 0.45, Vector3(0, -8.0, 0), true, 0.15)
			_lines.fire(0.25, Color(0.2, 0.9, 0.45, 0.35), Color(1, 1, 1, 0.2), 0.62)


## 공 궤적(매 프레임). 현재 "comet"만 불꽃 리본 + 핵 + 불씨를 그린다.
func ball_trail(kind: String, ball_pos: Vector3, active: bool) -> void:
	if _rings.is_empty():
		return  # _ready 전(트리 밖) 호출 무시
	var on := active and kind == "comet"
	_trail_on = on
	if on:
		if _trail_pts.is_empty() or ball_pos.distance_to(_trail_pts[0]) > 0.12:
			_trail_pts.push_front(ball_pos)
		else:
			_trail_pts[0] = ball_pos
		_ball_glow.visible = true
		_ball_glow.global_position = ball_pos
		var s := 1.05 + 0.15 * sin(_clock * 55.0)
		_ball_glow.scale = Vector3.ONE * s
		_ball_glow_mat.albedo_color = Color(1.0, 0.55, 0.15, 0.9)
		_embers.global_position = ball_pos
		_embers.emitting = true
	else:
		_ball_glow.visible = false
		_embers.emitting = false


## 카메라·타격감 권장값. 시작(special 이벤트): zoom_secs/zoom_fov/zoom_pull/shake/hitstop/slowmo_*.
## 타격(impact): impact_shake/impact_hitstop/impact_slowmo_scale/impact_slowmo_secs.
static func camera_profile(kind: String) -> Dictionary:
	return PROFILES.get(kind, PROFILES["comet"])


## 기술 색(HUD 등에서 재사용)
static func color_of(kind: String) -> Color:
	return COLORS.get(kind, Color.WHITE)


# ---------------------------------------------------------------- 풀 생성

static func _shared_meshes() -> void:
	if _plane != null:
		return
	_plane = PlaneMesh.new()
	_plane.size = Vector2(2.0, 2.0)
	_quad = QuadMesh.new()
	_quad.size = Vector2(1.0, 1.0)
	_pmat_add = _particle_mat(true)
	_pmat_mix = _particle_mat(false)
	# 베기 호: 수평 부채꼴 띠(반지름 0.7~1.0, 160도)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 20
	var a0 := deg_to_rad(-80.0)
	var a1 := deg_to_rad(80.0)
	for i: int in seg:
		var u0 := float(i) / seg
		var u1 := float(i + 1) / seg
		var t0 := lerpf(a0, a1, u0)
		var t1 := lerpf(a0, a1, u1)
		var p0i := Vector3(sin(t0), 0, cos(t0)) * 0.7
		var p0o := Vector3(sin(t0), 0, cos(t0))
		var p1i := Vector3(sin(t1), 0, cos(t1)) * 0.7
		var p1o := Vector3(sin(t1), 0, cos(t1))
		for v: Array in [[p0i, Vector2(u0, 0)], [p0o, Vector2(u0, 1)], [p1o, Vector2(u1, 1)], [p0i, Vector2(u0, 0)], [p1o, Vector2(u1, 1)], [p1i, Vector2(u1, 0)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	_slash_mesh = st.commit()


## 입자 쿼드: 크기별로 한 번만 만들고 재질 2개(가산/혼합)를 공유
static func _pmesh(size: float, add: bool) -> QuadMesh:
	var key := "%d_%d" % [roundi(size * 100.0), 1 if add else 0]
	if not _pmeshes.has(key):
		var qm := QuadMesh.new()
		qm.size = Vector2(size, size)
		qm.material = _pmat_add if add else _pmat_mix
		_pmeshes[key] = qm
	return _pmeshes[key]


static func _particle_mat(add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Fx._soft_tex()
	m.vertex_color_use_as_albedo = true
	return m


func _prep(mi: GeometryInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)


func _make_flare() -> Array:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Fx._soft_tex()
	m.no_depth_test = false
	mi.material_override = m
	_prep(mi)
	return [mi, m]


# ---------------------------------------------------------------- 부품

func _play(sound: String, db: float) -> void:
	if sfx != null:
		sfx.play(sound, db)


func _ring(pos: Vector3, c: Color, c2: Color, mode: int, radius: float, life: float, thick: float, occl: float = 0.5) -> int:
	var i := _ring_i
	_ring_i = (_ring_i + 1) % _rings.size()
	var r: Dictionary = _rings[i]
	r["busy"] = true
	r["t"] = 0.0
	r["life"] = life
	r["mode"] = mode
	r["a"] = 1.0
	var mi: MeshInstance3D = r["mi"]
	mi.visible = true
	mi.global_position = pos
	mi.scale = Vector3(radius, 1.0, radius)
	var m: ShaderMaterial = r["mat"]
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("color2", c2)
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("thickness", thick)
	m.set_shader_parameter("occlusion", occl)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("alpha", 1.0)
	return i


func _hold_ring(st: Dictionary, pos: Vector3, c: Color, c2: Color, mode: int, radius: float, spin: float) -> int:
	var ri := int(st["ring"])
	if ri < 0 or int(_rings[ri]["mode"]) != mode or not bool(_rings[ri]["busy"]):
		ri = _ring(pos, c, c2, mode, radius, 0.3, 0.08, OCCL.get(String(st["kind"]), 0.5))
		_rings[ri]["fin"] = 0.12
		_rings[ri]["fout"] = 0.22
		(_rings[ri]["mat"] as ShaderMaterial).set_shader_parameter("spin", spin)
		st["ring"] = ri
	var r: Dictionary = _rings[ri]
	r["life"] = float(r["t"]) + 0.22
	return ri


func _flare(pos: Vector3, c: Color, s0: float, s1: float, life: float) -> int:
	var i := _flare_i
	_flare_i = (_flare_i + 1) % _flares.size()
	var f: Dictionary = _flares[i]
	f["busy"] = true
	f["hold"] = false
	f["t"] = 0.0
	f["life"] = life
	f["s0"] = s0
	f["s1"] = s1
	f["c"] = c
	var mi: MeshInstance3D = f["mi"]
	mi.visible = true
	mi.global_position = pos
	mi.scale = Vector3.ONE * s0
	return i


func _hold_flare(st: Dictionary, pos: Vector3, c: Color, size: float) -> int:
	var fi := int(st["flare"])
	if fi < 0 or not bool(_flares[fi]["hold"]):
		fi = _flare(pos, c, size, size, 0.2)
		_flares[fi]["hold"] = true
		st["flare"] = fi
	var f: Dictionary = _flares[fi]
	f["life"] = float(f["t"]) + 0.12
	f["s0"] = size
	f["s1"] = size
	return fi


func _slash(pos: Vector3, yaw: float, radius: float, life: float, tilt_deg: float) -> void:
	var s: Dictionary = _slashes[_slash_i]
	_slash_i = (_slash_i + 1) % _slashes.size()
	s["busy"] = true
	s["t"] = 0.0
	s["life"] = life
	var mi: MeshInstance3D = s["mi"]
	mi.visible = true
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(tilt_deg))
	mi.global_transform = Transform3D(b.scaled(Vector3.ONE * radius), pos)
	var m: ShaderMaterial = s["mat"]
	m.set_shader_parameter("color", COLORS["sweep"])
	m.set_shader_parameter("color2", HOT["sweep"])
	m.set_shader_parameter("occlusion", OCCL["sweep"])
	m.set_shader_parameter("progress", 0.0)


func _shield_for(key: String, pos: Vector3, fwd: Vector3) -> int:
	# 같은 키가 이미 있으면 재사용(시작 때 만든 방패를 update_actor 가 이어받는다)
	for i: int in _shields.size():
		var s0: Dictionary = _shields[i]
		if bool(s0["busy"]) and (String(s0["key"]) == key or String(s0["key"]) == "wall_start"):
			s0["key"] = key
			return i
	var i2 := _shield_i
	_shield_i = (_shield_i + 1) % _shields.size()
	var s: Dictionary = _shields[i2]
	s["busy"] = true
	s["t"] = 0.0
	s["life"] = 0.5
	s["rip"] = -1.0
	s["key"] = key
	(s["mi"] as Node3D).visible = true
	_place_shield(s, pos, fwd)
	return i2


func _place_shield(s: Dictionary, pos: Vector3, fwd: Vector3) -> void:
	var mi: MeshInstance3D = s["mi"]
	var center := pos + fwd * 1.15 + Vector3(0, SHIELD_H * 0.5 + 0.05, 0)
	# 사이드뷰에서 방패가 칼날처럼 얇게 보이지 않게 카메라 쪽으로 반쯤 돌린다
	var nrm := fwd
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var tc := cam.global_position - center
		tc.y = 0.0
		if tc.length() > 0.1:
			nrm = (fwd + tc.normalized() * 0.9).normalized()
	var b := Basis.looking_at(nrm, Vector3.UP)
	mi.global_transform = Transform3D(b.scaled(Vector3(SHIELD_W, SHIELD_H, 1.0)), center)


func _echo(model: Node3D, c: Color, life: float, a: float, split: bool, occl: float = 0.5) -> void:
	var src := _echo_src(model)
	if src == null:
		return
	var e: Dictionary = _echoes[_echo_i]
	_echo_i = (_echo_i + 1) % _echoes.size()
	var mesh: ArrayMesh = e["mesh"]
	var baked := src.bake_mesh_from_current_skeleton_pose(mesh)
	if baked == null:
		return
	var mi: MeshInstance3D = e["mi"]
	mi.mesh = baked
	mi.global_transform = src.global_transform
	mi.visible = true
	e["busy"] = true
	e["t"] = 0.0
	e["life"] = life
	e["a"] = a
	var m: ShaderMaterial = e["mat"]
	var m2: ShaderMaterial = e["mat2"]
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("alpha", a)
	m.set_shader_parameter("occlusion", occl)
	m2.set_shader_parameter("occlusion", 0.3)
	if split:
		# 색수차: 청록 본체 + 반대쪽으로 밀린 자홍 유령, 깜빡임·주사선
		m.set_shader_parameter("split", Vector2(-0.05, 0.0))
		m.set_shader_parameter("flicker", 0.6)
		m.set_shader_parameter("scan", 1.0)
		m2.set_shader_parameter("color", Color(0.85, 0.3, 1.0))
		m2.set_shader_parameter("alpha", a * 0.8)
		m2.set_shader_parameter("split", Vector2(0.1, 0.0))
		m2.set_shader_parameter("flicker", 0.8)
		m2.set_shader_parameter("scan", 1.0)
		m.next_pass = m2
	else:
		m.set_shader_parameter("split", Vector2.ZERO)
		m.set_shader_parameter("flicker", 0.0)
		m.set_shader_parameter("scan", 0.0)
		m.next_pass = null


func _echo_src(model: Node3D) -> MeshInstance3D:
	if model == null:
		return null
	var id := model.get_instance_id()
	if _src_cache.has(id):
		var cached: MeshInstance3D = _src_cache[id]
		if is_instance_valid(cached):
			return cached
	var pm := model as PlayerModel
	if pm == null or pm.skeleton == null:
		return null
	for ch: Node in pm.skeleton.get_children():
		if ch is MeshInstance3D and ch.name == "SuperHero_Male":
			_src_cache[id] = ch
			return ch as MeshInstance3D
	return null


## 한 번 터지는 입자(공유 메시·재질, 색은 color_ramp)
func _burst(pos: Vector3, c0: Color, c1: Color, amount: int, speed: float, size: float, life: float, gravity: Vector3, add: bool = true, sphere: float = 0.0, radial: float = 0.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.95
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.radial_accel_min = radial
	p.radial_accel_max = radial
	if sphere > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE if radial < 0.0 else CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = sphere
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.mesh = _pmesh(size, add)
	p.color_ramp = _ramp(c0, c1)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.15, false).timeout.connect(p.queue_free)


func _dust(pos: Vector3, amount: int) -> void:
	_burst(Vector3(pos.x, 0.15, pos.z), Color(0.78, 0.7, 0.55, 0.7), Color(0.6, 0.55, 0.45, 0.0), amount, 3.0, 0.55, 0.55, Vector3(0, 0.6, 0), false, 0.4)


static func _ramp(c0: Color, c1: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, c0)
	g.set_color(1, Color(c1, 0.0))
	return g


func _make_stream(c0: Color, c1: Color, amount: int, life: float, size: float, add: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.mesh = _pmesh(size, add)
	p.color_ramp = _ramp(c0, c1)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _stream_at(st: Dictionary, pos: Vector3, kind: String) -> void:
	var p: CPUParticles3D = st["stream"]
	if p == null:
		match kind:
			"comet":
				p = _make_stream(Color(1.0, 0.6, 0.2), Color(0.9, 0.15, 0.0), 14, 0.3, 0.08, true)
				p.initial_velocity_min = 1.0
				p.initial_velocity_max = 2.5
				p.gravity = Vector3(0, 3.0, 0)
			"ghost":
				p = _make_stream(Color(0.35, 0.75, 1.0, 0.45), Color(0.2, 0.4, 1.0), 10, 0.7, 0.26, true)
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
				p.emission_sphere_radius = 0.45
				p.initial_velocity_min = 0.2
				p.initial_velocity_max = 0.6
				p.gravity = Vector3(0, 1.2, 0)
			"sweep":
				p = _make_stream(Color(0.8, 0.72, 0.58, 0.65), Color(0.6, 0.5, 0.4), 18, 0.5, 0.45, false)
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
				p.emission_ring_axis = Vector3.UP
				p.emission_ring_radius = 1.1
				p.emission_ring_inner_radius = 0.6
				p.emission_ring_height = 0.05
				p.initial_velocity_min = 0.8
				p.initial_velocity_max = 2.0
				p.tangential_accel_min = 14.0
				p.tangential_accel_max = 20.0
				p.gravity = Vector3(0, 1.0, 0)
			_:
				p = _make_stream(Color(0.3, 1.0, 0.55, 0.8), Color(0.05, 0.7, 0.3), 10, 0.6, 0.08, true)
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				p.emission_box_extents = Vector3(1.3, 0.9, 0.1)
				p.initial_velocity_min = 0.1
				p.initial_velocity_max = 0.4
				p.gravity = Vector3(0, 1.5, 0)
		st["stream"] = p
	p.global_position = pos
	p.emitting = true


# ---------------------------------------------------------------- 진행

func _env(t: float, life: float, fin: float, fout: float) -> float:
	return clampf(t / maxf(fin, 0.001), 0.0, 1.0) * clampf((life - t) / maxf(fout, 0.001), 0.0, 1.0)


func _tick_rings(dt: float) -> void:
	for r: Dictionary in _rings:
		if not bool(r["busy"]):
			continue
		var t := float(r["t"]) + dt
		r["t"] = t
		var life := float(r["life"])
		var mi: MeshInstance3D = r["mi"]
		if t >= life:
			r["busy"] = false
			mi.visible = false
			continue
		var m: ShaderMaterial = r["mat"]
		if int(r["mode"]) == 1:
			m.set_shader_parameter("alpha", _env(t, life, float(r["fin"]), float(r["fout"])))
		else:
			m.set_shader_parameter("progress", t / life)


func _tick_echoes(dt: float) -> void:
	for e: Dictionary in _echoes:
		if not bool(e["busy"]):
			continue
		var t := float(e["t"]) + dt
		e["t"] = t
		var life := float(e["life"])
		if t >= life:
			e["busy"] = false
			(e["mi"] as Node3D).visible = false
			continue
		var k := 1.0 - t / life
		(e["mat"] as ShaderMaterial).set_shader_parameter("alpha", float(e["a"]) * k)
		(e["mat2"] as ShaderMaterial).set_shader_parameter("alpha", float(e["a"]) * k * 0.8)


func _tick_flares(dt: float) -> void:
	for f: Dictionary in _flares:
		if not bool(f["busy"]):
			continue
		var t := float(f["t"]) + dt
		f["t"] = t
		var life := float(f["life"])
		var mi: MeshInstance3D = f["mi"]
		if t >= life:
			f["busy"] = false
			f["hold"] = false
			mi.visible = false
			continue
		var u := t / life
		var c: Color = f["c"]
		mi.scale = Vector3.ONE * lerpf(float(f["s0"]), float(f["s1"]), u if not bool(f["hold"]) else 1.0)
		var a := 1.0 if bool(f["hold"]) else (1.0 - u * u)
		(f["mat"] as StandardMaterial3D).albedo_color = Color(c, c.a * a)


func _tick_slashes(dt: float) -> void:
	for s: Dictionary in _slashes:
		if not bool(s["busy"]):
			continue
		var t := float(s["t"]) + dt
		s["t"] = t
		if t >= float(s["life"]):
			s["busy"] = false
			(s["mi"] as Node3D).visible = false
			continue
		(s["mat"] as ShaderMaterial).set_shader_parameter("progress", t / float(s["life"]))


func _tick_shields(dt: float) -> void:
	for s: Dictionary in _shields:
		if not bool(s["busy"]):
			continue
		var t := float(s["t"]) + dt
		s["t"] = t
		var life := float(s["life"])
		var mi: MeshInstance3D = s["mi"]
		if t >= life:
			s["busy"] = false
			s["key"] = ""
			mi.visible = false
			continue
		var m: ShaderMaterial = s["mat"]
		m.set_shader_parameter("appear", clampf(t / 0.2, 0.0, 1.0))
		m.set_shader_parameter("alpha", _env(t, life, 0.02, 0.2))
		var rip := float(s["rip"])
		if rip >= 0.0:
			rip += dt / 0.45
			if rip > 1.0:
				rip = -1.0
			s["rip"] = rip
		m.set_shader_parameter("ripple_t", rip)


## 지속 효과: update_actor 호출이 끊기면 정리(잔상·고리·방패는 각자 수명으로 사라진다)
func _tick_cont(delta: float) -> void:
	for key: String in _cont.keys():
		var st: Dictionary = _cont[key]
		st["idle"] = float(st["idle"]) + delta
		if float(st["idle"]) > IDLE_STOP:
			var p: CPUParticles3D = st["stream"]
			if p != null:
				p.emitting = false
				get_tree().create_timer(1.0, false).timeout.connect(p.queue_free)
			_cont.erase(key)


func _tick_trail() -> void:
	if not _trail_on and not _trail_pts.is_empty():
		_trail_pts.resize(maxi(_trail_pts.size() - 2, 0))
	# 길이 제한
	var total := 0.0
	var cut := _trail_pts.size()
	for i: int in range(1, _trail_pts.size()):
		total += _trail_pts[i].distance_to(_trail_pts[i - 1])
		if total > TRAIL_MAX_LEN:
			cut = i + 1
			break
	if cut < _trail_pts.size():
		_trail_pts.resize(cut)
	_trail_mesh.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	var n := _trail_pts.size()
	if n < 2 or cam == null:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var s := 0.0
	for i: int in n:
		var p := _trail_pts[i]
		if i > 0:
			s += p.distance_to(_trail_pts[i - 1])
		var nxt := _trail_pts[mini(i + 1, n - 1)]
		var prv := _trail_pts[maxi(i - 1, 0)]
		var dir := (prv - nxt).normalized()
		var to_cam := (cam.global_position - p).normalized()
		var side := dir.cross(to_cam).normalized()
		var u := clampf(s / TRAIL_MAX_LEN, 0.0, 1.0)
		var w := TRAIL_HEAD_W * (1.0 - 0.8 * u)
		_trail_mesh.surface_set_uv(Vector2(u, 0.0))
		_trail_mesh.surface_add_vertex(p + side * w)
		_trail_mesh.surface_set_uv(Vector2(u, 1.0))
		_trail_mesh.surface_add_vertex(p - side * w)
	_trail_mesh.surface_end()


# ---------------------------------------------------------------- 화면 속도선

## 화면 가장자리에서 중앙으로 향하는 가는 삼각형들(중앙 영역은 비워 공·선수를 가리지 않는다)
class SpeedLines extends Control:
	const COUNT: int = 20
	var _t: float = 0.0
	var _life: float = 0.0
	var _c1: Color = Color.WHITE
	var _c2: Color = Color.WHITE
	var _inner: float = 0.6
	var _redraw_t: float = 0.0
	var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func fire(life: float, c1: Color, c2: Color, inner: float) -> void:
		_life = life
		_t = life
		_c1 = c1
		_c2 = Color(c2, minf(c2.a, c1.a * 0.6))
		_inner = inner
		visible = true
		queue_redraw()

	func tick(delta: float) -> void:
		if _t <= 0.0:
			return
		_t -= delta
		if _t <= 0.0:
			visible = false
			return
		_redraw_t -= delta
		if _redraw_t <= 0.0:
			_redraw_t = 1.0 / 30.0
			queue_redraw()

	func _draw() -> void:
		if _t <= 0.0:
			return
		var k := clampf(_t / _life, 0.0, 1.0)
		var sz := get_viewport_rect().size
		var c := sz * 0.5
		var half := c.length()
		for i: int in COUNT:
			var ang := _rng.randf() * TAU
			var dir := Vector2(cos(ang), sin(ang))
			var r_in := half * _rng.randf_range(_inner, _inner + 0.25)
			var r_out := half * 1.05
			var w := _rng.randf_range(2.0, 7.0) * (sz.y / 720.0)
			var nrm := Vector2(-dir.y, dir.x)
			var tip := c + dir * r_in
			var o := c + dir * r_out
			var col := _c1 if i % 3 != 0 else _c2
			col.a *= k
			draw_colored_polygon(PackedVector2Array([tip, o + nrm * w, o - nrm * w]), col)
