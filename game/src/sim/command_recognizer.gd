## 명령 판정기 (POC_CORE_SPEC v1.1 §1.2~1.4). 팀 하나(사용자 조작)에 하나.
## 출력: 명령 Dictionary 배열. 의미 해석(슛/패스/태클…)은 §1.3에 따라 여기서 kind로 정한다.
##   kind: "shoot" | "pass" | "long" | "lift" | "slide" | "shoulder" | "switch" | "special" | "onetwo"
##   공통 키: tick, mask, dir / 킥 계열: hold_ms, onetwo(bool)
class_name CommandRecognizer
extends RefCounted

var window_ticks: int = 3          ## combo_window_ms 50 → 3틱
var hold_min_ms: float = 80.0
var hold_max_ticks: int = 36       ## 600ms
var kick_action_ticks: int = 12    ## 200ms
var lockout_ticks: int = 6         ## action_lockout_ms 100
var onetwo_ticks: int = 15         ## 250ms

# 창 상태
var _open: bool = false
var _t0: int = 0
var _first_press: Dictionary = {}     # 버튼 → 틱
var _first_release: Dictionary = {}   # 버튼 → 틱
var _dir_at_release: Dictionary = {}  # 버튼 → dir
var _press_count: Dictionary = {}
# 확정 후 뗌 대기 단일 킥
var _pending: Dictionary = {}
# 잠금·래치
var _busy_until: int = -1
var _latched: int = 0
# 원투: 마지막 방향 패스 발사 틱(없으면 -1000)
var _last_pass_tick: int = -1000
var _onetwo_used: bool = true
## cancel_all이 불린 틱에는 그 틱의 누름도 래치한다(I18)
var _cancel_latch_next: bool = false


func configure(t: Tuning) -> void:
	window_ticks = SimClock.ms_to_ticks(t.get_value("input.combo_window_ms", 50))
	hold_min_ms = float(t.get_value("input.hold_min_ms", 80))
	hold_max_ticks = SimClock.ms_to_ticks(t.get_value("input.hold_max_ms", 600))
	kick_action_ticks = SimClock.ms_to_ticks(t.get_value("input.kick_action_ms", 200))
	lockout_ticks = SimClock.ms_to_ticks(t.get_value("input.action_lockout_ms", 100))
	onetwo_ticks = SimClock.ms_to_ticks(t.get_value("input.onetwo_window_ms", 250))


## sim이 동작 시간(필살기·태클 등)을 알려 줄 때 쓴다. 동작 종료 뒤 잠금 시간까지 새 명령 무시.
func set_busy(until_tick: int) -> void:
	_busy_until = maxi(_busy_until, until_tick + lockout_ticks)


## §1.4 소유권 변경·조작 선수 변경·데드볼: 모든 대기 취소 + 눌린 버튼 래치.
func cancel_all(down_mask: int) -> void:
	_cancel_latch_next = true
	_close_window()
	_pending = {}
	_last_pass_tick = -1000
	_latched |= down_mask


