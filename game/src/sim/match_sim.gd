## 경기 시뮬레이션 (POC_CORE_SPEC §0.1 틱 순서, §2~§4). sim 전용: Node·Input·전역 난수 없음.
## 2대2 + GK(팀당 3명). 팀 0은 +x 방향 공격, 팀 1은 −x 방향 공격.
class_name MatchSim
extends RefCounted

enum Phase { KICKOFF, PLAY, RESTART, GOAL, END }

const SLOT_COMET: int = 3    # A+B 슛형
const SLOT_GHOST: int = 6    # B+C 공격보조형
const SLOT_SWEEP: int = 5    # A+C 수비형
const SLOT_WALL: int = 7     # A+B+C GK형
const SLOT_NAMES: Dictionary = {SLOT_COMET: "comet", SLOT_GHOST: "ghost", SLOT_SWEEP: "sweep", SLOT_WALL: "wall"}
const DT: float = 1.0 / 60.0
const BLOCK_SPEED: float = 15.0   ## 이 속도(m/s) 넘는 상대 공은 트래핑 대신 굴절

var tuning: Tuning
var rng := RandomNumberGenerator.new()
var ball := Ball.new()
var players: Array[SimPlayer] = []
var tick: int = 0
var phase: int = Phase.KICKOFF
var phase_until: int = 0
var score: Array[int] = [0, 0]
var clock_ticks: int = 0
var in_extra: bool = false
var in_losstime: bool = false
var losstime_until: int = 0
var ended: bool = false
var end_reason: String = ""
var events: Array[Dictionary] = []      ## 이번 틱 사건(View가 읽음)
var event_log: Array[Dictionary] = []   ## 누적 사건
var user_team: int = 0                  ## −1이면 양 팀 AI
var controlled_id: int = -1
var recognizer := CommandRecognizer.new()
var pass_info: Dictionary = {}
var curve_watch: Dictionary = {}
var restart: Dictionary = {}
var kickoff_team: int = 0
var half: int = 1                     ## 1 전반, 2 후반(연장은 in_extra)
var sides_swapped: bool = false       ## 후반: 진영 교대
var _half_ticks: int = 0              ## 남은 시간이 이 값이 되면 하프타임
var _first_kickoff: int = 0
var offside_watch: Dictionary = {}
var _shot_in_flight: bool = false     ## 마지막 킥이 슛(막히면 굴절)    ## 킥 순간 오프사이드 위치였던 동료 {"team", "ids"}
var extra_time_enabled: bool = true   ## false면 정규시간 무승부로 끝(조별리그)
## 팀별 쓸 수 있는 필살기(국가별 조합). 능력치는 모든 팀 동일.
var allowed_specials: Array[PackedStringArray] = [PackedStringArray(["comet", "ghost", "sweep", "wall"]), PackedStringArray(["comet", "ghost", "sweep", "wall"])]
var stats: Dictionary = {"shots": [0, 0], "saves": [0, 0], "fouls": [0, 0], "specials": [0, 0], "kicks": 0}

# 조정값
var L: float = 64.0
var W: float = 40.0
var goal_hw: float = 3.66
var goal_h: float = 2.44
var box_depth: float = 12.0
var box_hw: float = 12.0
var walk_speed: float = 6.5
var dash_speed: float = 8.5
var accel: float = 40.0
var dribble_ratio: float = 0.85
var dribble_offset: float = 0.5
var control_radius: float = 0.7
var trap_height: float = 1.4
var kick_retouch: int = 10
var dash_retouch: int = 15
var restart_setup: int = 90
var half_pause: int = 120   ## 하프타임 추가 정지(틱)
var restart_timeout: int = 300
var goal_pause: int = 120
var ai_decision: int = 9
var ai_reaction: int = 12
var ai_special_prob: float = 0.15
## AI 패스 실수: x 기본 각도 오차(°), y 압박(3m 안 상대) 시 추가, z 롱볼 추가, w 세기 오차 비율
var ai_pass_error := Vector4(5.0, 9.0, 7.0, 0.15)
var ai_mishit_prob: float = 0.12   ## 가끔 크게 빗맞음(±35°, 30% 세게)
var ai_shoot_range: float = 22.0
var ai_tackle_prob: float = 0.35
var gk_reaction: int = 12
var gk_catch_speed: float = 20.0
var gk_down: int = 60
var gk_recover: int = 21
var gk_hold_max: int = 240
var gk_speed: float = 6.0
var gk_dive_speed: float = 9.0
var gk_reach_stand: float = 1.0
var gk_reach_dive: float = 2.5
var losstime_max: int = 600
var extra_ticks: int = 1800
var curve_window: int = 12
var curve_accel_val: float = 6.0
var curve_ticks_len: int = 42
var dash_window: int = 15

# 사용자 대시 입력 추적
var _last_dir: int = 0
var _last_dir_tick: int = -100
var _prev_dir: int = 0
var _possession_team: int = -1
var _ai_special_next: Array[int] = [0, 0]
## 팀 인원(GK 포함). 3 = 2대2 시험 모드, 11 = 정규 모드
var team_size: int = 3
var full: bool = false
var _team_cache: Array = [[], []]
var _field_cache: Array = [[], []]
var _auto_switch_next: int = 0
## 4-4-2 기준 위치 [u, v, 번호, 라인]
const FORMATION_442: Array = [
	[0.02, 0.0, 1, "GK"],
	[0.20, 0.62, 2, "DF"], [0.16, 0.22, 4, "DF"], [0.16, -0.22, 5, "DF"], [0.20, -0.62, 3, "DF"],
	[0.42, 0.66, 7, "MF"], [0.37, 0.2, 6, "MF"], [0.37, -0.2, 8, "MF"], [0.42, -0.66, 11, "MF"],
	[0.60, 0.18, 9, "FW"], [0.62, -0.18, 10, "FW"],
]


func _init(p_tuning: Tuning = null, seed_value: int = 1, p_user_team: int = 0, p_team_size: int = 3) -> void:
	tuning = p_tuning if p_tuning != null else Tuning.load_from()
	rng.seed = seed_value
	user_team = p_user_team
	team_size = 11 if p_team_size >= 11 else 3
	full = team_size == 11
	_configure()
	_build_players()
	ball.colliders = _goal_colliders()
	_half_ticks = clock_ticks / 2
	kickoff_team = 0
	_first_kickoff = 0
	_setup_kickoff(kickoff_team)


func _v(key: String, def: Variant) -> Variant:
	return tuning.get_value(key, def) if tuning != null else def


func _ms(key: String, def: float) -> int:
	return SimClock.ms_to_ticks(float(_v(key, def)))


func _configure() -> void:
	ball.configure(tuning)
	recognizer.configure(tuning)
	L = float(_v("pitch.length", L)); W = float(_v("pitch.width", W))
	goal_hw = float(_v("pitch.goal_half_width", goal_hw)); goal_h = float(_v("pitch.goal_height", goal_h))
	box_depth = float(_v("pitch.box_depth", box_depth)); box_hw = float(_v("pitch.box_half_width", box_hw))
	walk_speed = float(_v("player.walk_speed", walk_speed)); dash_speed = float(_v("player.dash_speed", dash_speed))
	accel = float(_v("player.accel", accel)); dribble_ratio = float(_v("player.dribble_speed_ratio", dribble_ratio))
	dribble_offset = float(_v("player.dribble_offset", dribble_offset))
	control_radius = float(_v("player.control_radius", control_radius)); trap_height = float(_v("player.trap_height", trap_height))
	kick_retouch = _ms("player.kick_retouch_ms", 170); dash_retouch = _ms("player.dash_retouch_delay_ms", 250)
	clock_ticks = int(_v("match.match_seconds", 90)) * 60
	losstime_max = int(_v("match.losstime_max_s", 10)) * 60
	extra_ticks = int(_v("match.extra_seconds", 30)) * 60
	restart_setup = _ms("match.restart_setup_ms", 1500); restart_timeout = _ms("match.restart_timeout_ms", 5000)
	goal_pause = _ms("match.goal_pause_ms", 2000)
	ai_decision = _ms("ai.decision_ms", 150); ai_reaction = _ms("ai.reaction_ms", 200)
	ai_pass_error = Vector4(float(_v("ai.pass_error_deg", 5.0)), float(_v("ai.pass_error_pressed_deg", 9.0)), float(_v("ai.long_error_deg", 7.0)), float(_v("ai.pass_speed_jitter", 0.15)))
	ai_mishit_prob = float(_v("ai.mishit_prob", ai_mishit_prob))
	ai_special_prob = float(_v("ai.special_prob", ai_special_prob)); ai_shoot_range = float(_v("ai.shoot_range", ai_shoot_range))
	ai_tackle_prob = float(_v("ai.tackle_prob", ai_tackle_prob))
	gk_reaction = _ms("gk.reaction_ms", 200); gk_catch_speed = float(_v("gk.catch_speed_max", gk_catch_speed))
	gk_down = _ms("gk.down_ms", 1000); gk_recover = _ms("gk.recover_ms", 350); gk_hold_max = _ms("gk.hold_max_ms", 4000)
	gk_speed = float(_v("gk.move_speed", gk_speed)); gk_dive_speed = float(_v("gk.dive_speed", gk_dive_speed))
	gk_reach_stand = float(_v("gk.reach_stand", gk_reach_stand)); gk_reach_dive = float(_v("gk.reach_dive", gk_reach_dive))
	curve_window = _ms("input.curve_window_ms", 200); curve_accel_val = float(_v("input.curve_accel", 6.0))
	curve_ticks_len = _ms("input.curve_duration_ms", 700); dash_window = _ms("input.dash_double_window_ms", 250)
	if full:
		# 정규 모드: 105×68, 빠른 아케이드 템포
		L = float(_v("full.length", 105.0)); W = float(_v("full.width", 68.0))
		box_depth = float(_v("full.box_depth", 16.5)); box_hw = float(_v("full.box_half_width", 20.16))
		walk_speed = float(_v("full.walk_speed", 7.6)); dash_speed = float(_v("full.dash_speed", 9.6))
		accel = float(_v("full.accel", 55.0))
		clock_ticks = int(_v("full.match_seconds", 180)) * 60
		ai_shoot_range = float(_v("full.shoot_range", 25.0))


func _build_players() -> void:
	var id := 0
	for team in 2:
		for i in team_size:
			var p := SimPlayer.new()
			p.id = id
			p.team = team
			p.is_gk = i == 0
			p.number = 1 if i == 0 else 8 + i
			if full:
				var f: Array = FORMATION_442[i]
				p.home = Vector2(f[0], f[1])
				p.number = f[2]
				p.line = f[3]
			p.role = "gk" if p.is_gk else ""
			players.append(p)
			id += 1
	_rebuild_team_cache()


