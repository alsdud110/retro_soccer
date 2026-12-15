## 경기 화면(View). sim 상태를 읽기만 하고, 입력을 틱 단위로 sim에 넘긴다.
## 그래픽은 임시 도형(캡슐·구·상자). 사이드뷰 카메라(노멀·와이드).
extends Node3D

const TEAM_COLORS: Array[Color] = [Color(0.2, 0.42, 0.95), Color(0.92, 0.22, 0.2)]
const GK_COLORS: Array[Color] = [Color(0.15, 0.75, 0.35), Color(0.95, 0.75, 0.15)]
const SPECIAL_NAMES: Dictionary = {"comet": "COMET SHOT!", "ghost": "GHOST DRIBBLE!", "sweep": "SWEEP TACKLE!", "wall": "IRON WALL!"}

var sim: MatchSim
var clock: SimClock
var collector := InputCollector.new()
var tuning: Tuning
var touch: TouchControls
var cam: Camera3D
var wide: bool = false
var _cam_x: float = 0.0
var _shake: float = 0.0

var _player_nodes: Array[Node3D] = []
var _player_meshes: Array[MeshInstance3D] = []
var _ball_node: MeshInstance3D
var _ball_mat: StandardMaterial3D
var _ball_shadow: MeshInstance3D
var _marker: MeshInstance3D
var _target_marker: MeshInstance3D
var _trail: Array[MeshInstance3D] = []
var _trail_i: int = 0

var _score_label: Label
var _clock_label: Label
var _banner: Label
var _banner_time: float = 0.0
var _info: Label
var _end_panel: Panel
var _end_label: Label
var _shot_frames: int = 0


func _ready() -> void:
	_setup_input_actions()
	tuning = Tuning.load_from()
	if not tuning.is_ok():
		push_error("tuning 로드 실패: %s" % tuning.error)
	clock = SimClock.from_tuning(tuning)
	_new_match()
	_build_world()
	_build_hud()
	print("[GAME] boot ok | godot=%s | renderer=%s | os=%s" % [
		Engine.get_version_info().string, RenderingServer.get_current_rendering_method(), OS.get_name()])


func _new_match() -> void:
	var autoplay := OS.get_cmdline_user_args().has("--autoplay")
	sim = MatchSim.new(tuning, 4242 if autoplay else int(Time.get_unix_time_from_system()) % 100000, -1 if autoplay else 0)
	if _end_panel != null:
		_end_panel.visible = false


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


func _process(delta: float) -> void:
	collector.poll_devices()
	var steps := clock.advance(delta)
	for i in steps:
		sim.step(collector.make_frame())
		_consume_events()
	_render(delta)
	_shot_frames += 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots=") and _shot_frames % 360 == 0:
			var n := _shot_frames / 360
			get_viewport().get_texture().get_image().save_png("%s/shot_%02d.png" % [a.trim_prefix("--shots="), n])
			print("[GAME] shot %d tick %d score %s events %d" % [n, sim.tick, str(sim.score), sim.event_log.size()])
			if n >= 8:
				get_tree().quit()
		if a.begins_with("--screenshot=") and _shot_frames == 240:
			var path := a.trim_prefix("--screenshot=")
			var err := get_viewport().get_texture().get_image().save_png(path)
			print("[GAME] screenshot %s err=%d" % [path, err])
			get_tree().quit(err)


func _consume_events() -> void:
	for e in sim.events:
		if OS.is_debug_build() and e["type"] in ["kick", "switch", "dash", "special", "goal", "match_end"]:
			print("[GAME] ev %s" % str(e))
		match e["type"]:
			"goal":
				_show_banner("GOAL!", TEAM_COLORS[int(e["team"])].lightened(0.3))
				_shake = 0.6
			"save":
				_show_banner("SAVE!" if e["type"] == "save" else "", Color(0.8, 1.0, 0.8))
			"special":
				_show_banner(SPECIAL_NAMES.get(e["name"], "SPECIAL!"), Color(1.0, 0.85, 0.3))
			"special_blocked":
				if int(sim.get_player(int(e["id"])).team) == sim.user_team:
					_show_banner("(not now)", Color(0.8, 0.8, 0.8), 0.6)
			"foul":
				var txt := "FOUL"
				if e["card"] == "yellow":
					txt = "FOUL - YELLOW CARD"
				elif e["card"] == "red":
					txt = "FOUL - RED CARD!"
				_show_banner(txt, Color(1, 0.9, 0.4))
			"out":
				_show_banner(String(e["kind"]).replace("_", " ").to_upper(), Color(0.9, 0.9, 0.9), 1.0)
			"losstime":
				_show_banner("LOSS TIME", Color(1, 1, 1), 1.2)
			"extra_time":
				_show_banner("EXTRA TIME - V GOAL", Color(1, 0.9, 0.5), 2.0)
			"kickoff":
				pass
			"match_end":
				_show_end(str(e["reason"]))


