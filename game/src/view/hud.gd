## 아케이드풍 HUD: 점수판, 레이더, 배너, 필살기 컷인(상단 띠), 섬광, 타이틀·설정·종료 화면.
## UI는 2D 캔버스라 3D 렌더 해상도(scaling_3d_scale)와 무관하게 원해상도로 그려진다.
class_name Hud
extends CanvasLayer

signal again_pressed
signal start_pressed(team_size: int)
signal settings_changed(key: String, value: Variant)

const PIXEL := preload("res://assets/third_party/fonts/PressStart2P-Regular.ttf")
const BOLD := preload("res://assets/third_party/fonts/RussoOne-Regular.ttf")
const NAVY := Color(0.04, 0.06, 0.16, 0.9)
const GOLD := Color(0.95, 0.78, 0.2)
const CREAM := Color(0.97, 0.94, 0.86)
const UI := "res://assets/ui/part2/"
const TEX_SCORE := preload(UI + "scoreboard_frame.png")
const TEX_BANNER := preload(UI + "banner_frame.png")
const TEX_PAUSE := preload(UI + "pause.png")
const TEX_PAUSE_P := preload(UI + "pause_press.png")
const ICONS := {"cam": preload(UI + "icon_camera.png"), "ctrl": preload(UI + "icon_control.png"), "btn": preload(UI + "icon_control.png"), "gfx": preload(UI + "icon_graphic.png"), "sound": preload(UI + "icon_sound.png"), "fps": preload(UI + "icon_setting.png")}
const TEX_CLOSE := preload(UI + "icon_close.png")
const TEX_SETTING := preload(UI + "icon_setting.png")

var _score: Array[Label] = []
var _clock: Label
var _period: Label
var _banner: Label
var _banner_t: float = 0.0
var _banner_dur: float = 1.0
var _cutin: PanelContainer
var _cutin_label: Label
var _cutin_sub: Label
var _cutin_t: float = 0.0
var _flash: ColorRect
var _flash_a: float = 0.0
var _end_panel: PanelContainer
var _end_label: Label
var _end_sub: Label
var _title: Control
var _settings: PanelContainer
var _setting_btns: Dictionary = {}
var radar: Radar
var info: Label
var root: Control
var radar_enabled: bool = true
var _board: Control
var _gear: TextureButton
var _dev: bool = false
var _dev_taps: int = 0
var _dev_row: Control
var settings: Dictionary = {"cam": "NORMAL", "ctrl": "A", "btn": 100, "gfx": "MID", "sound": true, "fps": false}


func _label(font: Font, size: int, color: Color = Color.WHITE, outline: int = 6) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.95))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel_style(bg: Color, border: Color, bw: int = 3, radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(maxi(1, bw - 1))
	s.border_width_top = bw + 1
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	s.anti_aliasing = true
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s


func build(teams: Array) -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash)
	_build_scoreboard(teams)
	radar = Radar.new()
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(radar)
	_banner = _label(BOLD, 96, Color.WHITE, 14)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.visible = false
	root.add_child(_banner)
	_build_cutin()
	# 설정(톱니) 버튼: 작게 우상단
	var gear := TextureButton.new()
	_gear = gear
	gear.texture_normal = TEX_PAUSE
	gear.texture_pressed = TEX_PAUSE_P
	gear.ignore_texture_size = true
	gear.stretch_mode = TextureButton.STRETCH_SCALE
	gear.size = Vector2(60, 60)
	gear.custom_minimum_size = Vector2(60, 60)
	gear.focus_mode = Control.FOCUS_NONE
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear.position = Vector2(-74, 10)
	gear.pressed.connect(func() -> void: _settings.visible = not _settings.visible)
	root.add_child(gear)
	info = _label(PIXEL, 10, Color(1, 1, 1, 0.85), 3)
	info.position = Vector2(16, 74)
	root.add_child(info)
	_build_settings()
	_build_end()
	_build_title()
	# 설정 창은 타이틀 위에 그린다
	root.move_child(_settings, root.get_child_count() - 1)


