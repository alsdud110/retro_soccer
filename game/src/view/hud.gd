## 아케이드풍 HUD: 점수판(국가 코드·점수·시계), 큰 배너, 필살기 컷인, 화면 섬광, 종료 패널.
class_name Hud
extends CanvasLayer

signal again_pressed
signal cam_pressed
signal ctrl_pressed

const PIXEL := preload("res://assets/third_party/fonts/PressStart2P-Regular.ttf")
const BOLD := preload("res://assets/third_party/fonts/RussoOne-Regular.ttf")

var _score: Array[Label] = []
var _clock: Label
var _period: Label
var _banner: Label
var _banner_t: float = 0.0
var _banner_dur: float = 1.0
var _cutin: Control
var _cutin_label: Label
var _cutin_sub: Label
var _cutin_t: float = 0.0
var _flash: ColorRect
var _flash_a: float = 0.0
var _end_panel: PanelContainer
var _end_label: Label
var _end_sub: Label
var info: Label
var ctrl_btn: Button
var root: Control


func _label(font: Font, size: int, color: Color = Color.WHITE, outline: int = 6) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel_style(bg: Color, border: Color, bw: int = 3, radius: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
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
	# 점수판(좌상단)
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.16, 0.88), Color(0.95, 0.78, 0.2), 3, 4))
	board.position = Vector2(14, 12)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(board)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	board.add_child(row)
	for i in 2:
		var t: Dictionary = teams[i]
		var chip := ColorRect.new()
		chip.custom_minimum_size = Vector2(14, 22)
		chip.color = t["kit"]["shirt"]
		var code := _label(PIXEL, 18, Color.WHITE, 4)
		code.text = t["code"]
		var sc := _label(PIXEL, 22, Color(1, 0.86, 0.25), 4)
		sc.text = "0"
		_score.append(sc)
		if i == 0:
			row.add_child(chip)
			row.add_child(code)
			row.add_child(sc)
			var dash := _label(PIXEL, 18, Color(0.8, 0.8, 0.9), 4)
			dash.text = "-"
			row.add_child(dash)
		else:
			row.add_child(sc)
			row.add_child(code)
			row.add_child(chip)
	var clock_box := PanelContainer.new()
	clock_box.add_theme_stylebox_override("panel", _panel_style(Color(0.0, 0.0, 0.0, 0.85), Color(0.95, 0.78, 0.2), 3, 4))
	clock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(clock_box)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	clock_box.add_child(cv)
	_clock = _label(PIXEL, 18, Color(0.4, 1.0, 0.45), 2)
	cv.add_child(_clock)
	_period = _label(PIXEL, 8, Color(1, 0.6, 0.3), 2)
	cv.add_child(_period)
	# 배너(중앙)
	_banner = _label(BOLD, 96, Color.WHITE, 14)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.visible = false
	root.add_child(_banner)
	# 필살기 컷인
	_cutin = Control.new()
	_cutin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin.visible = false
	root.add_child(_cutin)
	var strip := ColorRect.new()
	strip.name = "Strip"
	strip.color = Color(0.05, 0.05, 0.1, 0.82)
	strip.size = Vector2(4000, 92)
	strip.position = Vector2(-1000, -46)
	_cutin.add_child(strip)
	var edge1 := ColorRect.new()
	edge1.color = Color(1, 0.75, 0.1)
	edge1.size = Vector2(4000, 5)
	edge1.position = Vector2(-1000, -50)
	_cutin.add_child(edge1)
	var edge2 := edge1.duplicate()
	edge2.position = Vector2(-1000, 46)
	_cutin.add_child(edge2)
	_cutin_label = _label(BOLD, 60, Color(1, 0.88, 0.3), 10)
	_cutin_label.position = Vector2(0, -44)
	_cutin.add_child(_cutin_label)
	_cutin_sub = _label(PIXEL, 14, Color.WHITE, 4)
	_cutin_sub.position = Vector2(6, -66)
	_cutin.add_child(_cutin_sub)
	# 버튼
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.position = Vector2(-300, 12)
	root.add_child(bar)
	var cam_btn := _button("CAM")
	cam_btn.pressed.connect(func() -> void: cam_pressed.emit())
	bar.add_child(cam_btn)
	ctrl_btn = _button("CTRL A")
	ctrl_btn.pressed.connect(func() -> void: ctrl_pressed.emit())
	bar.add_child(ctrl_btn)
	info = _label(PIXEL, 10, Color(1, 1, 1, 0.85), 3)
	info.position = Vector2(16, 70)
	root.add_child(info)
	# 종료
	_end_panel = PanelContainer.new()
	_end_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.16, 0.94), Color(0.95, 0.78, 0.2), 4, 8))
	_end_panel.visible = false
	root.add_child(_end_panel)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 18)
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.add_child(ev)
	_end_label = _label(BOLD, 56, Color(1, 0.88, 0.3), 10)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(_end_label)
	_end_sub = _label(PIXEL, 18, Color.WHITE, 4)
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(_end_sub)
	var again := _button("PLAY AGAIN")
	again.custom_minimum_size = Vector2(320, 70)
	again.add_theme_font_size_override("font_size", 18)
	again.pressed.connect(func() -> void: again_pressed.emit())
	ev.add_child(again)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(130, 52)
	b.add_theme_font_override("font", PIXEL)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_stylebox_override("normal", _panel_style(Color(0.04, 0.06, 0.16, 0.8), Color(0.95, 0.78, 0.2), 2, 4))
	b.add_theme_stylebox_override("hover", _panel_style(Color(0.1, 0.14, 0.3, 0.9), Color(1, 0.9, 0.4), 2, 4))
	b.add_theme_stylebox_override("pressed", _panel_style(Color(0.3, 0.25, 0.05, 0.9), Color(1, 0.9, 0.4), 2, 4))
	return b


