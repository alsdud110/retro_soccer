# M0 정상 시험: SimClock 고정 틱.
extends GdUnitTestSuite


func test_one_second_is_sixty_ticks() -> void:
	var c := SimClock.new()
	for i in 60:
		c.advance(1.0 / 60.0)
	assert_int(c.tick).is_between(59, 60)


func test_large_frame_is_capped() -> void:
	var c := SimClock.new()
	var steps := c.advance(1.0, 4)
	assert_int(steps).is_equal(4)
	assert_int(c.tick).is_equal(4)


func test_negative_delta_is_ignored() -> void:
	var c := SimClock.new()
	assert_int(c.advance(-1.0)).is_equal(0)


func test_ms_to_ticks() -> void:
	var c := SimClock.new()
	assert_int(c.ms_to_ticks(50.0)).is_equal(3)
	assert_int(c.ms_to_ticks(600.0)).is_equal(36)
	assert_int(c.ms_to_ticks(250.0)).is_equal(15)
