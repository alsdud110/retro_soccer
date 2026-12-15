## 모바일 터치 조작. 왼쪽 = 동적 가상 스틱, 오른쪽 = A/B/C 버튼 + 필살기(SP) 버튼.
## SP 버튼: 1번 탭 = 대표 필살기, 2번·3번 연속 탭 = 나머지 둘(explicit_chord로 확정).
## 키보드(WASD/화살표 + J/K/L, 1~4 슬롯)와 게임패드도 같은 InputCollector로 모은다.
class_name TouchControls
extends Control

const STICK_RADIUS: float = 90.0
const BTN_RADIUS_BASE: float = 62.0
const SIZE: float = 0.78   ## 기본 버튼 크기 배율(설정 100/85/80%는 여기에 곱한다)
const BEZEL := Color(0.09, 0.1, 0.15, 0.92)
const RIM := Color(0.85, 0.7, 0.32, 0.85)
const SP_K: float = 0.72      ## SP 버튼 반지름(A/B/C 대비)
const TAP_WINDOW: float = 0.3 ## 연속 탭으로 이어 보는 시간(초)
const SP_NAMES := {"comet": "COMET", "ghost": "GHOST", "sweep": "SWEEP", "wall": "WALL"}
const PIXEL := preload("res://assets/third_party/fonts/PressStart2P-Regular.ttf")
const BOLD := preload("res://assets/third_party/fonts/RussoOne-Regular.ttf")
const UI := "res://assets/ui/part2/"
const TEX_BTN := {1: preload(UI + "btn_a_blank.png"), 2: preload(UI + "btn_b_blank.png"), 4: preload(UI + "btn_c_blank.png")}
const TEX_BTN_PRESS := {1: preload(UI + "btn_a_press_blank.png"), 2: preload(UI + "btn_b_press_blank.png"), 4: preload(UI + "btn_c_press_blank.png")}
const TEX_JOY_BASE := preload(UI + "joy_base.png")
const TEX_JOY_STICK := preload(UI + "joy_stick.png")
## 이미지 안에서 바깥 테두리가 차지하는 비율(256px 중 지름 약 250px)
const IMG_FILL: float = 0.98
const ATTACK_ROLES := {1: "SHOOT", 2: "PASS", 4: "LOB"}
const DEFENSE_ROLES := {1: "SLIDE", 2: "CHARGE", 4: "SWITCH"}

var attacking: bool = true
var collector: InputCollector
## 버튼 크기 배율(1.0 / 0.85 / 0.8 후보)
var btn_scale: float = 1.0
var BTN_RADIUS: float = 62.0

var _stick_finger: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_pos: Vector2 = Vector2.ZERO
var _button_fingers: Dictionary = {}   # finger → 버튼 비트
## 탭 횟수 순서의 필살기 이름(0 = 1번 탭)
var specials: PackedStringArray = PackedStringArray(["comet", "ghost", "sweep"])
var _taps: int = 0
var _tap_t: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _button_centers() -> Dictionary:
	# 오른쪽 아래 기준점에서 배율만큼 모아 배치(엄지 이동 거리 단축)
	var s := size
	var anchor := Vector2(s.x - 70, s.y - 70)
	var k := _k()
	return {
		InputFrame.A: anchor + Vector2(-45, -180) * k,
		InputFrame.B: anchor + Vector2(-185, -65) * k,
		InputFrame.C: anchor + Vector2(-30, -35) * k,
	}


func _sp_center() -> Vector2:
	return Vector2(size.x - 70, size.y - 70) + Vector2(-200, -215) * _k()


## 나라의 필살기 목록을 탭 순서로: 대표 필살기가 1번 탭.
func set_specials(set: PackedStringArray, signature: String) -> void:
	specials = PackedStringArray([signature]) if set.has(signature) else PackedStringArray()
	for n in set:
		if n != signature:
			specials.append(n)
	_taps = 0


## 탭 횟수 → 조합 비트(MatchSim 슬롯). 범위를 넘으면 마지막 것.
static func tap_mask(order: PackedStringArray, taps: int) -> int:
	if order.is_empty() or taps <= 0:
		return 0
	var name := order[mini(taps, order.size()) - 1]
	for m: int in MatchSim.SLOT_NAMES:
		if MatchSim.SLOT_NAMES[m] == name:
			return m
	return 0


