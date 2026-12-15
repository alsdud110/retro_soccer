## 전용 게임 로고: 기울어진 금색 워드마크 + 공 엠블럼 + 속도선 + '98 ARCADE 리본. 2D 벡터 그리기라 해상도와 무관하게 선명.
class_name TitleLogo
extends Control

const BOLD := preload("res://assets/third_party/fonts/RussoOne-Regular.ttf")
const PIXEL := preload("res://assets/third_party/fonts/PressStart2P-Regular.ttf")
const NAVY := Color(0.04, 0.06, 0.16)
const NAVY2 := Color(0.09, 0.13, 0.3)
const GOLD := Color(0.98, 0.8, 0.22)
const GOLD_D := Color(0.72, 0.5, 0.08)
const CREAM := Color(0.98, 0.95, 0.86)
const RED := Color(0.86, 0.12, 0.16)

var _t: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(820, 300)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _skew(origin: Vector2) -> void:
	# 이탤릭 기울기(가로 전단)
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.22, 1), origin))


func _word(text: String, pos: Vector2, fs: int, fill: Color, shade: Color) -> void:
	var f: Font = BOLD
	# 두꺼운 남색 외곽 → 진한 금색 그림자 → 본색 → 위쪽 하이라이트
	for o in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 7), Vector2(5, 7), Vector2(-5, 7), Vector2(4, -4), Vector2(-4, -4)]:
		draw_string(f, pos + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, NAVY)
	draw_string(f, pos + Vector2(0, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, shade)
	draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)


func _draw() -> void:
	var w := size.x
	var c := Vector2(w * 0.5, 0)
	var f: Font = BOLD
	# 뒤판: 기울어진 남색 띠 두 장 + 금색 테
	_skew(Vector2(c.x, 40))
	var band := PackedVector2Array([Vector2(-400, 40), Vector2(400, 40), Vector2(400, 214), Vector2(-400, 214)])
	draw_colored_polygon(band, Color(NAVY, 0.92))
	draw_rect(Rect2(-400, 40, 800, 174), GOLD, false, 4.0)
	draw_rect(Rect2(-392, 48, 784, 158), Color(GOLD, 0.35), false, 1.5)
	# 속도선(왼쪽에서 오른쪽으로 흐름)
	for i in 7:
		var y := 62.0 + i * 22.0
		var x0 := -390.0 + fmod(_t * 220.0 + i * 97.0, 160.0) - 80.0
		draw_line(Vector2(x0, y), Vector2(x0 + 60 + (i % 3) * 30, y), Color(1, 1, 1, 0.07), 3.0)
	# 워드마크
	var top := "RETRO"
	var bot := "STRIKERS"
	var fs1 := 74
	var fs2 := 96
	var w1 := f.get_string_size(top, HORIZONTAL_ALIGNMENT_LEFT, -1, fs1).x
	var w2 := f.get_string_size(bot, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
	_word(top, Vector2(-w2 * 0.5 + 6, 118), fs1, CREAM, Color(0.55, 0.6, 0.75))
	_word(bot, Vector2(-w2 * 0.5, 200), fs2, GOLD, GOLD_D)
	# 금속 반짝임: 기울어진 밝은 띠가 지나감
	var sx := fmod(_t * 260.0, 1400.0) - 700.0
	draw_colored_polygon(PackedVector2Array([Vector2(sx, 130), Vector2(sx + 26, 130), Vector2(sx + 6, 205), Vector2(sx - 20, 205)]), Color(1, 1, 0.9, 0.18))
	# 공 엠블럼(RETRO 오른쪽)
	var bc := Vector2(-w2 * 0.5 + 6 + w1 + 62, 92)
	draw_circle(bc, 40, NAVY)
	draw_circle(bc, 34, CREAM)
	var pent := PackedVector2Array()
	for k in 5:
		var a := -PI * 0.5 + k * TAU / 5.0 + _t * 0.8
		pent.append(bc + Vector2(cos(a), sin(a)) * 12.0)
	draw_colored_polygon(pent, NAVY)
	for k in 5:
		var a := -PI * 0.5 + k * TAU / 5.0 + _t * 0.8
		var p := bc + Vector2(cos(a), sin(a)) * 12.0
		draw_line(p, bc + Vector2(cos(a), sin(a)) * 31.0, NAVY, 3.0)
		var q := bc + Vector2(cos(a + 0.63), sin(a + 0.63)) * 30.0
		draw_circle(q, 6.0, NAVY)
	draw_arc(bc, 34, 0, TAU, 40, NAVY, 3.0, true)
	# 공 뒤 불꽃 꼬리
	for k in 3:
		var yy := bc.y - 16 + k * 16
		draw_line(Vector2(bc.x + 40, yy), Vector2(bc.x + 96 - k * 14, yy), Color(RED if k == 1 else GOLD, 0.85), 5.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# '98 ARCADE 리본
	var rib := "'98  ARCADE  FOOTBALL"
	var rf := 15
	var rw := PIXEL.get_string_size(rib, HORIZONTAL_ALIGNMENT_LEFT, -1, rf).x + 44
	var ry := 236.0
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - rw * 0.5 - 18, ry), Vector2(c.x + rw * 0.5 + 18, ry), Vector2(c.x + rw * 0.5, ry + 34), Vector2(c.x - rw * 0.5, ry + 34)]), RED)
	draw_line(Vector2(c.x - rw * 0.5 - 18, ry), Vector2(c.x + rw * 0.5 + 18, ry), GOLD, 2.0)
	draw_string(PIXEL, Vector2(c.x - rw * 0.5 + 22, ry + 25), rib, HORIZONTAL_ALIGNMENT_LEFT, -1, rf, CREAM)
