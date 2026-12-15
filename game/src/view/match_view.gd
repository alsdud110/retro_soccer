## 경기 화면(View). sim 상태를 읽기만 하고, 입력을 틱 단위로 sim에 넘긴다.
## 그래픽: CC0 리깅 선수 모델, 절차 생성 경기장, 사이드뷰 추적 카메라, 아케이드 HUD, 효과·효과음.
extends Node3D

const BALL_SHADER := preload("res://assets/shaders/ball.gdshader")
const SPECIAL_NAMES: Dictionary = {"comet": "COMET SHOT", "ghost": "GHOST DRIBBLE", "sweep": "CYCLONE TACKLE", "wall": "IRON WALL"}
const SPECIAL_COLORS: Dictionary = {"comet": Color(1.0, 0.55, 0.1), "ghost": Color(0.35, 0.75, 1.0), "sweep": Color(1.0, 0.25, 0.3), "wall": Color(0.4, 1.0, 0.5)}

## 팀(국가 코드·유니폼). 국가명은 실명, 유니폼은 자체 디자인(U2 결정).
var teams: Array = [
	{"code": "KOR", "kit": {"shirt": Color(0.86, 0.1, 0.14), "shirt2": Color(1, 1, 1), "shorts": Color(0.08, 0.12, 0.35), "socks": Color(0.86, 0.1, 0.14), "pattern": 0, "number": Color.WHITE},
		"gk": {"shirt": Color(0.1, 0.7, 0.35), "shirt2": Color(0.05, 0.3, 0.15), "shorts": Color(0.05, 0.3, 0.15), "socks": Color(0.1, 0.7, 0.35), "gloves": Color(0.95, 0.95, 0.95), "number": Color.WHITE}},
	{"code": "BRA", "kit": {"shirt": Color(1.0, 0.85, 0.1), "shirt2": Color(0.05, 0.55, 0.25), "shorts": Color(0.1, 0.25, 0.75), "socks": Color(0.97, 0.97, 0.97), "pattern": 0, "number": Color(0.05, 0.35, 0.2)},
		"gk": {"shirt": Color(0.25, 0.25, 0.3), "shirt2": Color(0.6, 0.6, 0.65), "shorts": Color(0.12, 0.12, 0.15), "socks": Color(0.25, 0.25, 0.3), "gloves": Color(0.9, 0.9, 0.2), "number": Color.WHITE}},
]

var sim: MatchSim
var clock: SimClock
var collector := InputCollector.new()
var tuning: Tuning
var touch: TouchControls
var hud: Hud
var sfx: Sfx
var fx: Fx
var stadium: Stadium
var cam: Camera3D
var wide: bool = false

var _models: Array[PlayerModel] = []
var _ball: MeshInstance3D
var _ball_mat: ShaderMaterial
var _ball_shadow: MeshInstance3D
var _cursor: Label3D
var _target: Label3D
var _cam_pos := Vector3(0, 11, 20)
var _cam_look := Vector3.ZERO
var _shake: float = 0.0
var _zoom_t: float = 0.0
var _zoom_target := Vector3.ZERO
var _echo_t: float = 0.0
var _shot_frames: int = 0
var _excite_hold: float = 0.0


func _ready() -> void:
	_setup_input_actions()
	tuning = Tuning.load_from()
	if not tuning.is_ok():
		push_error("tuning 로드 실패: %s" % tuning.error)
	clock = SimClock.from_tuning(tuning)
	_create_sim()
	stadium = Stadium.new()
	add_child(stadium)
	stadium.build(sim, [teams[0]["kit"]["shirt"], teams[1]["kit"]["shirt"]])
	_apply_quality()
	_build_actors()
	fx = Fx.new()
	add_child(fx)
	fx.cam = cam
	sfx = Sfx.new()
	add_child(sfx)
	sfx.start_crowd()
	sfx.set_crowd_excitement(0.2)
	hud = Hud.new()
	add_child(hud)
	hud.build(teams)
	hud.again_pressed.connect(_restart_match)
	hud.cam_pressed.connect(func() -> void: wide = not wide)
	hud.ctrl_pressed.connect(func() -> void:
		touch.scheme_b = not touch.scheme_b
		hud.ctrl_btn.text = "CTRL B" if touch.scheme_b else "CTRL A")
	var tl := CanvasLayer.new()
	tl.layer = 4
	add_child(tl)
	touch = TouchControls.new()
	touch.collector = collector
	tl.add_child(touch)
	print("[GAME] boot ok | godot=%s | renderer=%s | os=%s" % [
		Engine.get_version_info().string, RenderingServer.get_current_rendering_method(), OS.get_name()])


