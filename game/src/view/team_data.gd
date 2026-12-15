## 국가 목록(config/teams.json)과 경기용 팀 사전 만들기. 유니폼은 자체 디자인(실제 협회 유니폼 아님).
class_name TeamData
extends RefCounted

const PATH := "res://config/teams.json"
const SPECIALS_PATH := "res://config/specials.json"
const ALL_SPECIALS := ["comet", "ghost", "sweep", "wall"]
const DIR := "res://assets/ui/country/"
## teams.json 무늬 → kit.gdshader pattern 번호
const PATTERNS := {"stripe": 1, "diagonal": 3, "chest": 4, "chevron": 5}
## 키퍼 유니폼은 쪽(0/1)별로 고정
const GK: Array[Dictionary] = [
	{"shirt": Color(0.1, 0.7, 0.35), "shirt2": Color(0.05, 0.3, 0.15), "shorts": Color(0.05, 0.3, 0.15), "socks": Color(0.1, 0.7, 0.35), "gloves": Color(0.95, 0.95, 0.95), "number": Color.WHITE},
	{"shirt": Color(0.25, 0.25, 0.3), "shirt2": Color(0.6, 0.6, 0.65), "shorts": Color(0.12, 0.12, 0.15), "socks": Color(0.25, 0.25, 0.3), "gloves": Color(0.9, 0.9, 0.2), "number": Color.WHITE},
]


static func load_all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var data: Variant = _read_json(PATH)
	if data is Array:
		for e: Variant in data:
			if e is Dictionary:
				out.append(e)
	return out


static func _read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("%s 열기 실패" % path)
		return null
	return JSON.parse_string(f.get_as_text())


## 국가별 필살기 조합 {"set": [3종], "signature": 종류, "name": 대표 기술 이름}. 없으면 4종 전부.
static func specials(code: String) -> Dictionary:
	var all: Variant = _read_json(SPECIALS_PATH)
	if all is Dictionary and all.has(code) and all[code] is Dictionary:
		return all[code]
	return {"set": ALL_SPECIALS, "signature": "", "name": ""}


static func flag(entry: Dictionary) -> Texture2D:
	return load(DIR + str(entry["flag"])) as Texture2D


static func kit_preview(entry: Dictionary, away: bool) -> Texture2D:
	return load(DIR + str(entry["away" if away else "home"])) as Texture2D


const CLASH_DIST := 0.45


static func _dist(a: String, b: String) -> float:
	var x := Color.html(a)
	var y := Color.html(b)
	return Vector3(x.r - y.r, x.g - y.g, x.b - y.b).length()


## 상대가 내 홈 유니폼과 색이 비슷하면 원정 유니폼을 입는다(원정이 더 구분될 때만).
static func needs_away(mine: Dictionary, other: Dictionary) -> bool:
	var me := str(mine["home_primary"])
	var home := _dist(me, str(other["home_primary"]))
	return home < CLASH_DIST and _dist(me, str(other["away_primary"])) > home


## side: 0 = 사람 조작 팀, 1 = 상대
static func make(entry: Dictionary, side: int, away: bool) -> Dictionary:
	var pre := "away_" if away else "home_"
	var shirt := Color.html(str(entry[pre + "primary"]))
	var accent := Color.html(str(entry[pre + "accent"]))
	var sp := specials(str(entry["code"]))
	return {
		"code": str(entry["code"]),
		"specials": PackedStringArray(sp["set"]),
		"signature": str(sp["signature"]),
		"signature_name": str(sp["name"]),
		"kit": {"shirt": shirt, "shirt2": accent, "shorts": accent, "socks": shirt,
			"pattern": int(PATTERNS.get(str(entry["pattern"]), 0)),
			"number": Color(0.06, 0.08, 0.16) if shirt.get_luminance() > 0.6 else Color.WHITE},
		"gk": GK[side].duplicate(),
	}
