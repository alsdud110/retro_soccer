# 축구 규칙 시험: 드리블 아웃, 스로인(손), 코너킥, 재개 거리, 페널티킥, 오프사이드, 하프타임, 슛 블록.
extends GdUnitTestSuite


func _full(user_team: int = -1, seed_value: int = 5) -> MatchSim:
	var s := MatchSim.new(Tuning.load_from(), seed_value, user_team, 11)
	s.phase = MatchSim.Phase.PLAY
	return s


func _field(s: MatchSim, team: int, i: int = 0) -> SimPlayer:
	return s.team_players(team, false)[i]


func _types(s: MatchSim) -> Array[String]:
	var out: Array[String] = []
	for e in s.events:
		out.append(str(e["type"]) + (":" + str(e["kind"]) if e.has("kind") else ""))
	return out


func _step_until(s: MatchSim, want: String, limit: int) -> bool:
	for i in limit:
		s.step()
		if _types(s).has(want):
			return true
	return false


# ---------------- 아웃 ----------------

func test_dribbling_over_touchline_gives_throw_in_to_other_team() -> void:
	var s := _full()
	var p := _field(s, 0)
	s._attach(p)
	p.pos = Vector2(0.0, s.W * 0.5 + 0.2)
	p.facing = Vector2(0, 1)
	s._sync_ball_to_holder()
	assert_bool(s._check_out()).is_true()
	assert_str(str(s.restart["kind"])).is_equal("throw_in")
	assert_int(int(s.restart["team"])).is_equal(1)


func test_dribbling_over_goal_line_by_defender_gives_corner() -> void:
	var s := _full()
	var d := _field(s, 1)   # 1팀은 +x 골문을 지킨다
	s._attach(d)
	d.pos = Vector2(s.L * 0.5 + 0.2, 12.0)
	d.facing = Vector2(1, 0)
	s._sync_ball_to_holder()
	assert_bool(s._check_out()).is_true()
	assert_str(str(s.restart["kind"])).is_equal("corner")
	assert_int(int(s.restart["team"])).is_equal(0)


# ---------------- 스로인 ----------------

func test_throw_in_is_thrown_by_hand_from_overhead() -> void:
	var s := _full()
	s._setup_restart("throw_in", 1, Vector2(5.0, s.W * 0.5))
	var taker := s.get_player(int(s.restart["taker"]))
	s.step()
	assert_float(s.ball.pos.z).is_equal_approx(2.1, 0.01)   # 머리 위
	assert_float(taker.facing.y).is_less(0.0)               # 경기장 안쪽을 본다
	assert_bool(_step_until(s, "kick:throw_in", 60 * 8)).is_true()
	assert_str(taker.action).is_equal("throw")
	assert_float(s.ball.pos.z).is_greater(1.5)              # 발이 아니라 손 높이에서 출발
	assert_dict(s.offside_watch).is_empty()                 # 스로인은 오프사이드 없음


func test_user_kick_button_on_throw_in_throws() -> void:
	var s := _full(0)
	s._setup_restart("throw_in", 0, Vector2(-5.0, -s.W * 0.5))
	for i in s.restart_setup + 1:
		s.step()
	var taker := s.holder()
	assert_object(taker).is_not_null()
	s._apply_command(taker, {"kind": "pass", "dir": 0, "hold_ms": 80.0}, true)
	assert_array(_types(s)).contains(["kick:throw_in"])
	assert_array(_types(s)).not_contains(["kick:pass"])


# ---------------- 코너킥·재개 거리 ----------------

func test_corner_puts_four_attackers_in_box_and_ball_is_crossed() -> void:
	var s := _full()
	s._setup_restart("corner", 0, Vector2(s.L * 0.5, s.W * 0.5))
	var in_box := [0, 0]
	for team in 2:
		for q in s.team_players(team, false):
			if s.in_own_box(1, q.pos):
				in_box[team] += 1
	assert_int(in_box[0]).is_greater_equal(4)   # 공격 4명이 박스 안
	assert_int(in_box[1]).is_greater_equal(4)   # 수비도 붙어 있다
	assert_bool(_step_until(s, "kick:corner", 60 * 8)).is_true()
	assert_float(s.ball.vel.z).is_greater(3.0)   # 띄운 크로스