## 모바일 품질: 3D 해상도 축소(레트로 질감 겸), 그림자 지도 축소, 글로우 끔
func _apply_quality() -> void:
	var mobile := OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--mobile-quality")
	if not mobile:
		return
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.55
	RenderingServer.directional_shadow_atlas_set_size(1024, true)
	stadium.sun.directional_shadow_max_distance = 45.0
	var we: WorldEnvironment = stadium.find_children("*", "WorldEnvironment", false, false)[0]
	we.environment.glow_enabled = false


func _create_sim() -> void:
	var autoplay := OS.get_cmdline_user_args().has("--autoplay")
	sim = MatchSim.new(tuning, 4242 if autoplay else int(Time.get_unix_time_from_system()) % 100000, -1 if autoplay else 0)


func _restart_match() -> void:
	_create_sim()
	hud.hide_end()
	for m in _models:
		m.set_mood("")


# ---------------- 입력 ----------------

func _setup_input_actions() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"act_a": [KEY_J, KEY_Z], "act_b": [KEY_K, KEY_X], "act_c": [KEY_L, KEY_C],
		"slot_1": [KEY_1], "slot_2": [KEY_2], "slot_3": [KEY_3], "slot_4": [KEY_4],
	}
	for action in keys.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0]}
	for action in axes.keys():
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[action][0]
		jm.axis_value = axes[action][1]
		InputMap.action_add_event(action, jm)
	var pads := {"act_a": JOY_BUTTON_X, "act_b": JOY_BUTTON_A, "act_c": JOY_BUTTON_B}
	for action in pads.keys():
		var jb := InputEventJoypadButton.new()
		jb.button_index = pads[action]
		InputMap.action_add_event(action, jb)


# ---------------- 진행 ----------------

func _process(delta: float) -> void:
	collector.poll_devices()
	var steps := clock.advance(delta)
	for i in steps:
		sim.step(collector.make_frame())
		_consume_events()
	_render(delta)
	_debug_capture()


func _debug_capture() -> void:
	_shot_frames += 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots=") and _shot_frames % 300 == 0:
			var n := _shot_frames / 300
			get_viewport().get_texture().get_image().save_png("%s/shot_%02d.png" % [a.trim_prefix("--shots="), n])
			print("[GAME] shot %d tick %d score %s fps %d" % [n, sim.tick, str(sim.score), Engine.get_frames_per_second()])
			if n >= 10:
				get_tree().quit()
		if a.begins_with("--screenshot=") and _shot_frames == 240:
			var path := a.trim_prefix("--screenshot=")
			var err := get_viewport().get_texture().get_image().save_png(path)
			print("[GAME] screenshot %s err=%d" % [path, err])
			get_tree().quit(err)


