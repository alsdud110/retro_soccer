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
var spfx: SpecialFx
var sprfx: SpriteFx
var _dust_next: Dictionary = {}
var _zoom_fov: float = 30.0
var _zoom_pull: float = 0.55
var stadium: Stadium
var cam: Camera3D
var wide: bool = false
var team_size: int = 11
var attract: bool = true          ## 타이틀 뒤 AI 대 AI 시연
var _tour: Tournament              ## 진행 중인 토너먼트(단판이면 null)
var _picker: CountrySelect
var _tui: TournamentUI
var _poss: Array[int] = [0, 0]
var _half_banner: bool = false    ## 팀별 공 소유 틱(점유율)
var settings: Dictionary = {"cam": "NORMAL", "ctrl": "A", "btn": 100, "gfx": "MID", "sound": true, "fps": false}

var _world: Node3D
var _models: Array[PlayerModel] = []
var _ball: MeshInstance3D
var _ball_mat: ShaderMaterial
var _ball_shadow: MeshInstance3D
var _cursor: Sprite3D
var _target: Sprite3D
var _cam_pos := Vector3(0, 11, 20)
var _cam_look := Vector3.ZERO
var _shake: float = 0.0
var _zoom_t: float = 0.0
const CINE_SECS := 1.3     ## 필살기 연출 길이(실시간 초)
const CINE_SLOW := 0.25    ## 연출 중 경기 속도
var _cine_t: float = 0.0
var _cine_id: int = -1
var _zoom_target := Vector3.ZERO
var _echo_t: float = 0.0
var _shot_frames: int = 0
var _excite_hold: float = 0.0
var _time_scale: float = 1.0
var _hitstop: float = 0.0
var _slowmo: float = 0.0
var _slowmo_scale: float = 1.0
var _args: PackedStringArray
var _ev_shot: String = ""
var _ev_shot_frames: int = 0
var _ev_shot_done: Dictionary = {}


func _ready() -> void:
	_args = OS.get_cmdline_user_args()
	_setup_input_actions()
	tuning = Tuning.load_from()
	if not tuning.is_ok():
		push_error("tuning 로드 실패: %s" % tuning.error)
	clock = SimClock.from_tuning(tuning)
	_load_settings()
	sfx = Sfx.new()
	add_child(sfx)
	sfx.start_crowd()
	sfx.set_crowd_excitement(0.2)
	cam = Camera3D.new()
	cam.fov = 38
	cam.far = 500
	add_child(cam)
	cam.current = true
	fx = Fx.new()
	add_child(fx)
	fx.cam = cam
	spfx = SpecialFx.new()
	add_child(spfx)
	spfx.sfx = sfx
	sprfx = SpriteFx.new()
	add_child(sprfx)
	sprfx.setup(cam, null)
	hud = Hud.new()
	add_child(hud)
	hud.build(teams)
	hud.apply_settings(settings)
	hud.set_dev(_args.has("--dev"))
	if _args.has("--open-settings"):
		hud._settings.visible = true
	hud.start_pressed.connect(func(n: int) -> void:
		_tour = null
		_start(n, false))
	_build_menus()
	hud.settings_changed.connect(_on_setting)
	var tl := CanvasLayer.new()
	tl.layer = 4
	add_child(tl)
	touch = TouchControls.new()
	touch.collector = collector
	tl.add_child(touch)
	var n := 3 if _args.has("--mode=2v2") else 11
	if _args.has("--autoplay"):
		hud.hide_title()
		_start(n, true)
	elif _args.has("--play"):
		hud.hide_title()
		_start(n, false)
	else:
		_start(11, true)   # 타이틀 뒤 시연 경기
	_apply_all_settings()
	print("[GAME] boot ok | godot=%s | renderer=%s | os=%s" % [
		Engine.get_version_info().string, RenderingServer.get_current_rendering_method(), OS.get_name()])
	print("[GAME] sfx build %.0f ms" % sfx.build_time_ms)