## 점수판: 시안 프레임(1040x160) 위에 동적 글자. 왼쪽 = 팀·점수, 오른쪽 상자 = 시계.
func _build_scoreboard(teams: Array) -> void:
	var k := 0.38
	var board := TextureRect.new()
	board.texture = TEX_SCORE
	board.stretch_mode = TextureRect.STRETCH_SCALE
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.size = Vector2(1040, 160) * k
	board.position = Vector2(14, 12)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(board)
	_board = board
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(22, 14) * k
	row.size = Vector2(690, 132) * k
	board.add_child(row)
	for i in 2:
		var t: Dictionary = teams[i]
		var chip := ColorRect.new()
		chip.custom_minimum_size = Vector2(10, 24)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.color = t["kit"]["shirt"]
		var code := _label(PIXEL, 17, CREAM, 4)
		code.text = t["code"]
		var sc := _label(PIXEL, 21, GOLD, 4)
		sc.text = "0"
		_score.append(sc)
		if i == 0:
			row.add_child(chip)
			row.add_child(code)
			row.add_child(sc)
			var dash := _label(PIXEL, 17, Color(0.7, 0.72, 0.8), 4)
			dash.text = "-"
			row.add_child(dash)
		else:
			row.add_child(sc)
			row.add_child(code)
			row.add_child(chip)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.position = Vector2(768, 22) * k
	cv.size = Vector2(246, 114) * k
	board.add_child(cv)
	_clock = _label(PIXEL, 17, Color(0.45, 1.0, 0.5), 2)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_clock)
	_period = _label(PIXEL, 8, Color(1, 0.65, 0.3), 2)
	_period.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_period)


func _build_cutin() -> void:
	# 상단 얇은 띠(점수판 아래). 경기 화면 중앙을 가리지 않는다.
	_cutin = PanelContainer.new()
	var bs := StyleBoxTexture.new()
	bs.texture = TEX_BANNER
	bs.texture_margin_left = 80
	bs.texture_margin_right = 80
	bs.texture_margin_top = 24
	bs.texture_margin_bottom = 24
	bs.content_margin_left = 44
	bs.content_margin_right = 44
	bs.content_margin_top = 8
	bs.content_margin_bottom = 8
	_cutin.add_theme_stylebox_override("panel", bs)
	_cutin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin.visible = false
	root.add_child(_cutin)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_cutin.add_child(hb)
	_cutin_sub = _label(PIXEL, 11, CREAM, 3)
	hb.add_child(_cutin_sub)
	_cutin_label = _label(BOLD, 34, GOLD, 6)
	hb.add_child(_cutin_label)


func _button(text: String, fsize: int = 13) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(150, 54)
	b.add_theme_font_override("font", PIXEL)
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_stylebox_override("normal", panel_style(NAVY, GOLD, 2, 4))
	b.add_theme_stylebox_override("hover", panel_style(Color(0.1, 0.14, 0.3, 0.95), Color(1, 0.9, 0.45), 2, 4))
	b.add_theme_stylebox_override("pressed", panel_style(Color(0.3, 0.24, 0.05, 0.95), Color(1, 0.9, 0.45), 2, 4))
	return b