func _rebuild_team_cache() -> void:
	for t in 2:
		var all: Array[SimPlayer] = []
		var fld: Array[SimPlayer] = []
		for p in players:
			if p.team == t and not p.sent_off:
				all.append(p)
				if not p.is_gk:
					fld.append(p)
		_team_cache[t] = all
		_field_cache[t] = fld


func _goal_colliders() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pr: float = float(_v("pitch.post_radius", 0.06))
	for sx in [-1.0, 1.0]:
		var x: float = sx * L * 0.5
		for sy in [-1.0, 1.0]:
			var y: float = sy * (goal_hw + pr)
			out.append({"a": Vector3(x, y, 0.0), "b": Vector3(x, y, goal_h + pr), "radius": pr})
		out.append({"a": Vector3(x, -(goal_hw + pr), goal_h + pr), "b": Vector3(x, goal_hw + pr, goal_h + pr), "radius": pr})
	return out


# ---------------- 좌표 보조 ----------------

func attack_sign(team: int) -> float:
	var s := 1.0 if team == 0 else -1.0
	return -s if sides_swapped else s


## x쪽(±1) 골문을 공격하는 팀
func team_attacking_end(end_sign: float) -> int:
	return 0 if attack_sign(0) == signf(end_sign) else 1


## 페널티 지점(수비 팀 기준). 11인 11m, 미니 경기는 박스 깊이 비율로.
func penalty_spot(defending: int) -> Vector2:
	var g := own_goal(defending)
	return Vector2(g.x + attack_sign(defending) * (11.0 if full else box_depth * 0.67), 0.0)


func goal_center(team_attacking: int) -> Vector2:
	return Vector2(attack_sign(team_attacking) * L * 0.5, 0.0)


func own_goal(team: int) -> Vector2:
	return Vector2(-attack_sign(team) * L * 0.5, 0.0)


func in_own_box(team: int, p: Vector2) -> bool:
	var g := own_goal(team)
	return absf(p.x - g.x) <= box_depth and absf(p.y) <= box_hw


func ball2() -> Vector2:
	return Vector2(ball.pos.x, ball.pos.y)


func get_player(id: int) -> SimPlayer:
	return players[id] if id >= 0 and id < players.size() else null


func holder() -> SimPlayer:
	if ball.state == Ball.State.ATTACHED or ball.state == Ball.State.HELD:
		return get_player(ball.owner_id)
	return null


## 팀 선수 목록(캐시, 읽기 전용으로 쓸 것)
func team_players(team: int, include_gk: bool = true) -> Array[SimPlayer]:
	return _team_cache[team] if include_gk else _field_cache[team]


func gk_of(team: int) -> SimPlayer:
	for p in players:
		if p.team == team and p.is_gk:
			return p
	return null


func _emit(type: String, data: Dictionary = {}) -> void:
	var e := data.duplicate()
	e["type"] = type
	e["tick"] = tick
	events.append(e)
	event_log.append(e)


# ---------------- 진행 ----------------

## 한 틱 진행. input은 사용자 팀 입력(사용자 팀이 없으면 무시).
func step(input: InputFrame = null) -> void:
	events.clear()
	if ended:
		return
	tick += 1
	match phase:
		Phase.KICKOFF, Phase.RESTART:
			_ai_positioning(true)
			_move_players()
			_sync_ball_to_holder()
			if tick >= phase_until:
				phase = Phase.PLAY
				_emit("play")
		Phase.GOAL:
			_move_players()
			if tick >= phase_until:
				if _check_end_after_goal():
					return
				_setup_kickoff(kickoff_team)
		Phase.PLAY:
			_play_tick(input)
	_update_possession_team()


func _play_tick(input: InputFrame) -> void:
	# 1~2. 입력 → 명령
	if user_team >= 0 and input != null:
		_user_input(input)
	# 3. AI
	_ai_tick()
	_gk_tick()
	# 4. 이동·동작
	_actions_tick()
	_move_players()
	# 5. 볼
	var prev: Vector3 = ball.pos
	if ball.is_loose():
		_apply_curve_watch(input)
		ball.step(DT)
		for e in ball.events:
			if e["type"] == "post":
				_emit("post")
	else:
		_sync_ball_to_holder()
	# 6. 접촉
	_contacts()
	# 7. 규칙
	if _check_goal(prev):
		return
	if _check_out():
		return
	_restart_hold_tick()
	_clock_tick()


# ---------------- 사용자 입력 ----------------

func controlled() -> SimPlayer:
	return get_player(controlled_id)


func team_has_ball(team: int) -> bool:
	var h := holder()
	return h != null and h.team == team


func _user_input(f: InputFrame) -> void:
	var me := controlled()
	if me == null or me.sent_off:
		_switch_player(user_team)
		me = controlled()
		if me == null:
			return
	var owned := team_has_ball(user_team)
	var in_flight: bool = not pass_info.is_empty() and ball.is_loose() and pass_info.get("team", -1) == user_team
	var cmds := recognizer.step(tick, f, owned, in_flight)
	# 이동(대시 판정 §1.6)
	_user_move(me, f)
	for c in cmds:
		_apply_command(me, c, true)


func _user_move(me: SimPlayer, f: InputFrame) -> void:
	if f.dir != 0 and f.dir != _prev_dir:
		if f.dir == _last_dir and tick - _last_dir_tick <= dash_window and not me.dashing:
			_start_dash(me, f.dir)
		_last_dir = f.dir
		_last_dir_tick = tick
	if me.dashing and f.dir != me.dash_dir:
		me.dashing = false
	_prev_dir = f.dir
	if me.busy(tick) and me.action != "ghost":
		return
	if me.action == "restart_hold":
		return
	var mv := f.move
	if mv.length() > 1.0:
		mv = mv.normalized()
	if mv.length() < 0.25:
		mv = Vector2.ZERO
	me.ai_move = mv.normalized() if mv != Vector2.ZERO else Vector2.ZERO


func _start_dash(me: SimPlayer, d: int) -> void:
	me.dashing = true
	me.dash_dir = d
	_emit("dash", {"id": me.id})
	if holder() == me and ball.state == Ball.State.ATTACHED:
		var dv := InputFrame.dir_vector(d)
		ball.pos = Vector3(me.pos.x + dv.x * 0.6, me.pos.y + dv.y * 0.6, ball.r)
		ball.launch(Vector3(dv.x, dv.y, 0.0) * dash_speed * 1.25)
		me.no_touch_until = tick + dash_retouch
		_emit("dash_release", {"id": me.id})


## 명령 적용(사용자·AI 공통). §1.3 의미표.
func _apply_command(p: SimPlayer, c: Dictionary, from_user: bool) -> void:
	var kind: String = c["kind"]
	var dv := InputFrame.dir_vector(int(c.get("dir", 0)))
	var h := holder()
	if p.action == "ghost" and kind in ["shoot", "pass", "long"]:
		return  # 고스트 드리블 약점: 지속 중 킥 불가
	match kind:
		"shoot", "pass", "long":
			var kicker := p
			if h != null and h.team == p.team and h.is_gk:
				kicker = h   # GK 보유 중 배급
			if holder() != kicker:
				# 공중볼 다이렉트(§2.6): 도달 범위 안이면 찬다
				if ball.is_loose() and kicker.pos.distance_to(ball2()) < 1.2 and ball.pos.z < 2.2 and kicker.can_touch(tick):
					_kick(kicker, kind, float(c.get("hold_ms", 80.0)), dv, from_user, bool(c.get("onetwo", false)))
				return
			_kick(kicker, kind, float(c.get("hold_ms", 80.0)), dv, from_user, bool(c.get("onetwo", false)))
		"lift":
			if h == p:
				ball.launch(Vector3(p.facing.x * 0.8, p.facing.y * 0.8, 4.0))
				ball.last_touch_team = p.team
				p.no_touch_until = tick + 4
		"slide":
			_start_slide(p, dv if dv != Vector2.ZERO else (ball2() - p.pos).normalized(), false)
		"shoulder":
			_start_shoulder(p)
		"switch":
			_switch_player(p.team)
		"special":
			_special(p, int(c["mask"]), dv, from_user)
		"onetwo":
			if not pass_info.is_empty():
				pass_info["onetwo"] = true
				_emit("onetwo")


func _switch_player(team: int) -> void:
	var best: SimPlayer = null
	var bd := INF
	for p in team_players(team, false):
		if p.id == controlled_id:
			continue
		var d := p.pos.distance_to(ball2())
		if d < bd:
			bd = d
			best = p
	if best != null:
		_set_controlled(best.id)


func _set_controlled(id: int) -> void:
	if id == controlled_id:
		return
	var old := controlled()
	if old != null:
		old.dashing = false
	controlled_id = id
	recognizer.cancel_all(0)
	_emit("switch", {"id": id})


# ---------------- 킥 ----------------

