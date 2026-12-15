# SimClock 시험. 기대값 출처: POC_CORE_SPEC v1.1 §0(틱·ceil 변환), §5(250ms 상한, 프레임당 8틱, 초과분 폐기·기록, 일시 정지, 프레임률 무관).
# M0.1 R3 회귀 시험: 기본 인자 경로(SimClock.new())로 검사한다.
extends GdUnitTestSuite

const DT60: float = 1.0 / 60.0


func _run_frames(c: SimClock, frame_sec: float, count: int) -> void:
	for i in count:
		c.advance(frame_sec)


func test_default_limits_match_spec() -> void:
	var c := SimClock.new()
	assert_float(c.max_frame_delta_ms).is_equal(250.0)
	assert_int(c.max_ticks_per_frame).is_equal(8)
	assert_int(SimClock.TICK_HZ).is_equal(60)


func test_sixty_frames_at_60fps_is_exactly_sixty_ticks() -> void:
	var c := SimClock.new()
	_run_frames(c, DT60, 60)
	assert_int(c.tick).is_equal(60)
	assert_int(c.drop_log.size()).is_equal(0)


func test_100ms_frame_gives_6_ticks_without_drop() -> void:
	var c := SimClock.new()
	assert_int(c.advance(0.100)).is_equal(6)
	assert_int(c.drop_log.size()).is_equal(0)


func test_exactly_8_ticks_frame_has_no_drop() -> void:
	var c := SimClock.new()
	assert_int(c.advance(8.0 / 60.0)).is_equal(8)
	assert_int(c.drop_log.size()).is_equal(0)


func test_9_ticks_frame_processes_8_and_drops_1() -> void:
	var c := SimClock.new()
	assert_int(c.advance(9.0 / 60.0)).is_equal(8)
	assert_int(c.dropped_ticks_total).is_equal(1)
	assert_int(c.drop_log.size()).is_equal(1)
	assert_str(c.drop_log[0]["reason"]).is_equal("frame_cap")


func test_250ms_frame_processes_8_and_drops_7() -> void:
	var c := SimClock.new()
	assert_int(c.advance(0.250)).is_equal(8)
	assert_int(c.dropped_ticks_total).is_equal(7)  # 250ms = 15틱 분량 → 8 진행, 7 폐기
	assert_float(c.drop_log[0]["over_cap_ms"]).is_equal_approx(0.0, 1e-9)


func test_one_second_stall_is_capped_at_250ms_and_logged() -> void:
	var c := SimClock.new()
	assert_int(c.advance(1.0)).is_equal(8)
	assert_int(c.tick).is_equal(8)
	assert_int(c.drop_log.size()).is_equal(1)
	var e: Dictionary = c.drop_log[0]
	assert_float(e["clamped_ms"]).is_equal_approx(250.0, 1e-6)
	assert_float(e["over_cap_ms"]).is_equal_approx(750.0, 1e-6)
	assert_int(e["dropped_ticks"]).is_equal(7)
	# 다음 정상 프레임은 밀린 시간 없이 1틱만 진행한다(빨리감기 없음)
	assert_int(c.advance(DT60)).is_equal(1)


func test_short_positive_frames_accumulate() -> void:
	var c := SimClock.new()
	_run_frames(c, 0.001, 16)  # 16ms < 1틱
	assert_int(c.tick).is_equal(0)
	assert_int(c.advance(0.001)).is_equal(1)  # 17ms ≥ 16.667ms
	assert_int(c.drop_log.size()).is_equal(0)


func test_negative_and_non_finite_delta_are_ignored_and_logged() -> void:
	var c := SimClock.new()
	assert_int(c.advance(-1.0)).is_equal(0)
	assert_int(c.advance(NAN)).is_equal(0)
	assert_int(c.advance(INF)).is_equal(0)
	assert_int(c.tick).is_equal(0)
	assert_int(c.drop_log.size()).is_equal(3)
	assert_str(c.drop_log[0]["reason"]).is_equal("invalid_delta")


func test_paused_clock_does_not_tick_or_accumulate() -> void:
	var c := SimClock.new()
	c.paused = true
	_run_frames(c, DT60, 30)
	assert_int(c.tick).is_equal(0)
	c.paused = false
	assert_int(c.advance(DT60)).is_equal(1)


func test_tick_count_is_independent_of_frame_rate() -> void:
	# 같은 2초를 여러 프레임률로 나눠도 120틱(§5). 모든 프레임이 상한 이하라 폐기 없음.
	for fps in [30, 60, 90, 144]:
		var c := SimClock.new()
		_run_frames(c, 1.0 / fps, 2 * fps)
		assert_int(c.tick).override_failure_message("fps=%d" % fps).is_equal(120)
		assert_int(c.drop_log.size()).is_equal(0)
	var irregular := SimClock.new()
	for rep in 6:
		for d in [0.005, 0.0283, 0.1, 0.0667, 0.13]:  # 합 0.33초, 각 프레임 ≤ 8틱 분량(133.3ms)
			irregular.advance(d)
	irregular.advance(0.02)  # 총 2.0초
	assert_int(irregular.tick).is_equal(120)
	assert_int(irregular.drop_log.size()).is_equal(0)


func test_ms_to_ticks_is_ceil_of_spec_divisor() -> void:
	assert_int(SimClock.ms_to_ticks(0.0)).is_equal(0)
	assert_int(SimClock.ms_to_ticks(-5.0)).is_equal(0)
	assert_int(SimClock.ms_to_ticks(1.0)).is_equal(1)
	assert_int(SimClock.ms_to_ticks(16.667)).is_equal(1)
	assert_int(SimClock.ms_to_ticks(16.668)).is_equal(2)
	assert_int(SimClock.ms_to_ticks(33.334)).is_equal(2)
	assert_int(SimClock.ms_to_ticks(33.335)).is_equal(3)
	assert_int(SimClock.ms_to_ticks(30.0)).is_equal(2)
	assert_int(SimClock.ms_to_ticks(50.0)).is_equal(3)
	assert_int(SimClock.ms_to_ticks(80.0)).is_equal(5)
	assert_int(SimClock.ms_to_ticks(100.0)).is_equal(6)
	assert_int(SimClock.ms_to_ticks(200.0)).is_equal(12)
	assert_int(SimClock.ms_to_ticks(250.0)).is_equal(15)
	assert_int(SimClock.ms_to_ticks(600.0)).is_equal(36)
	assert_int(SimClock.ms_to_ticks(700.0)).is_equal(42)


func test_ticks_to_ms_uses_spec_divisor() -> void:
	assert_float(SimClock.ticks_to_ms(20)).is_equal_approx(333.34, 1e-9)
	assert_float(SimClock.ticks_to_ms(36)).is_equal_approx(600.012, 1e-9)


func test_from_tuning_reads_sim_limits() -> void:
	var c := SimClock.from_tuning(Tuning.load_from())
	assert_float(c.max_frame_delta_ms).is_equal(250.0)
	assert_int(c.max_ticks_per_frame).is_equal(8)
