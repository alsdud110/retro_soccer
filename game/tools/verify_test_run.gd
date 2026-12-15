## 시험 실행 검증기 (M0.1 R2). gdUnit4와 독립적으로 "무엇이 실행돼야 했고 무엇이 실제로 실행됐는지"를 대조한다.
##
## 사용(모두 `--` 뒤 사용자 인자):
##   godot --headless --path game -s res://tools/verify_test_run.gd -- --write-manifest
##   godot --headless --path game -s res://tools/verify_test_run.gd -- --verify --xml <results.xml 절대경로>
##         --mode full|partial [--target res://tests/...]... [--summary <절대경로>]
##
## 종료 코드: 0 통과 · 2 기대 시험 0건(빈 묶음) · 3 대조 실패(누락·초과·중복·실패·건너뜀·집계 불일치·매니페스트 불일치)
##            · 6 결과 보고서 없음·손상 · 64 사용법 오류
## 기대 시험 목록은 res://tests/TEST_MANIFEST.txt(커밋 대상)이다. 시험 소스 스캔 결과와 매니페스트가 다르면
## 전체 실행은 실패한다. 새 시험을 추가하면 `tools/run_tests.sh --update-manifest`로 갱신하고 그 diff를 커밋한다.
extends SceneTree

const MANIFEST_PATH: String = "res://tests/TEST_MANIFEST.txt"
const SCAN_ROOT: String = "res://tests"
const CODE_OK: int = 0
const CODE_EMPTY: int = 2
const CODE_MISMATCH: int = 3
const CODE_REPORT: int = 6
const CODE_USAGE: int = 64

var _problems: Array[String] = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var code: int
	if args.has("--write-manifest"):
		code = _write_manifest()
	elif args.has("--verify"):
		code = _verify(args)
	else:
		print("[verify] 사용법 오류: --write-manifest 또는 --verify 필요")
		code = CODE_USAGE
	quit(code)


# ---------- 소스 스캔·매니페스트 ----------

## res://tests 아래 *_test.gd의 `func test_*(` 정의를 "tests/경로.gd::함수" 형식으로 모은다.
func _scan_sources() -> PackedStringArray:
	var out: PackedStringArray = []
	var re := RegEx.new()
	re.compile("(?m)^func\\s+(test_[A-Za-z0-9_]+)\\s*\\(")
	for path in _list_test_files(SCAN_ROOT):
		var text: String = FileAccess.get_file_as_string(path)
		for m in re.search_all(text):
			out.append("%s::%s" % [path.trim_prefix("res://"), m.get_string(1)])
	out.sort()
	return out


func _list_test_files(dir_path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with("_test.gd"):
			out.append(dir_path.path_join(f))
	for d in dir.get_directories():
		out.append_array(_list_test_files(dir_path.path_join(d)))
	return out


func _read_manifest() -> PackedStringArray:
	var out: PackedStringArray = []
	if not FileAccess.file_exists(MANIFEST_PATH):
		_problems.append("매니페스트 없음: %s" % MANIFEST_PATH)
		return out
	for line in FileAccess.get_file_as_string(MANIFEST_PATH).split("\n"):
		var s: String = line.strip_edges()
		if s.is_empty() or s.begins_with("#"):
			continue
		out.append(s)
	return out


func _write_manifest() -> int:
	var entries := _scan_sources()
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.WRITE)
	if f == null:
		print("[verify] 매니페스트 쓰기 실패")
		return CODE_USAGE
	f.store_string("# 기대 시험 목록(M0.1 R2). 수정하지 말고 `tools/run_tests.sh --update-manifest`로 갱신한다.\n")
	f.store_string("# 형식: tests/<경로>.gd::<시험 함수>. 이 목록과 실제 실행 결과가 정확히 같아야 전체 통과다.\n")
	for e in entries:
		f.store_string(e + "\n")
	f.close()
	print("[verify] 매니페스트 갱신: %d건" % entries.size())
	return CODE_OK


# ---------- 결과 XML ----------

