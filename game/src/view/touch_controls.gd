## 모바일 터치 조작 (POC_CORE_SPEC §1.5 A안·B안). 왼쪽 = 동적 가상 스틱, 오른쪽 = A/B/C 버튼.
## B안이면 필살기 슬롯 버튼 4개를 추가로 보여 준다(탭 = explicit_chord 즉시 확정).
## 키보드(WASD/화살표 + J/K/L, 1~4 슬롯)와 게임패드도 같은 InputCollector로 모은다.
class_name TouchControls
extends Control

signal scheme_changed(scheme_b: bool)

const STICK_RADIUS: float = 90.0
const BTN_RADIUS: float = 62.0
const SLOT_RADIUS: float = 40.0

var scheme_b: bool = false
var collector: InputCollector

var _stick_finger: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_pos: Vector2 = Vector2.ZERO
var _button_fingers: Dictionary = {}   # finger → 버튼 비트
var _slot_names: Dictionary = {3: "AB", 6: "BC", 5: "AC", 7: "ABC"}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _button_centers() -> Dictionary:
	var s := size
	return {
		InputFrame.A: Vector2(s.x - 115, s.y - 250),
		InputFrame.B: Vector2(s.x - 255, s.y - 135),
		InputFrame.C: Vector2(s.x - 100, s.y - 105),
	}


func _slot_centers() -> Dictionary:
	var s := size
	var out := {}
	var masks := [3, 6, 5, 7]
	for i in masks.size():
		out[masks[i]] = Vector2(s.x - 470 + i * 92.0, s.y - 360)
	return out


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
	if scheme_b:
		var slots := _slot_centers()
		for m in slots.keys():
			if p.distance_to(slots[m]) <= SLOT_RADIUS * 1.2:
				collector.chord(int(m))
				return
	var btns := _button_centers()
	for b in btns.keys():
		if p.distance_to(btns[b]) <= BTN_RADIUS * 1.15:
			_button_fingers[finger] = int(b)
			collector.press(int(b))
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


func _draw() -> void:
	# 스틱
	if _stick_finger >= 0:
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.12))
		draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
		var knob := _stick_origin + collector.touch_move * STICK_RADIUS
		draw_circle(knob, 34, Color(1, 1, 1, 0.45))
	else:
		var hint := Vector2(170, size.y - 170)
		draw_arc(hint, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.18), 2.0)
	# 버튼
	var colors := {InputFrame.A: Color(0.95, 0.3, 0.3), InputFrame.B: Color(0.3, 0.6, 0.95), InputFrame.C: Color(0.95, 0.8, 0.25)}
	var labels := {InputFrame.A: "A", InputFrame.B: "B", InputFrame.C: "C"}
	var font := get_theme_default_font()
	var btns := _button_centers()
	for b in btns.keys():
		var held: bool = _button_fingers.values().has(b) or (collector != null and collector.is_down(int(b)))
		var c: Color = colors[b]
		draw_circle(btns[b], BTN_RADIUS, Color(c, 0.75 if held else 0.38))
		draw_arc(btns[b], BTN_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.7), 3.0)
		draw_string(font, btns[b] + Vector2(-13, 15), labels[b], HORIZONTAL_ALIGNMENT_CENTER, -1, 40, Color.WHITE)
	if scheme_b:
		var slots := _slot_centers()
		for m in slots.keys():
			draw_circle(slots[m], SLOT_RADIUS, Color(0.6, 0.3, 0.9, 0.55))
			draw_arc(slots[m], SLOT_RADIUS, 0, TAU, 40, Color(1, 1, 1, 0.7), 2.0)
			draw_string(font, slots[m] + Vector2(-26, 8), _slot_names[m], HORIZONTAL_ALIGNMENT_CENTER, 52, 22, Color.WHITE)


func _process(_delta: float) -> void:
	size = get_viewport_rect().size
	queue_redraw()