func _build_settings() -> void:
	_settings = PanelContainer.new()
	_settings.add_theme_stylebox_override("panel", panel_style(Color(0.03, 0.05, 0.13, 0.96), GOLD, 3, 8))
	_settings.visible = false
	root.add_child(_settings)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_settings.add_child(v)
	var t := _label(BOLD, 34, GOLD, 6)
	t.text = "SETTINGS"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var rows := [
		["cam", "CAMERA", ["B", "A", "C", "WIDE"]],
		["ctrl", "CONTROLS", ["A", "B"]],
		["btn", "BUTTON SIZE", [100, 85, 80]],
		["gfx", "GRAPHICS", ["LOW", "MID", "HIGH"]],
		["sound", "SOUND", [true, false]],
		["fps", "SHOW FPS", [false, true]],
	]
	for r in rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		var ic := TextureRect.new()
		ic.texture = ICONS.get(r[0], TEX_SETTING)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(46, 46)
		h.add_child(ic)
		var l := _label(PIXEL, 13, CREAM, 3)
		l.text = r[1]
		l.custom_minimum_size = Vector2(230, 0)
		h.add_child(l)
		var key: String = r[0]
		var opts: Array = r[2]
		var b := _button("", 13)
		b.custom_minimum_size = Vector2(200, 50)
		b.pressed.connect(func() -> void:
			var i := opts.find(settings[key])
			settings[key] = opts[(i + 1) % opts.size()]
			_refresh_settings()
			settings_changed.emit(key, settings[key]))
		h.add_child(b)
		_setting_btns[key] = b
		v.add_child(h)
	_dev_row = HBoxContainer.new()
	var d2 := _button("DEV: 2V2 TEST MATCH", 11)
	d2.custom_minimum_size = Vector2(440, 48)
	d2.pressed.connect(func() -> void:
		_settings.visible = false
		_title.visible = false
		start_pressed.emit(3))
	_dev_row.add_child(d2)
	_dev_row.visible = false
	v.add_child(_dev_row)
	var close := _button("RESUME", 14)
	close.icon = TEX_CLOSE
	close.expand_icon = true
	close.custom_minimum_size = Vector2(200, 54)
	close.pressed.connect(func() -> void: _settings.visible = false)
	v.add_child(close)
	_refresh_settings()


func _refresh_settings() -> void:
	for k in _setting_btns.keys():
		var val: Variant = settings[k]
		var txt := str(val)
		if k == "btn":
			txt = "%d%%" % int(val)
		elif k == "fps" or k == "sound":
			txt = "ON" if val else "OFF"
		(_setting_btns[k] as Button).text = txt


func apply_settings(s: Dictionary) -> void:
	for k in s.keys():
		settings[k] = s[k]
	_refresh_settings()


func _build_end() -> void:
	_end_panel = PanelContainer.new()
	_end_panel.add_theme_stylebox_override("panel", panel_style(Color(0.03, 0.05, 0.13, 0.95), GOLD, 4, 8))
	_end_panel.visible = false
	root.add_child(_end_panel)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 18)
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.add_child(ev)
	_end_label = _label(BOLD, 56, GOLD, 10)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(_end_label)
	_end_sub = _label(PIXEL, 16, CREAM, 4)
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(_end_sub)
	var again := _button("PLAY AGAIN", 16)
	again.custom_minimum_size = Vector2(320, 70)
	again.pressed.connect(func() -> void: again_pressed.emit())
	ev.add_child(again)


func _build_title() -> void:
	_title = Control.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_title)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.1, 0.5)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(bg)
	# 아래쪽 어둡게(버튼 가독성)
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.01, 0.02, 0.07, 0.75))
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	grad.texture = gt
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(grad)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	_title.add_child(v)
	var logo := TitleLogo.new()
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_STOP
	# 로고 5번 탭 → 개발자 메뉴 표시
	logo.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_dev_taps += 1
			if _dev_taps >= 5:
				set_dev(true))
	v.add_child(logo)
	var b11 := _button("KICK OFF", 20)
	b11.custom_minimum_size = Vector2(380, 78)
	b11.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b11.add_theme_stylebox_override("normal", panel_style(Color(0.62, 0.45, 0.06, 0.95), Color(1, 0.88, 0.45), 3, 6))
	b11.add_theme_color_override("font_color", Color(0.04, 0.06, 0.16))
	b11.pressed.connect(func() -> void:
		_title.visible = false
		start_pressed.emit(11))
	v.add_child(b11)
	var sub := _label(PIXEL, 11, Color(CREAM, 0.75), 3)
	sub.text = "11 VS 11  ·  KOREA - BRAZIL"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var sb := _button("SETTINGS", 13)
	sb.icon = TEX_SETTING
	sb.expand_icon = true
	sb.custom_minimum_size = Vector2(260, 52)
	sb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sb.pressed.connect(func() -> void: _settings.visible = true)
	v.add_child(sb)
	var center := func() -> void:
		var vs := root.get_viewport_rect().size
		v.position = vs * 0.5 - v.size * 0.5
	v.resized.connect(center)
	root.resized.connect(center)


