## 고정 60Hz 시뮬레이션 시계 (POC_CORE_SPEC v1.1 §0 "틱", §5 "고정 틱과 재현성").
## sim 계층: Node·View 참조 없음. 엔진 물리를 쓰지 않는다.
##
## 명세 규칙
## - 틱 = 60Hz, dt = 1/60 s.                                  (§0)
## - ms → 틱 = ceil(ms / 16.667).                              (§0)
## - 프레임 경과 시간 상한 max_frame_delta_ms(250ms).           (§5)
## - 프레임당 최대 8틱. 초과분은 버리고 로그에 남긴다.           (§5)
## - 일시 정지 중 틱 없음.                                      (§5)
## - 틱 수는 누적 시간으로만 정해진다(프레임률과 무관).           (§5)
class_name SimClock
extends RefCounted

const TICK_HZ: int = 60
const TICK_SEC: float = 1.0 / TICK_HZ
## 명세 §0의 변환 나눗수. 1000/60을 쓰지 않고 명세 값을 그대로 쓴다.
const SPEC_TICK_MS: float = 16.667
const DEFAULT_MAX_FRAME_DELTA_MS: float = 250.0
const DEFAULT_MAX_TICKS_PER_FRAME: int = 8
## 누산 비교용 허용치(초). 1/60을 60번 더한 값이 1초보다 아주 조금 작아 틱이 빠지는 것을 막는다.
const ACCUM_EPS: float = 1e-9

var tick: int = 0
var paused: bool = false
var max_frame_delta_ms: float = DEFAULT_MAX_FRAME_DELTA_MS
var max_ticks_per_frame: int = DEFAULT_MAX_TICKS_PER_FRAME
## 버린 시간 기록. 항목: {tick, frame_ms, clamped_ms, over_cap_ms, dropped_ticks, reason}
var drop_log: Array[Dictionary] = []
var dropped_ticks_total: int = 0
var _accum: float = 0.0


func _init(p_max_frame_delta_ms: float = DEFAULT_MAX_FRAME_DELTA_MS,
		p_max_ticks_per_frame: int = DEFAULT_MAX_TICKS_PER_FRAME) -> void:
	max_frame_delta_ms = p_max_frame_delta_ms
	max_ticks_per_frame = p_max_ticks_per_frame


## tuning.json의 sim.max_frame_delta_ms, sim.max_ticks_per_frame을 쓴다. 값이 없으면 명세 기본값.
static func from_tuning(t: Tuning) -> SimClock:
	var delta_ms: Variant = t.get_value("sim.max_frame_delta_ms", DEFAULT_MAX_FRAME_DELTA_MS)
	var max_ticks: int = t.get_int("sim.max_ticks_per_frame", DEFAULT_MAX_TICKS_PER_FRAME)
	return SimClock.new(float(delta_ms), max_ticks)


## 화면 프레임 경과 시간(초)을 받아 이번 프레임에 진행한 틱 수를 돌려준다.
func advance(frame_delta_sec: float) -> int:
	if paused:
		return 0  # 일시 정지 중에는 시간도 쌓지 않는다
	if is_nan(frame_delta_sec) or is_inf(frame_delta_sec) or frame_delta_sec < 0.0:
		_log_drop(frame_delta_sec * 1000.0, 0.0, 0.0, 0, "invalid_delta")
		return 0
	var frame_ms: float = frame_delta_sec * 1000.0
	var clamped_ms: float = minf(frame_ms, max_frame_delta_ms)
	var over_cap_ms: float = frame_ms - clamped_ms
	_accum += clamped_ms / 1000.0

	var steps: int = 0
	while _accum + ACCUM_EPS >= TICK_SEC and steps < max_ticks_per_frame:
		_accum -= TICK_SEC
		tick += 1
		steps += 1
	if _accum < 0.0:
		_accum = 0.0  # 허용치 때문에 생긴 아주 작은 음수 정리

	# 프레임당 틱 상한을 넘은 몫(온전한 틱 단위)은 버린다. 1틱 미만 나머지는 다음 프레임에 이어 쓴다.
	var excess_ticks: int = int(floor((_accum + ACCUM_EPS) / TICK_SEC))
	if excess_ticks > 0:
		_accum = maxf(_accum - excess_ticks * TICK_SEC, 0.0)
	if over_cap_ms > 0.0 or excess_ticks > 0:
		_log_drop(frame_ms, clamped_ms, over_cap_ms, excess_ticks, "frame_cap")
	return steps


## 명세 §0: ceil(ms / 16.667). 0 이하는 0틱.
static func ms_to_ticks(ms: float) -> int:
	if ms <= 0.0:
		return 0
	return int(ceil(ms / SPEC_TICK_MS))


## 명세 §1.2.4 "틱 × 16.667ms".
static func ticks_to_ms(ticks: int) -> float:
	return ticks * SPEC_TICK_MS


func _log_drop(frame_ms: float, clamped_ms: float, over_cap_ms: float,
		dropped_ticks: int, reason: String) -> void:
	dropped_ticks_total += dropped_ticks
	drop_log.append({
		"tick": tick,
		"frame_ms": frame_ms,
		"clamped_ms": clamped_ms,
		"over_cap_ms": over_cap_ms,
		"dropped_ticks": dropped_ticks,
		"reason": reason,
	})
