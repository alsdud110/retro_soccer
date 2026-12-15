## 사용자 제공 이펙트 이미지(assets/fx/part3) 적용 계층.
## - 2D 오버레이(CanvasLayer): 빠른 공·혜성 공의 속도 꼬리, 골 축하(불꽃·분수·리본·색종이), 필살기 아트 카드
## - 3D 빌보드(Sprite3D): 달리기·슬라이딩 흙먼지, 사이클론 소용돌이, 철벽 방패
## 화면 가독성: 꼬리는 공 크기에 비례, 축하는 화면 가장자리와 위쪽, 아트 카드는 상단 띠 옆 작은 카드.
class_name SpriteFx
extends CanvasLayer

const P := "res://assets/fx/part3/"
const NORMAL := [preload(P + "ball_speed/normal_01.png"), preload(P + "ball_speed/normal_02.png"), preload(P + "ball_speed/normal_03.png"), preload(P + "ball_speed/normal_04.png")]
const POWER := [preload(P + "ball_speed/power_01.png"), preload(P + "ball_speed/power_02.png"), preload(P + "ball_speed/power_03.png"), preload(P + "ball_speed/power_04.png")]
## 이미지 안 공 중심(px)과 반지름(px). 공은 왼쪽, 꼬리는 오른쪽.
const NORMAL_BALL := Vector2(92, 290)
const POWER_BALL := Vector2(102, 155)
const BALL_PX: float = 57.0
const CARDS := {
	"comet": preload(P + "comet_shot/comet_composite.png"),
	"ghost": preload(P + "ghost_dribble/ghost_composite.png"),
	"sweep": preload(P + "cyclone_tackle/cyclone_composite.png"),
	"wall": preload(P + "iron_wall/shield_composite.png"),
}
const FIREWORKS := [preload(P + "goal_celebration/firework_gold.png"), preload(P + "goal_celebration/firework_blue.png"), preload(P + "goal_celebration/firework_pink.png")]
const FOUNTAINS := [preload(P + "goal_celebration/fountain_gold.png"), preload(P + "goal_celebration/fountain_blue.png"), preload(P + "goal_celebration/fountain_green.png"), preload(P + "goal_celebration/fountain_pink.png")]
const RIBBONS := [preload(P + "goal_celebration/ribbon_red.png"), preload(P + "goal_celebration/ribbon_blue_gold.png")]
const CONFETTI := preload(P + "goal_celebration/confetti.png")
const DUST_RUN := preload(P + "turf_dust/run.png")
const DUST_SLIDE := preload(P + "turf_dust/slide.png")

var cam: Camera3D
var world: Node3D
var time_scale: float = 1.0

var _canvas: Control
## 공 꼬리
var _streak_tex: Texture2D
var _streak_anchor: Vector2
var _streak_pos: Vector2
var _streak_rot: float = 0.0
var _streak_scale: float = 1.0
var _streak_on: bool = false
## 화면 조각들: {tex, pos, vel, rot, spin, scale, grow, life, max, fade_in}
var _parts: Array[Dictionary] = []
## 아트 카드
var _card_tex: Texture2D
var _card_t: float = 0.0
## 3D 빌보드 풀
var _dust_pool: Array[Sprite3D] = []
var _dust_life: Array[float] = []
var _aura: Dictionary = {}       # kind → Sprite3D
var _aura_t: Dictionary = {}     # kind → 남은 표시 시간


func setup(p_cam: Camera3D, p_world: Node3D) -> void:
	cam = p_cam
	world = p_world
	layer = 3
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)


## 경기장을 다시 만들면(모드 전환) 3D 풀을 새 월드에 붙인다.
func set_world(p_world: Node3D) -> void:
	world = p_world
	_dust_pool.clear()
	_dust_life.clear()
	_aura.clear()
	_aura_t.clear()


# ---------------- 공 속도 꼬리(2D) ----------------