## 개발자 메뉴(2v2 시험 경기 등). 로고 5회 탭 또는 --dev 로 연다.
func set_dev(on: bool) -> void:
	_dev = on
	if _dev_row != null:
		_dev_row.visible = on


func _show_match_hud(on: bool) -> void:
	_board.visible = on
	_gear.visible = on
	radar.visible = on and radar_enabled


func hide_title() -> void:
	_title.visible = false


func title_visible() -> bool:
	return _title.visible


func set_score(s: Array) -> void:
	for i in 2:
		_score[i].text = str(s[i])


func set_clock(secs: int, period: String) -> void:
	_clock.text = "%d:%02d" % [secs / 60, secs % 60]
	_period.text = period


func banner(text: String, color: Color, secs: float = 1.4, size: int = 96) -> void:
	if _title.visible:
		return
	_banner.text = text
	_banner.add_theme_font_size_override("font_size", size)
	_banner.add_theme_color_override("font_color", color)
	_banner_t = secs
	_banner_dur = secs
	_banner.visible = true


func cutin(title: String, sub: String) -> void:
	if _title.visible:
		return
	_cutin_label.text = title
	_cutin_sub.text = sub
	_cutin_t = 1.3
	_cutin.visible = true
	_cutin.reset_size()


## 컷인 글자가 화면 폭을 넘으면 글자 크기를 줄인다(잘림 방지). 시험용으로 공개.
func fit_cutin(max_w: float) -> float:
	var fs := 34
	_cutin_label.add_theme_font_size_override("font_size", fs)
	_cutin.reset_size()
	while _cutin.get_combined_minimum_size().x > max_w and fs > 14:
		fs -= 2
		_cutin_label.add_theme_font_size_override("font_size", fs)
		_cutin.reset_size()
	return _cutin.get_combined_minimum_size().x


func flash(a: float, color: Color = Color.WHITE) -> void:
	if _title.visible:
		return
	_flash_a = maxf(_flash_a, a)
	_flash.color = Color(color, _flash_a)


func show_end(title: String, sub: String) -> void:
	_end_label.text = title
	_end_sub.text = sub
	_end_panel.visible = true


func hide_end() -> void:
	_end_panel.visible = false


func update(delta: float) -> void:
	var vs := root.get_viewport_rect().size
	_show_match_hud(not _title.visible)
	if _banner_t > 0.0:
		_banner_t -= delta
		var age := _banner_dur - _banner_t
		var s := 1.0 + maxf(0.0, 0.3 - age) * 2.0
		_banner.size = Vector2(vs.x, 160)
		_banner.pivot_offset = _banner.size * 0.5
		_banner.position = Vector2(0, vs.y * 0.3 - 80)
		_banner.scale = Vector2(s, s)
		_banner.modulate.a = clampf(_banner_t / 0.3, 0.0, 1.0)
	else:
		_banner.visible = false
	if _cutin_t > 0.0:
		_cutin_t -= delta
		var w := fit_cutin(vs.x - 40.0)
		var age2 := 1.3 - _cutin_t
		var slide := clampf(age2 / 0.15, 0.0, 1.0)
		var x := vs.x * 0.5 - w * 0.5
		_cutin.position = Vector2(lerpf(vs.x, x, ease(slide, 0.4)), 82)
		_cutin.modulate.a = clampf(_cutin_t / 0.25, 0.0, 1.0)
	else:
		_cutin.visible = false
	_flash_a = maxf(_flash_a - delta * 2.5, 0.0)
	_flash.color.a = _flash_a
	radar.size = Vector2(160, 160 * Radar.aspect())
	radar.position = Vector2(vs.x - 160 - 92, 12)
	if _end_panel.visible:
		_end_panel.size = Vector2(640, 300)
		_end_panel.position = vs * 0.5 - _end_panel.size * 0.5
	if _settings.visible:
		_settings.reset_size()
		_settings.position = vs * 0.5 - _settings.size * 0.5
