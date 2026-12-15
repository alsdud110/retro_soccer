# 토너먼트 시험: 조 편성, 순위 계산·동률 처리, 16강 대진, 전체 진행, 승부차기, 저장·복원, 결정성.
extends GdUnitTestSuite

const TMP := "user://test_tournament.json"


func _codes() -> Array[String]:
	var out: Array[String] = []
	for e in TeamData.load_all():
		out.append(str(e["code"]))
	return out


func _new(seed_value: int = 11) -> Tournament:
	return Tournament.create(_codes(), "KOR", seed_value)


func _members(t: Tournament, g: String) -> Array[String]:
	var out: Array[String] = []
	for c in _codes():
		if t.group_of(c) == g:
			out.append(c)
	return out


func _order(rows: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for r in rows:
		out.append(str(r["code"]))
	return out


func _json(t: Tournament) -> String:
	return JSON.stringify(t.to_dict())


func after_test() -> void:
	Tournament.delete_save(TMP)
	Tournament.delete_save(TMP + ".tmp")


func test_groups_are_8_by_4_unique_with_user() -> void:
	var t := _new()
	assert_int(_codes().size()).is_equal(32)
	assert_array(t.groups()).is_equal(["A", "B", "C", "D", "E", "F", "G", "H"])
	var seen := {}
	for g in t.groups():
		var m := _members(t, g)
		assert_int(m.size()).is_equal(4)
		for c in m:
			seen[c] = true
	assert_int(seen.size()).is_equal(32)
	assert_str(t.group_of("KOR")).is_not_empty()
	assert_str(t.stage()).is_equal("GROUP")
	assert_str(t.stage_label()).is_equal("GROUP STAGE · MATCHDAY 1")
	var nm := t.next_user_match()
	assert_bool(bool(nm["knockout"])).is_false()
	assert_str(t.group_of(str(nm["opp"]))).is_equal(t.group_of("KOR"))


func test_standings_points_gd_gf_and_head_to_head() -> void:
	var t := _new()
	var g := _members(t, "A")
	t._set_result(g[0], g[1], 2, 0)
	t._set_result(g[2], g[3], 1, 1)
	t._set_result(g[0], g[2], 0, 1, 2)
	t._set_result(g[1], g[3], 3, 0, 2)
	t._set_result(g[0], g[3], 1, 0, 3)
	t._set_result(g[1], g[2], 0, 0, 3)
	var rows := t.standings("A")
	assert_array(_order(rows)).is_equal([g[0], g[2], g[1], g[3]])  # 6·5·4·1점
	assert_dict(rows[0]).is_equal({"code": g[0], "p": 3, "w": 2, "d": 0, "l": 1, "gf": 3, "ga": 1, "gd": 2, "pts": 6})
	assert_dict(rows[3]).is_equal({"code": g[3], "p": 3, "w": 0, "d": 1, "l": 2, "gf": 1, "ga": 5, "gd": -4, "pts": 1})
	assert_int(t.group_results("A").size()).is_equal(6)

	# 모두 4점: 득실(b3 +1, b2 -1), b0·b1은 득실·득점까지 같아 맞대결(b0 1-0 승)로 가른다
	var b := _members(t, "B")
	t._set_result(b[0], b[1], 1, 0)
	t._set_result(b[0], b[2], 0, 1)
	t._set_result(b[0], b[3], 0, 0)
	t._set_result(b[1], b[3], 1, 0)
	t._set_result(b[1], b[2], 0, 0)
	t._set_result(b[3], b[2], 2, 0)
	assert_array(_order(t.standings("B"))).is_equal([b[3], b[0], b[1], b[2]])
	# b0·b1 역할을 바꾸면 맞대결 승자 b1이 위
	var t2 := _new()
	t2._set_result(b[1], b[0], 1, 0)
	t2._set_result(b[1], b[2], 0, 1)
	t2._set_result(b[1], b[3], 0, 0)
	t2._set_result(b[0], b[3], 1, 0)
	t2._set_result(b[0], b[2], 0, 0)
	t2._set_result(b[3], b[2], 2, 0)
	assert_array(_order(t2.standings("B"))).is_equal([b[3], b[1], b[0], b[2]])

	# 승점·득실 같으면 득점: c0(5점 +2, 4득) > c1(5점 +2, 3득), c3(2점 -2, 1득) > c2(2점 -2, 0득)
	var c := _members(t, "C")
	t._set_result(c[0], c[3], 3, 1)
	t._set_result(c[1], c[2], 2, 0)
	t._set_result(c[0], c[1], 1, 1)
	t._set_result(c[2], c[3], 0, 0)
	t._set_result(c[0], c[2], 0, 0)
	t._set_result(c[1], c[3], 0, 0)
	assert_array(_order(t.standings("C"))).is_equal([c[0], c[1], c[3], c[2]])


func test_group_winners_and_runners_up_paired_in_r16() -> void:
	var t := _new(5)
	for i in 3:
		t.record_user_result(3, 0)
	assert_str(t.stage()).is_equal("R16")
	assert_str(t.stage_label()).is_equal("ROUND OF 16")
	var pairs := [["A", "B"], ["C", "D"], ["E", "F"], ["G", "H"], ["B", "A"], ["D", "C"], ["F", "E"], ["H", "G"]]
	var r16: Array = t.bracket()[0]
	assert_int(r16.size()).is_equal(8)
	for i in 8:
		var p: Array = pairs[i]
		assert_str(str(r16[i]["a"])).is_equal(str(t.standings(str(p[0]))[0]["code"]))
		assert_str(str(r16[i]["b"])).is_equal(str(t.standings(str(p[1]))[1]["code"]))
		assert_int(int(r16[i]["ga"])).is_equal(-1)
	for g in t.groups():
		assert_int(t.group_results(g).size()).is_equal(6)
	assert_str(t.standings(t.group_of("KOR"))[0]["code"]).is_equal("KOR")
	assert_bool(bool(t.next_user_match()["knockout"])).is_true()


func test_user_loses_everything_eliminated_but_champion_known() -> void:
	var t := _new(3)
	for i in 3:
		assert_str(t.stage()).is_equal("GROUP")
		t.record_user_result(0, 1)
	assert_str(t.stage()).is_equal("ELIMINATED")
	assert_dict(t.next_user_match()).is_empty()
	assert_int(t.user_record().size()).is_equal(3)
	var champ := t.champion()
	assert_str(champ).is_not_empty()
	assert_str(champ).is_not_equal("KOR")
	var br := t.bracket()
	assert_str(str(br[3][0]["winner"])).is_equal(champ)
	for rnd: Array in br:
		for m: Dictionary in rnd:
			assert_str(str(m["winner"])).is_not_empty()
	assert_dict(t.record_user_result(1, 0)).is_equal({"pk": []})  # 끝난 뒤 무시
	assert_int(t.user_record().size()).is_equal(3)


func test_user_wins_everything_becomes_champion_in_7() -> void:
	var t := _new(9)
	var expect: Array[String] = ["GROUP", "GROUP", "GROUP", "R16", "QF", "SF", "FINAL"]
	for st in expect:
		assert_str(t.stage()).is_equal(st)
		t.record_user_result(2, 1)
	assert_str(t.stage()).is_equal("CHAMPION")
	assert_str(t.champion()).is_equal("KOR")
	var rec := t.user_record()
	assert_int(rec.size()).is_equal(7)
	for i in 7:
		assert_str(str(rec[i]["stage"])).is_equal(expect[i])
		assert_int(int(rec[i]["gf"])).is_equal(2)


func test_knockout_draw_decided_by_penalties() -> void:
	var t := _new(21)
	for i in 3:
		t.record_user_result(1, 0)
	var opp := str(t.next_user_match()["opp"])
	var res := t.record_user_result(1, 1)
	var pk: Array = res["pk"]
	assert_int(pk.size()).is_equal(2)
	assert_int(int(pk[0])).is_not_equal(int(pk[1]))
	var rec := t.user_record()
	assert_array(rec[3]["pk"]).is_equal(pk)
	assert_str(str(rec[3]["opp"])).is_equal(opp)
	assert_str(t.stage()).is_equal("QF" if int(pk[0]) > int(pk[1]) else "ELIMINATED")
	# 모든 무승부 경기: 승자의 승부차기 점수가 더 높고, 5번 안에서 뒤집을 수 없는 점수
	var t2 := _new(4)
	for i in 3:
		t2.record_user_result(0, 3)
	var draws := 0
	for rnd: Array in t2.bracket() + t.bracket():
		for m: Dictionary in rnd:
			if int(m["ga"]) >= 0 and int(m["ga"]) == int(m["gb"]):
				draws += 1
				var p: Array = m["pk"]
				var win_a := str(m["winner"]) == str(m["a"])
				assert_int(int(p[0] if win_a else p[1])).is_greater(int(p[1] if win_a else p[0]))
				assert_int(maxi(int(p[0]), int(p[1]))).is_less_equal(15)
			elif int(m["ga"]) >= 0:
				assert_array(m["pk"]).is_empty()
	assert_int(draws).is_greater(0)


func test_save_restore_continues_identically() -> void:
	var t := _new(77)
	t.record_user_result(2, 2)
	t.record_user_result(0, 1)
	assert_bool(t.save(TMP)).is_true()
	assert_bool(Tournament.has_save(TMP)).is_true()
	assert_bool(FileAccess.file_exists(TMP + ".tmp")).is_false()
	var r := Tournament.load_saved(TMP)
	assert_object(r).is_not_null()
	assert_str(_json(r)).is_equal(_json(t))
	assert_str(r.stage_label()).is_equal("GROUP STAGE · MATCHDAY 3")
	for i in 6:
		t.record_user_result(1, 1)
		r.record_user_result(1, 1)
	assert_str(_json(r)).is_equal(_json(t))
	assert_str(r.champion()).is_equal(t.champion())
	assert_str(r.champion()).is_not_empty()
	Tournament.delete_save(TMP)
	assert_bool(Tournament.has_save(TMP)).is_false()


func test_corrupt_or_unknown_version_save_returns_null() -> void:
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string("{bad")
	f.close()
	assert_object(Tournament.load_saved(TMP)).is_null()
	var d := _new().to_dict()
	d["v"] = 2
	f = FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	assert_object(Tournament.load_saved(TMP)).is_null()
	assert_object(Tournament.load_saved("user://no_such_tournament.json")).is_null()
	assert_object(Tournament.from_dict({})).is_null()
	var dup := _new().to_dict()
	var codes: Array = dup["codes"]
	codes[1] = codes[0]
	assert_object(Tournament.from_dict(dup)).is_null()
	var no_user := _new().to_dict()
	no_user["user"] = "XXX"
	assert_object(Tournament.from_dict(no_user)).is_null()


func test_same_seed_and_inputs_are_deterministic() -> void:
	var a := _new(123)
	var b := _new(123)
	assert_str(_json(a)).is_equal(_json(b))
	for i in 7:
		a.record_user_result(i % 3, 1)
		b.record_user_result(i % 3, 1)
	assert_str(_json(a)).is_equal(_json(b))
	assert_str(_json(_new(124))).is_not_equal(_json(_new(123)))
