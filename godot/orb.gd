class_name Orb
extends Node2D

var kind := "hp"
var t := 0.0
var life := 15.0


func _process(delta: float) -> void:
	t += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	queue_redraw()


func col() -> Color:
	return Color(0.4, 1.0, 0.55) if kind == "hp" else Color(0.45, 0.8, 1.0)


func _draw() -> void:
	var c: Color = col()
	var fade: float = clampf(life, 0.0, 1.0)
	var bob: float = sin(t * 3.0) * 5.0
	var p := Vector2(0.0, -30.0 + bob)
	var pulse: float = 1.0 + 0.1 * sin(t * 6.0)
	draw_circle(p, 20.0 * pulse, Color(c.r, c.g, c.b, 0.14 * fade))
	draw_circle(p, 11.0, Color(c.r, c.g, c.b, 0.85 * fade))
	draw_circle(p, 11.0, Color(0.05, 0.07, 0.12, 0.0))
	draw_arc(p, 11.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.55 * fade), 2.0, true)
	if kind == "hp":
		draw_rect(Rect2(p + Vector2(-6.0, -2.0), Vector2(12.0, 4.0)), Color(1, 1, 1, 0.95 * fade))
		draw_rect(Rect2(p + Vector2(-2.0, -6.0), Vector2(4.0, 12.0)), Color(1, 1, 1, 0.95 * fade))
	else:
		var pts := PackedVector2Array([
			p + Vector2(0.0, -7.0), p + Vector2(6.0, 0.0),
			p + Vector2(0.0, 7.0), p + Vector2(-6.0, 0.0),
		])
		draw_colored_polygon(pts, Color(1, 1, 1, 0.9 * fade))
	draw_line(Vector2(0.0, -8.0), Vector2(0.0, -2.0), Color(c.r, c.g, c.b, 0.35 * fade), 2.0)
