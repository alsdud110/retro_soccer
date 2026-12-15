# 명령 판정기 시험. 기대값: POC_CORE_SPEC v1.1 §1.8 I01~I27(W = 3틱).
extends GdUnitTestSuite

const A := InputFrame.A
const B := InputFrame.B
const C := InputFrame.C
const RIGHT := 1
const UPRIGHT := 2


## events: 틱 → {p: 누름, r: 뗌, dir, cancel, chord, lose(소유권 상실 → cancel_all)}
func _run(events: Dictionary, owned: bool, ticks: int = 60, default_dir: int = RIGHT, in_flight: bool = true) -> Array[Dictionary]:
	var rec := CommandRecognizer.new()
	var out: Array[Dictionary] = []
	var down := 0
	var own := owned
	for t in ticks:
		var e: Dictionary = events.get(t, {})
		if e.get("lose", false):
			own = false
			rec.cancel_all(down)
		var f := InputFrame.new()
		f.dir = int(e.get("dir", default_dir))
		f.pressed = int(e.get("p", 0))
		f.released = int(e.get("r", 0))
		down = (down | f.pressed) & ~(f.released & ~f.pressed)
		if f.pressed & f.released:
			down &= ~(f.pressed & f.released)
		f.down = down
		f.canceled = bool(e.get("cancel", false))
		f.explicit_chord = int(e.get("chord", 0))
		out.append_array(rec.step(t, f, own, in_flight))
	return out


func _kinds(cmds: Array[Dictionary]) -> Array:
	var k: Array = []
	for c in cmds:
		k.append("%s@%d" % [c["kind"], c["tick"]])
	return k


func test_i01_short_tap_fires_shot_at_window_end() -> void:
	var c := _run({0: {"p": A}, 1: {"r": A}}, true)
	assert_array(_kinds(c)).is_equal(["shoot@3"])
	assert_float(c[0]["hold_ms"]).is_equal(80.0)


func test_i02_same_tick_press_release() -> void:
	assert_array(_kinds(_run({0: {"p": A, "r": A}}, true))).is_equal(["shoot@3"])


func test_i03_rolling_ab_is_combo() -> void:
	var c := _run({0: {"p": A}, 1: {"r": A}, 2: {"p": B}, 4: {"r": B}}, true)
	assert_array(_kinds(c)).is_equal(["special@3"])
	assert_int(c[0]["mask"]).is_equal(A | B)


func test_i04_hold_a_add_b() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 1: {"p": B}, 20: {"r": A | B}}, true))).is_equal(["special@3"])


func test_i05_abc_resolves_early() -> void:
	var c := _run({0: {"p": A}, 1: {"p": B}, 2: {"p": C}}, true)
	assert_array(_kinds(c)).is_equal(["special@2"])
	assert_int(c[0]["mask"]).is_equal(7)


func test_i06_c_after_window_ignored() -> void:
	var c := _run({0: {"p": A}, 1: {"p": B}, 3: {"p": C}, 10: {"r": A | B | C}}, true)
	assert_array(_kinds(c)).is_equal(["special@3"])
	assert_int(c[0]["mask"]).is_equal(A | B)


func test_i07_all_abc_permutations() -> void:
	for perm in [[A, B, C], [A, C, B], [B, A, C], [B, C, A], [C, A, B], [C, B, A]]:
		var c := _run({0: {"p": perm[0]}, 1: {"p": perm[1]}, 2: {"p": perm[2]}}, true)
		assert_array(_kinds(c)).is_equal(["special@2"])


func test_i08_double_b_pass_with_onetwo() -> void:
	var c := _run({0: {"p": B}, 1: {"r": B}, 2: {"p": B}, 3: {"r": B}}, true)
	assert_array(_kinds(c)).is_equal(["pass@3"])
	assert_bool(c[0]["onetwo"]).is_true()


func test_i09_double_b_neutral_lifts() -> void:
	var c := _run({0: {"p": B, "dir": 0}, 1: {"r": B, "dir": 0}, 2: {"p": B, "dir": 0}, 3: {"r": B, "dir": 0}}, true, 60, 0)
	assert_array(_kinds(c)).is_equal(["lift@3"])


func test_i10_double_a_single_shot() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 1: {"r": A}, 2: {"p": A}, 3: {"r": A}}, true))).is_equal(["shoot@3"])


func test_i11_b_after_pass_inside_onetwo_window() -> void:
	assert_array(_kinds(_run({0: {"p": B}, 1: {"r": B}, 8: {"p": B}, 9: {"r": B}}, true))).is_equal(["pass@3", "onetwo@8"])


func test_i13_independent_buttons_after_window() -> void:
	assert_array(_kinds(_run({0: {"p": C}, 1: {"r": C}, 4: {"p": B}, 5: {"r": B}}, false))).is_equal(["switch@3", "shoulder@7"])


func test_i14_boundary_w_minus_1() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 1: {"r": A}, 2: {"p": B}}, true))).is_equal(["special@3"])


func test_i15_boundary_w() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 1: {"r": A}, 3: {"p": B}}, true))).is_equal(["shoot@3"])


func test_i16_boundary_w_plus_1() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 1: {"r": A}, 4: {"p": B}}, true))).is_equal(["shoot@3"])


func test_i17_possession_lost_during_hold() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 11: {"lose": true}, 20: {"r": A}}, true))).is_empty()


func test_i18_possession_lost_inside_window() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 2: {"lose": true, "p": B}}, true))).is_empty()


func test_i20_touch_cancel() -> void:
	assert_array(_kinds(_run({0: {"p": A}, 2: {"cancel": true}}, true))).is_empty()


func test_i21_hold_max_auto_fire() -> void:
	var c := _run({0: {"p": A}, 50: {"r": A}}, true)
	assert_array(_kinds(c)).is_equal(["shoot@36"])
	assert_float(c[0]["hold_ms"]).is_equal_approx(600.0, 0.02)


func test_i22_long_hold_normal_release() -> void:
	var c := _run({0: {"p": A}, 20: {"r": A}}, true)
	assert_array(_kinds(c)).is_equal(["shoot@20"])
	assert_float(c[0]["hold_ms"]).is_equal_approx(333.34, 0.01)


func test_i23_direction_fixed_at_release() -> void:
	var c := _run({0: {"p": A, "dir": RIGHT}, 1: {"r": A, "dir": UPRIGHT}, 3: {"dir": 3}}, true)
	assert_int(c[0]["dir"]).is_equal(UPRIGHT)


func test_i24_explicit_chord_replaces_window() -> void:
	var c := _run({4: {"p": A}, 5: {"chord": A | B}}, true)
	assert_array(_kinds(c)).is_equal(["special@5"])


func test_i25_empty_slot_combo_is_still_single_special_command() -> void:
	var c := _run({0: {"p": A}, 1: {"p": C}}, true)
	assert_array(_kinds(c)).is_equal(["special@3"])
	assert_int(c[0]["mask"]).is_equal(A | C)


func test_i26_non_owned_tap_slides() -> void:
	assert_array(_kinds(_run({0: {"p": A, "r": A}}, false))).is_equal(["slide@3"])