## 경기 생성(모드 전환 시 경기장·선수 다시 만듦)
func _start(n: int, demo: bool) -> void:
	team_size = n
	attract = demo
	var seed_value := 4242 if _args.has("--autoplay") else int(Time.get_unix_time_from_system()) % 100000
	sim = MatchSim.new(tuning, seed_value, -1 if demo else 0, n)
	_poss = [0, 0]
	for i in 2:
		if teams[i].has("specials"):
			sim.allowed_specials[i] = teams[i]["specials"]
	if teams[0].has("specials"):
		touch.set_specials(teams[0]["specials"], str(teams[0]["signature"]))
	if _world != null:
		_world.queue_free()
	_models.clear()
	_world = Node3D.new()
	add_child(_world)
	sprfx.set_world(_world)
	_dust_next.clear()
	stadium = Stadium.new()
	_world.add_child(stadium)
	stadium.build(sim, [teams[0]["kit"]["shirt"], teams[1]["kit"]["shirt"]])
	_build_actors()
	hud.radar.L = sim.L
	hud.radar.W = sim.W
	hud.radar_enabled = n >= 11
	_cam_pos = Vector3(0, 12, sim.W * 0.5 + 20)
	_apply_all_settings()


# ---------------- 설정 ----------------

const SETTINGS_PATH := "user://settings.cfg"


func _load_settings() -> void:
	if OS.has_feature("mobile"):
		settings["gfx"] = "MID"
	else:
		settings["gfx"] = "HIGH"
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("game", k, settings[k])
	if not ["A", "B", "C", "WIDE"].has(str(settings["cam"])):
		settings["cam"] = "B"
	for a in _args:
		if a.begins_with("--gfx="):
			settings["gfx"] = a.trim_prefix("--gfx=").to_upper()
		if a.begins_with("--btn="):
			settings["btn"] = int(a.trim_prefix("--btn="))
		if a.begins_with("--cam="):
			settings["cam"] = a.trim_prefix("--cam=").to_upper()


func _on_setting(key: String, value: Variant) -> void:
	settings[key] = value
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("game", k, settings[k])
	cf.save(SETTINGS_PATH)
	_apply_all_settings()


## 그래픽 품질: 3D 해상도·그림자·글로우. UI(2D)는 항상 원해상도.
func _apply_all_settings() -> void:
	wide = settings["cam"] == "WIDE"
	AudioServer.set_bus_mute(0, not bool(settings["sound"]))
	if CAM_PRESETS.has(settings["cam"]) and not wide:
		cam_preset = settings["cam"]
	if touch != null:
		touch.btn_scale = float(settings["btn"]) / 100.0
	var mobile := OS.has_feature("mobile")
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var level: int = {"LOW": 0, "MID": 1, "HIGH": 2}.get(settings["gfx"], 1)
	var scales: Array = [0.5, 0.65, 0.85] if mobile else [0.6, 0.8, 1.0]
	vp.scaling_3d_scale = scales[level]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][level], true)
	if stadium != null:
		if stadium.has_method("set_quality"):
			stadium.call("set_quality", level)
		else:
			stadium.sun.shadow_enabled = level > 0
	if hud != null:
		hud.apply_settings(settings)


func _restart_match() -> void:
	_start(team_size, false)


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
	# 히트스톱·슬로모션(View 시간만 조절, sim 틱 결과는 같다)
	var ts := 1.0
	if _hitstop > 0.0:
		_hitstop -= delta
		ts = 0.0
	elif _slowmo > 0.0:
		_slowmo -= delta
		ts = _slowmo_scale
	_time_scale = ts
	if hud.title_visible() or hud._settings.visible and not attract:
		if not attract:
			ts = 0.0
	var steps := clock.advance(delta * ts)
	for i in steps:
		sim.step(collector.make_frame())
		var h := sim.holder()
		if h != null and not attract:
			_poss[h.team] += 1
		_consume_events()
	_render(delta)
	_debug_capture()


