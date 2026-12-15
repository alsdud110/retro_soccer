## 볼 물리 (POC_CORE_SPEC v1.1 §2.1~2.3). sim 좌표: x 길이, y 폭(화면 아래 +), z 높이.
class_name Ball
extends RefCounted

enum State { AIR, ROLL, ATTACHED, HELD, DEAD }

var pos: Vector3 = Vector3(0, 0, 0.11)
var vel: Vector3 = Vector3.ZERO
var state: int = State.ROLL
var owner_id: int = -1           ## ATTACHED/HELD일 때 선수 id
var last_touch_team: int = -1
var last_touch_id: int = -1
var special_kind: String = ""    ## 필살기 슛 등(GK 캐치 불가 판정용)
var curve_accel: Vector2 = Vector2.ZERO
var curve_ticks: int = 0
var events: Array[Dictionary] = []

# 조정값 (tuning.json ball.*)
var r: float = 0.11
var g: float = 9.81
var air_drag: float = 0.05
var restitution: float = 0.55
var bounce_friction: float = 0.85
var roll_threshold: float = 0.8
var roll_decel: float = 3.0
var lift_threshold: float = 0.1
var stop_speed: float = 0.05
var max_substeps: int = 12
var speed_max: float = 40.0
var post_restitution: float = 0.6

## 원기둥 충돌체(골대): {a: Vector3, b: Vector3, radius: float}
var colliders: Array[Dictionary] = []


func configure(t: Tuning) -> void:
	r = float(t.get_value("ball.radius", r))
	g = 9.81 * float(t.get_value("ball.gravity_scale", 1.0))
	air_drag = float(t.get_value("ball.air_drag", air_drag))
	restitution = float(t.get_value("ball.restitution", restitution))
	bounce_friction = float(t.get_value("ball.bounce_friction", bounce_friction))
	roll_threshold = float(t.get_value("ball.roll_threshold", roll_threshold))
	roll_decel = float(t.get_value("ball.roll_decel", roll_decel))
	lift_threshold = float(t.get_value("ball.lift_threshold", lift_threshold))
	stop_speed = float(t.get_value("ball.stop_speed", stop_speed))
	max_substeps = t.get_int("ball.max_substeps", max_substeps)
	speed_max = float(t.get_value("ball.speed_max", speed_max))
	post_restitution = float(t.get_value("ball.post_restitution", post_restitution))


func is_loose() -> bool:
	return state == State.AIR or state == State.ROLL


## 킥·충격으로 속도를 준다. 지면 위에서 vz ≤ lift_threshold면 ROLL 유지(G5).
func launch(v: Vector3) -> void:
	if v.length() > speed_max:
		v = v.normalized() * speed_max
	vel = v
	owner_id = -1
	if pos.z > r + 1e-6 or v.z > lift_threshold:
		state = State.AIR
		if pos.z < r:
			pos.z = r
	else:
		state = State.ROLL
		pos.z = r
		vel.z = 0.0
	curve_accel = Vector2.ZERO
	curve_ticks = 0


func step(dt: float) -> void:
	events.clear()
	if not is_loose():
		return
	if curve_ticks > 0:
		curve_ticks -= 1
		if curve_ticks == 0:
			curve_accel = Vector2.ZERO
	var speed: float = vel.length()
	var n: int = clampi(int(ceil(speed * dt / (0.5 * r))), 1, max_substeps)
	var h: float = dt / n
	for i in n:
		_substep(h, 0)
		_collide_posts()


func _accel() -> Vector3:
	return Vector3(curve_accel.x, curve_accel.y, -g) - vel * air_drag


func _substep(h: float, depth: int) -> void:
	if h <= 0.0 or depth > 4:
		return
	if state == State.ROLL:
		_roll(h)
		return
	if state != State.AIR:
		return
	var a := _accel()
	var p1: Vector3 = pos + vel * h + 0.5 * a * h * h
	# G2: z = r 평면을 위에서 아래로 지나는지
	if p1.z < r:
		var tau: float = _ground_time(pos.z - r, vel.z, a.z, h)
		pos = pos + vel * tau + 0.5 * a * tau * tau
		var vz_minus: float = vel.z + a.z * tau
		vel = vel + a * tau
		pos.z = r
		vel.x *= bounce_friction
		vel.y *= bounce_friction
		if absf(vz_minus) * restitution >= roll_threshold:
			vel.z = -vz_minus * restitution          # G3 바운드, AIR 유지
			events.append({"type": "bounce", "vz": vel.z})
		else:
			vel.z = 0.0                              # G4 구름 전환
			state = State.ROLL
			curve_accel = Vector2.ZERO
			curve_ticks = 0
			events.append({"type": "roll"})
		_substep(h - tau, depth + 1)
		return
	pos = p1
	vel = vel + a * h


## 0.5·az·τ² + vz·τ + dz = 0의 [0, h] 안 가장 이른 해. dz = z − r ≥ 0 가정.
func _ground_time(dz: float, vz: float, az: float, h: float) -> float:
	if dz <= 0.0:
		return 0.0
	var A: float = 0.5 * az
	var tau: float = h
	if absf(A) < 1e-12:
		if vz < 0.0:
			tau = -dz / vz
	else:
		var disc: float = vz * vz - 4.0 * A * dz
		if disc >= 0.0:
			var sq: float = sqrt(disc)
			var t1: float = (-vz - sq) / (2.0 * A)
			var t2: float = (-vz + sq) / (2.0 * A)
			tau = h
			for tt in [t1, t2]:
				if tt >= 0.0 and tt < tau:
					tau = tt
	return clampf(tau, 0.0, h)


func _roll(h: float) -> void:
	pos.z = r
	vel.z = 0.0
	var hv := Vector2(vel.x, vel.y)
	var s: float = hv.length()
	if s <= 0.0:
		return
	var d: Vector2 = hv / s
	var decel: float = roll_decel + air_drag * s
	var s1: float = maxf(s - decel * h, 0.0)
	var moved: float = (s + s1) * 0.5 * h
	if s1 == 0.0:
		moved = s * s / (2.0 * decel)
		moved = minf(moved, s * h)
	pos.x += d.x * moved
	pos.y += d.y * moved
	if s1 < stop_speed:
		s1 = 0.0
	vel.x = d.x * s1
	vel.y = d.y * s1


func _collide_posts() -> void:
	for c in colliders:
		var a: Vector3 = c["a"]
		var b: Vector3 = c["b"]
		var ab: Vector3 = b - a
		var t: float = clampf((pos - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q: Vector3 = a + ab * t
		var diff: Vector3 = pos - q
		var min_d: float = float(c["radius"]) + r
		var d: float = diff.length()
		if d < min_d and d > 1e-9:
			var nrm: Vector3 = diff / d
			var vn: float = vel.dot(nrm)
			pos = q + nrm * min_d
			if pos.z < r:
				pos.z = r
			if vn < 0.0:
				vel = vel - (1.0 + post_restitution) * vn * nrm
				events.append({"type": "post"})
				if state == State.ROLL and vel.z > lift_threshold:
					state = State.AIR
				elif state == State.ROLL:
					vel.z = 0.0
