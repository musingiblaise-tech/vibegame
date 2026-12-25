class_name Fireball
extends Node2D

var game: Node
var shooter: Fighter
var target: Fighter
var vel := Vector2.ZERO
var dmg := 13.0
var life := 2.2
var radius := 11.0
var col := Color(1.0, 0.6, 0.2)
var trail_t := 0.0
var spin := 0.0


func tick(delta: float) -> bool:
	position += vel * delta
	life -= delta
	spin += delta * 14.0
	trail_t -= delta
	if trail_t <= 0.0:
		trail_t = 0.025
		game.effects.spawn_particle(position, Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0)), col, 0.28, 5.0)

	if target != null and is_instance_valid(target) and target.state != Fighter.St.DEAD:
		if target.hit_rect().grow(radius * 0.6).has_point(position):
			var from_pos: Vector2 = shooter.position if shooter != null and is_instance_valid(shooter) else position
			target.take_hit(dmg, from_pos, 330.0, 0.26, "fire")
			game.effects.spawn_burst(position, col, 16, 300.0)
			game.effects.spawn_ring(position, 46.0, col, 0.3)
			game.shake_add(5.0)
			if shooter != null and is_instance_valid(shooter):
				game.on_hit(shooter, dmg)
			return false

	if position.x < 12.0 or position.x > 788.0 or position.y > 512.0 or life <= 0.0:
		game.effects.spawn_burst(position, col, 10, 190.0)
		return false
	return true


func _draw() -> void:
	var pulse := 1.0 + 0.12 * sin(spin)
	draw_circle(Vector2.ZERO, radius * 2.1 * pulse, Color(col.r, col.g, col.b, 0.18))
	draw_circle(Vector2.ZERO, radius * 1.4 * pulse, Color(col.r, col.g, col.b, 0.42))
	draw_circle(Vector2.ZERO, radius * pulse, col)
	draw_circle(Vector2.ZERO, radius * 0.5, Color(1.0, 1.0, 0.9))
	var back := -vel.normalized() * 14.0
	draw_circle(back, radius * 0.5, Color(col.r, col.g * 0.8, 0.3, 0.6))