func _consume_events() -> void:
	for e in sim.events:
		if OS.is_debug_build() and e["type"] in ["kick", "switch", "special", "goal", "match_end"]:
			print("[GAME] ev %s" % str(e))
		match e["type"]:
			"kick":
				var kp := sim.get_player(int(e["id"]))
				var kind: String = e["kind"]
				var anim_kind := "shot" if kind == "shoot" else ("pass" if kind == "pass" else "kick")
				if kp.is_gk and kind == "pass":
					anim_kind = "throw"
				_models[kp.id].trigger(anim_kind, float(e["speed"]) / 20.0)
				sfx.play("kick_hard" if kind == "shoot" else "kick", -2.0 if kind == "pass" else 0.0, randf_range(0.92, 1.08))
			"shot":
				_excite_hold = 1.2
				if e.get("special", "") == "comet":
					sfx.play("special_hit", 2.0)
					_shake = 0.5
					hud.flash(0.5, Color(1, 0.6, 0.2))
					fx.burst(_v3(sim.ball.pos), SPECIAL_COLORS["comet"], 40, 9.0, 0.2, 0.5, -4.0)
			"special":
				var sp := sim.get_player(int(e["id"]))
				var sname: String = e["name"]
				hud.cutin(SPECIAL_NAMES.get(sname, "SPECIAL"), "%s  No.%d" % [teams[sp.team]["code"], sp.number])
				hud.flash(0.35, SPECIAL_COLORS.get(sname, Color.WHITE))
				sfx.play("special", 0.0)
				_models[sp.id].set_flash(1.0)
				var target := sp
				if sname == "wall":
					target = sim.gk_of(sp.team)
					_models[target.id].set_flash(1.2)
				fx.burst(Vector3(target.pos.x, 1.0, target.pos.y), SPECIAL_COLORS.get(sname, Color.WHITE), 36, 6.0, 0.16, 0.7, -2.0)
				_zoom_t = 0.9
				_zoom_target = Vector3(target.pos.x, 1.0, target.pos.y)
			"save":
				sfx.play("catch")
				sfx.play("crowd_ooh", -3.0)
				hud.banner("SAVE!", Color(0.6, 1.0, 0.7), 1.0, 72)
			"post":
				sfx.play("post")
				sfx.play("crowd_ooh", -2.0)
				hud.banner("POST!", Color(1, 1, 1), 0.9, 72)
			"tackle_win":
				sfx.play("tackle", -2.0)
			"goal":
				var team := int(e["team"])
				sfx.play("net")
				sfx.play("crowd_cheer", 2.0)
				sfx.play("whistle_long", -4.0)
				stadium.net_hit(1.0 if team == 0 else -1.0, _v3(sim.ball.pos))
				stadium.set_excite(1.0)
				_excite_hold = 4.0
				hud.banner("GOAL!!", Color(1, 0.88, 0.25), 2.2, 120)
				hud.flash(0.6)
				fx.confetti(Vector3(sim.ball.pos.x * 0.8, 0, 0), [teams[team]["kit"]["shirt"], teams[team]["kit"]["shirt2"], Color.WHITE])
				_zoom_t = 1.6
				_zoom_target = _v3(sim.ball.pos)
				for m_i in _models.size():
					_models[m_i].set_mood("celebrate" if sim.players[m_i].team == team else "sad")
			"foul":
				sfx.play("whistle")
				var txt := "FOUL"
				var col := Color(1, 1, 1)
				if e["card"] == "yellow":
					txt = "YELLOW CARD"
					col = Color(1, 0.9, 0.2)
				elif e["card"] == "red":
					txt = "RED CARD!"
					col = Color(1, 0.25, 0.2)
				hud.banner(txt, col, 1.4, 80)
			"out":
				sfx.play("whistle", -6.0)
				hud.banner(String(e["kind"]).replace("_", " ").to_upper(), Color(0.95, 0.95, 1.0), 1.0, 56)
			"kickoff":
				sfx.play("whistle", -3.0)
				for m in _models:
					m.set_mood("")
			"losstime":
				hud.banner("LOSS TIME", Color(1, 1, 1), 1.2, 64)
			"extra_time":
				sfx.play("whistle_long")
				hud.banner("V-GOAL!", Color(1, 0.85, 0.4), 2.0, 96)
			"match_end":
				sfx.play("whistle_end")
				stadium.set_excite(0.8)
				_show_end(str(e["reason"]))


func _show_end(reason: String) -> void:
	var title := "DRAW"
	if sim.score[0] > sim.score[1]:
		title = "%s WIN!" % teams[0]["code"]
	elif sim.score[1] > sim.score[0]:
		title = "%s WIN!" % teams[1]["code"]
	hud.show_end(title, "FULL TIME  %s %d - %d %s\n(%s)" % [teams[0]["code"], sim.score[0], sim.score[1], teams[1]["code"], reason])