## 반환: {ok, cases:[{key, status}], suites:[{key, declared, actual, failures_attr, errors_attr, skipped_attr}], root_tests}
func _parse_xml(path: String) -> Dictionary:
	var res := {"ok": false, "cases": [], "suites": [], "root_tests": -1}
	if not FileAccess.file_exists(path):
		_problems.append("결과 보고서 없음: %s" % path)
		return res
	if FileAccess.get_file_as_bytes(path).size() == 0:
		_problems.append("결과 보고서가 비어 있음: %s" % path)
		return res
	var p := XMLParser.new()
	if p.open(path) != OK:
		_problems.append("결과 보고서를 열 수 없음: %s" % path)
		return res
	var depth: int = 0
	var root_closed: bool = false
	var suite: Dictionary = {}
	var case_key: String = ""
	var case_status: String = ""
	while true:
		var err: int = p.read()
		if err == ERR_FILE_EOF:
			break
		if err != OK:
			_problems.append("결과 보고서 손상(XML 읽기 오류 %d)" % err)
			return res
		var t: int = p.get_node_type()
		if t == XMLParser.NODE_ELEMENT:
			var n: String = p.get_node_name()
			var empty: bool = p.is_empty()
			if n == "testsuites" and depth == 0:
				res["root_tests"] = int(p.get_named_attribute_value_safe("tests"))
			elif n == "testsuite":
				var pkg: String = p.get_named_attribute_value_safe("package")
				var nm: String = p.get_named_attribute_value_safe("name")
				suite = {
					"key": "%s/%s.gd" % [pkg, nm],
					"declared": int(p.get_named_attribute_value_safe("tests")),
					"failures_attr": int(p.get_named_attribute_value_safe("failures")),
					"errors_attr": int(p.get_named_attribute_value_safe("errors")),
					"skipped_attr": int(p.get_named_attribute_value_safe("skipped")),
					"actual": 0,
				}
			elif n == "testcase":
				case_key = "%s::%s" % [suite.get("key", "?"), p.get_named_attribute_value_safe("name")]
				case_status = "passed"
				suite["actual"] = int(suite.get("actual", 0)) + 1
				if empty:
					res["cases"].append({"key": case_key, "status": case_status})
					case_key = ""
			elif n in ["failure", "error", "skipped"] and not case_key.is_empty():
				if case_status == "passed":
					case_status = n
			if not empty:
				depth += 1
		elif t == XMLParser.NODE_ELEMENT_END:
			var n2: String = p.get_node_name()
			depth -= 1
			if n2 == "testcase" and not case_key.is_empty():
				res["cases"].append({"key": case_key, "status": case_status})
				case_key = ""
			elif n2 == "testsuite":
				res["suites"].append(suite)
				suite = {}
			elif n2 == "testsuites" and depth == 0:
				root_closed = true
	if not root_closed or depth != 0:
		_problems.append("결과 보고서 손상(루트 testsuites가 닫히지 않음, depth=%d)" % depth)
		return res
	res["ok"] = true
	return res


# ---------- 검증 ----------