func test_free_kick_opponents_start_beyond_9_15m() -> void:
	var s := _full()
	var spot := Vector2(10.0, 3.0)
	s._setup_restart("free_kick", 0, spot)
	for q in s.team_players(1, false):
		assert_float(q.pos.distance_to(spot)).is_greater_equal(9.15)


func test_throw_in_opponents_only_need_2m() -> void:
	var s := _full()
	assert_float(s.restart_distance("throw_in")).is_equal(2.0)
	assert_float(s.restart_distance("corner")).is_equal(9.15)


# ---------------- 페널티킥 ----------------

func test_foul_in_box_gives_penalty_from_spot() -> void:
	var s := _full()
	var victim := _field(s, 0)
	var by := _field(s, 1)
	victim.pos = Vector2(s.L * 0.5 - 8.0, 2.0)   # 1팀 박스 안
	victim.facing = Vector2(1, 0)
	s._foul(by, victim, Vector2(1, 0))
	assert_array(_types(s)).contains(["penalty"])
	assert_str(str(s.restart["kind"])).is_equal("penalty")
	assert_int(int(s.restart["team"])).is_equal(0)
	var spot: Vector2 = s.restart["pos"]
	assert_vector(spot).is_equal_approx(Vector2(s.L * 0.5 - 11.0, 0.0), Vector2(0.01, 0.01))
	var taker := int(s.restart["taker"])
	for q in s.players:
		if q.is_gk or q.id == taker or q.sent_off:
			continue
		assert_bool(s.in_own_box(1, q.pos)).override_failure_message("박스 안 %d" % q.id).is_false()
	var gk := s.gk_of(1)
	assert_float(absf(gk.pos.x - s.L * 0.5)).is_less(0.5)   # 골라인 위


func test_foul_outside_box_is_free_kick() -> void:
	var s := _full()
	var victim := _field(s, 0)
	victim.pos = Vector2(5.0, 0.0)
	s._foul(_field(s, 1), victim, Vector2(1, 0))
	assert_str(str(s.restart["kind"])).is_equal("free_kick")


# ---------------- 오프사이드 ----------------

func _offside_setup(receiver_x: float) -> Array:
	var s := _full()
	for o in s.team_players(1, false):
		o.pos = Vector2(20.0, o.pos.y)
	s.gk_of(1).pos = Vector2(s.L * 0.5 - 1.0, 0.0)
	var kicker := _field(s, 0, 0)
	var recv := _field(s, 0, 1)
	for q in s.team_players(0, false):
		q.pos = Vector2(-10.0, q.pos.y)
	kicker.pos = Vector2(0.0, 0.0)
	recv.pos = Vector2(receiver_x, 5.0)
	s._attach(kicker)
	s._kick(kicker, "pass", 80.0, (recv.pos - kicker.pos).normalized(), false, false)
	return [s, recv]


func test_receiving_from_offside_position_is_offside() -> void:
	var r := _offside_setup(30.0)
	var s: MatchSim = r[0]
	var recv: SimPlayer = r[1]
	assert_bool((s.offside_watch["ids"] as Array).has(recv.id)).is_true()
	s.events.clear()
	s._attach(recv)
	assert_array(_types(s)).contains(["offside"])
	assert_str(str(s.restart["kind"])).is_equal("free_kick")
	assert_int(int(s.restart["team"])).is_equal(1)


func test_onside_receiver_is_not_offside() -> void:
	var r := _offside_setup(15.0)
	var s: MatchSim = r[0]
	var recv: SimPlayer = r[1]
	s.events.clear()
	s._attach(recv)
	assert_array(_types(s)).not_contains(["offside"])
	assert_object(s.holder()).is_same(recv)


func test_opponent_touch_clears_offside() -> void:
	var r := _offside_setup(30.0)
	var s: MatchSim = r[0]
	var recv: SimPlayer = r[1]
	s._attach(_field(s, 1, 2))   # 수비가 먼저 건드림
	s.events.clear()
	s._attach(recv)
	assert_array(_types(s)).not_contains(["offside"])


