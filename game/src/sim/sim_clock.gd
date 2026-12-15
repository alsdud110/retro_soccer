## 고정 60Hz 시뮬레이션 틱 카운터 (POC_CORE_SPEC §0, §5).
## sim 계층: Node·View 참조 없음. 엔진 물리를 쓰지 않는다.
class_name SimClock
extends RefCounted

const TICK_HZ: int = 60
const TICK_SEC: float = 1.0 / TICK_HZ

var tick: int = 0
var _accum: float = 0.0


## 화면 프레임 경과 시간(초)을 받아 이번 프레임에 진행할 틱 수를 돌려준다.
## max_steps로 한 프레임의 최대 틱 수를 제한해 지연 누적을 막는다.
func advance(frame_delta: float, max_steps: int = 4) -> int:
	_accum += maxf(frame_delta, 0.0)
	var steps: int = 0
	while _accum >= TICK_SEC and steps < max_steps:
		_accum -= TICK_SEC
		tick += 1
		steps += 1
	if steps == max_steps and _accum >= TICK_SEC:
		_accum = 0.0  # 밀린 시간은 버린다(느려짐 > 빨리감기)
	return steps


func ms_to_ticks(ms: float) -> int:
	return int(round(ms * TICK_HZ / 1000.0))
