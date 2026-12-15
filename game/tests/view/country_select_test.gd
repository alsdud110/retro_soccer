# 국가 선택·유니폼 색 충돌·국가별 필살기 조합 시험.
extends GdUnitTestSuite


func _entry(code: String) -> Dictionary:
	return UiKit.entry(code)


func _picker() -> CountrySelect:
	var p: CountrySelect = auto_free(CountrySelect.new())
	add_child(p)
	return p


func test_all_32_countries_have_unique_codes_flags_and_kits() -> void:
	var all := TeamData.load_all()
	assert_int(all.size()).is_equal(32)
	var seen := {}
	for e in all:
		var code := str(e["code"])
		assert_bool(seen.has(code)).override_failure_message("중복 " + code).is_false()
		seen[code] = true
		assert_object(TeamData.flag(e)).override_failure_message("국기 없음 " + code).is_not_null()
		assert_object(TeamData.kit_preview(e, false)).is_not_null()
		assert_object(TeamData.kit_preview(e, true)).is_not_null()


func test_tournament_mode_pick_emits_chosen_country() -> void:
	var p := _picker()
	var got: Array = []
	p.picked.connect(func(e: Dictionary) -> void: got.append(e["code"]))
	p.open(true)
	p.pick_code("JPN")
	assert_array(got).is_equal(["JPN"])
	assert_bool(p.visible).is_false()


func test_quick_mode_pick_shows_vs_then_finishes_with_other_opponent() -> void:
	var p := _picker()
	var got: Array = []
	p.finished.connect(func(m: Dictionary, o: Dictionary) -> void: got.append([m["code"], o["code"]]))
	p.open(false)
	p.pick_code("KOR")
	assert_array(got).is_empty()   # VS 화면 표시 중
	p._process(CountrySelect.VS_SECS + 0.1)
	assert_int(got.size()).is_equal(1)
	assert_str(str(got[0][0])).is_equal("KOR")
	assert_str(str(got[0][1])).is_not_equal("KOR")


func test_start_disabled_until_a_country_is_chosen() -> void:
	var p := _picker()
	p.open(true)
	assert_bool(p._start.disabled).is_true()
	p._select(3)
	assert_bool(p._start.disabled).is_false()


func test_similar_home_colors_switch_opponent_to_away_kit() -> void:
	# KOR #C31839 와 MAR 홈은 둘 다 빨강 계열(거리 < 0.15)
	assert_bool(TeamData.needs_away(_entry("KOR"), _entry("MAR"))).is_true()
	var opp := TeamData.make(_entry("MAR"), 1, true)
	assert_object(opp["kit"]["shirt"]).is_equal(Color.html(str(_entry("MAR")["away_primary"])))


func test_distinct_home_colors_keep_home_kit() -> void:
	# IRN 흰색 홈 vs QAT 적갈색 홈
	assert_bool(TeamData.needs_away(_entry("IRN"), _entry("QAT"))).is_false()


func test_no_pairing_ends_with_clashing_shirts() -> void:
	# 모든 조합에서 실제로 입는 상의 색이 홈끼리 겹친 채로 남지 않는다(원정이 더 나을 때 바꿈).
	var all := TeamData.load_all()
	for a in all:
		for b in all:
			if a == b:
				continue
			var away := TeamData.needs_away(a, b)
			var mine := Color.html(str(a["home_primary"]))
			var theirs := Color.html(str(b["away_primary" if away else "home_primary"]))
			var home := Color.html(str(b["home_primary"]))
			var d := Vector3(mine.r - theirs.r, mine.g - theirs.g, mine.b - theirs.b).length()
			var dh := Vector3(mine.r - home.r, mine.g - home.g, mine.b - home.b).length()
			assert_float(d).override_failure_message("%s vs %s" % [a["code"], b["code"]]).is_greater_equal(dh)


func test_every_country_has_three_specials_including_signature() -> void:
	var counts := {"comet": 0, "ghost": 0, "sweep": 0, "wall": 0}
	for e in TeamData.load_all():
		var sp := TeamData.specials(str(e["code"]))
		var set: Array = sp["set"]
		assert_int(set.size()).override_failure_message(str(e["code"])).is_equal(3)
		assert_bool(set.has(sp["signature"])).is_true()
		assert_str(str(sp["name"])).is_not_empty()
		for k: String in counts:
			if not set.has(k):
				counts[k] += 1
	# 빠지는 기술이 고르게 나뉜다(각 8개국) — 특정 기술만 흔하지 않게
	assert_dict(counts).is_equal({"comet": 8, "ghost": 8, "sweep": 8, "wall": 8})


func test_team_dict_carries_specials_and_numbers_readable() -> void:
	var t := TeamData.make(_entry("KOR"), 0, false)
	assert_str(t["code"]).is_equal("KOR")
	assert_bool((t["specials"] as PackedStringArray).has("comet")).is_true()
	assert_str(t["signature_name"]).is_equal("TIGER COMET")
	assert_int(t["kit"]["pattern"]).is_equal(3)   # diagonal
