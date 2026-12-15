## 국가 선택·토너먼트 화면 공용 위젯. 1920x1080 시안 좌표를 그대로 쓰는 "무대"(stage)를 화면에 맞춰 축소한다.
class_name UiKit
extends RefCounted

const DIR := "res://assets/ui/country/"
const BTN_TEX := {
	"primary_normal": preload("res://assets/ui/brand/primary_blank_normal.png"),
	"primary_pressed": preload("res://assets/ui/brand/primary_blank_pressed.png"),
	"secondary_normal": preload("res://assets/ui/brand/secondary_blank_normal.png"),
	"secondary_pressed": preload("res://assets/ui/brand/secondary_blank_pressed.png"),
}


static func label(font: Font, size: int, color: Color, outline: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 위치·크기를 정한 글자(시안 좌표용)
static func text_at(font: Font, size: int, color: Color, text: String, pos: Vector2, sz: Vector2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(font, size, color, maxi(3, size / 6))
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	return l


static func rect(tex: Texture2D, pos: Vector2, sz: Vector2, stretch: TextureRect.StretchMode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = stretch
	r.position = pos
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## PART1 버튼 이미지(골드 = primary, 네이비 = secondary) 위에 글자를 올린다.
static func button(text: String, gold: bool, fsize: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Hud.BOLD)
	b.add_theme_font_size_override("font_size", fsize)
	var kind := "primary" if gold else "secondary"
	for s: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxTexture.new()
		sb.texture = BTN_TEX[kind + ("_pressed" if s == "pressed" else "_normal")]
		if s == "disabled":
			sb.modulate_color = Color(0.45, 0.45, 0.5)
		b.add_theme_stylebox_override(s, sb)
	var fg := Color(0.04, 0.06, 0.16) if gold else Hud.CREAM
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(0.2, 0.2, 0.25))
	return b


## 1920x1080 무대. 바닥(full)은 화면 전체를 덮어 뒤 입력을 막는다.
static func stage(parent: Control, bg: Texture2D) -> Control:
	var full := ColorRect.new()
	full.color = Color(0.02, 0.03, 0.08)
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(full)
	var st := Control.new()
	st.size = Vector2(1920, 1080)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.add_child(st)
	if bg != null:
		st.add_child(rect(bg, Vector2.ZERO, st.size, TextureRect.STRETCH_SCALE))
	var fit := func() -> void:
		var k := minf(full.size.x / 1920.0, full.size.y / 1080.0)
		st.scale = Vector2(k, k)
		st.position = (full.size - st.size * k) * 0.5
	full.resized.connect(fit)
	fit.call_deferred()
	return st


static var _entries: Array[Dictionary] = []


static func entry(code: String) -> Dictionary:
	if _entries.is_empty():
		_entries = TeamData.load_all()
	for e in _entries:
		if str(e["code"]) == code:
			return e
	return {}


static func flag_of(code: String) -> Texture2D:
	var e := entry(code)
	return TeamData.flag(e) if not e.is_empty() else null