func _show_banner(text: String, color: Color, secs: float = 1.6) -> void:
	_banner.text = text
	_banner.modulate = color
	_banner_time = secs


# ---------------- 월드 ----------------

func _mat(c: Color, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _box(size: Vector3, pos: Vector3, c: Color, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi


func _build_world() -> void:
	var L := sim.L
	var W := sim.W
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.55, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.1
	add_child(sun)
	# 잔디: 바깥 + 줄무늬
	_box(Vector3(L + 24, 0.1, W + 24), Vector3(0, -0.06, 0), Color(0.16, 0.42, 0.18))
	var bands := 12
	for i in bands:
		var w := L / bands
		var shade := Color(0.22, 0.56, 0.24) if i % 2 == 0 else Color(0.19, 0.5, 0.21)
		_box(Vector3(w, 0.02, W), Vector3(-L * 0.5 + w * (i + 0.5), 0.0, 0), shade)
	var lc := Color(0.95, 0.95, 0.95)
	var t := 0.12
	_box(Vector3(L, 0.03, t), Vector3(0, 0.02, -W * 0.5), lc)
	_box(Vector3(L, 0.03, t), Vector3(0, 0.02, W * 0.5), lc)
	_box(Vector3(t, 0.03, W), Vector3(-L * 0.5, 0.02, 0), lc)
	_box(Vector3(t, 0.03, W), Vector3(L * 0.5, 0.02, 0), lc)
	_box(Vector3(t, 0.03, W), Vector3(0, 0.02, 0), lc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 6.0
	tm.outer_radius = 6.12
	ring.mesh = tm
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = Vector3(0, 0.02, 0)
	ring.material_override = _mat(lc)
	add_child(ring)
	for sx in [-1.0, 1.0]:
		var gx: float = sx * L * 0.5
		var bx: float = gx - sx * sim.box_depth
		_box(Vector3(t, 0.03, sim.box_hw * 2.0), Vector3(bx, 0.02, 0), lc)
		_box(Vector3(sim.box_depth, 0.03, t), Vector3((gx + bx) * 0.5, 0.02, -sim.box_hw), lc)
		_box(Vector3(sim.box_depth, 0.03, t), Vector3((gx + bx) * 0.5, 0.02, sim.box_hw), lc)
		_build_goal(gx, sx)
	# 선수
	for p in sim.players:
		var root := Node3D.new()
		add_child(root)
		var body := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.38
		cm.height = 1.75
		body.mesh = cm
		body.position = Vector3(0, 0.9, 0)
		body.material_override = _mat(GK_COLORS[p.team] if p.is_gk else TEAM_COLORS[p.team])
		root.add_child(body)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.26
		sm.height = 0.52
		head.mesh = sm
		head.position = Vector3(0, 1.95, 0)
		head.material_override = _mat(Color(0.95, 0.8, 0.65))
		root.add_child(head)
		var lbl := Label3D.new()
		lbl.text = str(p.number)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0, 2.6, 0)
		lbl.font_size = 64
		lbl.pixel_size = 0.01
		lbl.outline_size = 12
		root.add_child(lbl)
		_player_nodes.append(root)
		_player_meshes.append(body)
	# 볼·그림자
	_ball_node = MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.2
	bs.height = 0.4
	_ball_node.mesh = bs
	_ball_mat = _mat(Color(1, 1, 1))
	_ball_node.material_override = _ball_mat
	add_child(_ball_node)
	_ball_shadow = MeshInstance3D.new()
	var sh := CylinderMesh.new()
	sh.top_radius = 0.25
	sh.bottom_radius = 0.25
	sh.height = 0.01
	_ball_shadow.mesh = sh
	_ball_shadow.material_override = _mat(Color(0, 0, 0, 0.45), true)
	add_child(_ball_shadow)
	for i in 14:
		var tr := MeshInstance3D.new()
		var tsm := SphereMesh.new()
		tsm.radius = 0.18
		tsm.height = 0.36
		tr.mesh = tsm
		tr.material_override = _mat(Color(1.0, 0.75, 0.2, 0.6), true)
		tr.visible = false
		add_child(tr)
		_trail.append(tr)
	# 조작 표시·패스 타깃
	_marker = MeshInstance3D.new()
	var mk := TorusMesh.new()
	mk.inner_radius = 0.6
	mk.outer_radius = 0.75
	_marker.mesh = mk
	_marker.scale = Vector3(1, 0.1, 1)
	_marker.material_override = _mat(Color(1, 0.95, 0.2), true)
	add_child(_marker)
	_target_marker = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 0.0
	cone.height = 0.6
	_target_marker.mesh = cone
	_target_marker.material_override = _mat(Color(1, 0.95, 0.2), true)
	add_child(_target_marker)
	cam = Camera3D.new()
	cam.fov = 42
	add_child(cam)
	cam.current = true


func _build_goal(gx: float, sx: float) -> void:
	var white := Color(1, 1, 1)
	var hw := sim.goal_hw + 0.06
	var h := sim.goal_h
	for sy in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.09
		cyl.bottom_radius = 0.09
		cyl.height = h
		post.mesh = cyl
		post.position = Vector3(gx, h * 0.5, sy * hw)
		post.material_override = _mat(white)
		add_child(post)
	var bar := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.09
	bc.bottom_radius = 0.09
	bc.height = hw * 2.0
	bar.mesh = bc
	bar.rotation_degrees = Vector3(90, 0, 0)
	bar.position = Vector3(gx, h, 0)
	bar.material_override = _mat(white)
	add_child(bar)
	var depth := 1.6
	var net := _mat(Color(1, 1, 1, 0.25), true)
	var back := _box(Vector3(0.03, h, hw * 2.0), Vector3(gx + sx * depth, h * 0.5, 0), Color.WHITE)
	back.material_override = net
	var top := _box(Vector3(depth, 0.03, hw * 2.0), Vector3(gx + sx * depth * 0.5, h, 0), Color.WHITE)
	top.material_override = net
	for sy in [-1.0, 1.0]:
		var side := _box(Vector3(depth, h, 0.03), Vector3(gx + sx * depth * 0.5, h * 0.5, sy * hw), Color.WHITE)
		side.material_override = net


# ---------------- HUD ----------------

func _label(text: String, size: int, pos: Vector2, parent: Node) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	touch = TouchControls.new()
	touch.collector = collector
	layer.add_child(touch)
	var top := Control.new()
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(top)
	_score_label = _label("", 36, Vector2.ZERO, top)
	_score_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.position = Vector2(-200, 10)
	_score_label.size = Vector2(400, 50)
	_clock_label = _label("", 26, Vector2.ZERO, top)
	_clock_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.position = Vector2(-200, 52)
	_clock_label.size = Vector2(400, 40)
	_banner = _label("", 64, Vector2.ZERO, top)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.position = Vector2(-400, -140)
	_banner.size = Vector2(800, 90)
	_info = _label("", 20, Vector2(16, 100), top)
	var cam_btn := Button.new()
	cam_btn.text = "CAM"
	cam_btn.position = Vector2(16, 12)
	cam_btn.custom_minimum_size = Vector2(110, 56)
	cam_btn.add_theme_font_size_override("font_size", 22)
	cam_btn.focus_mode = Control.FOCUS_NONE
	cam_btn.pressed.connect(func() -> void: wide = not wide)
	layer.add_child(cam_btn)
	var ctl_btn := Button.new()
	ctl_btn.text = "CTRL: A"
	ctl_btn.position = Vector2(136, 12)
	ctl_btn.custom_minimum_size = Vector2(140, 56)
	ctl_btn.add_theme_font_size_override("font_size", 22)
	ctl_btn.focus_mode = Control.FOCUS_NONE
	ctl_btn.pressed.connect(func() -> void:
		touch.scheme_b = not touch.scheme_b
		ctl_btn.text = "CTRL: B" if touch.scheme_b else "CTRL: A")
	layer.add_child(ctl_btn)
	_end_panel = Panel.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.position = Vector2(-300, -130)
	_end_panel.size = Vector2(600, 260)
	_end_panel.visible = false
	layer.add_child(_end_panel)
	_end_label = _label("", 36, Vector2(20, 30), _end_panel)
	_end_label.size = Vector2(560, 120)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := Button.new()
	again.text = "PLAY AGAIN"
	again.position = Vector2(170, 170)
	again.custom_minimum_size = Vector2(260, 64)
	again.add_theme_font_size_override("font_size", 28)
	again.pressed.connect(_new_match)
	_end_panel.add_child(again)


func _show_end(reason: String) -> void:
	_end_panel.visible = true
	var result := "DRAW"
	if sim.score[0] > sim.score[1]:
		result = "YOU WIN!"
	elif sim.score[1] > sim.score[0]:
		result = "YOU LOSE"
	_end_label.text = "FULL TIME  %d - %d\n%s  (%s)" % [sim.score[0], sim.score[1], result, reason]


# ---------------- 렌더 ----------------

func _render(delta: float) -> void:
	for i in sim.players.size():
		var p := sim.players[i]
		var node := _player_nodes[i]
		node.visible = not p.sent_off
		node.position = Vector3(p.pos.x, 0, p.pos.y)
		node.rotation.y = atan2(-p.facing.y, p.facing.x)
		var lying := (p.action in ["slide", "sweep", "down"] and sim.tick < p.action_until) or (p.is_gk and (p.gk_diving or p.gk_state == "DOWN"))
		var mesh := _player_meshes[i]
		mesh.rotation_degrees = Vector3(0, 0, -75) if lying else Vector3.ZERO
		mesh.position = Vector3(0, 0.45 if lying else 0.9, 0)
		var mat := mesh.material_override as StandardMaterial3D
		var base := GK_COLORS[p.team] if p.is_gk else TEAM_COLORS[p.team]
		if p.action == "ghost" and sim.tick < p.action_until:
			mat.albedo_color = Color(base, 0.45)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		elif p.action == "comet" and sim.tick < p.action_until:
			mat.albedo_color = base.lightened(0.5)
		else:
			mat.albedo_color = base
	var b := sim.ball
	_ball_node.position = Vector3(b.pos.x, maxf(b.pos.z, 0.2), b.pos.y)
	_ball_shadow.position = Vector3(b.pos.x, 0.03, b.pos.y)
	var comet := b.special_kind == "comet" and b.is_loose()
	_ball_mat.albedo_color = Color(1.0, 0.7, 0.2) if comet else Color(1, 1, 1)
	if comet:
		var tr := _trail[_trail_i % _trail.size()]
		tr.position = _ball_node.position
		tr.visible = true
		tr.scale = Vector3.ONE
		_trail_i += 1
	for tr in _trail:
		if tr.visible:
			tr.scale *= 0.9
			if tr.scale.x < 0.15:
				tr.visible = false
	var me := sim.controlled()
	_marker.visible = me != null and not me.sent_off
	if me != null:
		_marker.position = Vector3(me.pos.x, 0.05, me.pos.y)
	_target_marker.visible = false
	if me != null and sim.holder() == me:
		var f_dir := InputFrame.vector_to_dir(collector.touch_move if collector.touch_move != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.2))
		var want := InputFrame.dir_vector(f_dir) if f_dir != 0 else me.facing
		var tgt := sim.pass_target(me, want)
		if tgt != null:
			_target_marker.visible = true
			_target_marker.position = Vector3(tgt.pos.x, 3.1 + sin(Time.get_ticks_msec() * 0.008) * 0.15, tgt.pos.y)
	# 카메라(사이드뷰)
	var want_x := clampf(b.pos.x, -sim.L * 0.5 + 12.0, sim.L * 0.5 - 12.0)
	_cam_x = lerpf(_cam_x, want_x, clampf(delta * 4.0, 0.0, 1.0))
	var h := 26.0 if wide else 15.0
	var back := 48.0 if wide else 30.0
	var focus_z := clampf(b.pos.y * 0.5, -6.0, 6.0)
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.4
	_shake = maxf(_shake - delta, 0.0)
	cam.position = Vector3(_cam_x, h, focus_z + back) + shake
	cam.look_at(Vector3(_cam_x, 0.0, focus_z + 2.0))
	# HUD
	var vw := get_viewport().get_visible_rect().size
	_score_label.position = Vector2(vw.x * 0.5 - 200, 10)
	_clock_label.position = Vector2(vw.x * 0.5 - 200, 52)
	_banner.position = Vector2(vw.x * 0.5 - 400, vw.y * 0.5 - 150)
	_end_panel.position = Vector2(vw.x * 0.5 - 300, vw.y * 0.5 - 130)
	_score_label.text = "HOME %d - %d AWAY" % [sim.score[0], sim.score[1]]
	var secs := int(ceil(sim.clock_ticks / 60.0))
	var tag := ""
	if sim.in_losstime:
		tag = "  +LOSS"
	elif sim.in_extra:
		tag = "  EXTRA (V-GOAL)"
	_clock_label.text = "%d:%02d%s" % [secs / 60, secs % 60, tag]
	if _banner_time > 0.0:
		_banner_time -= delta
		_banner.visible = true
	else:
		_banner.visible = false
	var hint := ""
	var h_owner := sim.holder()
	if h_owner != null and h_owner.is_gk and h_owner.team == sim.user_team:
		hint = "GK has the ball: B = throw, C = long kick"
	elif me != null and sim.holder() == me and me.action == "restart_hold":
		hint = "Restart: A shoot / B pass / C long"
	_info.text = hint + ("\n%d fps" % Engine.get_frames_per_second())