func set_score(s: Array) -> void:
	for i in 2:
		_score[i].text = str(s[i])


func set_clock(secs: int, period: String) -> void:
	_clock.text = "%d:%02d" % [secs / 60, secs % 60]
	_period.text = period


func banner(text: String, color: Color, secs: float = 1.4, size: int = 96) -> void:
	_banner.text = text
	_banner.add_theme_font_size_override("font_size", size)
	_banner.add_theme_color_override("font_color", color)
	_banner_t = secs
	_banner_dur = secs
	_banner.visible = true


func cutin(title: String, sub: String) -> void:
	_cutin_label.text = title
	_cutin_sub.text = sub
	_cutin_t = 1.4
	_cutin.visible = true


func flash(a: float, color: Color = Color.WHITE) -> void:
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
	if _banner_t > 0.0:
		_banner_t -= delta
		var age := _banner_dur - _banner_t
		var s := 1.0 + maxf(0.0, 0.35 - age) * 2.0
		_banner.size = Vector2(vs.x, 160)
		_banner.pivot_offset = _banner.size * 0.5
		_banner.position = Vector2(0, vs.y * 0.36 - 80)
		_banner.scale = Vector2(s, s)
		_banner.modulate.a = clampf(_banner_t / 0.3, 0.0, 1.0)
	else:
		_banner.visible = false
	if _cutin_t > 0.0:
		_cutin_t -= delta
		var age2 := 1.4 - _cutin_t
		var slide := clampf(age2 / 0.18, 0.0, 1.0)
		var out := clampf((0.25 - _cutin_t) / 0.25, 0.0, 1.0)
		_cutin.position = Vector2(lerpf(-vs.x, vs.x * 0.08, slide) + out * vs.x, vs.y * 0.62)
	else:
		_cutin.visible = false
	_flash_a = maxf(_flash_a - delta * 2.5, 0.0)
	_flash.color.a = _flash_a
	if _end_panel.visible:
		_end_panel.size = Vector2(620, 300)
		_end_panel.position = vs * 0.5 - _end_panel.size * 0.5