func _verify(args: PackedStringArray) -> int:
	var xml_path: String = _arg_value(args, "--xml")
	var mode: String = _arg_value(args, "--mode")
	var summary_path: String = _arg_value(args, "--summary")
	var targets: PackedStringArray = _arg_values(args, "--target")
	if xml_path.is_empty() or not (mode in ["full", "partial"]):
		print("[verify] 사용법 오류: --xml, --mode full|partial 필요")
		return CODE_USAGE
	if mode == "partial" and targets.is_empty():
		print("[verify] 사용법 오류: partial에는 --target 필요")
		return CODE_USAGE

	var manifest := _read_manifest()
	var dup_manifest := _duplicates(manifest)
	if not dup_manifest.is_empty():
		_problems.append("매니페스트 중복: %s" % ", ".join(dup_manifest))

	# 1) 매니페스트 ↔ 소스 일치(전체 실행에서는 필수, 부분 실행에서는 경고)
	var sources := _scan_sources()
	var unregistered := _minus(sources, manifest)
	var orphaned := _minus(manifest, sources)
	var source_msgs: Array[String] = []
	if not unregistered.is_empty():
		source_msgs.append("매니페스트에 없는 시험 소스 %d건: %s" % [unregistered.size(), ", ".join(unregistered)])
	if not orphaned.is_empty():
		source_msgs.append("소스에서 사라진(또는 탐색 경로 밖으로 옮겨진) 매니페스트 시험 %d건: %s" % [orphaned.size(), ", ".join(orphaned)])
	if mode == "full":
		_problems.append_array(source_msgs)
	else:
		for m in source_msgs:
			print("[verify] 경고(부분 실행): " + m)

	# 2) 기대 목록
	var expected: PackedStringArray = []
	if mode == "full":
		expected = manifest
	else:
		for e in manifest:
			for t in targets:
				var tt: String = t.trim_prefix("res://")
				var file_part: String = e.get_slice("::", 0)
				if file_part == tt or file_part.begins_with(tt.trim_suffix("/") + "/"):
					expected.append(e)
					break
	if expected.is_empty():
		print("[verify] 기대 시험 0건(빈 묶음 또는 매니페스트 없음) → 실패")
		_problems.append("기대 시험 0건")
		_write_summary(summary_path, mode, targets, 0, 0, CODE_EMPTY)
		_print_problems()
		return CODE_EMPTY

	# 3) 결과 보고서
	var parsed := _parse_xml(xml_path)
	if not parsed["ok"]:
		_write_summary(summary_path, mode, targets, expected.size(), 0, CODE_REPORT)
		_print_problems()
		return CODE_REPORT

	var executed: PackedStringArray = []
	var total_cases: int = 0
	for c in parsed["cases"]:
		executed.append(c["key"])
		total_cases += 1
		if c["status"] != "passed":
			_problems.append("시험 %s: %s" % [c["status"], c["key"]])
	for s in parsed["suites"]:
		if s["declared"] != s["actual"]:
			_problems.append("집계 불일치 %s: 선언 tests=%d, 실제 testcase=%d" % [s["key"], s["declared"], s["actual"]])
		if s["failures_attr"] > 0 or s["errors_attr"] > 0 or s["skipped_attr"] > 0:
			_problems.append("묶음 %s: failures=%d errors=%d skipped=%d" % [s["key"], s["failures_attr"], s["errors_attr"], s["skipped_attr"]])
	if parsed["root_tests"] != total_cases:
		_problems.append("집계 불일치(루트): 선언 tests=%d, 실제 testcase=%d" % [parsed["root_tests"], total_cases])

	var dups := _duplicates(executed)
	if not dups.is_empty():
		_problems.append("중복 실행 %d건: %s" % [dups.size(), ", ".join(dups)])
	var missing := _minus(expected, executed)
	var extra := _minus(executed, expected)
	if not missing.is_empty():
		_problems.append("실행되지 않은 기대 시험 %d건: %s" % [missing.size(), ", ".join(missing)])
	if not extra.is_empty():
		_problems.append("기대 목록에 없는 실행 %d건: %s" % [extra.size(), ", ".join(extra)])

	var code: int = CODE_OK if _problems.is_empty() else CODE_MISMATCH
	print("[verify] mode=%s 기대=%d 실행=%d 문제=%d" % [mode, expected.size(), total_cases, _problems.size()])
	_print_problems()
	_write_summary(summary_path, mode, targets, expected.size(), total_cases, code)
	return code


func _print_problems() -> void:
	for p in _problems:
		print("[verify] 문제: " + p)


func _write_summary(path: String, mode: String, targets: PackedStringArray,
		expected: int, executed: int, code: int) -> void:
	if path.is_empty():
		return
	var verdict: String
	if code != CODE_OK:
		verdict = "FAIL"
	elif mode == "full":
		verdict = "FULL_PASS"
	else:
		verdict = "PARTIAL_PASS_NOT_FULL_VERIFICATION"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"mode": mode, "targets": targets, "expected": expected, "executed": executed,
		"verify_code": code, "verdict": verdict, "problems": _problems,
	}, "  "))
	f.close()


# ---------- 보조 ----------

func _arg_value(args: PackedStringArray, key: String) -> String:
	var i: int = args.find(key)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else ""


func _arg_values(args: PackedStringArray, key: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for i in args.size() - 1:
		if args[i] == key:
			out.append(args[i + 1])
	return out


func _minus(a: PackedStringArray, b: PackedStringArray) -> PackedStringArray:
	var set_b := {}
	for x in b:
		set_b[x] = true
	var out: PackedStringArray = []
	for x in a:
		if not set_b.has(x) and not out.has(x):
			out.append(x)
	return out


func _duplicates(a: PackedStringArray) -> PackedStringArray:
	var seen := {}
	var out: PackedStringArray = []
	for x in a:
		if seen.has(x) and not out.has(x):
			out.append(x)
		seen[x] = true
	return out