# ---------------- 월드 ----------------

func _v3(p: Vector3) -> Vector3:
	return Vector3(p.x, p.z, p.y)


func _build_actors() -> void:
	for p in sim.players:
		var m := PlayerModel.new()
		add_child(m)
		var t: Dictionary = teams[p.team]
		m.setup(t["gk"] if p.is_gk else t["kit"], p.number, p.is_gk)
		_models.append(m)
	_ball = MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.17
	bs.height = 0.34
	bs.radial_segments = 16
	bs.rings = 10
	_ball.mesh = bs
	_ball_mat = ShaderMaterial.new()
	_ball_mat.shader = BALL_SHADER
	_ball.material_override = _ball_mat
	add_child(_ball)
	_ball_shadow = MeshInstance3D.new()
	var sh := CylinderMesh.new()
	sh.top_radius = 0.2
	sh.bottom_radius = 0.2
	sh.height = 0.005
	_ball_shadow.mesh = sh
	var shm := StandardMaterial3D.new()
	shm.albedo_color = Color(0, 0, 0, 0.4)
	shm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ball_shadow.material_override = shm
	_ball_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ball_shadow)
	_cursor = _arrow(Color(1, 0.92, 0.2), 96)
	_target = _arrow(Color(1, 1, 1, 0.85), 64)
	cam = Camera3D.new()
	cam.fov = 36
	cam.far = 400
	add_child(cam)
	cam.current = true


func _arrow(c: Color, size: int) -> Label3D:
	var l := Label3D.new()
	l.text = "▼"
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = c
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	add_child(l)
	return l


# ---------------- 렌더 ----------------

func _render(delta: float) -> void:
	var h := sim.holder()
	for i in sim.players.size():
		var p := sim.players[i]
		_models[i].update_from(p, sim.tick, delta, h == p)
	_effects(delta)
	# 볼
	var b := sim.ball
	var bp := _v3(b.pos)
	bp.y = maxf(bp.y, 0.17)
	var travel := Vector3(b.vel.x, 0, b.vel.y) * delta
	if travel.length() > 0.0001:
		var axis := Vector3.UP.cross(travel.normalized())
		_ball.rotate(axis.normalized(), travel.length() / 0.17)
	_ball.position = bp
	_ball_shadow.position = Vector3(b.pos.x, 0.02, b.pos.y)
	var hgt := maxf(b.pos.z, 0.0)
	_ball_shadow.scale = Vector3.ONE * clampf(1.0 - hgt * 0.08, 0.4, 1.0)
	var comet := b.special_kind == "comet" and b.is_loose()
	_ball_mat.set_shader_parameter("glow", 1.0 if comet else 0.0)
	var fast := b.is_loose() and b.vel.length() > 16.0
	fx.update_trail(bp, comet or fast, Color(1.0, 0.55, 0.15, 0.9) if comet else Color(1, 1, 1, 0.45), 0.32 if comet else 0.13)
	if comet and randf() < 0.6:
		fx.burst(bp, Color(1, 0.6, 0.15), 4, 2.0, 0.22, 0.35, 0.0)
	# 표시
	var me := sim.controlled()
	_cursor.visible = me != null and not me.sent_off
	if me != null:
		_cursor.position = Vector3(me.pos.x, 2.55 + sin(Time.get_ticks_msec() * 0.01) * 0.08, me.pos.y)
	_target.visible = false
	if me != null and h == me:
		var mv := collector.touch_move if collector.touch_move != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.2)
		var f_dir := InputFrame.vector_to_dir(mv)
		var want := InputFrame.dir_vector(f_dir) if f_dir != 0 else me.facing
		var tgt := sim.pass_target(me, want)
		if tgt != null:
			_target.visible = true
			_target.position = Vector3(tgt.pos.x, 2.45, tgt.pos.y)
	touch.attacking = sim.team_has_ball(sim.user_team) if sim.user_team >= 0 else true
	_camera(delta)
	# 관중
	_excite_hold = maxf(_excite_hold - delta, 0.0)
	var near_goal := absf(b.pos.x) > sim.L * 0.5 - 14.0
	var ex := 0.15 + (0.35 if near_goal else 0.0) + (0.5 if _excite_hold > 0.0 else 0.0)
	stadium.set_excite(ex)
	sfx.set_crowd_excitement(ex)
	stadium.update(delta)
	fx.update(delta)
	# HUD
	hud.set_score(sim.score)
	var secs := int(ceil(sim.clock_ticks / 60.0))
	var period := "1ST"
	if sim.in_losstime:
		period = "LOSS TIME"
	elif sim.in_extra:
		period = "V-GOAL"
	hud.set_clock(secs, period)
	var hint := ""
	if h != null and h.is_gk and h.team == sim.user_team:
		hint = "GK BALL: B THROW / C KICK"
	elif me != null and h == me and me.action == "restart_hold":
		hint = "RESTART: A SHOOT / B PASS / C LOB"
	hud.info.text = hint + ("\n%d FPS" % Engine.get_frames_per_second())
	hud.update(delta)


