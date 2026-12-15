## 레이더(미니맵): 22명 위치와 공. 배경은 시안 이미지(minimap_bg.png)의 경기장 부분만 잘라 쓴다
## (원본 아래쪽에 파일명 캡션이 들어 있어 y 0~166만 사용).
class_name Radar
extends Control

const BG_REGION := Rect2(0, 0, 320, 166)
## 잘라낸 이미지 안에서 터치라인 사각형(픽셀)
const PITCH_PX := Rect2(3, 1, 313, 161)

var L: float = 105.0
var W: float = 68.0
var dots: Array = []          # [Vector2 sim pos, Color, bool controlled]
var ball_pos: Vector2 = Vector2.ZERO
var view_rect: Rect2 = Rect2()   # 카메라가 보는 범위(sim 좌표)
var _bg: AtlasTexture


func _ready() -> void:
	_bg = AtlasTexture.new()
	_bg.atlas = preload("res://assets/ui/part2/minimap_bg.png")
	_bg.region = BG_REGION


static func aspect() -> float:
	return BG_REGION.size.y / BG_REGION.size.x


func _draw() -> void:
	draw_texture_rect(_bg, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.72))
	if view_rect.size != Vector2.ZERO:
		var a := _map(view_rect.position)
		var b := _map(view_rect.end)
		draw_rect(Rect2(a, b - a).abs(), Color(1, 1, 1, 0.1))
	for d in dots:
		var p := _map(d[0])
		if d[2]:
			draw_circle(p, 4.0, Color(1, 0.95, 0.3))
		draw_circle(p, 2.5, d[1])
	draw_circle(_map(ball_pos), 2.3, Color.WHITE)


func _map(p: Vector2) -> Vector2:
	var k := size / BG_REGION.size
	var r := Rect2(PITCH_PX.position * k, PITCH_PX.size * k)
	return r.position + Vector2((p.x / L + 0.5) * r.size.x, (p.y / W + 0.5) * r.size.y)
