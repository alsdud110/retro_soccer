# M0: tuning.json이 명세 v1.1 시험값을 담고 있는지 확인한다(기대값 출처: POC_CORE_SPEC §1.2, §2.2.1, §2.4).
extends GdUnitTestSuite


func test_loads_default_file() -> void:
	var t := Tuning.load_from()
	assert_bool(t.is_ok()).is_true()


func test_spec_values() -> void:
	var t := Tuning.load_from()
	assert_int(t.get_int("input.combo_window_ms")).is_equal(50)
	assert_int(t.get_int("input.hold_min_ms")).is_equal(80)
	assert_int(t.get_int("input.hold_max_ms")).is_equal(600)
	assert_bool(t.get_value("input.combo_requires_overlap")).is_false()
	assert_float(t.get_value("ball.restitution")).is_equal_approx(0.55, 1e-9)
	assert_float(t.get_value("ball.roll_threshold")).is_equal_approx(0.8, 1e-9)
	assert_float(t.get_value("ball.lift_threshold")).is_equal_approx(0.1, 1e-9)
	assert_float(t.get_value("kick.shoot.speed")).is_equal_approx(24.0, 1e-9)
	assert_bool(t.get_value("ui.show_charge_meter")).is_false()
	assert_int(t.get_int("sim.max_frame_delta_ms")).is_equal(250)  # spec §5
	assert_int(t.get_int("sim.max_ticks_per_frame")).is_equal(8)  # spec §5
	assert_bool(t.is_ok()).is_true()


func test_missing_key_reports_error() -> void:
	var t := Tuning.load_from()
	assert_int(t.get_int("ball.nope", -1)).is_equal(-1)
	assert_bool(t.is_ok()).is_false()


func test_missing_file_reports_error() -> void:
	var t := Tuning.load_from("res://config/does_not_exist.json")
	assert_bool(t.is_ok()).is_false()


func test_non_integer_is_rejected_by_get_int() -> void:
	var t := Tuning.load_from()
	assert_int(t.get_int("ball.restitution", -7)).is_equal(-7)
	assert_bool(t.is_ok()).is_false()