func _debug_capture() -> void:
	_shot_frames += 1
	if _ev_shot != "":
		_ev_shot_frames -= 1
		if _ev_shot_frames <= 0:
			for a in _args:
				if a.begins_with("--event-shots="):
					get_viewport().get_texture().get_image().save_png("%s/ev_%s.png" % [a.trim_prefix("--event-shots="), _ev_shot])
					print("[GAME] event shot %s" % _ev_shot)
			_ev_shot_done[_ev_shot] = true
			if _ev_shot == "goal" and _args.has("--quit-after-goal"):
				get_tree().quit()
			_ev_shot = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots=") and _shot_frames % 300 == 0:
			var n := _shot_frames / 300
			get_viewport().get_texture().get_image().save_png("%s/shot_%02d.png" % [a.trim_prefix("--shots="), n])
			print("[GAME] shot %d tick %d score %s fps %d" % [n, sim.tick, str(sim.score), Engine.get_frames_per_second()])
			if n >= 10:
				get_tree().quit()
		if a.begins_with("--screenshot=") and _shot_frames == _shot_at():
			var path := a.trim_prefix("--screenshot=")
			var err := get_viewport().get_texture().get_image().save_png(path)
			print("[GAME] screenshot %s err=%d" % [path, err])
			get_tree().quit(err)


