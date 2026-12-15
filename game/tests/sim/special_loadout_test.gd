# 국가별 필살기 조합(허용 목록) 및 조별리그 무승부(연장 없음) 시험.
extends GdUnitTestSuite


func _ready_sim(allowed0: PackedStringArray) -> MatchSim:
	var s := MatchSim.new(Tuning.load_from(), 5, 0)
	s.allowed_specials[0] = allowed0
	for i in 100:
		s.step(InputFrame.make())
	var me := s.controlled()
	if s.holder() != me:
		s._attach(me)
	return s


func _fire_comet(s: MatchSim) -> Array[String]:
	var f := InputFrame.make(1)
	f.explicit_chord = MatchSim.SLOT_COMET
	s.step(f)
	var types: Array[String] = []
	for e in s.events:
		types.append(str(e["type"]))
	return types


func test_allowed_special_fires() -> void:
	var s := _ready_sim(PackedStringArray(["comet", "ghost", "wall"]))
	var types := _fire_comet(s)
	assert_array(types).contains(["special"])
	assert_str(s.controlled().action).is_equal("comet")
	assert_int(int(s.stats["specials"][0])).is_equal(1)


func test_special_outside_loadout_is_blocked() -> void:
	var s := _ready_sim(PackedStringArray(["ghost", "sweep", "wall"]))
	var types := _fire_comet(s)
	assert_array(types).contains(["special_blocked"])
	assert_array(types).not_contains(["special"])
	assert_str(s.controlled().action).is_not_equal("comet")
	assert_int(int(s.stats["specials"][0])).is_equal(0)


func test_ai_never_uses_special_outside_loadout() -> void:
	var t := Tuning.load_from()
	t.data["full"]["match_seconds"] = 60
	var s := MatchSim.new(t, 3, -1, 11)
	s.ai_special_prob = 1.0   # 기회마다 시도
	s.allowed_specials[0] = PackedStringArray(["comet", "ghost"])   # 수비형(sweep·wall) 금지
	var used: Array[String] = []
	var guard := 0
	while not s.ended and guard < 60 * 150:
		s.step()
		guard += 1
		for e in s.events:
			if e["type"] == "special" and int(e["team"]) == 0:
				used.append(str(e["name"]))
	assert_int(used.size()).override_failure_message("이 시드에서 0번 팀은 필살기를 써야 시험이 의미 있다").is_greater(0)
	for n in used:
		assert_bool(n == "comet" or n == "ghost").override_failure_message("허용 밖 " + n).is_true()


func test_group_stage_draw_ends_without_extra_time() -> void:
	var s := MatchSim.new(Tuning.load_from(), 9, -1)
	s.extra_time_enabled = false
	s.score = [1, 1]
	s.in_losstime = true
	s.losstime_until = s.tick
	s._clock_tick()
	assert_bool(s.ended).is_true()
	assert_str(s.end_reason).is_equal("REGULATION")
	assert_bool(s.in_extra).is_false()


func test_knockout_draw_goes_to_extra_time() -> void:
	var s := MatchSim.new(Tuning.load_from(), 9, -1)
	s.score = [1, 1]
	s.in_losstime = true
	s.losstime_until = s.tick
	s._clock_tick()
	assert_bool(s.ended).is_false()
	assert_bool(s.in_extra).is_true()
