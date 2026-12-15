extends GdUnitTestSuite

## 버튼 크기 후보(100/85/80%)에서 역할 글자가 버튼 원 밖으로 잘리지 않는다.
func test_role_labels_fit_all_button_sizes() -> void:
	for s in [1.0, 0.85, 0.8]:
		assert_bool(TouchControls.role_labels_fit(s * TouchControls.SIZE)).override_failure_message("scale %s" % s).is_true()


## SP 버튼: 1번 탭 = 대표 필살기, 2·3번 연속 탭 = 나머지(나라별 목록 순서).
func test_sp_taps_pick_country_specials_signature_first() -> void:
	var t: TouchControls = auto_free(TouchControls.new())
	t.collector = InputCollector.new()
	t.set_specials(PackedStringArray(["comet", "sweep", "wall"]), "sweep")
	assert_array(Array(t.specials)).is_equal(["sweep", "comet", "wall"])
	t._sp_tap()   # 1번 탭 → 창이 지나면 확정
	t._process(TouchControls.TAP_WINDOW + 0.01)
	assert_int(t.collector.make_frame().explicit_chord).is_equal(MatchSim.SLOT_SWEEP)
	t._sp_tap()
	t._process(0.1)
	t._sp_tap()   # 창 안의 두 번째 탭은 이어진다
	t._process(TouchControls.TAP_WINDOW + 0.01)
	assert_int(t.collector.make_frame().explicit_chord).is_equal(MatchSim.SLOT_COMET)
	t._sp_tap()
	t._sp_tap()
	t._sp_tap()   # 마지막 횟수는 기다리지 않고 즉시
	assert_int(t.collector.make_frame().explicit_chord).is_equal(MatchSim.SLOT_WALL)


func test_tap_mask_bounds() -> void:
	var order := PackedStringArray(["ghost", "comet", "wall"])
	assert_int(TouchControls.tap_mask(order, 0)).is_equal(0)
	assert_int(TouchControls.tap_mask(order, 2)).is_equal(MatchSim.SLOT_COMET)
	assert_int(TouchControls.tap_mask(order, 5)).is_equal(MatchSim.SLOT_WALL)