func _consume_events() -> void:
	for e in sim.events:
		var et: String = e["type"]
		var shot_key := et + ("_" + str(e["kind"]) if et == "restart" else "")
		if shot_key in ["special", "goal", "save", "kickoff", "restart_throw_in", "restart_corner", "half_time", "penalty"] and not _ev_shot_done.has(shot_key) and _ev_shot == "":
			_ev_shot = shot_key
			_ev_shot_frames = 50 if et == "goal" else (14 if et != "kickoff" else 2)
			if et == "restart":
				_ev_shot_frames = 85   # 키커가 자리 잡고 공을 든 모습
		if OS.is_debug_build() and e["type"] in ["kick", "switch", "special", "goal", "match_end"]:
			print("[GAME] ev %s" % str(e))
		match e["type"]:
			"kick":
				var kp := sim.get_player(int(e["id"]))
				var kind: String = e["kind"]
				var anim_kind := "shot" if kind == "shoot" else ("pass" if kind == "pass" else "kick")
				if (kp.is_gk and kind == "pass") or kind == "throw_in":
					anim_kind = "throw"
				_models[kp.id].trigger(anim_kind, float(e["speed"]) / 20.0)
				if kind == "shoot":
					_hitstop = 0.05
					_shake = maxf(_shake, 0.12)
				sfx.play("kick_hard" if kind == "shoot" else "kick", -2.0 if kind == "pass" else 0.0, randf_range(0.92, 1.08))
			"shot":
				_excite_hold = 1.2
				if e.get("special", "") == "comet":
					spfx.impact("comet", _v3(sim.ball.pos))
					_impact_feel("comet")
					hud.flash(0.25, Color(1, 0.6, 0.2))
			"special":
				var sp := sim.get_player(int(e["id"]))
				var sname: String = e["name"]
				var st: Dictionary = teams[sp.team]
				var title: String = SPECIAL_NAMES.get(sname, "SPECIAL")
				if st.get("signature", "") == sname:   # 국가 대표 기술은 고유 이름
					title = str(st["signature_name"])
				hud.cutin(title, "%s  No.%d" % [st["code"], sp.number])
				sprfx.special_card(sname)
				hud.flash(0.2, SPECIAL_COLORS.get(sname, Color.WHITE))
				_models[sp.id].set_flash(1.0)
				var target := sp
				if sname == "wall":
					target = sim.gk_of(sp.team)
					_models[target.id].set_flash(1.2)
				spfx.start(sname, Vector3(target.pos.x, 0, target.pos.y), teams[sp.team]["kit"]["shirt"])
				var cp := SpecialFx.camera_profile(sname)
				_hitstop = float(cp["hitstop"])
				_shake = maxf(_shake, float(cp["shake"]))
				# 기술 쓰는 선수에게 카메라를 당기고 슬로모션 → 풀리면서 경기 계속
				_cine_id = target.id
				_cine_t = CINE_SECS
				_slow(CINE_SLOW, CINE_SECS - 0.3)
			"save":
				var gk := sim.get_player(int(e["id"]))
				sfx.play("catch")
				if gk.gk_wall_until > sim.tick:
					spfx.impact("wall", _v3(sim.ball.pos))
					_impact_feel("wall")
				sfx.play("crowd_ooh", -1.0)
				var diving := gk.gk_diving or gk.gk_state == "DOWN"
				if diving:
					hud.banner("SUPER SAVE!", Color(0.55, 1.0, 0.7), 1.3, 80)
					_slow(0.4, 0.55)
					_zoom_t = 0.8
					_zoom_target = Vector3(gk.pos.x, 1.0, gk.pos.y)
					fx.burst(_v3(sim.ball.pos), Color(1, 1, 0.85), 22, 5.0, 0.3, 0.45, -3.0)
					_shake = maxf(_shake, 0.25)
				else:
					hud.banner("SAVE!", Color(0.6, 1.0, 0.7), 1.0, 64)
			"post":
				sfx.play("post")
				sfx.play("crowd_ooh", -2.0)
				hud.banner("POST!", Color(1, 1, 1), 0.9, 72)
			"tackle_win":
				sfx.play("tackle", -2.0)
				var tk := sim.get_player(int(e["id"]))
				if tk != null and tk.action == "sweep":
					spfx.impact("sweep", Vector3(tk.pos.x, 0.4, tk.pos.y))
					_impact_feel("sweep")
			"goal":
				var team := int(e["team"])
				sfx.play("net")
				sfx.play("crowd_cheer", 2.0)
				sfx.play("whistle_long", -4.0)
				stadium.net_hit(sim.attack_sign(team), _v3(sim.ball.pos))
				stadium.set_excite(1.0)
				_excite_hold = 4.0
				hud.banner("GOAL!!", Color(1, 0.88, 0.25), 2.4, 120)
				hud.flash(0.5, Color(1, 0.95, 0.7))
				_slow(0.35, 0.9)
				_shake = 0.4
				sprfx.celebrate()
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
			"offside":
				sfx.play("whistle")
				hud.banner("OFFSIDE!", Color(1, 0.85, 0.3), 1.3, 80)
			"penalty":
				sfx.play("whistle_long", -2.0)
				sfx.play("crowd_ooh")
				hud.banner("PENALTY KICK", Color.WHITE, 1.8, 80)
			"half_time":
				sfx.play("whistle_end")
				hud.banner("HALF TIME", Color.WHITE, 2.4, 80)
				_half_banner = true
			"kickoff":
				sfx.play("whistle", -3.0)
				if _half_banner:   # 하프타임 직후 킥오프는 HALF TIME 배너를 그대로 둔다
					_half_banner = false
				else:
					hud.banner("KICK OFF", Color.WHITE, 1.2, 80)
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
				hud.banner("FULL TIME", Color.WHITE, 1.6, 80)
				var ended := sim
				var reason := str(e["reason"])
				# 배너가 지나간 뒤 종료 화면. 그 사이 새 경기가 시작됐으면 무시.
				get_tree().create_timer(1.6).timeout.connect(func() -> void:
					if sim == ended:
						_show_end(reason))


func _slow(scale: float, secs: float) -> void:
	_slowmo_scale = scale
	_slowmo = maxf(_slowmo, secs)


func _show_end(reason: String) -> void:
	if attract:
		_start(team_size, true)
		return
	var g0: int = sim.score[0]
	var g1: int = sim.score[1]
	var pk: Array = []
	if _tour != null:
		var res := _tour.record_user_result(g0, g1)
		pk = res["pk"]
		_tour.save()
	var won := g0 > g1 or (pk.size() == 2 and int(pk[0]) > int(pk[1]))
	var lost := g1 > g0 or (pk.size() == 2 and int(pk[1]) > int(pk[0]))
	_tui.show_result({"codes": [teams[0]["code"], teams[1]["code"]], "score": [g0, g1], "pk": pk,
		"stats": _match_stats(), "result": "victory" if won else ("defeat" if lost else "draw"),
		"tournament": _tour != null, "reason": reason})