func _kick(p: SimPlayer, kind: String, hold_ms: float, dv: Vector2, from_user: bool, onetwo: bool) -> void:
	if p.action == "restart_hold" and restart.get("kind", "") == "throw_in":
		var want := dv if dv != Vector2.ZERO else p.facing
		var mate := pass_target(p, want)
		_throw(p, mate.pos if mate != null else p.pos + want.normalized() * lerpf(8.0, 18.0, clampf((hold_ms - 80.0) / 520.0, 0.0, 1.0)))
		return
	# 오프사이드는 프리킥·인플레이 킥에만(스로인·코너·골킥 제외)
	var set_piece: String = str(restart.get("kind", "")) if p.action == "restart_hold" or (p.is_gk and ball.state == Ball.State.HELD and restart.get("kind", "") == "goal_kick") else ""
	_watch_offside(p, set_piece in ["corner", "goal_kick"])
	if set_piece != "":
		restart = {}   # 재개 끝(인플레이)
	var u: float = clampf((hold_ms - 80.0) / 520.0, 0.0, 1.0)
	var target := Vector2.ZERO
	var speed: float = 14.0
	var theta: float = 0.0
	var dir2 := Vector2.ZERO
	var receiver: SimPlayer = null
	if p.is_gk and kind == "shoot":
		kind = "long"
	match kind:
		"shoot":
			var gc := goal_center(p.team)
			var aim_y: float = clampf(dv.y * 2.6 + rng.randf_range(-0.8, 0.8), -goal_hw + 0.4, goal_hw - 0.4)
			# 슛은 빗나갈 수 있다(±0.3m, 10m 넘으면 1m당 ±0.1m 더) → 골킥
			aim_y += rng.randf_range(-1.0, 1.0) * (0.3 + maxf(p.pos.distance_to(gc) - 10.0, 0.0) * 0.1)
			target = Vector2(gc.x, aim_y)
			dir2 = (target - p.pos).normalized()
			speed = float(_v("kick.shoot.speed", 24.0))
			theta = lerpf(float(_v("kick.shoot.theta_low_deg", 3.0)), float(_v("kick.shoot.theta_high_deg", 22.0)), u)
			stats["shots"][p.team] += 1
			_emit("shot", {"id": p.id, "team": p.team})
		"pass":
			var want := dv if dv != Vector2.ZERO else p.facing
			receiver = pass_target(p, want)
			theta = lerpf(float(_v("kick.pass.theta_low_deg", 1.0)), float(_v("kick.pass.theta_high_deg", 30.0)), u)
			if receiver != null:
				var dist := p.pos.distance_to(receiver.pos)
				var est := dist / 14.0
				target = receiver.pos + receiver.vel * est * 0.8
				dir2 = (target - p.pos).normalized()
				var d2 := p.pos.distance_to(target)
				if theta < 10.0:
					speed = clampf(sqrt(2.0 * ball.roll_decel * d2) + 4.0, 9.0, 18.0)
				else:
					speed = clampf(sqrt(d2 * ball.g / maxf(sin(deg_to_rad(2.0 * theta)), 0.2)), 8.0, 22.0)
			else:
				dir2 = want.normalized()
				speed = float(_v("kick.pass.speed", 14.0))
		"long":
			var want2 := dv if dv != Vector2.ZERO else p.facing
			dir2 = want2.normalized()
			speed = float(_v("kick.long.speed", 22.0))
			theta = lerpf(float(_v("kick.long.theta_low_deg", 15.0)), float(_v("kick.long.theta_high_deg", 40.0)), u)
	if dir2 == Vector2.ZERO:
		dir2 = Vector2(attack_sign(p.team), 0.0)
	if not from_user and kind in ["pass", "long"]:
		# AI도 패스를 틀린다(방향·세기). 압박받거나 길게 찰수록 크게 → 아웃·가로채기
		var nearest := _nearest_opponent(p)
		var err := ai_pass_error.x
		if nearest != null and nearest.pos.distance_to(p.pos) < 3.0:
			err += ai_pass_error.y
		if kind == "long" or speed > 18.0:
			err += ai_pass_error.z
		var jitter := ai_pass_error.w
		if rng.randf() < ai_mishit_prob:
			err = 35.0
			jitter = 0.3
		dir2 = dir2.rotated(deg_to_rad(rng.randf_range(-err, err)))
		speed *= 1.0 + rng.randf_range(-jitter * 0.5, jitter)
	var th := deg_to_rad(theta)
	var start := p.pos + dir2 * 0.45
	if p.is_gk and ball.state == Ball.State.HELD:
		ball.pos = Vector3(start.x, start.y, 0.6 if kind == "pass" else ball.r)
		p.gk_state = "IDLE"
	else:
		ball.pos = Vector3(start.x, start.y, maxf(ball.pos.z, ball.r))
	ball.special_kind = ""
	ball.launch(Vector3(dir2.x * speed * cos(th), dir2.y * speed * cos(th), speed * sin(th)))
	ball.last_touch_team = p.team
	ball.last_touch_id = p.id
	p.no_touch_until = tick + kick_retouch
	p.facing = dir2
	p.action = "kick"
	p.action_until = tick + 8
	stats["kicks"] += 1
	_shot_in_flight = kind == "shoot"
	pass_info = {}
	if kind == "pass" and receiver != null:
		pass_info = {"from": p.id, "to": receiver.id, "team": p.team, "tick": tick, "onetwo": onetwo}
	if from_user:
		curve_watch = {"start": tick + 1, "end": tick + curve_window, "dir": dir2, "set": false}
	_emit("kick", {"id": p.id, "kind": kind, "speed": speed, "theta": theta})


## 스로인: 두 손으로 머리 위에서 던진다(발로 차지 않음). 최대 약 20m.
func _throw(p: SimPlayer, target: Vector2) -> void:
	var d := target - p.pos
	var dist := clampf(d.length(), 4.0, 20.0)
	var dir2 := d.normalized() if d.length() > 0.1 else p.facing
	# 경기장 안쪽 반원으로만
	if dir2.dot(p.facing) < 0.1:
		dir2 = (dir2 + p.facing).normalized()
	var th := deg_to_rad(28.0)
	var speed := clampf(sqrt(dist * ball.g / sin(2.0 * th)) * 0.85, 6.0, 15.0)
	ball.pos = Vector3(p.pos.x + dir2.x * 0.2, p.pos.y + dir2.y * 0.2, 2.1)
	ball.special_kind = ""
	ball.launch(Vector3(dir2.x * speed * cos(th), dir2.y * speed * cos(th), speed * sin(th)))
	ball.last_touch_team = p.team
	ball.last_touch_id = p.id
	p.no_touch_until = tick + kick_retouch * 2   # 던진 선수가 바로 다시 못 만짐
	p.facing = dir2
	p.action = "throw"
	p.action_until = tick + 14
	pass_info = {}
	offside_watch = {}   # 스로인은 오프사이드 없음
	restart = {}
	_emit("kick", {"id": p.id, "kind": "throw_in", "speed": speed, "theta": 28.0})


## 띄워 보내기(코너킥 크로스 등): 목표 지점에 떨어지게
func _loft(p: SimPlayer, target: Vector2, theta_deg: float, kind: String) -> void:
	var d := target - p.pos
	var dir2 := d.normalized()
	var th := deg_to_rad(theta_deg)
	var speed := clampf(sqrt(d.length() * ball.g / sin(2.0 * th)), 8.0, 26.0)
	ball.pos = Vector3(p.pos.x + dir2.x * 0.45, p.pos.y + dir2.y * 0.45, ball.r)
	ball.special_kind = ""
	ball.launch(Vector3(dir2.x * speed * cos(th), dir2.y * speed * cos(th), speed * sin(th)))
	ball.last_touch_team = p.team
	ball.last_touch_id = p.id
	p.no_touch_until = tick + kick_retouch
	p.facing = dir2
	p.action = "kick"
	p.action_until = tick + 8
	stats["kicks"] += 1
	pass_info = {}
	offside_watch = {}
	restart = {}
	_emit("kick", {"id": p.id, "kind": kind, "speed": speed, "theta": theta_deg})


## 코너 크로스 목표: 박스 안에서 가장 자유로운 공격수 근처(없으면 페널티 지점)
func _cross_target(team: int) -> Vector2:
	var spot := penalty_spot(1 - team)
	var best := spot
	var best_s := -INF
	for q in team_players(team, false):
		if not in_own_box(1 - team, q.pos) or q.action == "restart_hold":
			continue
		var nd := INF
		for o in team_players(1 - team):
			nd = minf(nd, o.pos.distance_to(q.pos))
		var sc := nd - absf(q.pos.y) * 0.1 + rng.randf() * 1.5
		if sc > best_s:
			best_s = sc
			best = q.pos
	return best


## 오프사이드 선: 상대 뒤에서 두 번째 선수·공·하프라인 중 가장 앞(공격 방향 u좌표)
func offside_line(team: int) -> float:
	var s := attack_sign(team)
	var xs: Array[float] = []
	for o in team_players(1 - team):
		xs.append(o.pos.x * s)
	xs.sort()
	var second: float = xs[xs.size() - 2] if xs.size() >= 2 else 0.0
	return maxf(maxf(second, ball.pos.x * s), 0.0)


func is_offside_position(p: SimPlayer) -> bool:
	return p.pos.x * attack_sign(p.team) > offside_line(p.team) + 0.3


## 킥 순간 오프사이드 위치의 동료를 기억(11인 모드만)
func _watch_offside(kicker: SimPlayer, exempt: bool) -> void:
	offside_watch = {}
	if not full or exempt:
		return
	var ids: Array[int] = []
	for q in team_players(kicker.team, false):
		if q != kicker and is_offside_position(q):
			ids.append(q.id)
	if not ids.is_empty():
		offside_watch = {"team": kicker.team, "ids": ids}


func _offside(p: SimPlayer) -> void:
	offside_watch = {}
	_emit("offside", {"id": p.id, "team": p.team})
	var spot := Vector2(clampf(p.pos.x, -L * 0.5 + 1.0, L * 0.5 - 1.0), clampf(p.pos.y, -W * 0.5 + 1.0, W * 0.5 - 1.0))
	_setup_restart("free_kick", 1 - p.team, spot)


## 하프타임: 진영 교대, 후반은 전반에 킥오프 안 한 팀이 시작
func _half_time() -> void:
	half = 2
	sides_swapped = not sides_swapped
	_emit("half_time")
	kickoff_team = 1 - _first_kickoff
	_setup_kickoff(kickoff_team)
	phase_until = tick + restart_setup + half_pause


## §2.5 패스 타깃: 방향 ±45°, 35m 이내, 최단 거리 → 0.5m 이내면 각도 차 → 번호.
func pass_target(p: SimPlayer, want: Vector2) -> SimPlayer:
	var best: SimPlayer = null
	var best_d := INF
	var best_a := INF
	var w := want.normalized()
	for q in team_players(p.team, false):
		if q == p:
			continue
		var to := q.pos - p.pos
		var d := to.length()
		if d < 0.1 or d > 35.0:
			continue
		var a := absf(rad_to_deg(w.angle_to(to)))
		if a > 45.0:
			continue
		var better := false
		if best == null or d < best_d - 0.5:
			better = true
		elif absf(d - best_d) <= 0.5:
			if a < best_a - 1e-6 or (absf(a - best_a) <= 1e-6 and q.number < best.number):
				better = true
		if better:
			best = q
			best_d = d
			best_a = a
	return best


func _apply_curve_watch(input: InputFrame) -> void:
	if curve_watch.is_empty() or input == null:
		return
	if tick > int(curve_watch["end"]):
		curve_watch = {}
		return
	if tick < int(curve_watch["start"]) or curve_watch["set"]:
		return
	var kd: Vector2 = curve_watch["dir"]
	var perp := Vector2(-kd.y, kd.x)
	var comp := InputFrame.dir_vector(input.dir).dot(perp)
	if absf(comp) > 0.3:
		curve_watch["set"] = true
		ball.curve_accel = perp * signf(comp) * curve_accel_val
		ball.curve_ticks = curve_ticks_len
		_emit("curve", {"sign": signf(comp)})


# ---------------- 태클·필살기 ----------------

