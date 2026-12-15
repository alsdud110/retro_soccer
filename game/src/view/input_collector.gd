## 장치 입력(터치·키보드·패드)을 틱 단위 InputFrame으로 모은다.
## 프레임 사이에 생긴 누름·뗌 가장자리를 잃지 않고 다음 틱 하나에만 전달한다.
class_name InputCollector
extends RefCounted

var touch_move: Vector2 = Vector2.ZERO
var _down: int = 0
var _pressed: int = 0
var _released: int = 0
var _canceled: bool = false
var _chord: int = 0
var _key_down: int = 0


func press(b: int) -> void:
	if _down & b == 0:
		_pressed |= b
	_down |= b


func release(b: int) -> void:
	if _down & b:
		_released |= b
	_down &= ~b


func cancel() -> void:
	_canceled = true


func chord(mask: int) -> void:
	_chord = mask


func is_down(b: int) -> bool:
	return _down & b != 0


## 키보드·패드 상태를 읽어 버튼 가장자리로 바꾼다(View 쪽에서 매 프레임 호출).
func poll_devices() -> void:
	var keys := {InputFrame.A: "act_a", InputFrame.B: "act_b", InputFrame.C: "act_c"}
	for b in keys.keys():
		var now := Input.is_action_pressed(keys[b])
		var was := _key_down & int(b) != 0
		if now and not was:
			_key_down |= int(b)
			press(int(b))
		elif was and not now:
			_key_down &= ~int(b)
			release(int(b))
	var slots := {"slot_1": 3, "slot_2": 6, "slot_3": 5, "slot_4": 7}
	for a in slots.keys():
		if Input.is_action_just_pressed(a):
			chord(int(slots[a]))


func make_frame() -> InputFrame:
	var f := InputFrame.new()
	var mv := touch_move
	var kv := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.2)
	if kv.length() > mv.length():
		mv = kv
	f.move = mv
	f.dir = InputFrame.vector_to_dir(mv, 0.25)
	f.down = _down
	f.pressed = _pressed
	f.released = _released
	f.canceled = _canceled
	f.explicit_chord = _chord
	_pressed = 0
	_released = 0
	_canceled = false
	_chord = 0
	return f