## 결과 화면 통계(0번 = 사람 팀)
func _match_stats() -> Dictionary:
	var total := maxi(_poss[0] + _poss[1], 1)
	var p0 := roundi(100.0 * _poss[0] / total)
	var st: Dictionary = sim.stats
	return {"POSSESSION": ["%d%%" % p0, "%d%%" % (100 - p0)], "SHOTS": st["shots"], "SAVES": st["saves"],
		"FOULS": st["fouls"], "SPECIALS": st["specials"]}


# ---------------- 메뉴 흐름(단판·토너먼트) ----------------

func _build_menus() -> void:
	var sl := CanvasLayer.new()
	sl.layer = 6   # HUD 배너 위
	add_child(sl)
	_picker = CountrySelect.new()
	_picker.visible = false
	sl.add_child(_picker)
	_tui = TournamentUI.new()
	sl.add_child(_tui)
	hud.kickoff_pressed.connect(func() -> void:
		_tour = null
		_picker.open(false))
	hud.tournament_pressed.connect(func() -> void:
		var saved := Tournament.load_saved()
		if saved != null:
			_tui.show_menu(saved)
		else:
			_picker.open(true))
	_tui.new_tournament.connect(_picker.open.bind(true))
	_tui.to_title.connect(_to_title)
	_picker.cancelled.connect(_to_title)
	_picker.picked.connect(func(e: Dictionary) -> void:
		var codes: Array[String] = []
		for t in TeamData.load_all():
			codes.append(str(t["code"]))
		_tour = Tournament.create(codes, str(e["code"]), int(Time.get_unix_time_from_system()))
		_tour.save()
		_tui.show_hub(_tour))
	_tui.play_pressed.connect(func(opp: String, caption: String) -> void:
		_tour = _tui.tour
		_picker.show_vs(UiKit.entry(_tour.user_code), UiKit.entry(opp), caption))
	_picker.finished.connect(func(mine: Dictionary, opp: Dictionary) -> void:
		teams = [mine, opp]
		hud.set_teams(teams)
		_start(11, false)
		if _tour != null:   # 조별리그는 무승부 인정, 토너먼트는 연장(V골) 후 승부차기
			sim.extra_time_enabled = bool(_tour.next_user_match().get("knockout", false)))
	_tui.result_closed.connect(func(act: String) -> void:
		if act == "again":
			_start(11, false)
		elif act == "title":
			_to_title()
		elif _tour.stage() == "CHAMPION":
			_tui.show_champion(_tour.user_code)
		else:
			_tui.show_hub(_tour))
	_dev_menu_args()


func _to_title() -> void:
	hud.show_title()
	_start(11, true)


