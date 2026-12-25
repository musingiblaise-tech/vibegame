class_name Arrow
extends Node2D

var game: Node
var shooter: Fighter
var vel := Vector2.ZERO
var dmg := 9.0
var kb := 190.0
var life := 2.0


func tick(delta: float) -> bool:
	vel.y += 240.0 * delta
	position += vel * delta
	life -= delta
	rotation = vel.angle()

	var t: Fighter = null
	if shooter != null and is_instance_valid(shooter):
		t = shooter.opponent
	if t != null and is_instance_valid(t) and t.state != Fighter.St.DEAD and t.hit_rect().grow(6.0).has_point(position):
		var from_pos: Vector2 = shooter.position if shooter != null and is_instance_valid(shooter) else position
		t.take_hit(dmg, from_pos, kb, 0.2, "arrow")
		game.effects.spawn_burst(position, Color(1.0, 0.9, 0.6), 10, 190.0)
		if shooter != null and is_instance_valid(shooter):
			game.on_hit(shooter, dmg)
		game.shake_add(3.0)
		return false

	if position.x < 10.0 or position.x > 790.0 or position.y > 512.0 or life <= 0.0:
		game.effects.spawn_burst(position, Color(0.9, 0.85, 0.7), 5, 90.0)
		return false
	return true


func _draw() -> void:
	draw_line(Vector2(-20, 0), Vector2(9, 0), Color(0.82, 0.68, 0.45), 2.5)
	draw_colored_polygon(
		PackedVector2Array([Vector2(17, 0), Vector2(7, -3.5), Vector2(7, 3.5)]),
		Color(0.95, 0.97, 1.0)
	)
	draw_line(Vector2(-20, 0), Vector2(-13, -4), Color(0.95, 0.95, 0.9), 1.5)
	draw_line(Vector2(-20, 0), Vector2(-13, 4), Color(0.95, 0.95, 0.9), 1.5)