func _effects(delta: float) -> void:
	_echo_t -= delta
	if _echo_t > 0.0:
		return
	_echo_t = 0.06
	for i in sim.players.size():
		var p := sim.players[i]
		if sim.tick >= p.action_until:
			continue
		match p.action:
			"ghost":
				fx.echo(_models[i], SPECIAL_COLORS["ghost"], 0.4)
			"comet":
				fx.echo(_models[i], SPECIAL_COLORS["comet"], 0.3)
				fx.burst(Vector3(p.pos.x, 0.3, p.pos.y), Color(1, 0.7, 0.2), 6, 3.0, 0.14, 0.4, 2.0)
			"sweep":
				fx.echo(_models[i], SPECIAL_COLORS["sweep"], 0.3)
	for i in sim.players.size():
		var g := sim.players[i]
		if g.is_gk and g.gk_wall_until > sim.tick:
			fx.burst(Vector3(g.pos.x, 1.2, g.pos.y), SPECIAL_COLORS["wall"], 5, 2.5, 0.16, 0.5, 1.0)


## 원작풍 사이드뷰: 관중석 쪽에서 내려다보며 볼을 가로로 추적
func _camera(delta: float) -> void:
	var b := sim.ball
	var lead := Vector3(clampf(b.vel.x * 0.35, -5, 5), 0, 0)
	var fx_ := clampf(b.pos.x + lead.x, -sim.L * 0.5 + 9.0, sim.L * 0.5 - 9.0)
	var fz := clampf(b.pos.y * 0.45, -7.0, 7.0)
	var hgt := 7.8
	var dist := 17.0
	if wide:
		hgt = 13.0
		dist = 27.0
	if b.pos.z > 3.0:
		hgt += 2.0
		dist += 3.0
	var want_look := Vector3(fx_, 1.1, fz - 2.5)
	var want_pos := Vector3(fx_, hgt, fz + dist)
	var fov := 36.0
	if _zoom_t > 0.0:
		_zoom_t -= delta
		var k := clampf(_zoom_t / 0.4, 0.0, 1.0)
		want_look = want_look.lerp(_zoom_target, 0.8 * k)
		want_pos = want_pos.lerp(_zoom_target + Vector3(0, 5.5, 11.0), 0.55 * k)
		fov = lerpf(36.0, 30.0, k)
	var rate := clampf(delta * 3.2, 0.0, 1.0)
	_cam_pos = _cam_pos.lerp(want_pos, rate)
	_cam_look = _cam_look.lerp(want_look, rate)
	cam.fov = lerpf(cam.fov, fov, rate)
	var shake := Vector3.ZERO
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		shake = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.5
	cam.look_at_from_position(_cam_pos + shake, _cam_look, Vector3.UP)