## 개발용 화면 바로가기(스크린샷·확인용). 저장 파일은 건드리지 않는다.
func _dev_menu_args() -> void:
	for a in _args:
		if a == "--open-picker":
			hud.hide_title()
			_picker.open(false)
		elif a.begins_with("--pick="):
			hud.hide_title()
			_picker.open(false)
			_picker.pick_code(a.trim_prefix("--pick="))
		elif a.begins_with("--tour-wins="):   # KOR로 N경기 이긴 대회 현황
			hud.hide_title()
			var codes: Array[String] = []
			for t in TeamData.load_all():
				codes.append(str(t["code"]))
			var t := Tournament.create(codes, "KOR", 77)
			for i in int(a.trim_prefix("--tour-wins=")):
				if t.next_user_match().is_empty():
					break
				t.record_user_result(2, 1)
			if t.stage() == "CHAMPION":
				_tui.show_champion(t.user_code)
			else:
				_tui.show_hub(t)
		elif a == "--tour-ai-match":   # 토너먼트 1경기를 AI끼리 10배속으로 → 결과 화면까지 흐름 확인
			hud.hide_title()
			var codes: Array[String] = []
			for t in TeamData.load_all():
				codes.append(str(t["code"]))
			_tour = Tournament.create(codes, "KOR", 77)
			_picker.finished.connect(func(_m: Dictionary, _o: Dictionary) -> void:
				sim.user_team = -1
				Engine.time_scale = 10.0, CONNECT_ONE_SHOT)
			_tui.result_closed.connect(func(_a: String) -> void: print("[GAME] tour stage %s" % _tour.stage_label()))
			_picker.show_vs(UiKit.entry("KOR"), UiKit.entry(str(_tour.next_user_match()["opp"])), _tour.stage_label())
		elif a.begins_with("--setpiece="):   # 스로인·코너·페널티 장면 바로 만들기(AI 시연 경기에서)
			hud.hide_title()
			var kind := a.trim_prefix("--setpiece=")
			(func() -> void:   # 시연 경기가 만들어진 뒤
				var pos := {"throw_in": Vector2(10.0, sim.W * 0.5), "corner": Vector2(sim.L * 0.5, sim.W * 0.5)}.get(kind, sim.penalty_spot(1)) as Vector2
				sim._setup_restart(kind, 0, pos)).call_deferred()
		elif a == "--tour-result":
			hud.hide_title()
			_tui.show_result({"codes": ["KOR", "BRA"], "score": [1, 1], "pk": [5, 4], "result": "victory", "tournament": true, "reason": "EXTRA_DRAW_POC",
				"stats": {"POSSESSION": ["52%", "48%"], "SHOTS": [9, 7], "SAVES": [3, 4], "FOULS": [2, 3], "SPECIALS": [2, 1]}})


# ---------------- 월드 ----------------

func _v3(p: Vector3) -> Vector3:
	return Vector3(p.x, p.z, p.y)


func _build_actors() -> void:
	var look_rng := RandomNumberGenerator.new()
	look_rng.seed = 98
	for p in sim.players:
		var m := PlayerModel.new()
		_world.add_child(m)
		var t: Dictionary = teams[p.team]
		m.setup(t["gk"] if p.is_gk else t["kit"], p.number, p.is_gk, PlayerModel.random_look(look_rng))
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
	_world.add_child(_ball)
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
	_world.add_child(_ball_shadow)
	_cursor = _marker(preload("res://assets/ui/part2/marker_player.png"), 0.0045)
	_target = _marker(preload("res://assets/ui/part2/marker_ai.png"), 0.0032)


