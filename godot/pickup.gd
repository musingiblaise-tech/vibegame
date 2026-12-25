class_name Pickup
extends Node2D

const META := {
	"sword": {"col": Color(0.85, 0.92, 1.0), "label": "SWORD"},
	"spear": {"col": Color(0.95, 0.8, 0.45), "label": "SPEAR"},
	"bow": {"col": Color(0.92, 0.66, 0.36), "label": "BOW"},
}

const GROUND_Y := 520.0

var kind := "sword"
var base_y := 0.0
var t := 0.0


func _ready() -> void:
	base_y = position.y


func _process(delta: float) -> void:
	t += delta
	position.y = base_y + sin(t * 3.0) * 5.0
	queue_redraw()


func label() -> String:
	return String(META[kind].label)


func tint() -> Color:
	return META[kind].col


func _draw() -> void:
	var col := tint()
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	var c := Vector2(0.0, -36.0)

	draw_set_transform(Vector2(0.0, GROUND_Y - position.y), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_circle(c, 24.0, Color(col.r, col.g, col.b, 0.08 + 0.10 * pulse))
	draw_arc(c, 21.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.25 + 0.3 * pulse), 2.0, true)

	draw_set_transform(c, sin(t * 1.8) * 0.22, Vector2(1.35, 1.35))
	match kind:
		"sword":
			draw_line(Vector2(-16, 0), Vector2(-8, 0), Color(0.5, 0.38, 0.26), 4.0)
			draw_line(Vector2(-7, -5), Vector2(-7, 5), Color(0.55, 0.45, 0.3), 3.0)
			draw_line(Vector2(-6, 0), Vector2(16, 0), col, 3.4)
			draw_line(Vector2(2, 0), Vector2(16, 0), Color(1, 1, 1, 0.5), 1.2)
		"spear":
			draw_line(Vector2(-20, 0), Vector2(12, 0), Color(0.62, 0.45, 0.28), 3.0)
			draw_colored_polygon(
				PackedVector2Array([Vector2(21, 0), Vector2(11, -4), Vector2(11, 4)]),
				Color(0.92, 0.96, 1.0)
			)
		"bow":
			draw_arc(Vector2(0, 0), 15.0, -1.2, 1.2, 16, col, 3.0, true)
			draw_line(Vector2(0, -14), Vector2(-6, 0), Color(1, 1, 1, 0.85), 1.4)
			draw_line(Vector2(-6, 0), Vector2(0, 14), Color(1, 1, 1, 0.85), 1.4)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_string(
		ThemeDB.fallback_font,
		Vector2(-40, -70),
		label(),
		HORIZONTAL_ALIGNMENT_CENTER,
		80,
		12,
		Color(col.r, col.g, col.b, 0.9)
	)