func _sp_tap() -> void:
	_taps += 1
	_tap_t = TAP_WINDOW
	if _taps >= specials.size():   # 마지막 횟수는 기다릴 필요 없이 바로
		_sp_fire()


func _sp_fire() -> void:
	collector.chord(tap_mask(specials, _taps))
	_taps = 0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_touch_down(e.index, e.position)
		else:
			_touch_up(e.index, e.canceled)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_finger:
			_stick_pos = d.position
			_update_stick()
			queue_redraw()


func _touch_down(finger: int, p: Vector2) -> void:
	BTN_RADIUS = BTN_RADIUS_BASE * _k()
	if p.distance_to(_sp_center()) <= BTN_RADIUS * SP_K * 1.15:
		_sp_tap()
		return
	var btns := _button_centers()
	var keys: Array = btns.keys()
	var best := -1
	var bd := BTN_RADIUS * 1.15
	for b in keys:
		var d: float = p.distance_to(btns[b])
		if d <= bd:
			bd = d
			best = int(b)
	if best >= 0:
		_button_fingers[finger] = best
		collector.press(best)
		return
	if p.x < size.x * 0.5 and _stick_finger < 0:
		_stick_finger = finger
		_stick_origin = p
		_stick_pos = p
		_update_stick()


func _touch_up(finger: int, canceled: bool) -> void:
	if _button_fingers.has(finger):
		var b: int = _button_fingers[finger]
		_button_fingers.erase(finger)
		if canceled:
			collector.cancel()
		collector.release(b)
	if finger == _stick_finger:
		_stick_finger = -1
		collector.touch_move = Vector2.ZERO


func _update_stick() -> void:
	var v := (_stick_pos - _stick_origin) / STICK_RADIUS
	if v.length() > 1.0:
		v = v.normalized()
	collector.touch_move = v


func _ring(c: Vector2, r: float) -> void:
	# 공통 베젤: 어두운 금속 테 + 얇은 금색 테두리 + 아래쪽 그림자
	draw_circle(c + Vector2(0, 5), r + 7, Color(0, 0, 0, 0.3))
	draw_circle(c, r + 7, BEZEL)
	draw_arc(c, r + 7, 0, TAU, 72, RIM, 2.0, true)


func _cap(c: Vector2, r: float, col: Color, held: bool) -> void:
	# 무광 버튼 캡: 바깥 어둡게, 안쪽 평평하게(광택 하이라이트 없음)
	var base := col.darkened(0.25) if held else col
	draw_circle(c, r, base.darkened(0.35))
	draw_circle(c + Vector2(0, -1.5), r - 4, base)
	draw_arc(c, r - 4, PI * 1.1, PI * 1.9, 32, Color(1, 1, 1, 0.12 if not held else 0.04), 2.0, true)