## 선수 머리 위 마커(시안 이미지). 화면을 향하고 항상 위에 그린다.
func _marker(tex: Texture2D, px: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = px
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = 10
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_world.add_child(s)
	return s


# ---------------- 렌더 ----------------

func _render(delta: float) -> void:
	var h := sim.holder()
	var ad := delta * _time_scale
	for i in sim.players.size():
		var p := sim.players[i]
		var m := _models[i]
		# 애니메이션 LOD: 화면 밖 = 2, 먼 선수 = 1
		var wp := Vector3(p.pos.x, 1.0, p.pos.y)
		if not cam.is_position_in_frustum(wp):
			m.lod = 2
		elif wp.distance_to(cam.global_position) > 34.0:
			m.lod = 1
		else:
			m.lod = 0
		m.update_from(p, sim.tick, ad, h == p)
	_effects(ad)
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
	spfx.time_scale = _time_scale
	# 공 꼬리는 제공 이미지(2D)로: 혜성 = 불꽃, 빠른 공 = 파란 속도선
	spfx.ball_trail(b.special_kind, bp, false)
	fx.update_trail(bp, false, Color(1, 1, 1, 0.45), 0.13)
	sprfx.time_scale = _time_scale
	sprfx.ball_streak(bp, _v3(b.vel), "comet" if comet else ("fast" if fast else ""))
	if _ev_shot == "":
		var cond := {"fast_ball": fast and not comet, "comet_ball": comet}
		for p in sim.players:
			if sim.tick < p.action_until and p.action in ["sweep", "slide"]:
				cond["slide_" + p.action] = true
			if p.is_gk and p.gk_wall_until > sim.tick:
				cond["wall_on"] = true
		for k in cond.keys():
			if cond[k] and not _ev_shot_done.has(k):
				_ev_shot = k
				_ev_shot_frames = 6
				break
	_dust(delta)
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
	touch.visible = not attract and not hud.title_visible()
	_update_radar()
	_camera(delta)
	# 관중
	_excite_hold = maxf(_excite_hold - delta, 0.0)
	var near_goal := absf(b.pos.x) > sim.L * 0.5 - 14.0
	var ex := 0.15 + (0.35 if near_goal else 0.0) + (0.5 if _excite_hold > 0.0 else 0.0)
	stadium.set_excite(ex)
	sfx.set_crowd_excitement(ex)
	stadium.update(delta)
	fx.update(ad)
	# HUD
	hud.set_score(sim.score)
	var secs := int(ceil(sim.clock_ticks / 60.0))
	var period := "1ST" if sim.half == 1 else "2ND"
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
	if settings["fps"]:
		hint += "\n%d FPS" % Engine.get_frames_per_second()
	hud.info.text = hint
	hud.update(delta)


func _effects(delta: float) -> void:
	for i in sim.players.size():
		var p := sim.players[i]
		if p.is_gk and p.gk_wall_until > sim.tick:
			var to_c := -signf(p.pos.x)
			sprfx.aura("wall", Vector3(p.pos.x + to_c * 1.2, 0, p.pos.y))
			spfx.update_actor("wall", _models[i], Vector3(p.pos.x, 0, p.pos.y), delta)
		if sim.tick >= p.action_until:
			continue
		if p.action in ["comet", "ghost", "sweep"]:
			if p.action == "sweep":
				sprfx.aura("sweep", Vector3(p.pos.x, 0, p.pos.y))
			spfx.update_actor(p.action, _models[i], Vector3(p.pos.x, 0, p.pos.y), delta)


func _impact_feel(kind: String) -> void:
	var p := SpecialFx.camera_profile(kind)
	_shake = maxf(_shake, float(p["impact_shake"]))
	_hitstop = float(p["impact_hitstop"])
	if float(p["impact_slowmo_secs"]) > 0.0:
		_slow(float(p["impact_slowmo_scale"]), float(p["impact_slowmo_secs"]))


## 카메라 후보(사이드뷰). hgt=높이, dist=터치라인 쪽 거리, fov, tilt_ahead=시선을 공보다 얼마나 앞(골 방향)으로.
## A: 근접 중계(2차 값)  B: 중거리 중계(기본)  C: 고공 망원(원작 와이드 사이드뷰풍, 원근 평탄)
const CAM_PRESETS := {
	"A": {"hgt": 9.5, "dist": 20.0, "fov": 38.0, "ahead": 4.0, "zfollow": 0.8},
	"B": {"hgt": 12.5, "dist": 22.0, "fov": 36.0, "ahead": 6.0, "zfollow": 0.8},
	"C": {"hgt": 19.0, "dist": 30.0, "fov": 28.0, "ahead": 7.0, "zfollow": 0.8},
	"WIDE": {"hgt": 17.0, "dist": 33.0, "fov": 36.0, "ahead": 6.0, "zfollow": 0.7},
}
var cam_preset: String = "B"
var _cam_ahead: float = 0.0


func _camera(delta: float) -> void:
	var b := sim.ball
	var pr: Dictionary = CAM_PRESETS["WIDE" if wide else cam_preset]
	if not sim.full:
		pr = {"hgt": 7.8 if not wide else 13.0, "dist": 17.0 if not wide else 27.0, "fov": 36.0, "ahead": 2.0, "zfollow": 0.45}
	# 공격 방향으로 시야를 열어 패스 경로가 보이게: 볼 보유 팀의 공격 방향(부드럽게)
	var h := sim.holder()
	var dir_x := 0.0
	if h != null:
		dir_x = sim.attack_sign(h.team)
	elif b.vel.length() > 3.0:
		dir_x = signf(b.vel.x)
	_cam_ahead = lerpf(_cam_ahead, dir_x * float(pr["ahead"]), clampf(delta * 1.2, 0.0, 1.0))
	var fx_ := clampf(b.pos.x + _cam_ahead, -sim.L * 0.5 + 10.0, sim.L * 0.5 - 10.0)
	var fz := clampf(b.pos.y * float(pr["zfollow"]), -sim.W * 0.4, sim.W * 0.4)
	var hgt: float = pr["hgt"]
	var dist: float = pr["dist"]
	var fov: float = pr["fov"]
	var want_look := Vector3(fx_, 0.8, fz - 1.5)
	var want_pos := Vector3(fx_, hgt, fz + dist)
	if _zoom_t > 0.0:
		# 연출 줌은 약하게(시야 유지)
		_zoom_t -= delta
		var k := clampf(_zoom_t / 0.4, 0.0, 1.0)
		want_look = want_look.lerp(_zoom_target, minf(_zoom_pull, 0.5) * k)
		fov = lerpf(fov, maxf(_zoom_fov, fov * 0.8), k)
	# 필살기 연출: 선수 가까이(0.15초에 다가가고 마지막 0.4초에 돌아옴)
	var cine_k := 0.0
	if _cine_t > 0.0:
		_cine_t -= delta
		var tp := sim.get_player(_cine_id)
		if tp != null:
			var tgt := Vector3(tp.pos.x, 1.0, tp.pos.y)
			cine_k = smoothstep(0.0, 1.0, clampf((CINE_SECS - _cine_t) / 0.15, 0.0, 1.0) * clampf(_cine_t / 0.4, 0.0, 1.0))
			want_look = want_look.lerp(tgt, cine_k)
			want_pos = want_pos.lerp(tgt + Vector3(0.0, 2.4, 5.5), cine_k)
			fov = lerpf(fov, 34.0, cine_k)
	# 데드존 + 부드러운 추적(작은 공 움직임엔 카메라가 덜 흔들림)
	var rate := clampf(delta * lerpf(2.6, 12.0, cine_k), 0.0, 1.0)
	_cam_pos = _cam_pos.lerp(want_pos, rate)
	_cam_look = _cam_look.lerp(want_look, rate)
	cam.fov = lerpf(cam.fov, fov, rate)
	var shake := Vector3.ZERO
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 1.5, 0.0)
		var amp := minf(_shake, 0.35) * 0.35
		shake = Vector3(sin(Time.get_ticks_msec() * 0.07), cos(Time.get_ticks_msec() * 0.09), 0) * amp
	cam.look_at_from_position(_cam_pos + shake, _cam_look, Vector3.UP)


