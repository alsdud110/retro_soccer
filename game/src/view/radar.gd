## 레이더(미니맵): 22명 위치와 공. 11인 모드에서 시야 밖 상황 파악용.
class_name Radar
extends Control

var L: float = 105.0
var W: float = 68.0
var dots: Array = []          # [Vector2 sim pos, Color, bool controlled]
var ball_pos: Vector2 = Vector2.ZERO
var view_rect: Rect2 = Rect2()   # 카메라가 보는 범위(sim 좌표)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.03, 0.08, 0.05, 0.62))
	draw_rect(r, Color(0.95, 0.78, 0.2, 0.75), false, 2.0)
	var line := Color(1, 1, 1, 0.35)
	draw_line(Vector2(size.x * 0.5, 0), Vector2(size.x * 0.5, size.y), line, 1.0)
	draw_arc(size * 0.5, size.y * 0.13, 0, TAU, 24, line, 1.0)
	var bw := size.x * 16.5 / L
	var bh := size.y * 40.3 / W
	draw_rect(Rect2(0, (size.y - bh) * 0.5, bw, bh), line, false, 1.0)
	draw_rect(Rect2(size.x - bw, (size.y - bh) * 0.5, bw, bh), line, false, 1.0)
	if view_rect.size != Vector2.ZERO:
		var a := _map(view_rect.position)
		var b := _map(view_rect.end)
		draw_rect(Rect2(a, b - a).abs(), Color(1, 1, 1, 0.12))
	for d in dots:
		var p := _map(d[0])
		if d[2]:
			draw_circle(p, 5.0, Color(1, 0.95, 0.3))
		draw_circle(p, 3.2, d[1])
	draw_circle(_map(ball_pos), 2.6, Color.WHITE)


func _map(p: Vector2) -> Vector2:
	return Vector2((p.x / L + 0.5) * size.x, (p.y / W + 0.5) * size.y)