## 한 틱 처리. owned: 우리 팀 조작 선수가 공을 가졌는지(GK 보유 포함).
## pass_in_flight: 원투 판단용(마지막 패스가 아직 받는 선수에게 가는 중인지).
func step(t: int, f: InputFrame, owned: bool, pass_in_flight: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _cancel_latch_next:
		_cancel_latch_next = false
		_latched |= f.pressed & ~f.released
		return out
	# 1. 터치 취소
	if f.canceled:
		cancel_all(f.down)
		return out
	# B안 명시 조합: 즉시 확정, 물리 창 폐기 (§1.2.6)
	if f.explicit_chord != 0 and t >= _busy_until and _pending.is_empty():
		_close_window()
		out.append({"kind": "special", "tick": t, "mask": f.explicit_chord, "dir": f.dir})
		_busy_until = t + kick_action_ticks + lockout_ticks
		return out
	# 2. 뗌
	for b in InputFrame.BUTTONS:
		if f.released & b:
			_latched &= ~b
			if _open and _first_press.has(b) and not _first_release.has(b):
				_first_release[b] = t
				_dir_at_release[b] = f.dir
			if not _pending.is_empty() and _pending["button"] == b and _pending.get("release_tick", -1) < 0:
				_pending["release_tick"] = t
				_pending["dir"] = f.dir
	# 3. 창 안 누름
	var consumed: int = 0
	if _open and t <= _t0 + window_ticks - 1:
		for b in InputFrame.BUTTONS:
			if f.pressed & b and not (_latched & b):
				if not _first_press.has(b):
					_first_press[b] = t
					_press_count[b] = 1
				else:
					_press_count[b] += 1
					if f.released & b == 0:
						pass
				consumed |= b
				if f.released & b and not _first_release.has(b) and _first_press[b] == t:
					_first_release[b] = t
					_dir_at_release[b] = f.dir
	# 4. 확정
	if _open:
		var mask := _window_mask()
		if InputFrame.bit_count(mask) >= 3:
			out.append_array(_resolve(t, f, owned, mask))
		elif t >= _t0 + window_ticks:
			out.append_array(_resolve(t, f, owned, mask))
	# 5. 창 밖 누름: 원투 / 새 창 / 무시·래치
	var fresh: int = f.pressed & ~consumed & ~_latched
	if fresh != 0:
		if (fresh & InputFrame.B) and not _onetwo_used and pass_in_flight and t - _last_pass_tick <= onetwo_ticks:
			_onetwo_used = true
			out.append({"kind": "onetwo", "tick": t, "mask": InputFrame.B, "dir": f.dir})
			fresh &= ~InputFrame.B
		if fresh != 0:
			if _open or not _pending.is_empty() or t < _busy_until:
				_latched |= (fresh & f.down) if f.down != 0 else 0
			else:
				_open = true
				_t0 = t
				_first_press = {}
				_first_release = {}
				_dir_at_release = {}
				_press_count = {}
				for b in InputFrame.BUTTONS:
					if fresh & b:
						_first_press[b] = t
						_press_count[b] = 1
						if f.released & b:
							_first_release[b] = t
							_dir_at_release[b] = f.dir
				# 창 길이 1 이하 대비: 바로 확정 검사는 다음 틱부터(창은 t0~t0+W−1)
	# 6. 대기 킥 발사
	if not _pending.is_empty():
		var rel: int = _pending.get("release_tick", -1)
		if rel >= 0:
			out.append(_fire(t, rel, int(_pending["dir"])))
		elif t - int(_pending["t0"]) >= hold_max_ticks:
			_latched |= int(_pending["button"])
			out.append(_fire(t, t, f.dir))
	return out


func _window_mask() -> int:
	var m := 0
	for b in _first_press.keys():
		m |= int(b)
	return m


func _close_window() -> void:
	_open = false
	_first_press = {}
	_first_release = {}
	_dir_at_release = {}
	_press_count = {}


func _resolve(t: int, f: InputFrame, owned: bool, mask: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var t0 := _t0
	var releases := _first_release.duplicate()
	var dirs := _dir_at_release.duplicate()
	var counts := _press_count.duplicate()
	_close_window()
	# 확정 시점에 아직 눌린 버튼은 래치(조합). 단일 킥은 뗌을 기다린다.
	if InputFrame.bit_count(mask) >= 2:
		_latched |= (f.down & mask)
		out.append({"kind": "special", "tick": t, "mask": mask, "dir": f.dir})
		_busy_until = t + kick_action_ticks + lockout_ticks
		return out
	var b: int = mask
	var released: bool = releases.has(b)
	var rdir: int = int(dirs.get(b, f.dir)) if released else f.dir
	if owned:
		if b == InputFrame.B and rdir == 0:
			if not released:
				_latched |= b
			out.append({"kind": "lift", "tick": t, "mask": b, "dir": 0})
			return out
		var kind := "shoot" if b == InputFrame.A else ("pass" if b == InputFrame.B else "long")
		_pending = {"button": b, "kind": kind, "t0": t0,
			"release_tick": int(releases[b]) if released else -1,
			"dir": rdir,
			"onetwo": kind == "pass" and int(counts.get(b, 1)) >= 2}
		var rel: int = _pending["release_tick"]
		if rel >= 0:
			out.append(_fire(t, rel, rdir))
		return out
	# 비소유: 확정 즉시
	if not released:
		_latched |= b
	if b == InputFrame.A:
		out.append({"kind": "slide", "tick": t, "mask": b, "dir": f.dir})
		_busy_until = t + kick_action_ticks + lockout_ticks
	elif b == InputFrame.B:
		out.append({"kind": "shoulder", "tick": t, "mask": b, "dir": f.dir})
		_busy_until = t + kick_action_ticks + lockout_ticks
	else:
		out.append({"kind": "switch", "tick": t, "mask": b, "dir": f.dir})
	return out


func _fire(t: int, release_tick: int, d: int) -> Dictionary:
	var p := _pending
	_pending = {}
	var hold_ms: float = maxf((release_tick - int(p["t0"])) * SimClock.SPEC_TICK_MS, hold_min_ms)
	hold_ms = minf(hold_ms, hold_max_ticks * SimClock.SPEC_TICK_MS)
	_busy_until = t + kick_action_ticks + lockout_ticks
	if p["kind"] == "pass":
		_last_pass_tick = t
		_onetwo_used = bool(p["onetwo"])
	return {"kind": p["kind"], "tick": t, "mask": p["button"], "dir": d,
		"hold_ms": hold_ms, "onetwo": bool(p["onetwo"])}