## kind: "comet"(불꽃) | "fast"(파란 속도선) | "" (끔). 매 프레임 호출.
func ball_streak(pos: Vector3, vel: Vector3, kind: String) -> void:
	_streak_on = false
	if kind == "" or cam == null or cam.is_position_behind(pos):
		return
	var sp := cam.unproject_position(pos)
	var ahead := cam.unproject_position(pos + vel.normalized() * 1.0)
	var dir := ahead - sp
	if dir.length() < 2.0:
		return
	var speed := Vector2(vel.x, vel.z).length()
	var frames: Array = POWER if kind == "comet" else NORMAL
	var idx := clampi(int((speed - 14.0) / 5.0), 0, 3)
	if kind == "comet":
		idx = clampi(idx + 1, 1, 3)
	_streak_tex = frames[idx]
	_streak_anchor = POWER_BALL if kind == "comet" else NORMAL_BALL
	# 공 반지름(화면 px): 카메라 오른쪽으로 0.17 m 떨어진 점까지
	var right := cam.global_transform.basis.x
	var r_px := (cam.unproject_position(pos + right * 0.17) - sp).length()
	_streak_scale = clampf(r_px * (1.25 if kind == "comet" else 1.1) / BALL_PX, 0.05, 0.6)
	_streak_pos = sp
	# 이미지 꼬리는 +x 방향 → 진행 방향의 반대로 향하게(공은 왼쪽 = 진행 방향)
	_streak_rot = dir.angle() + PI
	_streak_on = true


# ---------------- 골 축하(2D) ----------------

func celebrate() -> void:
	var vs := _canvas.get_viewport_rect().size
	# 위쪽 하늘(관중석 위)에 순차 불꽃
	for i in 6:
		var p := Vector2(randf_range(0.08, 0.92) * vs.x, randf_range(0.05, 0.3) * vs.y)
		_add(FIREWORKS[i % FIREWORKS.size()], p, Vector2.ZERO, 0.0, randf_range(0.18, 0.3), 0.55, 1.1, i * 0.22)
	# 아래 양쪽 분수
	for i in 4:
		var left := i % 2 == 0
		var p := Vector2(vs.x * (0.06 if left else 0.94) + randf_range(-30, 30), vs.y * 1.02)
		_add(FOUNTAINS[i], p, Vector2(0, -40), (0.25 if left else -0.25), 0.42, 0.25, 1.6, 0.1 + i * 0.25, Vector2(0.5, 0.95))
	# 리본·색종이: 위에서 천천히 떨어진다
	for i in 8:
		var p := Vector2(randf_range(0.03, 0.97) * vs.x, -40.0 - randf() * 80.0)
		var tex: Texture2D = RIBBONS[i % RIBBONS.size()] if i % 3 != 0 else CONFETTI
		var d := _add(tex, p, Vector2(randf_range(-30, 30), randf_range(140, 220)), randf_range(-0.6, 0.6), 0.2 if tex != CONFETTI else 0.45, 0.0, 2.6, i * 0.12)
		d["spin"] = randf_range(-1.5, 1.5)


func _add(tex: Texture2D, pos: Vector2, vel: Vector2, rot: float, scale: float, grow: float, life: float, delay: float, pivot := Vector2(0.5, 0.5)) -> Dictionary:
	var d := {"tex": tex, "pos": pos, "vel": vel, "rot": rot, "spin": 0.0, "scale": scale, "grow": grow, "life": life + delay, "max": life, "delay": delay, "pivot": pivot}
	_parts.append(d)
	return d


# ---------------- 필살기 아트 카드(2D) ----------------

func special_card(kind: String) -> void:
	if not CARDS.has(kind):
		return
	_card_tex = CARDS[kind]
	_card_t = 1.4


# ---------------- 3D 빌보드 ----------------