func _start_slide(p: SimPlayer, d: Vector2, sweep: bool) -> void:
	if p.busy(tick) or p.is_gk or team_has_ball(p.team):
		return
	p.action = "sweep" if sweep else "slide"
	p.action_until = tick + (45 if sweep else 27)
	p.action_dir = d.normalized()
	p.action_hit = false
	p.dashing = false
	_emit("slide", {"id": p.id, "sweep": sweep})


func _start_shoulder(p: SimPlayer) -> void:
	if p.busy(tick) or p.is_gk or team_has_ball(p.team):
		return
	var tgt := ball2()
	p.action = "shoulder"
	p.action_until = tick + 15
	p.action_dir = (tgt - p.pos).normalized() if tgt.distance_to(p.pos) > 0.01 else p.facing
	p.action_hit = false
	_emit("shoulder", {"id": p.id})


func _special(p: SimPlayer, mask: int, dv: Vector2, from_user: bool) -> void:
	if not allowed_specials[p.team].has(str(SLOT_NAMES.get(mask, ""))):
		if from_user:
			_emit("special_blocked", {"id": p.id, "mask": mask})
		return
	if not from_user:
		if tick < _ai_special_next[p.team]:
			return
		_ai_special_next[p.team] = tick + 8 * 60
	var h := holder()
	var owned := h != null and h.team == p.team
	var ok := false
	match mask:
		SLOT_COMET:
			if owned and h == p and not p.is_gk:
				p.action = "comet"
				p.action_until = tick + 18
				p.action_dir = dv
				ok = true
		SLOT_GHOST:
			if owned and h == p and not p.is_gk:
				p.action = "ghost"
				p.action_until = tick + 120
				ok = true
		SLOT_SWEEP:
			if not owned and not p.is_gk:
				var d := dv if dv != Vector2.ZERO else (ball2() - p.pos).normalized()
				p.action = ""
				_start_slide(p, d, true)
				ok = p.action == "sweep"
		SLOT_WALL:
			var gk := gk_of(p.team)
			if not owned and gk != null and in_own_box(p.team, ball2()) and gk.gk_state != "DOWN":
				gk.gk_wall_until = tick + 60
				gk.gk_state = "IDLE"
				ok = true
	if ok:
		stats["specials"][p.team] += 1
		var sname: String = SLOT_NAMES[mask]
		_emit("special", {"id": p.id, "team": p.team, "name": sname})
		if from_user:
			recognizer.set_busy(p.action_until if p.action != "" else tick + 30)
	else:
		_emit("special_blocked", {"id": p.id, "mask": mask})


func _actions_tick() -> void:
	for p in players:
		if p.sent_off:
			continue
		if p.action != "" and tick >= p.action_until:
			var a := p.action
			p.action = ""
			match a:
				"comet":
					if holder() == p:
						_comet_shot(p)
				"sweep":
					if not p.action_hit:
						p.action = "down"
						p.action_until = tick + 72
				"slide":
					p.action = "down"
					p.action_until = tick + 12
				"ghost":
					p.tired_until = tick + 60
		match p.action:
			"slide", "sweep":
				_slide_contact(p)
			"shoulder":
				_shoulder_contact(p)


func _comet_shot(p: SimPlayer) -> void:
	var gc := goal_center(p.team)
	var aim_y: float = clampf(p.action_dir.y * 2.8 + rng.randf_range(-1.0, 1.0), -goal_hw + 0.3, goal_hw - 0.3)
	var d := (Vector2(gc.x, aim_y) - p.pos).normalized()
	var th := deg_to_rad(5.0)
	ball.pos = Vector3(p.pos.x + d.x * 0.45, p.pos.y + d.y * 0.45, ball.r)
	ball.launch(Vector3(d.x * 33.0 * cos(th), d.y * 33.0 * cos(th), 33.0 * sin(th)))
	ball.special_kind = "comet"
	_shot_in_flight = true
	ball.curve_accel = Vector2(-d.y, d.x) * 9.0 * (1.0 if rng.randf() < 0.5 else -1.0)
	ball.curve_ticks = 20
	ball.last_touch_team = p.team
	ball.last_touch_id = p.id
	p.no_touch_until = tick + kick_retouch
	p.action = "kick"
	p.action_until = tick + 20
	stats["shots"][p.team] += 1
	_emit("shot", {"id": p.id, "team": p.team, "special": "comet"})


func _slide_contact(p: SimPlayer) -> void:
	if p.action_hit:
		return
	var reach: float = 1.6 if p.action == "sweep" else 0.9
	var h := holder()
	if h != null and h.team != p.team and not h.is_gk:
		if h.action == "ghost":
			return  # 고스트 드리블: 태클 무효
		var to_h := h.pos.distance_to(p.pos)
		var to_ball := ball2().distance_to(p.pos)
		if to_ball < reach:
			p.action_hit = true
			_knock_ball(p, p.action_dir * 7.0, h)
			h.action = "stumble"
			h.action_until = tick + 30
		elif to_h < 0.7:
			p.action_hit = true
			_foul(p, h, p.action_dir)
	elif ball.is_loose() and ball.pos.z < 0.6 and ball2().distance_to(p.pos) < reach:
		p.action_hit = true
		_knock_ball(p, p.action_dir * 7.0, null)


func _shoulder_contact(p: SimPlayer) -> void:
	if p.action_hit:
		return
	var h := holder()
	if h == null or h.team == p.team or h.is_gk or h.action == "ghost":
		return
	if h.pos.distance_to(p.pos) < 1.0:
		p.action_hit = true
		var behind := h.facing.dot((h.pos - p.pos).normalized()) > 0.5
		if behind:
			_foul(p, h, p.action_dir)
		else:
			_knock_ball(p, p.action_dir * 5.0, h)
			h.action = "stumble"
			h.action_until = tick + 20


func _knock_ball(by: SimPlayer, v: Vector2, from: SimPlayer) -> void:
	ball.state = Ball.State.ROLL
	ball.owner_id = -1
	ball.pos.z = ball.r
	ball.launch(Vector3(v.x, v.y, 0.0))
	ball.last_touch_team = by.team
	ball.last_touch_id = by.id
	if from != null:
		from.no_touch_until = tick + 20
	pass_info = {}
	_emit("tackle_win", {"id": by.id})


func _foul(by: SimPlayer, victim: SimPlayer, d: Vector2) -> void:
	stats["fouls"][by.team] += 1
	var behind := victim.facing.dot(d.normalized()) > cos(deg_to_rad(60.0))
	victim.action = "down"
	victim.action_until = tick + 40
	var card := ""
	if behind:
		var r := rng.randf()
		if r < 0.05:
			card = "red"
		elif r < 0.35:
			card = "yellow"
			by.yellow += 1
			if by.yellow >= 2:
				card = "red"
	_emit("foul", {"id": by.id, "victim": victim.id, "card": card})
	if card == "red":
		by.sent_off = true
		_rebuild_team_cache()
		by.pos = Vector2(0, W * 0.5 + 6.0)
		if controlled_id == by.id:
			_switch_player(by.team)
		if team_players(by.team, false).is_empty():
			_end("INSUFFICIENT_PLAYERS_POC")
			return
	var spot := victim.pos
	if in_own_box(by.team, spot):
		_emit("penalty", {"team": victim.team})
		_setup_restart("penalty", victim.team, penalty_spot(by.team))
		return
	_setup_restart("free_kick", victim.team, spot)


# ---------------- 접촉·소유 ----------------

func _contacts() -> void:
	if not ball.is_loose():
		return
	var b2 := ball2()
	var best: SimPlayer = null
	var bd := INF
	for p in players:
		if p.sent_off or p.is_gk or not p.can_touch(tick) or p.action in ["slide", "sweep", "comet"]:
			continue
		var d := p.pos.distance_to(b2)
		var reach := control_radius if ball.pos.z < 0.5 else (control_radius + 0.15 if ball.pos.z < trap_height else -1.0)
		if d < reach and d < bd:
			bd = d
			best = p
	if best != null:
		var hv := Vector2(ball.vel.x, ball.vel.y)
		if _shot_in_flight and hv.length() > BLOCK_SPEED and best.team != ball.last_touch_team:
			_block(best, hv)
		else:
			_attach(best)


