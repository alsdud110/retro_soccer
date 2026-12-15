## tuning.json 로더 (PART_1_POC_PLAN M0, POC_CORE_SPEC 시험값 외부화).
## sim 계층: Node 참조 없음. 파일 읽기만 한다.
class_name Tuning
extends RefCounted

const DEFAULT_PATH: String = "res://config/tuning.json"

var data: Dictionary = {}
var error: String = ""


static func load_from(path: String = DEFAULT_PATH) -> Tuning:
	var t := Tuning.new()
	if not FileAccess.file_exists(path):
		t.error = "not found: %s" % path
		return t
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		t.error = "invalid json: %s" % path
		return t
	t.data = parsed
	return t


## "ball.restitution" 같은 점 경로로 값을 읽는다. 없으면 오류를 기록하고 fallback.
func get_value(key_path: String, fallback: Variant = null) -> Variant:
	var node: Variant = data
	for part in key_path.split("."):
		if typeof(node) != TYPE_DICTIONARY or not (node as Dictionary).has(part):
			error = "missing key: %s" % key_path
			return fallback
		node = (node as Dictionary)[part]
	return node


func is_ok() -> bool:
	return error.is_empty() and not data.is_empty()


## JSON 숫자는 float로 읽히므로 정수 값(ms 등)은 이것으로 읽는다.
func get_int(key_path: String, fallback: int = 0) -> int:
	var v: Variant = get_value(key_path, fallback)
	if typeof(v) == TYPE_FLOAT and is_equal_approx(v, roundf(v)):
		return int(v)
	if typeof(v) == TYPE_INT:
		return v
	error = "not an int: %s" % key_path
	return fallback
