## 32개국 토너먼트(조별 8×4 → 16강~결승). 노드 의존 없음. 자체 rng로 결정적이고, 저장 시 rng 상태까지 남긴다.
class_name Tournament
extends RefCounted

const SAVE_PATH := "user://tournament.json"
const VERSION := 1
const GROUPS := "ABCDEFGH"
const KO_STAGES: Array[String] = ["R16", "QF", "SF", "FINAL"]
const KO_LABELS: Array[String] = ["ROUND OF 16", "QUARTER-FINAL", "SEMI-FINAL", "FINAL"]
## 경기일별 조 안 슬롯 대진
const FIXTURES := [[[0, 1], [2, 3]], [[0, 2], [1, 3]], [[0, 3], [1, 2]]]
## 16강 대진 [조, 순위, 조, 순위]: A1-B2, C1-D2, E1-F2, G1-H2 | B1-A2, D1-C2, F1-E2, H1-G2
const R16 := [[0, 0, 1, 1], [2, 0, 3, 1], [4, 0, 5, 1], [6, 0, 7, 1], [1, 0, 0, 1], [3, 0, 2, 1], [5, 0, 4, 1], [7, 0, 6, 1]]
const GOAL_LAMBDA := 1.3
const PK_RATE := 0.75
const DONE := 7

var user_code: String
var _codes: Array[String] = []  ## 조 순서(0~3 = A조 슬롯 0~3)
var _lots: Array[int] = []  ## 동률 마지막 추첨(작을수록 위), _codes와 같은 순서
var _results: Array[Dictionary] = []  ## 조별 경기 {"a","b","ga","gb","md"}
var _bracket: Array = []  ## 4라운드(8·4·2·1경기)
var _record: Array[Dictionary] = []
var _round := 0  ## 0~2 조별 경기일, 3~6 토너먼트, 7 끝
var _out := false
var _rng := RandomNumberGenerator.new()


static func create(codes: Array[String], user: String, seed_value: int) -> Tournament:
	var t := Tournament.new()
	t._rng.seed = seed_value
	t.user_code = user
	t._codes = codes.duplicate()
	t._shuffle(t._codes)
	for i in t._codes.size():
		t._lots.append(i)
	t._shuffle(t._lots)
	for n: int in [8, 4, 2, 1]:
		var round_ms: Array = []
		for i in n:
			round_ms.append({"a": "", "b": "", "ga": -1, "gb": -1, "pk": [], "winner": ""})
		t._bracket.append(round_ms)
	return t


func stage() -> String:
	if _out:
		return "ELIMINATED"
	if _round >= DONE:
		return "CHAMPION"
	return "GROUP" if _round < 3 else KO_STAGES[_round - 3]


func stage_label() -> String:
	if _out or _round >= DONE:
		return stage()
	return "GROUP STAGE · MATCHDAY %d" % (_round + 1) if _round < 3 else KO_LABELS[_round - 3]


func next_user_match() -> Dictionary:
	if _out or _round >= DONE:
		return {}
	if _round < 3:
		var idx := _codes.find(user_code)
		var base := idx - idx % 4
		var pairs: Array = FIXTURES[_round]
		for p: Array in pairs:
			var s0: int = int(p[0])
			var s1: int = int(p[1])
			if base + s0 == idx or base + s1 == idx:
				return {"opp": _codes[base + (s1 if base + s0 == idx else s0)], "knockout": false, "stage": "GROUP"}
		return {}
	var m: Dictionary = _bracket[_round - 3][_user_match_index(_round - 3)]
	return {"opp": str(m["b"]) if str(m["a"]) == user_code else str(m["a"]), "knockout": true, "stage": stage()}


## 사용자 경기를 기록하고 같은 라운드의 나머지 경기를 돌린 뒤 다음 단계로 넘어간다. 탈락하면 대회 끝까지 돌린다.
func record_user_result(user_goals: int, opp_goals: int) -> Dictionary:
	var st := stage()
	var opp := str(next_user_match().get("opp", ""))
	var pk: Array = []
	if opp == "":
		return {"pk": pk}
	var lost := false
	if _round < 3:
		_results.append({"a": user_code, "b": opp, "ga": user_goals, "gb": opp_goals, "md": _round + 1})
	else:
		var r := _round - 3
		var i := _user_match_index(r)
		var m: Dictionary = _bracket[r][i]
		var user_a := str(m["a"]) == user_code
		if user_goals == opp_goals:
			var s := _shootout()
			pk = [s[0], s[1]]
		var pk_ab: Array = pk if user_a or pk.is_empty() else [pk[1], pk[0]]
		if user_a:
			_ko_play(r, i, user_goals, opp_goals, pk_ab)
		else:
			_ko_play(r, i, opp_goals, user_goals, pk_ab)
		lost = str(m["winner"]) != user_code
	_record.append({"opp": opp, "gf": user_goals, "ga": opp_goals, "pk": pk.duplicate(), "stage": st})
	_finish_round()
	if lost:
		_out = true
	while _out and _round < DONE:
		_finish_round()
	return {"pk": pk}