func _draw() -> void:
	var pix: Font = PIXEL
	var bold: Font = BOLD
	BTN_RADIUS = BTN_RADIUS_BASE * _k()
	# 스틱: 버튼과 같은 베젤 + 캡 스타일
	var base := _stick_origin if _stick_finger >= 0 else Vector2(165, size.y - 165)
	var active := _stick_finger >= 0
	var br := (STICK_RADIUS + 8.0) / IMG_FILL
	draw_texture_rect(TEX_JOY_BASE, Rect2(base - Vector2(br, br), Vector2(br, br) * 2.0), false, Color(1, 1, 1, 0.9 if active else 0.6))
	var knob := base + collector.touch_move * STICK_RADIUS
	var kr := 40.0 / IMG_FILL
	draw_texture_rect(TEX_JOY_STICK, Rect2(knob - Vector2(kr, kr), Vector2(kr, kr) * 2.0), false, Color(1, 1, 1, 1.0 if active else 0.75))
	# 버튼
	var colors := {InputFrame.A: Color(0.82, 0.2, 0.2), InputFrame.B: Color(0.18, 0.42, 0.85), InputFrame.C: Color(0.9, 0.68, 0.12)}
	var labels := {InputFrame.A: "A", InputFrame.B: "B", InputFrame.C: "C"}
	var roles: Dictionary = ATTACK_ROLES if attacking else DEFENSE_ROLES
	var btns := _button_centers()
	var held_mask := 0
	for v in _button_fingers.values():
		held_mask |= int(v)
	for b in btns.keys():
		var held: bool = (held_mask & int(b)) != 0 or (collector != null and collector.is_down(int(b)))
		var ctr: Vector2 = btns[b] + (Vector2(0, 3) if held else Vector2.ZERO)
		var tr := (BTN_RADIUS + 7.0) / IMG_FILL
		var tex: Texture2D = TEX_BTN_PRESS[int(b)] if held else TEX_BTN[int(b)]
		draw_texture_rect(tex, Rect2(btns[b] - Vector2(tr, tr), Vector2(tr, tr) * 2.0), false)
		ctr = btns[b] + (Vector2(0, 2) if held else Vector2.ZERO)
		var fs := int(40 * _k())
		# 글자와 역할을 버튼 안에 함께(버튼끼리 라벨이 겹치지 않게)
		# 원본 시안처럼 굵은 글자 + 역할(동적 라벨), 가벼운 그림자
		var lp := ctr + Vector2(-60, fs * 0.22)
		draw_string(bold, lp + Vector2(1, 2), labels[b], HORIZONTAL_ALIGNMENT_CENTER, 120, fs, Color(0, 0, 0, 0.35))
		draw_string(bold, lp, labels[b], HORIZONTAL_ALIGNMENT_CENTER, 120, fs, Color(1, 1, 1, 0.97))
		var rs := role_font_size(_k())
		var rp := ctr + Vector2(-60, BTN_RADIUS * 0.6)
		draw_string(bold, rp + Vector2(1, 1), roles[b], HORIZONTAL_ALIGNMENT_CENTER, 120, rs, Color(0, 0, 0, 0.35))
		draw_string(bold, rp, roles[b], HORIZONTAL_ALIGNMENT_CENTER, 120, rs, Color(1, 1, 1, 0.95))
	# SP 버튼 + 왼쪽에 탭 횟수별 기술 이름(지금 센 횟수는 금색)
	var sc := _sp_center()
	var sr := BTN_RADIUS * SP_K
	_ring(sc, sr)
	_cap(sc, sr, Color(0.42, 0.25, 0.62), _taps > 0)
	var sfs := int(30 * _k())
	draw_string(bold, sc + Vector2(-60, sfs * 0.35), "SP", HORIZONTAL_ALIGNMENT_CENTER, 120, sfs, Color.WHITE)
	var lfs := maxi(8, int(11 * _k()))
	for i in specials.size():
		var on := _taps == i + 1
		var txt := "%s %s" % ["I".repeat(i + 1), SP_NAMES.get(specials[i], specials[i])]
		var lp2 := sc + Vector2(-sr - 14 - 200, (i - 1) * (lfs + 7) + lfs * 0.4)
		draw_string(pix, lp2 + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_RIGHT, 200, lfs, Color(0, 0, 0, 0.5))
		draw_string(pix, lp2, txt, HORIZONTAL_ALIGNMENT_RIGHT, 200, lfs, Hud.GOLD if on else Color(1, 1, 1, 0.85))


func _k() -> float:
	return btn_scale * SIZE


func _process(delta: float) -> void:
	if _taps > 0:
		_tap_t -= delta
		if _tap_t <= 0.0:
			_sp_fire()
	size = get_viewport_rect().size
	queue_redraw()


## 버튼 안 역할 글자가 원 안에 들어가는지(잘림 검사). 글자 폭 < 그 높이에서의 원 현의 길이.
static func role_labels_fit(scale: float) -> bool:
	var r := BTN_RADIUS_BASE * scale
	var rs := role_font_size(scale)
	# 버튼 면(테두리 안쪽, 반지름의 약 0.85) 안에서 글자 아랫선 높이의 현
	var face := r * 0.85
	var y := r * 0.6
	var chord := 2.0 * sqrt(maxf(face * face - y * y, 0.0)) - 6.0
	var f: Font = BOLD
	for roles in [ATTACK_ROLES, DEFENSE_ROLES]:
		for k in roles.keys():
			var w := f.get_string_size(roles[k], HORIZONTAL_ALIGNMENT_LEFT, -1, rs).x
			if w > chord:
				return false
	return true


static func role_font_size(scale: float) -> int:
	return maxi(8, int(15 * scale))