## 빠른 공(슛·강한 패스)에 상대 수비가 닿으면 잡지 못하고 몸에 맞아 튄다 → 코너킥·스로인이 생긴다
func _block(p: SimPlayer, hv: Vector2) -> void:
	var ang := deg_to_rad(rng.randf_range(35.0, 120.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
	var out := hv.rotated(ang) * rng.randf_range(0.3, 0.55)
	ball.launch(Vector3(out.x, out.y, rng.randf_range(1.5, 5.0)))
	ball.special_kind = ""
	ball.last_touch_team = p.team
	ball.last_touch_id = p.id
	p.no_touch_until = tick + 12
	_shot_in_flight = false
	pass_info = {}
	offside_watch = {}
	_emit("block", {"id": p.id, "team": p.team})


func _attach(p: SimPlayer) -> void:
	if not offside_watch.is_empty():
		if int(offside_watch["team"]) == p.team and (offside_watch["ids"] as Array).has(p.id):
			_offside(p)
			return
		offside_watch = {}
	_shot_in_flight = false
	var prev_team := ball.last_touch_team
	ball.state = Ball.State.ATTACHED
	ball.owner_id = p.id
	ball.vel = Vector3.ZERO
	ball.curve_accel = Vector2.ZERO
	ball.curve_ticks = 0
	ball.special_kind = ""
	ball.last_touch_team = p.team
	ball.last_touch_id = p.id
	curve_watch = {}
	_emit("control", {"id": p.id, "team": p.team})
	if p.team == user_team and not p.is_gk:
		_set_controlled(p.id)
	# 원투: 받는 선수가 첫 터치로 되돌려 준다
	if not pass_info.is_empty() and pass_info.get("onetwo", false) and pass_info["to"] == p.id:
		var back := get_player(int(pass_info["from"]))
		pass_info = {}
		if back != null and not back.sent_off:
			var lead := back.pos + Vector2(attack_sign(p.team) * 6.0, 0.0)
			var d := (lead - p.pos)
			_kick_to(p, lead, clampf(sqrt(2.0 * ball.roll_decel * d.length()) + 4.0, 9.0, 18.0))
			pass_info = {"from": p.id, "to": back.id, "team": p.team, "tick": tick, "onetwo": false}
			_emit("onetwo_return", {"id": p.id})
	else:
		pass_info = {}
	if prev_team != p.team:
		_emit("turnover", {"team": p.team})


func _kick_to(p: SimPlayer, target: Vector2, speed: float) -> void:
	var d := (target - p.pos).normalized()
	ball.pos = Vector3(p.pos.x + d.x * 0.45, p.pos.y + d.y * 0.45, ball.r)
	ball.launch(Vector3(d.x * speed, d.y * speed, 0.0))
	ball.last_touch_team = p.team
	ball.last_touch_id = p.id
	p.no_touch_until = tick + kick_retouch


func _sync_ball_to_holder() -> void:
	var h := holder()
	if h == null:
		return
	if ball.state == Ball.State.HELD:
		ball.pos = Vector3(h.pos.x + h.facing.x * 0.3, h.pos.y + h.facing.y * 0.3, 1.0)
	elif h.action == "restart_hold" and restart.get("kind", "") == "throw_in":
		ball.pos = Vector3(h.pos.x, h.pos.y, 2.1)
	else:
		var off := h.facing * dribble_offset
		ball.pos = Vector3(h.pos.x + off.x, h.pos.y + off.y, ball.r)
	ball.vel = Vector3(h.vel.x, h.vel.y, 0.0)


func _update_possession_team() -> void:
	var h := holder()
	var t := h.team if h != null else -1
	if t != _possession_team:
		if _possession_team == user_team and t != user_team and user_team >= 0:
			recognizer.cancel_all(0)
		_possession_team = t


# ---------------- 이동 ----------------

func _move_players() -> void:
	for p in players:
		if p.sent_off:
			continue
		var target_v := Vector2.ZERO
		var a := p.action
		if a in ["slide", "sweep"] and tick < p.action_until:
			target_v = p.action_dir * (11.0 if a == "sweep" else 10.0)
			p.vel = target_v
		elif a == "shoulder" and tick < p.action_until:
			p.vel = p.action_dir * 8.0
		elif a in ["down", "stumble", "comet", "restart_hold"] and tick < p.action_until or a == "restart_hold":
			p.vel = p.vel.move_toward(Vector2.ZERO, accel * DT)
		else:
			var spd := walk_speed
			if p.is_gk:
				spd = gk_dive_speed if p.gk_diving else gk_speed
				if p.gk_wall_until > tick:
					spd = 9.0
			elif p.dashing or (p.id != controlled_id or user_team < 0) and p.role == "chaser":
				spd = dash_speed if p.dashing else walk_speed * 1.05
			if holder() == p and ball.state == Ball.State.ATTACHED:
				spd *= dribble_ratio * (1.15 if p.action == "ghost" else 1.0)
			if tick < p.tired_until:
				spd *= 0.8
			var mv := p.ai_move
			if p.dashing:
				mv = InputFrame.dir_vector(p.dash_dir)
			target_v = mv * spd
			p.vel = p.vel.move_toward(target_v, accel * DT)
		p.pos += p.vel * DT
		if p.vel.length() > 0.3 and not (a in ["slide", "sweep", "down"] and tick < p.action_until):
			p.facing = p.vel.normalized()
		var mx := L * 0.5 + 2.0
		var my := W * 0.5 + 1.5
		p.pos.x = clampf(p.pos.x, -mx, mx)
		p.pos.y = clampf(p.pos.y, -my, my)
		if p.is_gk:
			var g := own_goal(p.team)
			p.pos.x = clampf(p.pos.x, minf(g.x, g.x + attack_sign(p.team) * box_depth), maxf(g.x, g.x + attack_sign(p.team) * box_depth))
			p.pos.y = clampf(p.pos.y, -box_hw, box_hw)
	_separate()


## 선수끼리 겹침 방지(부드러운 밀어내기). 태클 중인 선수는 제외.
func _separate() -> void:
	var n := players.size()
	const MIN_D := 0.85
	for i in n:
		var a := players[i]
		if a.sent_off or a.action in ["slide", "sweep"]:
			continue
		for j in range(i + 1, n):
			var b := players[j]
			if b.sent_off or b.action in ["slide", "sweep"]:
				continue
			var d := b.pos - a.pos
			var l2 := d.length_squared()
			if l2 >= MIN_D * MIN_D:
				continue
			var l := sqrt(l2)
			var dir := d / l if l > 0.001 else Vector2(1, 0).rotated(float(i * 7 + j))
			var push := (MIN_D - l) * 0.5
			a.pos -= dir * push
			b.pos += dir * push

# ---------------- 필드 AI (§4.1, §4.2) ----------------

func _ai_tick() -> void:
	for team in 2:
		if full:
			_assign_roles_full(team)
		else:
			_assign_roles(team)
	if full and user_team >= 0:
		_auto_switch()
	for p in players:
		if p.sent_off or p.is_gk:
			continue
		var user_ctrl := p.team == user_team and p.id == controlled_id
		if user_ctrl:
			continue
		_ai_field(p)


func _time_to(p: SimPlayer, target: Vector2) -> float:
	return p.pos.distance_to(target) / walk_speed


func _assign_roles(team: int) -> void:
	var h := holder()
	var field := team_players(team, false)
	if field.is_empty():
		return
	if h != null and h.team == team:
		for p in field:
			p.role = "carrier" if p == h else "support"
		return
	# 수비·루즈볼: 도달 시간 최소 1명이 chaser (히스테리시스 0.3초)
	var target := ball2() + Vector2(ball.vel.x, ball.vel.y) * 0.3
	var cur: SimPlayer = null
	for p in field:
		if p.role == "chaser":
			cur = p
	var best: SimPlayer = field[0]
	for p in field:
		if _time_to(p, target) < _time_to(best, target):
			best = p
	if cur == null or _time_to(best, target) < _time_to(cur, target) - 0.3:
		cur = best
	for p in field:
		p.role = "chaser" if p == cur else "cover"


func _ai_field(p: SimPlayer) -> void:
	var h := holder()
	var b2 := ball2()
	var sign := attack_sign(p.team)
	match p.role:
		"support", "runner", "form", "press":
			if full:
				_ai_off_ball(p)
				return
			var c0 := h.pos if h != null else b2
			var side0: float = -1.0 if c0.y > 0 else 1.0
			var tgt0 := Vector2(c0.x + sign * 11.0, clampf(c0.y + side0 * 9.0, -W * 0.4, W * 0.4))
			tgt0.x = clampf(tgt0.x, -L * 0.45, L * 0.45)
			_ai_go(p, tgt0, 1.2)
		"carrier":
			if tick >= p.ai_next:
				p.ai_next = tick + ai_decision
				_ai_carrier(p)
		"chaser":
			var tgt2 := b2 + Vector2(ball.vel.x, ball.vel.y) * minf(p.pos.distance_to(b2) / walk_speed, 0.6)
			if h != null:
				tgt2 = h.pos + h.vel * 0.15
			_ai_go(p, tgt2, 0.0)
			if h != null and h.team != p.team and not h.is_gk and tick >= p.ai_next:
				p.ai_next = tick + ai_decision
				var d := p.pos.distance_to(h.pos)
				var from_front: bool = h.facing.dot((p.pos - h.pos).normalized()) > -0.2
				if d < 1.6 and from_front and rng.randf() < ai_tackle_prob:
					if p.team != user_team and rng.randf() < ai_special_prob * 0.5 and d < 2.2:
						_special(p, SLOT_SWEEP, (h.pos - p.pos).normalized(), false)
					elif rng.randf() < 0.6:
						_start_shoulder(p)
					else:
						_start_slide(p, (h.pos - p.pos).normalized(), false)
				elif p.team != user_team and h.pos.distance_to(own_goal(p.team)) < box_depth + 2.0 and rng.randf() < ai_special_prob * 0.3:
					_special(p, SLOT_WALL, Vector2.ZERO, false)
		_:
			var g := own_goal(p.team)
			var tgt3 := g + (b2 - g) * 0.45
			tgt3.y = clampf(b2.y * 0.6, -W * 0.35, W * 0.35)
			_ai_go(p, tgt3, 1.0)


func _ai_go(p: SimPlayer, tgt: Vector2, slack: float) -> void:
	if phase == Phase.PLAY and not p.is_gk:
		if not restart.is_empty() and _restart_pending():
			tgt = _restart_legal(p, tgt)
		elif full and p.id != controlled_id and holder() != p and team_has_ball(p.team):
			var line := offside_line(p.team) - 0.5
			var s := attack_sign(p.team)
			if tgt.x * s > line:
				tgt.x = line * s
	var d := tgt - p.pos
	if d.length() <= slack:
		p.ai_move = Vector2.ZERO
	else:
		p.ai_move = d.normalized() * clampf(d.length() / 2.0, 0.3, 1.0)


func _ai_carrier(p: SimPlayer) -> void:
	if p.action == "restart_hold" or p.busy(tick):
		return
	var gc := goal_center(p.team)
	var dist := p.pos.distance_to(gc)
	var ang := _goal_angle(p.pos, p.team)
	var nearest := _nearest_opponent(p)
	var nd := nearest.pos.distance_to(p.pos) if nearest != null else INF
	if dist < ai_shoot_range + 4.0 and rng.randf() < ai_special_prob and dist < 25.0:
		_special(p, SLOT_COMET, Vector2(0, rng.randf_range(-1, 1)), false)
		return
	if dist < ai_shoot_range and ang > 15.0:
		_kick(p, "shoot", rng.randf_range(80.0, 300.0), Vector2(0, rng.randf_range(-1.0, 1.0)), false, false)
		return
	if nd < 3.0 and rng.randf() < ai_special_prob:
		_special(p, SLOT_GHOST, Vector2.ZERO, false)
		return
	# 자기 진영 깊은 곳에서 압박받으면 멀리 걷어낸다(대개 측면 → 스로인·코너가 생김)
	if full and nd < 4.0 and p.pos.x * attack_sign(p.team) < -L * 0.25 and rng.randf() < 0.2:
		var side := signf(p.pos.y) if absf(p.pos.y) > 1.0 else (1.0 if rng.randf() < 0.5 else -1.0)
		var dir := Vector2(attack_sign(p.team), 0.0).rotated(deg_to_rad(rng.randf_range(10.0, 40.0)) * side * attack_sign(p.team))
		_kick(p, "long", rng.randf_range(250.0, 600.0), dir, false, false)
		_emit("clearance", {"id": p.id})
		return
	if full and _ai_full_pass(p, nd):
		return
	var ahead := nearest != null and (nearest.pos - p.pos).dot(Vector2(attack_sign(p.team), 0)) > 0 and nd < 3.0
	if ahead:
		var mate2 := _open_mate(p)
		if mate2 != null:
			_kick_ai_pass(p, mate2)
			return
	# 드리블: 골 방향, 가장 가까운 수비수를 피해서
	var want := (gc - p.pos).normalized()
	if nearest != null and nd < 5.0:
		var away := (p.pos - nearest.pos).normalized()
		want = (want + away * 0.9).normalized()
	p.ai_move = want


func _kick_ai_pass(p: SimPlayer, mate: SimPlayer) -> void:
	var dv := (mate.pos - p.pos).normalized()
	_kick(p, "pass", 80.0 if p.pos.distance_to(mate.pos) < 18.0 else 350.0, dv, false, false)


func _open_mate(p: SimPlayer) -> SimPlayer:
	var best: SimPlayer = null
	var best_score := -INF
	for q in team_players(p.team, false):
		if q == p:
			continue
		var blocked := false
		for o in team_players(1 - p.team):
			if _seg_dist(p.pos, q.pos, o.pos) < 1.5:
				blocked = true
		if blocked:
			continue
		var s := (q.pos.x - p.pos.x) * attack_sign(p.team) - q.pos.distance_to(p.pos) * 0.2
		if s > best_score:
			best_score = s
			best = q
	return best


func _seg_dist(a: Vector2, b: Vector2, c: Vector2) -> float:
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return (a + ab * t).distance_to(c)


func _goal_angle(pos: Vector2, team: int) -> float:
	var gc := goal_center(team)
	var a1 := (Vector2(gc.x, -goal_hw) - pos)
	var a2 := (Vector2(gc.x, goal_hw) - pos)
	return absf(rad_to_deg(a1.angle_to(a2)))


func _nearest_opponent(p: SimPlayer) -> SimPlayer:
	var best: SimPlayer = null
	var bd := INF
	for o in team_players(1 - p.team):
		var d := o.pos.distance_to(p.pos)
		if d < bd:
			bd = d
			best = o
	return best


## 킥오프·재개 준비 중 자리 잡기
func _ai_positioning(setup: bool) -> void:
	for p in players:
		if p.sent_off:
			continue
		if p.action == "restart_hold" or holder() == p:
			p.ai_move = Vector2.ZERO
			continue
		var tgt: Vector2 = p.gk_target if p.is_gk else p.ai_move
		if p.is_gk:
			var g := own_goal(p.team)
			var on_line: bool = phase == Phase.RESTART and restart.get("kind", "") == "penalty" and p.team != int(restart.get("team", -1))
			tgt = Vector2(g.x + attack_sign(p.team) * (0.3 if on_line else 1.5), 0.0)
		else:
			tgt = _set_piece_spot(p, _formation_spot(p))
		_ai_go(p, tgt, 0.3)


## 코너킥: 공격 4명이 박스 안(가까운 포스트·먼 포스트·페널티 지점·박스 끝), 수비는 골문 쪽에서 붙는다.
## 그 밖 재개는 규정 거리만 지킨다.
func _set_piece_spot(p: SimPlayer, tgt: Vector2) -> Vector2:
	if phase != Phase.RESTART or restart.is_empty():
		return tgt
	if restart["kind"] == "corner":
		var att := int(restart["team"])
		var defending := 1 - att
		var g := own_goal(defending)
		var inward := attack_sign(defending)
		var cy := signf((restart["pos"] as Vector2).y)
		var slots: Array[Vector2] = [Vector2(g.x + inward * 4.0, cy * 2.5), Vector2(g.x + inward * 6.0, -cy * 3.0),
			Vector2(g.x + inward * (11.0 if full else 6.0), 0.0), Vector2(g.x + inward * (box_depth - 1.0), cy * 4.0)]
		var ranked := _closest_to(team_players(p.team, false), g, int(restart["taker"]))
		var i := ranked.find(p)
		if i >= 0 and i < slots.size():
			# 수비는 같은 자리에서 골문 쪽으로 1m
			return slots[i] + (Vector2(-inward * 1.0, 0.0) if p.team == defending else Vector2.ZERO)
	return _restart_legal(p, tgt)


func _closest_to(ps: Array[SimPlayer], at: Vector2, skip_id: int) -> Array[SimPlayer]:
	var out: Array[SimPlayer] = []
	for q in ps:
		if q.id != skip_id and not q.sent_off:
			out.append(q)
	out.sort_custom(func(a: SimPlayer, b: SimPlayer) -> bool:
		var da := a.pos.distance_to(at)
		var db := b.pos.distance_to(at)
		return da < db if da != db else a.id < b.id)
	return out


func _formation_spot(p: SimPlayer) -> Vector2:
	var sign := attack_sign(p.team)
	if full:
		return _formation_spot_full(p)
	var idx := p.number - 9  # 0 또는 1
	var spot := Vector2(-sign * (8.0 + idx * 4.0), -6.0 if idx == 0 else 6.0)
	if phase == Phase.RESTART and not restart.is_empty():
		var rp: Vector2 = restart["pos"]
		spot = Vector2(clampf(rp.x - sign * (6.0 + idx * 6.0), -L * 0.45, L * 0.45), clampf(rp.y * 0.5 + (-5.0 if idx == 0 else 5.0), -W * 0.4, W * 0.4))
		if p.team != restart["team"] and p.pos.distance_to(rp) < 5.0:
			spot = rp + (p.pos - rp).normalized() * 6.0
	return spot


# ---------------- GK (§4.3) ----------------

func _gk_tick() -> void:
	for team in 2:
		var gk := gk_of(team)
		if gk == null:
			continue
		_gk_one(gk)


func _gk_one(gk: SimPlayer) -> void:
	var team := gk.team
	var g := own_goal(team)
	var sign := attack_sign(team)
	var b2 := ball2()
	var wall := gk.gk_wall_until > tick
	match gk.gk_state:
		"DOWN":
			gk.ai_move = Vector2.ZERO
			gk.gk_diving = false
			if tick >= gk.gk_until:
				gk.gk_state = "RECOVER"
				gk.gk_until = tick + gk_recover
			return
		"RECOVER":
			if tick >= gk.gk_until:
				gk.gk_state = "IDLE"
			_gk_position(gk)
			return
		"HOLD":
			gk.ai_move = Vector2.ZERO
			if ball.state != Ball.State.HELD or ball.owner_id != gk.id:
				gk.gk_state = "IDLE"
				return
			var held := tick - gk.gk_until
			var user_gk := team == user_team
			if (not user_gk and held >= 45) or held >= gk_hold_max:
				var mate := _open_mate(gk)
				if mate != null:
					_kick(gk, "pass", 80.0, (mate.pos - gk.pos).normalized(), false, false)
				else:
					_kick(gk, "long", 300.0, Vector2(sign, 0), false, false)
				gk.gk_state = "IDLE"
			return
	# 볼 획득 판정(손): 도달 볼륨
	if ball.is_loose() and gk.can_touch(tick):
		var reach := gk_reach_dive if gk.gk_diving else gk_reach_stand
		if wall:
			reach = 3.0
		var hd := gk.pos.distance_to(b2)
		var hmax := 2.6 if gk.gk_diving else 2.3
		if hd < reach and ball.pos.z < hmax and in_own_box(team, b2):
			var spd := ball.vel.length()
			var incoming_shot: bool = ball.last_touch_team != team and spd > 6.0
			if ball.special_kind == "comet" and not wall:
				_gk_punch(gk)
			elif spd < gk_catch_speed or wall:
				_gk_catch(gk, incoming_shot)
			else:
				_gk_punch(gk)
			return
	# 슛 감지 → REACT → MOVE_SAVE
	var toward := ball.is_loose() and ball.vel.x * -sign > 4.0 and ball.last_touch_team != team
	if toward:
		var tx := (g.x - ball.pos.x) / ball.vel.x
		if tx > 0.0 and tx < 2.0:
			var cy := ball.pos.y + ball.vel.y * tx
			if absf(cy) < goal_hw + 1.0:
				if gk.gk_state in ["IDLE", "APPROACH"]:
					gk.gk_state = "REACT"
					gk.gk_until = tick + (0 if wall else gk_reaction)
				var tline := gk.pos.x
				var t_at := (tline - ball.pos.x) / ball.vel.x
				var iy := ball.pos.y + ball.vel.y * maxf(t_at, 0.0)
				gk.gk_target = Vector2(tline, clampf(iy, -goal_hw - 0.5, goal_hw + 0.5))
	if gk.gk_state == "REACT":
		gk.ai_move = Vector2.ZERO
		if tick >= gk.gk_until:
			gk.gk_state = "MOVE_SAVE"
			gk.gk_until = tick + 40
			if gk.pos.distance_to(gk.gk_target) > 1.0 and not wall:
				gk.gk_diving = true
				_emit("dive", {"id": gk.id})
		return
	if gk.gk_state == "MOVE_SAVE":
		var d := gk.gk_target - gk.pos
		gk.ai_move = d.normalized() if d.length() > 0.1 else Vector2.ZERO
		if tick >= gk.gk_until or not ball.is_loose():
			if gk.gk_diving:
				gk.gk_diving = false
				gk.gk_state = "DOWN"
				gk.gk_until = tick + gk_down
			else:
				gk.gk_state = "IDLE"
		return
	if wall and gk.gk_wall_until == tick + 1:
		gk.gk_state = "DOWN"
		gk.gk_until = tick + gk_down
		return
	# 박스 안 루즈볼: 상대보다 빨리 닿으면 APPROACH
	if ball.is_loose() and in_own_box(team, b2):
		var my_t := gk.pos.distance_to(b2) / gk_speed
		var opp_t := INF
		for o in team_players(1 - team, false):
			opp_t = minf(opp_t, _time_to(o, b2))
		if my_t < opp_t + 0.1:
			gk.gk_state = "APPROACH"
			_ai_go(gk, b2, 0.0)
			return
	gk.gk_state = "IDLE"
	_gk_position(gk)


func _gk_position(gk: SimPlayer) -> void:
	var g := own_goal(gk.team)
	var b2 := ball2()
	var dist := b2.distance_to(g)
	var off := clampf(dist * 0.12, 1.0, 6.0)
	var dirv := (b2 - g).normalized() if dist > 0.1 else Vector2(attack_sign(gk.team), 0)
	var tgt := g + dirv * off
	tgt.y = clampf(tgt.y, -goal_hw - 0.5, goal_hw + 0.5)
	if gk.gk_wall_until > tick:
		tgt = g + dirv * 2.0
	_ai_go(gk, tgt, 0.15)


func _gk_catch(gk: SimPlayer, was_shot: bool) -> void:
	ball.state = Ball.State.HELD
	ball.owner_id = gk.id
	ball.vel = Vector3.ZERO
	ball.curve_accel = Vector2.ZERO
	ball.curve_ticks = 0
	ball.special_kind = ""
	ball.last_touch_team = gk.team
	ball.last_touch_id = gk.id
	gk.gk_state = "HOLD"
	gk.gk_until = tick
	pass_info = {}
	curve_watch = {}
	if gk.gk_diving:
		gk.gk_diving = false
	if was_shot:
		stats["saves"][gk.team] += 1
		_emit("save", {"id": gk.id, "team": gk.team, "type": "catch"})
	_emit("control", {"id": gk.id, "team": gk.team})


func _gk_punch(gk: SimPlayer) -> void:
	var sign := attack_sign(gk.team)
	var out := Vector3(sign * absf(ball.vel.x), ball.vel.y + (3.0 if ball.pos.y >= gk.pos.y else -3.0), absf(ball.vel.z) + 3.0) * 0.5
	ball.special_kind = ""
	ball.curve_accel = Vector2.ZERO
	ball.curve_ticks = 0
	ball.launch(out)
	ball.last_touch_team = gk.team
	ball.last_touch_id = gk.id
	gk.no_touch_until = tick + 20
	stats["saves"][gk.team] += 1
	_emit("save", {"id": gk.id, "team": gk.team, "type": "punch"})
	if gk.gk_diving:
		gk.gk_diving = false
		gk.gk_state = "DOWN"
		gk.gk_until = tick + gk_down


# ---------------- 규칙 (§3) ----------------

func _check_goal(prev: Vector3) -> bool:
	if not ball.is_loose():
		return false
	var line := L * 0.5
	for sx in [-1.0, 1.0]:
		var lx: float = sx * (line + ball.r)
		var was_in: bool = prev.x * sx < lx * sx
		var now_out: bool = ball.pos.x * sx >= lx * sx
		if was_in and now_out:
			var a: float = (lx - prev.x) / (ball.pos.x - prev.x) if ball.pos.x != prev.x else 1.0
			var y: float = lerpf(prev.y, ball.pos.y, a)
			var z: float = lerpf(prev.z, ball.pos.z, a)
			if absf(y) < goal_hw - ball.r and z < goal_h - ball.r:
				var scorer: int = team_attacking_end(sx)
				_goal(scorer, Vector3(lx, y, z))
				return true
	return false


func _goal(team: int, at: Vector3) -> void:
	score[team] += 1
	ball.state = Ball.State.DEAD
	ball.pos = Vector3(at.x + signf(at.x) * 1.0, at.y, maxf(at.z, ball.r))
	ball.vel = Vector3.ZERO
	_emit("goal", {"team": team, "score": score.duplicate(), "scorer": ball.last_touch_id})
	kickoff_team = 1 - team
	phase = Phase.GOAL
	phase_until = tick + goal_pause
	_clear_actions()
	if in_extra:
		_end("VGOAL")


func _check_end_after_goal() -> bool:
	if in_losstime or clock_ticks <= 0:
		_regulation_over()
		return ended or in_extra and phase != Phase.GOAL
	return false


func _check_out() -> bool:
	if ball.state == Ball.State.HELD:
		return false   # GK가 잡은 공
	if ball.state == Ball.State.ATTACHED:
		var h := holder()
		if h == null or h.action == "restart_hold":
			return false   # 스로인·코너 준비 중엔 선 위에 있음
	var p := ball.pos
	var line := L * 0.5 + ball.r
	var side := W * 0.5 + ball.r
	if absf(p.y) >= side:
		var team := 1 - ball.last_touch_team if ball.last_touch_team >= 0 else 0
		_emit("out", {"kind": "throw_in"})
		_setup_restart("throw_in", team, Vector2(clampf(p.x, -L * 0.5 + 1, L * 0.5 - 1), signf(p.y) * W * 0.5))
		return true
	if absf(p.x) >= line:
		var end_sign := signf(p.x)
		var attacking := team_attacking_end(end_sign)
		var defending := 1 - attacking
		if ball.last_touch_team == attacking or ball.last_touch_team < 0:
			_emit("out", {"kind": "goal_kick"})
			_setup_restart("goal_kick", defending, Vector2(end_sign * (L * 0.5 - 5.0), 0.0))
		else:
			_emit("out", {"kind": "corner"})
			_setup_restart("corner", attacking, Vector2(end_sign * L * 0.5, signf(p.y if p.y != 0 else 1.0) * W * 0.5))
		return true
	return false


func _restart_pending() -> bool:
	var t := get_player(int(restart.get("taker", -1)))
	return t != null and (t.action == "restart_hold" or (t.is_gk and t.gk_state == "HOLD" and restart.get("kind", "") == "goal_kick" and holder() == t))


func _clear_actions() -> void:
	for p in players:
		p.action = ""
		p.dashing = false
		p.gk_diving = false
		if p.is_gk:
			p.gk_state = "IDLE"
	pass_info = {}
	curve_watch = {}
	offside_watch = {}
	recognizer.cancel_all(0)


func _setup_restart(kind: String, team: int, pos: Vector2) -> void:
	if ended:
		return
	_clear_actions()
	if in_losstime:
		_regulation_over()
		if ended or phase == Phase.KICKOFF:
			return
	var taker: SimPlayer = null
	if kind == "goal_kick":
		taker = gk_of(team)
	else:
		var bd := INF
		for p in team_players(team, false):
			var d := p.pos.distance_to(pos)
			if d < bd:
				bd = d
				taker = p
	if taker == null:
		_end("RESTART_IMPOSSIBLE_POC")
		return
	restart = {"kind": kind, "team": team, "pos": pos, "taker": taker.id, "start": tick + restart_setup}
	phase = Phase.RESTART
	phase_until = tick + restart_setup
	var face := Vector2(attack_sign(team), 0.0)
	match kind:
		"throw_in":   # 선 밖에서 경기장 안쪽을 보고 선다
			face = Vector2(0.0, -signf(pos.y))
			taker.pos = pos - face * 0.3
		"corner":     # 골문 쪽으로
			face = (Vector2(pos.x * 0.88, 0.0) - pos).normalized()
			taker.pos = pos - face * 0.6
		"penalty":
			face = (goal_center(team) - pos).normalized()
			taker.pos = pos - face * 0.6
		"goal_kick":
			taker.pos = pos
		_:
			taker.pos = pos - face * 0.6
	taker.vel = Vector2.ZERO
	taker.facing = face
	# 상대 선수는 규정 거리 밖으로(페널티킥은 박스 밖)
	for q in players:
		if not q.sent_off:
			# 코너킥은 박스 안 자리로 바로(아케이드식 세트피스 배치), 그 밖은 규정 거리만
			q.pos = _set_piece_spot(q, q.pos) if kind == "corner" and not q.is_gk else _restart_legal(q, q.pos)
	if kind == "goal_kick":
		ball.state = Ball.State.HELD
		taker.gk_state = "HOLD"
		taker.gk_until = tick + restart_setup
	else:
		ball.state = Ball.State.ATTACHED
		taker.action = "restart_hold"
		taker.action_until = tick + restart_setup + restart_timeout
	ball.owner_id = taker.id
	ball.vel = Vector3.ZERO
	ball.last_touch_team = team
	_sync_ball_to_holder()
	if team == user_team and not taker.is_gk:
		_set_controlled(taker.id)
	if kind == "penalty":
		var gk := gk_of(1 - team)
		if gk != null:
			gk.pos = own_goal(1 - team) + Vector2(attack_sign(1 - team) * 0.3, 0.0)
			gk.vel = Vector2.ZERO
	offside_watch = {}
	_emit("restart", {"kind": kind, "team": team})


## 재개 시 규정 거리: 스로인 2m, 그 밖 9.15m(미니 5m). 페널티킥은 키커·양 GK 말고 모두 박스와 원 밖.
func restart_distance(kind: String) -> float:
	if kind == "throw_in":
		return 2.0
	return 9.15 if full else 5.0


func _restart_legal(p: SimPlayer, tgt: Vector2) -> Vector2:
	if restart.is_empty() or p.is_gk:
		return tgt
	var kind: String = restart["kind"]
	var rp: Vector2 = restart["pos"]
	var taker := int(restart["taker"])
	if p.id == taker:
		return tgt
	if kind == "penalty":
		var defending := 1 - int(restart["team"])
		if in_own_box(defending, tgt):
			var g := own_goal(defending)
			tgt.x = g.x + attack_sign(defending) * (box_depth + 1.0)
		if tgt.distance_to(rp) < 9.15:
			tgt = rp + (tgt - rp).normalized() * 9.15
		return tgt
	if p.team == int(restart["team"]):
		return tgt
	var r := restart_distance(kind)
	if tgt.distance_to(rp) < r:
		var away := (tgt - rp).normalized() if tgt != rp else -Vector2(attack_sign(int(restart["team"])), 0.0)
		tgt = rp + away * (r + 0.3)
	tgt.x = clampf(tgt.x, -L * 0.5 + 0.5, L * 0.5 - 0.5)
	tgt.y = clampf(tgt.y, -W * 0.5 + 0.5, W * 0.5 - 0.5)
	return tgt


## 재개 키커: 사용자 팀은 입력(킥)으로, 시간 초과 시 자동. AI 팀은 반응 지연 뒤.
func _restart_hold_tick() -> void:
	for p in players:
		if p.action != "restart_hold":
			continue
		if holder() != p:
			p.action = ""
			continue
		var waited := tick - int(restart.get("start", tick))
		var is_user := p.team == user_team and p.id == controlled_id
		if (not is_user and waited >= ai_reaction) or waited >= restart_timeout:
			var kind: String = restart.get("kind", "")
			if kind == "penalty":
				_kick(p, "shoot", rng.randf_range(80.0, 260.0), Vector2(0, rng.randf_range(-1.0, 1.0)), false, false)
				continue
			if kind == "corner":
				var tgt := _cross_target(p.team)
				_loft(p, tgt, 28.0, "corner")
				p.action = ""
				continue
			var mate := _open_mate(p)
			if kind == "throw_in":
				_throw(p, mate.pos if mate != null else p.pos + p.facing * 10.0)
				continue
			p.action = ""
			if mate != null:
				_kick_ai_pass(p, mate)
			else:
				_kick(p, "long", 300.0, Vector2(attack_sign(p.team), 0.0), false, false)


func _setup_kickoff(team: int) -> void:
	_clear_actions()
	phase = Phase.KICKOFF
	phase_until = tick + restart_setup
	for p in players:
		if p.sent_off:
			continue
		var sign := attack_sign(p.team)
		if p.is_gk:
			p.pos = own_goal(p.team) + Vector2(sign * 1.5, 0.0)
		else:
			p.pos = _formation_spot(p)
		p.vel = Vector2.ZERO
		p.facing = Vector2(sign, 0.0)
	var field := team_players(team, false)
	var taker: SimPlayer = field[0] if not field.is_empty() else null
	if full:
		for q in field:
			if q.number == 9:
				taker = q
	if taker == null:
		_end("RESTART_IMPOSSIBLE_POC")
		return
	taker.pos = Vector2(-attack_sign(team) * 0.5, 0.0)
	ball.state = Ball.State.ATTACHED
	ball.owner_id = taker.id
	ball.pos = Vector3(0, 0, ball.r)
	ball.vel = Vector3.ZERO
	ball.last_touch_team = team
	if user_team >= 0:
		var mine := taker if team == user_team else team_players(user_team, false)[0]
		controlled_id = -1
		_set_controlled(mine.id)
	_emit("kickoff", {"team": team})


func _clock_tick() -> void:
	if in_losstime:
		if tick >= losstime_until:
			_regulation_over()
		return
	clock_ticks -= 1
	if half == 1 and not in_extra and clock_ticks <= _half_ticks:
		_half_time()
		return
	if clock_ticks <= 0:
		clock_ticks = 0
		if in_extra:
			_end("EXTRA_DRAW_POC")
			return
		in_losstime = true
		losstime_until = tick + losstime_max
		_emit("losstime")


func _regulation_over() -> void:
	in_losstime = false
	if in_extra:
		_end("EXTRA_DRAW_POC")
		return
	if score[0] != score[1] or not extra_time_enabled:
		_end("REGULATION")
		return
	in_extra = true
	clock_ticks = extra_ticks
	_emit("extra_time")
	_setup_kickoff(kickoff_team)


func _end(reason: String) -> void:
	if ended:
		return
	ended = true
	end_reason = reason
	phase = Phase.END
	ball.vel = Vector3.ZERO
	_emit("match_end", {"reason": reason, "score": score.duplicate()})


## 재현성 확인용 상태 해시(§5)
func state_hash() -> int:
	var parts: Array = [tick, score, ball.pos.snapped(Vector3.ONE * 1e-3), ball.state]
	for p in players:
		parts.append(p.pos.snapped(Vector2.ONE * 1e-3))
	return hash(str(parts))


# ---------------- 11인 모드 AI ----------------

## 공의 전진 비율(0 = 자기 골, 1 = 상대 골)
func _ball_u(team: int) -> float:
	return clampf((ball.pos.x * attack_sign(team) + L * 0.5) / L, 0.0, 1.0)


func _u_to_x(team: int, u: float) -> float:
	return attack_sign(team) * (u * L - L * 0.5)


## 역할: 공격 = carrier / support(가까운 2명) / runner(침투 1명) / form,
##       수비 = chaser(도달 최단) / press(두 번째, 길목 차단) / form
func _assign_roles_full(team: int) -> void:
	var h := holder()
	var field := team_players(team, false)
	if field.is_empty():
		return
	var b2 := ball2()
	if h != null and h.team == team:
		var near: Array = []
		var runner: SimPlayer = null
		var best_run := -INF
		for p in field:
			if p == h:
				p.role = "carrier"
				continue
			p.role = "form"
			near.append([p.pos.distance_squared_to(h.pos), p])
			if p.line == "FW" or (p.line == "MF" and absf(p.home.y) > 0.5):
				# 침투: 공보다 앞에 있고 공과 너무 멀지 않은 공격수
				var ahead := (p.pos.x - h.pos.x) * attack_sign(team)
				var s := ahead - absf(p.pos.y - h.pos.y) * 0.3 - (0.0 if p.line == "FW" else 6.0)
				if s > best_run and p.pos.distance_to(h.pos) < 35.0:
					best_run = s
					runner = p
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var n := 0
		for e in near:
			var q: SimPlayer = e[1]
			if q == runner:
				continue
			q.role = "support"
			n += 1
			if n >= 2:
				break
		if runner != null:
			runner.role = "runner"
		return
	# 수비·루즈볼
	var target := b2 + Vector2(ball.vel.x, ball.vel.y) * 0.3
	var cur: SimPlayer = null
	for p in field:
		if p.role == "chaser":
			cur = p
	var best: SimPlayer = null
	var second: SimPlayer = null
	var bt := INF
	var st := INF
	for p in field:
		var t := _time_to(p, target)
		if t < bt:
			second = best
			st = bt
			best = p
			bt = t
		elif t < st:
			second = p
			st = t
	if cur == null or cur.sent_off or bt < _time_to(cur, target) - 0.3:
		cur = best
	for p in field:
		p.role = "form"
	cur.role = "chaser"
	var press: SimPlayer = second if second != cur else best
	if press != null and press != cur and h != null:
		press.role = "press"


## 포메이션 목표 위치(공 위치·공수 상황에 따라 블록 이동). 6틱마다 갱신(판단 비용 절감).
func _formation_target(p: SimPlayer) -> Vector2:
	if tick - p.ai_target_tick < 6 and p.ai_target_tick >= 0:
		return p.ai_target
	var team := p.team
	var bu := _ball_u(team)
	var attacking := team_has_ball(team)
	var shift := (bu - 0.5) * 0.55 + (0.1 if attacking else -0.04)
	var u := clampf(p.home.x + shift, 0.05, 0.9)
	if not attacking:
		# 수비 라인은 공보다 앞으로 나가지 않는다
		u = minf(u, bu + (0.02 if p.line == "DF" else 0.12))
	if p.line == "DF":
		u = minf(u, 0.62)
	var width := 1.0 if attacking else 0.72
	var y := p.home.y * width * W * 0.45
	y += (ball.pos.y - y) * (0.18 if attacking else 0.32)
	var tgt := Vector2(_u_to_x(team, u), clampf(y, -W * 0.47, W * 0.47))
	if not attacking and p.line != "FW":
		# 근처 상대 공격수를 골 쪽에서 마크
		var g := own_goal(team)
		var mark: SimPlayer = null
		var md := 9.0
		for o in team_players(1 - team, false):
			var d := o.pos.distance_to(tgt)
			if d < md:
				md = d
				mark = o
		if mark != null:
			var goal_side := mark.pos + (g - mark.pos).normalized() * 2.0
			tgt = tgt.lerp(goal_side, 0.6)
	p.ai_target = tgt
	p.ai_target_tick = tick
	return tgt


func _ai_off_ball(p: SimPlayer) -> void:
	var h := holder()
	var sign := attack_sign(p.team)
	if h == null and p.role in ["support", "runner"]:
		_ai_go(p, _formation_target(p), 1.2)
		return
	match p.role:
		"support":
			# 패스 각도 만들기: 볼 보유자 옆·앞 대각선, 상대가 없는 쪽
			var c := h.pos
			var side: float = 1.0 if p.pos.y >= c.y else -1.0
			var fwd: float = 7.0 if p.home.x > 0.3 else -4.0
			var tgt := Vector2(c.x + sign * fwd, c.y + side * 10.0)
			tgt.y = clampf(tgt.y, -W * 0.46, W * 0.46)
			tgt.x = clampf(tgt.x, -L * 0.48, L * 0.48)
			_ai_go(p, tgt, 1.5)
		"runner":
			# 수비 뒷공간 침투(오프사이드 없음 — 아케이드)
			var c2 := h.pos
			var gx := goal_center(p.team).x
			var run_x := c2.x + sign * 18.0
			run_x = clampf(run_x * sign, -L * 0.5, absf(gx) - 6.0) * sign
			var lane := p.home.y * W * 0.25
			_ai_go(p, Vector2(run_x, lane), 1.0)
			if p.pos.distance_to(h.pos) > 6.0:
				p.dashing = false
		"press":
			# 공과 자기 골 사이 길목
			var g := own_goal(p.team)
			var b2 := ball2()
			_ai_go(p, b2 + (g - b2).normalized() * 5.0, 0.8)
		_:
			_ai_go(p, _formation_target(p), 1.2)


## 사용자 팀 수비 시 공에 가장 빨리 닿는 선수로 자동 전환(쿨다운 0.6초)
func _auto_switch() -> void:
	if tick < _auto_switch_next or team_has_ball(user_team):
		return
	var me := controlled()
	if me != null and me.busy(tick):
		return
	var b2 := ball2()
	var best: SimPlayer = null
	var bt := INF
	for p in team_players(user_team, false):
		var t := _time_to(p, b2)
		if t < bt:
			bt = t
			best = p
	if best == null or best == me:
		return
	var my_t := _time_to(me, b2) if me != null else INF
	if my_t - bt > 0.5:
		_set_controlled(best.id)
		_auto_switch_next = tick + 36


## 킥오프·재개 위치(11인)
func _formation_spot_full(p: SimPlayer) -> Vector2:
	var team := p.team
	if phase == Phase.RESTART and not restart.is_empty():
		var rp: Vector2 = restart["pos"]
		p.ai_target_tick = -1000
		var tgt := _formation_target(p)
		if p.team != restart["team"] and tgt.distance_to(rp) < 9.15:
			tgt = rp + (tgt - rp).normalized() * 9.15
		return tgt
	# 킥오프: 자기 진영 안
	var u := minf(p.home.x, 0.46)
	var y := p.home.y * W * 0.42
	if team == kickoff_team and p.line == "FW" and p.number == 10:
		return Vector2(-attack_sign(team) * 0.8, 1.5)
	return Vector2(_u_to_x(team, u), y)


## 11인 모드 패스 판단: 압박 시 탈출 패스, 침투 선수에게 스루 패스, 앞선 동료에게 전진 패스
func _ai_full_pass(p: SimPlayer, nd: float) -> bool:
	var sign := attack_sign(p.team)
	var best: SimPlayer = null
	var best_s := -INF
	for q in team_players(p.team, false):
		if q == p:
			continue
		var d := q.pos.distance_to(p.pos)
		if d < 6.0 or d > 38.0:
			continue
		var blocked := false
		for o in team_players(1 - p.team):
			if _seg_dist(p.pos, q.pos, o.pos) < 1.8:
				blocked = true
				break
		if blocked:
			continue
		var gain := (q.pos.x - p.pos.x) * sign
		var s := gain - d * 0.15 + (8.0 if q.role == "runner" else 0.0)
		if s > best_s:
			best_s = s
			best = q
	if best == null:
		return false
	var pressed := nd < 3.5
	var chance := 0.85 if pressed else (0.45 if best_s > 10.0 else 0.12)
	if rng.randf() > chance:
		return false
	if best.role == "runner" and best_s > 12.0:
		# 스루 패스: 달리는 앞 공간으로
		var lead := best.pos + Vector2(sign * 6.0, 0.0)
		var dist := p.pos.distance_to(lead)
		_kick(p, "pass", 80.0 if dist < 22.0 else 320.0, (lead - p.pos).normalized(), false, false)
	else:
		_kick_ai_pass(p, best)
	return true
