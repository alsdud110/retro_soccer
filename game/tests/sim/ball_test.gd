# 볼 비행·구름 시험. 기대값: POC_CORE_SPEC v1.1 §2.8 P1~P8(해석식). 공통: air_drag 0, 골대 없음.
extends GdUnitTestSuite

const DT: float = 1.0 / 60.0


func _ball(p: Vector3, v: Vector3) -> Ball:
	var b := Ball.new()
	b.air_drag = 0.0
	b.pos = p
	b.state = Ball.State.AIR if p.z > b.r + 1e-9 or v.z > 0.0 else Ball.State.ROLL
	b.vel = v
	return b


func _run(b: Ball, ticks: int) -> void:
	for i in ticks:
		b.step(DT)


# spec: P1 / S12
func test_p1_parabola_apex_stays_air() -> void:
	var th := deg_to_rad(22.0)
	var b := _ball(Vector3(0, 0, 0.11), Vector3(24.0 * cos(th), 0, 24.0 * sin(th)))
	_run(b, 54)
	assert_int(b.state).is_equal(Ball.State.AIR)
	assert_float(b.pos.z).is_equal_approx(4.228, 0.02)
	assert_float(b.vel.z).is_equal_approx(0.161, 0.01)
	assert_float(b.pos.x).is_equal_approx(20.027, 0.02)
	b.step(DT)
	assert_int(b.state).is_equal(Ball.State.AIR)


# spec: P2
func test_p2_zero_vz_in_air_stays_air() -> void:
	var b := _ball(Vector3(0, 0, 3.0), Vector3(10, 0, 0))
	b.step(DT)
	assert_int(b.state).is_equal(Ball.State.AIR)
	assert_float(b.pos.z).is_equal_approx(2.99864, 1e-4)
	assert_float(b.pos.x).is_equal_approx(0.1667, 1e-4)


func _first_bounce_tick(b: Ball, max_ticks: int) -> int:
	for i in max_ticks:
		b.step(DT)
		for e in b.events:
			if e["type"] in ["bounce", "roll"]:
				return i + 1
	return -1


# spec: P3
func test_p3_normal_landing_bounces() -> void:
	var b := _ball(Vector3(0, 0, 0.11), Vector3(15, 0, 5))
	var k := _first_bounce_tick(b, 200)
	assert_int(k).is_equal(int(ceil(1.0194 / DT)))
	assert_int(b.state).is_equal(Ball.State.AIR)
	assert_float(b.vel.x).is_equal_approx(12.75, 0.01)
	# 접촉 뒤 남은 시간만큼 진행했으므로 vz는 2.75 − g·(남은 시간)
	var rem: float = k * DT - 1.0194
	assert_float(b.vel.z).is_equal_approx(2.75 - 9.81 * rem, 0.02)


# spec: P4
func test_p4_fast_landing_bounces() -> void:
	var b := _ball(Vector3(0, 0, 0.11), Vector3(30, 0, 15))
	var k := _first_bounce_tick(b, 400)
	assert_int(k).is_equal(int(ceil(3.0581 / DT)))
	assert_int(b.state).is_equal(Ball.State.AIR)
	assert_float(b.vel.x).is_equal_approx(25.5, 0.01)


# spec: P5
func test_p5_slow_landing_rolls_and_stops() -> void:
	var b := _ball(Vector3(0, 0, 0.15), Vector3(5, 0, 0))
	var k := _first_bounce_tick(b, 30)
	assert_int(k).is_equal(int(ceil(0.0903 / DT)))
	assert_int(b.state).is_equal(Ball.State.ROLL)
	_run(b, 300)
	assert_int(b.state).is_equal(Ball.State.ROLL)
	assert_float(b.vel.length()).is_equal(0.0)
	assert_float(b.pos.x).is_equal_approx(3.462, 0.02)


# spec: P6
func test_p6_rolling_ball_relaunch() -> void:
	var b := _ball(Vector3(0, 0, 0.11), Vector3(4, 0, 0))
	b.state = Ball.State.ROLL
	b.launch(Vector3(0, 10, 6))
	b.step(DT)
	assert_int(b.state).is_equal(Ball.State.AIR)
	assert_float(b.vel.z).is_equal_approx(5.837, 0.01)
	var b2 := _ball(Vector3(0, 0, 0.11), Vector3(4, 0, 0))
	b2.state = Ball.State.ROLL
	b2.launch(Vector3(0, 10, 0.05))
	b2.step(DT)
	assert_int(b2.state).is_equal(Ball.State.ROLL)


# spec: P7
func test_p7_fast_ground_hit_within_tick() -> void:
	var b := _ball(Vector3(0, 0, 0.5), Vector3(34, 0, -20))
	b.max_substeps = 12
	var k := _first_bounce_tick(b, 5)
	assert_int(k).is_equal(2)
	assert_int(b.state).is_equal(Ball.State.AIR)
	assert_float(b.vel.x).is_equal_approx(28.9, 0.01)


# spec: P8 (시드 고정 무작위 관통 방지)
func test_p8_no_ground_penetration_random() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var bad := 0
	for i in 600:
		var sp := rng.randf_range(0.0, 40.0)
		var ang := deg_to_rad(rng.randf_range(-60.0, 80.0))
		var az := rng.randf_range(0.0, TAU)
		var z := rng.randf_range(0.11, 3.0)
		var b := _ball(Vector3(0, 0, z), Vector3(sp * cos(ang) * cos(az), sp * cos(ang) * sin(az), sp * sin(ang)))
		for t in 300:
			b.step(DT)
			if b.pos.z < b.r - 1e-6:
				bad += 1
				break
			if b.state == Ball.State.ROLL and (absf(b.pos.z - b.r) > 1e-6 or b.vel.z != 0.0):  # Vector3는 float32
				bad += 1
				break
	assert_int(bad).is_equal(0)


func test_post_reflects_ball() -> void:
	var b := _ball(Vector3(-1, 0, 1.0), Vector3(20, 0, 0))
	b.g = 0.0
	b.colliders = [{"a": Vector3(0, 0, 0), "b": Vector3(0, 0, 2.44), "radius": 0.06}]
	_run(b, 10)
	assert_float(b.vel.x).is_less(0.0)
	assert_float(b.pos.x).is_less(-0.16)