func standings(group: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var g := GROUPS.find(group)
	if g < 0 or group.length() != 1:
		return rows
	var by := {}
	for k in 4:
		var row := {"code": _codes[g * 4 + k], "p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "gd": 0, "pts": 0, "_lot": _lots[g * 4 + k], "_h2h": 0}
		rows.append(row)
		by[row["code"]] = row
	for r in _results:
		if by.has(r["a"]) and by.has(r["b"]):
			_tally(by[r["a"]], int(r["ga"]), int(r["gb"]))
			_tally(by[r["b"]], int(r["gb"]), int(r["ga"]))
	# 승점·득실·득점이 모두 같은 팀끼리의 맞대결 승점
	for row in rows:
		for r in _results:
			var other := ""
			var f := 0
			var a := 0
			if r["a"] == row["code"]:
				other = str(r["b"])
				f = int(r["ga"])
				a = int(r["gb"])
			elif r["b"] == row["code"]:
				other = str(r["a"])
				f = int(r["gb"])
				a = int(r["ga"])
			if by.has(other):
				var o: Dictionary = by[other]
				if o["pts"] == row["pts"] and o["gd"] == row["gd"] and o["gf"] == row["gf"]:
					row["_h2h"] = int(row["_h2h"]) + (3 if f > a else (1 if f == a else 0))
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		for k: String in ["pts", "gd", "gf", "_h2h"]:
			if int(x[k]) != int(y[k]):
				return int(x[k]) > int(y[k])
		return int(x["_lot"]) < int(y["_lot"]))
	for row in rows:
		row.erase("_lot")
		row.erase("_h2h")
	return rows


func group_of(code: String) -> String:
	var i := _codes.find(code)
	return "" if i < 0 else GROUPS[floori(i / 4.0)]


func groups() -> Array[String]:
	var out: Array[String] = []
	for c in GROUPS:
		out.append(c)
	return out


func group_results(group: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _results:
		if group_of(str(r["a"])) == group:
			out.append(r.duplicate())
	return out


func bracket() -> Array:
	return _bracket.duplicate(true)


func champion() -> String:
	return str(_bracket[3][0]["winner"])


func user_record() -> Array[Dictionary]:
	return _record.duplicate(true)


func to_dict() -> Dictionary:
	return {"v": VERSION, "user": user_code, "codes": _codes.duplicate(), "lots": _lots.duplicate(),
		"results": _results.duplicate(true), "bracket": _bracket.duplicate(true), "record": _record.duplicate(true),
		"round": _round, "out": _out, "seed": str(_rng.seed), "state": str(_rng.state)}


## 형식이 틀리거나 버전이 다르면 null
static func from_dict(d: Dictionary) -> Tournament:
	var top := _norm(d, ["user", "seed", "state"], ["v", "round"], ["lots"])
	if top.is_empty() or int(top["v"]) != VERSION or not (d.get("codes") is Array) or not (d.get("out") is bool):
		return null
	var seed_s := str(top["seed"])
	var state_s := str(top["state"])
	var lots: Array = top["lots"]
	if not seed_s.is_valid_int() or not state_s.is_valid_int() or int(top["round"]) < 0 or int(top["round"]) > DONE or lots.size() != 32:
		return null
	var t := Tournament.new()
	for c: Variant in d["codes"]:
		if not (c is String) or t._codes.has(c):
			return null
		t._codes.append(str(c))
	t.user_code = str(top["user"])
	if t._codes.size() != 32 or not t._codes.has(t.user_code):
		return null
	t._lots.assign(lots)
	for v: Variant in _list(d.get("results")):
		var r := _norm(v, ["a", "b"], ["ga", "gb", "md"])
		if r.is_empty() or not t._codes.has(r["a"]) or not t._codes.has(r["b"]):
			return null
		t._results.append(r)
	for v: Variant in _list(d.get("record")):
		var r := _norm(v, ["opp", "stage"], ["gf", "ga"], ["pk"])
		if r.is_empty():
			return null
		t._record.append(r)
	var br := _list(d.get("bracket"))
	if br.size() != 4:
		return null
	for k in 4:
		var src := _list(br[k])
		if src.size() != [8, 4, 2, 1][k]:
			return null
		var round_ms: Array = []
		for v: Variant in src:
			var m := _norm(v, ["a", "b", "winner"], ["ga", "gb"], ["pk"])
			if m.is_empty():
				return null
			round_ms.append(m)
		t._bracket.append(round_ms)
	t._round = int(top["round"])
	t._out = bool(d["out"])
	t._rng.seed = seed_s.to_int()
	t._rng.state = state_s.to_int()
	return t


## 임시 파일에 쓰고 이름을 바꿔 원자적으로 저장
func save(path: String = SAVE_PATH) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(JSON.stringify(to_dict()))
	f.close()
	return ok and DirAccess.rename_absolute(tmp, path) == OK


static func load_saved(path: String = SAVE_PATH) -> Tournament:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		return null
	return from_dict(json.data)


static func has_save(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## 시험 전용: 조별 결과 직접 넣기
func _set_result(a: String, b: String, ga: int, gb: int, md: int = 1) -> void:
	_results.append({"a": a, "b": b, "ga": ga, "gb": gb, "md": md})


func _finish_round() -> void:
	if _round < 3:
		var pairs: Array = FIXTURES[_round]
		for g in 8:
			for p: Array in pairs:
				var a := _codes[g * 4 + int(p[0])]
				var b := _codes[g * 4 + int(p[1])]
				if not _played(a, b):
					_results.append({"a": a, "b": b, "ga": _goals(), "gb": _goals(), "md": _round + 1})
		_round += 1
		if _round == 3:
			for i in 8:
				var spec: Array = R16[i]
				var m: Dictionary = _bracket[0][i]
				m["a"] = standings(GROUPS[int(spec[0])])[int(spec[1])]["code"]
				m["b"] = standings(GROUPS[int(spec[2])])[int(spec[3])]["code"]
			_out = _user_match_index(0) < 0
		return
	var r := _round - 3
	var ms: Array = _bracket[r]
	for i in ms.size():
		if str(ms[i]["winner"]) == "":
			var ga := _goals()
			var gb := _goals()
			_ko_play(r, i, ga, gb, _shootout() if ga == gb else [])
	_round += 1


func _ko_play(r: int, i: int, ga: int, gb: int, pk: Array) -> void:
	var m: Dictionary = _bracket[r][i]
	m["ga"] = ga
	m["gb"] = gb
	m["pk"] = pk.duplicate()
	var a_wins := ga > gb or (ga == gb and int(pk[0]) > int(pk[1]))
	m["winner"] = m["a"] if a_wins else m["b"]
	if r < 3:
		var nxt: Dictionary = _bracket[r + 1][floori(i / 2.0)]
		nxt["a" if i % 2 == 0 else "b"] = m["winner"]


func _user_match_index(r: int) -> int:
	var ms: Array = _bracket[r]
	for i in ms.size():
		if ms[i]["a"] == user_code or ms[i]["b"] == user_code:
			return i
	return -1


func _played(a: String, b: String) -> bool:
	for r in _results:
		if (r["a"] == a and r["b"] == b) or (r["a"] == b and r["b"] == a):
			return true
	return false


## 포아송(λ=1.3) 득점, 최대 6
func _goals() -> int:
	var limit := exp(-GOAL_LAMBDA)
	var k := 0
	var p := _rng.randf()
	while p > limit and k < 6:
		k += 1
		p *= _rng.randf()
	return k


## 5번씩 차고(승부가 나면 조기 종료) 이후 서든데스. [a, b]
func _shootout() -> Array:
	var s := [0, 0]
	for i in 5:
		for side in 2:
			if _rng.randf() < PK_RATE:
				s[side] = int(s[side]) + 1
			var left_b := 4 - i if side == 1 else 5 - i
			if int(s[0]) > int(s[1]) + left_b or int(s[1]) > int(s[0]) + 4 - i:
				return s
	while s[0] == s[1]:
		for side in 2:
			if _rng.randf() < PK_RATE:
				s[side] = int(s[side]) + 1
	return s


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = a[i]
		a[i] = a[j]
		a[j] = tmp


static func _tally(row: Dictionary, f: int, a: int) -> void:
	row["p"] = int(row["p"]) + 1
	row["gf"] = int(row["gf"]) + f
	row["ga"] = int(row["ga"]) + a
	row["gd"] = int(row["gf"]) - int(row["ga"])
	var res := "w" if f > a else ("d" if f == a else "l")
	row[res] = int(row[res]) + 1
	row["pts"] = int(row["pts"]) + (3 if f > a else (1 if f == a else 0))


static func _is_num(v: Variant) -> bool:
	return v is int or v is float


static func _list(v: Variant) -> Array:
	return v if v is Array else []


## 저장 데이터 한 덩어리 검증·정규화(JSON 숫자 → int). 틀리면 {}
static func _norm(v: Variant, strs: Array[String], nums: Array[String], arrs: Array[String] = []) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var src: Dictionary = v
	var out := {}
	for k in strs:
		if not (src.get(k) is String):
			return {}
		out[k] = src[k]
	for k in nums:
		if not _is_num(src.get(k)):
			return {}
		out[k] = int(src[k])
	for k in arrs:
		if not (src.get(k) is Array):
			return {}
		var ints: Array = []
		for x: Variant in src[k]:
			if not _is_num(x):
				return {}
			ints.append(int(x))
		out[k] = ints
	return out
