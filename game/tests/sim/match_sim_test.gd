# 경기 sim 시험: 패스 타깃(§2.5), 골 판정(§2.3), 종료 1회(§3.2), 결정성(§5), AI 대 AI 진행.
extends GdUnitTestSuite


func _sim(seed_value: int = 7, user_team: int = -1) -> MatchSim:
	return MatchSim.new(Tuning.load_from(), seed_value, user_team)


func test_pass_target_prefers_nearest_in_cone() -> void:
	var s := _sim()
	var me := s.players[1]
	me.pos = Vector2.ZERO
	s.players[2].pos = Vector2(10, 2)
	s.players[2].sent_off = false
	var far := s.players[2]
	assert_object(s.pass_target(me, Vector2.RIGHT)).is_same(far)
	far.pos = Vector2(-10, 0)  # 후방 → 후보 없음
	assert_object(s.pass_target(me, Vector2.RIGHT)).is_null()


func test_goal_counts_when_whole_ball_crosses_inside_frame() -> void:
	var s := _sim()
	s.phase = MatchSim.Phase.PLAY
	s.ball.state = Ball.State.ROLL
	s.ball.owner_id = -1
	s.ball.pos = Vector3(s.L * 0.5 - 1.0, 0.5, 0.11)
	s.ball.vel = Vector3(15, 0, 0)
	s.ball.last_touch_team = 0
	for p in s.players:
		p.pos = Vector2(0, 15)  # 방해 없음
	for i in 30:
		s.step()
	assert_int(s.score[0]).is_equal(1)


func test_ball_wide_of_post_is_goal_kick_not_goal() -> void:
	var s := _sim()
	s.phase = MatchSim.Phase.PLAY
	s.ball.state = Ball.State.ROLL
	s.ball.owner_id = -1
	s.ball.pos = Vector3(s.L * 0.5 - 1.0, 6.0, 0.11)
	s.ball.vel = Vector3(15, 0, 0)
	s.ball.last_touch_team = 0
	for p in s.players:
		p.pos = Vector2(0, 15)
	for i in 30:
		s.step()
	assert_int(s.score[0]).is_equal(0)
	assert_str(str(s.restart.get("kind", ""))).is_equal("goal_kick")


func test_ai_match_ends_exactly_once_and_is_deterministic() -> void:
	var t := Tuning.load_from()
	t.data["match"]["match_seconds"] = 30
	t.data["match"]["extra_seconds"] = 10
	var a := MatchSim.new(t, 99, -1)
	var b := MatchSim.new(t, 99, -1)
	var guard := 0
	while not a.ended and guard < 60 * 120:
		a.step()
		b.step()
		guard += 1
	assert_bool(a.ended).is_true()
	assert_int(a.state_hash()).is_equal(b.state_hash())
	var ends := 0
	for e in a.event_log:
		if e["type"] == "match_end":
			ends += 1
	assert_int(ends).is_equal(1)
	assert_str(a.end_reason).is_not_empty()
	var kicks: int = a.stats["kicks"]
	assert_int(kicks).is_greater(5)
	# 종료 뒤 진행 없음
	var tk := a.tick
	a.step()
	assert_int(a.tick).is_equal(tk)


func test_user_shot_from_close_range_goes_toward_goal() -> void:
	var s := _sim(3, 0)
	for i in 100:
		s.step(InputFrame.make())
	assert_int(s.phase).is_equal(MatchSim.Phase.PLAY)
	var me := s.controlled()
	assert_object(me).is_not_null()
	# 소유 확인 후 A 탭
	if s.holder() != me:
		s._attach(me)
	s.step(InputFrame.make(1, InputFrame.A, InputFrame.A))
	for i in 4:
		s.step(InputFrame.make(1))
	assert_bool(s.ball.is_loose()).is_true()
	assert_float(s.ball.vel.x).is_greater(10.0)


func test_comet_special_fires_after_windup() -> void:
	var s := _sim(5, 0)
	for i in 100:
		s.step(InputFrame.make())
	var me := s.controlled()
	if s.holder() != me:
		s._attach(me)
	var f := InputFrame.make(1)
	f.explicit_chord = MatchSim.SLOT_COMET
	s.step(f)
	assert_str(me.action).is_equal("comet")
	for i in 20:
		s.step(InputFrame.make(1))
	assert_str(s.ball.special_kind).is_equal("comet")


func test_full_11v11_ai_match_completes_with_shape() -> void:
	var t := Tuning.load_from()
	t.data["full"]["match_seconds"] = 40
	var a := MatchSim.new(t, 11, -1, 11)
	var b := MatchSim.new(t, 11, -1, 11)
	assert_int(a.players.size()).is_equal(22)
	assert_float(a.L).is_equal(105.0)
	var guard := 0
	var out_of_bounds := 0
	while not a.ended and guard < 60 * 200:
		a.step()
		b.step()
		guard += 1
		if guard % 60 == 0:
			for p in a.players:
				if absf(p.pos.x) > a.L * 0.5 + 2.1 or absf(p.pos.y) > a.W * 0.5 + 1.6:
					out_of_bounds += 1
	assert_bool(a.ended).is_true()
	assert_int(a.state_hash()).is_equal(b.state_hash())
	assert_int(out_of_bounds).is_equal(0)
	var ends := 0
	for e in a.event_log:
		if e["type"] == "match_end":
			ends += 1
	assert_int(ends).is_equal(1)
	assert_int(int(a.stats["kicks"])).is_greater(10)


func test_full_mode_kickoff_teams_in_own_half() -> void:
	var s := MatchSim.new(Tuning.load_from(), 2, 0, 11)
	for i in 60:
		s.step(InputFrame.make())
	for p in s.players:
		if p.team == 0:
			assert_float(p.pos.x).is_less_equal(1.0)
		else:
			assert_float(p.pos.x).is_greater_equal(-1.0)
	assert_object(s.controlled()).is_not_null()
	assert_int(s.controlled().team).is_equal(0)


func test_players_do_not_stack() -> void:
	var s := MatchSim.new(Tuning.load_from(), 5, -1, 11)
	for i in 60 * 30:
		s.step()
	var close := 0
	for i in s.players.size():
		for j in range(i + 1, s.players.size()):
			if s.players[i].pos.distance_to(s.players[j].pos) < 0.5:
				close += 1
	assert_int(close).is_less_equal(1)