# ---------------- 하프타임 ----------------

func test_half_time_swaps_ends_and_other_team_kicks_off() -> void:
	var t := Tuning.load_from()
	t.data["full"]["match_seconds"] = 20
	var s := MatchSim.new(t, 3, -1, 11)
	assert_float(s.attack_sign(0)).is_equal(1.0)
	assert_bool(_step_until(s, "half_time", 60 * 60)).is_true()
	assert_int(s.half).is_equal(2)
	assert_float(s.attack_sign(0)).is_equal(-1.0)
	assert_int(s.kickoff_team).is_equal(1)
	assert_int(s.team_attacking_end(1.0)).is_equal(1)   # 후반엔 1팀이 +x 골문 공격
	var halves := 0
	while not s.ended:
		s.step()
		halves += _types(s).count("half_time")
	assert_int(halves).is_equal(0)   # 하프타임은 한 번


# ---------------- 슛 블록 ----------------

func test_fast_shot_hitting_defender_deflects_instead_of_being_trapped() -> void:
	var s := _full()
	var d := _field(s, 1)
	s.ball.owner_id = -1
	s.ball.pos = Vector3(d.pos.x, d.pos.y, 0.2)
	s.ball.launch(Vector3(22.0, 0.0, 0.0))
	s.ball.last_touch_team = 0
	s._shot_in_flight = true
	for q in s.players:
		if q != d:
			q.pos = Vector2(-40, 0)
	s._contacts()
	assert_array(_types(s)).contains(["block"])
	assert_object(s.holder()).is_null()
	assert_int(s.ball.last_touch_team).is_equal(1)


func test_slow_ball_is_controlled_normally() -> void:
	var s := _full()
	var d := _field(s, 1)
	s.ball.owner_id = -1
	s.ball.pos = Vector3(d.pos.x, d.pos.y, 0.11)
	s.ball.launch(Vector3(6.0, 0.0, 0.0))
	s.ball.last_touch_team = 0
	s._shot_in_flight = true
	for q in s.players:
		if q != d:
			q.pos = Vector2(-40, 0)
	s._contacts()
	assert_object(s.holder()).is_same(d)


# ---------------- AI 패스 실수 ----------------

func _pass_angle_error(from_user: bool, err_deg: float) -> float:
	var s := _full()
	s.ai_pass_error = Vector4(err_deg, 0.0, 0.0, 0.0)
	s.ai_mishit_prob = 0.0
	var worst := 0.0
	for i in 40:
		var p := _field(s, 0)
		var want := Vector2(0.0, 1.0)
		for q in s.players:
			q.pos = Vector2(-40.0 + q.id, 30.0)   # 패스 대상·상대 없음 → 원하는 방향 그대로
		p.pos = Vector2.ZERO
		s._attach(p)
		s._kick(p, "pass", 80.0, want, from_user, false)
		var v := Vector2(s.ball.vel.x, s.ball.vel.y)
		worst = maxf(worst, absf(rad_to_deg(v.angle_to(want))))
	return worst


func test_ai_passes_can_be_off_target_but_user_passes_are_not() -> void:
	var ai_err := _pass_angle_error(false, 8.0)
	assert_float(ai_err).is_greater(1.0)          # AI는 틀린다
	assert_float(ai_err).is_less_equal(8.0 + 0.01)  # 설정한 범위 안에서
	assert_float(_pass_angle_error(true, 8.0)).is_less(0.01)   # 사람 패스는 그대로


func test_ai_match_produces_throw_ins() -> void:
	var outs := 0
	for seed_value in [1, 2]:
		var s := MatchSim.new(Tuning.load_from(), seed_value, -1, 11)
		var guard := 0
		while not s.ended and guard < 60 * 400:
			s.step()
			guard += 1
			for e in s.events:
				if e["type"] == "out" and e["kind"] == "throw_in":
					outs += 1
	assert_int(outs).is_greater_equal(2)
