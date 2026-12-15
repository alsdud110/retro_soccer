extends GdUnitTestSuite

## 버튼 크기 후보(100/85/80%)에서 역할 글자가 버튼 원 밖으로 잘리지 않는다.
func test_role_labels_fit_all_button_sizes() -> void:
	for s in [1.0, 0.85, 0.8]:
		assert_bool(TouchControls.role_labels_fit(s)).override_failure_message("scale %s" % s).is_true()