func _update_radar() -> void:
	var r := hud.radar
	if not r.visible:
		return
	r.dots.clear()
	var me := sim.controlled()
	for p in sim.players:
		if p.sent_off:
			continue
		var c: Color = teams[p.team]["kit"]["shirt"]
		if p.is_gk:
			c = teams[p.team]["gk"]["shirt"]
		r.dots.append([p.pos, c, p == me])
	r.ball_pos = Vector2(sim.ball.pos.x, sim.ball.pos.y)
	r.view_rect = Rect2(Vector2(_cam_look.x - 22.0, _cam_look.z - 14.0), Vector2(44.0, 24.0))
	r.queue_redraw()


func _shot_at() -> int:
	for a in _args:
		if a.begins_with("--shot-frame="):
			return int(a.trim_prefix("--shot-frame="))
	return 240


## 흙먼지: 전력질주 중인 화면 안 선수(가끔), 슬라이딩·사이클론 태클(시작 시)
func _dust(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for i in sim.players.size():
		var p := sim.players[i]
		if p.sent_off or _models[i].lod >= 2:
			continue
		var sliding := p.action in ["slide", "sweep"] and sim.tick < p.action_until
		var spd := p.vel.length()
		if not sliding and spd < 8.0:
			continue
		if now < float(_dust_next.get(i, 0.0)):
			continue
		_dust_next[i] = now + (0.12 if sliding else randf_range(0.35, 0.6))
		sprfx.dust(Vector3(p.pos.x, 0.02, p.pos.y), "slide" if sliding else "run", signf(p.vel.x))
