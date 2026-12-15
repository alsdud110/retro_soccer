## 한 틱의 입력 (POC_CORE_SPEC §1.1). 장치(터치·키보드·패드) 무관.
class_name InputFrame
extends RefCounted

const A: int = 1
const B: int = 2
const C: int = 4
const BUTTONS: Array[int] = [A, B, C]

## 0 = 중립, 1~8 = 오른쪽부터 반시계(1 →, 2 ↗, 3 ↑, 4 ↖, 5 ←, 6 ↙, 7 ↓, 8 ↘). 화면 위 = sim −y.
var dir: int = 0
## 이동용 아날로그 값(길이 0~1). sim 좌표(x 오른쪽, y 화면 아래).
var move: Vector2 = Vector2.ZERO
var down: int = 0       ## 눌려 있는 버튼 비트
var pressed: int = 0    ## 이번 틱에 새로 눌린 버튼
var released: int = 0   ## 이번 틱에 뗀 버튼
var canceled: bool = false
var explicit_chord: int = 0  ## B안 슬롯 버튼(즉시 확정할 조합 비트)


static func make(p_dir: int = 0, p_pressed: int = 0, p_released: int = 0, p_down: int = -1) -> InputFrame:
	var f := InputFrame.new()
	f.dir = p_dir
	f.move = dir_vector(p_dir)
	f.pressed = p_pressed
	f.released = p_released
	f.down = p_down if p_down >= 0 else p_pressed
	return f


static func dir_vector(d: int) -> Vector2:
	if d <= 0:
		return Vector2.ZERO
	var ang: float = deg_to_rad(45.0 * (d - 1))
	return Vector2(cos(ang), -sin(ang))


static func vector_to_dir(v: Vector2, deadzone: float = 0.25) -> int:
	if v.length() < deadzone:
		return 0
	var ang: float = atan2(-v.y, v.x)
	var idx: int = int(round(ang / (PI / 4.0)))
	idx = posmod(idx, 8)
	return idx + 1


static func bit_count(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)