func _sprite3d(tex: Texture2D, px: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = px
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(s)
	return s


## 흙먼지: 달리기(run)·슬라이딩(slide). dir_x = 화면 진행 방향 부호(이미지 뒤집기)
func dust(pos: Vector3, kind: String, dir_x: float) -> void:
	if world == null:
		return
	var s: Sprite3D = null
	for i in _dust_pool.size():
		if _dust_life[i] <= 0.0:
			s = _dust_pool[i]
			_dust_life[i] = 0.45 if kind == "run" else 0.7
			break
	if s == null:
		if _dust_pool.size() >= 14:
			return
		s = _sprite3d(DUST_RUN, 0.0012)
		_dust_pool.append(s)
		_dust_life.append(0.45 if kind == "run" else 0.7)
	s.texture = DUST_RUN if kind == "run" else DUST_SLIDE
	s.pixel_size = 0.0015 if kind == "run" else 0.002
	s.flip_h = dir_x > 0.0
	s.offset = Vector2(0, s.texture.get_height() * 0.3)
	s.position = pos
	s.modulate = Color(1, 1, 1, 0.85)
	s.visible = true


## 지속 효과: sweep = 소용돌이(선수 위치), wall = 방패(키퍼 앞). 활성인 동안 매 프레임 호출.
func aura(kind: String, pos: Vector3) -> void:
	if world == null or not (kind in ["sweep", "wall"]):
		return
	if not _aura.has(kind) or not is_instance_valid(_aura[kind]):
		var tex: Texture2D = CARDS[kind]
		_aura[kind] = _sprite3d(tex, 0.0034 if kind == "sweep" else 0.0042)
	var s: Sprite3D = _aura[kind]
	s.position = pos + Vector3(0, 1.1 if kind == "sweep" else 1.5, 0)
	s.visible = true
	_aura_t[kind] = 0.15


# ---------------- 갱신·그리기 ----------------

func _process(delta: float) -> void:
	var d := delta * time_scale
	for p in _parts:
		p["life"] -= d
		if p["delay"] > 0.0:
			p["delay"] -= d
			continue
		p["pos"] += p["vel"] * d
		p["rot"] += p["spin"] * d
		p["scale"] += p["grow"] * d
	_parts = _parts.filter(func(p: Dictionary) -> bool: return p["life"] > 0.0)
	if _card_t > 0.0:
		_card_t -= delta
	for i in _dust_pool.size():
		if _dust_life[i] > 0.0:
			_dust_life[i] -= d
			var s := _dust_pool[i]
			s.modulate.a = clampf(_dust_life[i] / 0.35, 0.0, 0.85)
			s.scale = Vector3.ONE * (1.0 + (0.5 - _dust_life[i]) * 0.6)
			if _dust_life[i] <= 0.0:
				s.visible = false
	for k in _aura_t.keys():
		_aura_t[k] -= delta
		var s: Sprite3D = _aura[k]
		if not is_instance_valid(s):
			continue
		var on: bool = _aura_t[k] > 0.0
		var t := Time.get_ticks_msec() * 0.001
		s.modulate.a = (0.55 + 0.1 * sin(t * 18.0)) if on else 0.0
		s.visible = on
		if k == "sweep":
			s.scale = Vector3.ONE * (0.95 + 0.08 * sin(t * 25.0))
	_canvas.queue_redraw()


func _draw_canvas() -> void:
	if _streak_on and _streak_tex != null:
		_canvas.draw_set_transform(_streak_pos, _streak_rot, Vector2.ONE * _streak_scale)
		_canvas.draw_texture(_streak_tex, -_streak_anchor)
		_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	for p in _parts:
		if p["delay"] > 0.0:
			continue
		var tex: Texture2D = p["tex"]
		var age: float = p["max"] - p["life"]
		var a := clampf(age / 0.12, 0.0, 1.0) * clampf(p["life"] / 0.4, 0.0, 1.0)
		var sz := tex.get_size()
		_canvas.draw_set_transform(p["pos"], p["rot"], Vector2.ONE * float(p["scale"]))
		_canvas.draw_texture(tex, -sz * Vector2(p["pivot"]), Color(1, 1, 1, a))
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _card_t > 0.0 and _card_tex != null:
		# 상단 필살기 띠 오른쪽 아래, 작게(가로 260px). 들어올 때 미끄러지고 나갈 때 사라진다.
		var vs := _canvas.get_viewport_rect().size
		var w := 260.0
		var h := w * _card_tex.get_height() / _card_tex.get_width()
		var age := 1.4 - _card_t
		var slide := ease(clampf(age / 0.18, 0.0, 1.0), 0.4)
		var x := lerpf(vs.x + 10.0, vs.x - w - 24.0, slide)
		var rect := Rect2(x, 150, w, h)
		var a := clampf(_card_t / 0.3, 0.0, 1.0)
		_canvas.draw_rect(rect.grow(4), Color(0.02, 0.03, 0.1, 0.75 * a))
		_canvas.draw_texture_rect(_card_tex, rect, false, Color(1, 1, 1, a))
		_canvas.draw_rect(rect.grow(4), Color(0.98, 0.8, 0.22, a), false, 2.0)
