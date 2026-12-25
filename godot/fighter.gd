class_name Fighter
extends Node2D

signal died(f: Fighter)

enum St {IDLE, RUN, JUMP, ATTACK, HURT, BLOCK, DASH, CAST, DEAD}

const GRAVITY := 2100.0
const JUMP_V := -820.0
const WALK := 250.0
const GROUND_Y := 520.0
const MAX_HP := 100.0
const MAX_EN := 100.0
const EN_REGEN := 10.0

const PUNCH := {
	"name": "punch", "windup": 0.06, "active": 0.07, "recover": 0.12,
	"dmg": 7.0, "reach": 62.0, "kb": 210.0, "stun": 0.17, "energy": 7.0,
}
const KICK := {
	"name": "kick", "windup": 0.14, "active": 0.10, "recover": 0.25,
	"dmg": 13.0, "reach": 80.0, "kb": 430.0, "stun": 0.28, "energy": 9.0,
}

var game: Node
var opponent: Fighter
var is_player := false
var is_main := false
var act := "p_"
var tint := Color(0.35, 0.9, 1.0)
var frozen := true
var is_boss := false
var body_scale := 1.0
var kb_resist := 1.0

var hp := MAX_HP
var max_hp := MAX_HP
var energy := 45.0
var dmg_scale := 1.0
var aggression := 1.0
var en_regen := EN_REGEN
var can_ult := true

var vel := Vector2.ZERO
var facing := 1.0
var on_ground := true

var state: int = St.IDLE
var state_t := 0.0
var iframe := 0.0
var stun := 0.0

var atk: Dictionary = {}
var atk_hit := false

var dash_cd := 0.0
var fire_cd := 0.0
var thunder_cd := 0.0
var laser_cd := 0.0
var shield_t := 0.0
var shield_hp := 0.0
var cast_t := 0.0

var walk_phase := 0.0
var flash := 0.0
var anim_t := 0.0
var death_t := 0.0
var block_t := 0.0

var a_f1 := 55.0
var a_f2 := -40.0
var a_b1 := 60.0
var a_b2 := -30.0
var l_f1 := 78.0
var l_f2 := 88.0
var l_b1 := 102.0
var l_b2 := 94.0
var lean := 0.0
var bob := 0.0

var ai_t := 0.0
var ai_move := 0.0
var ai_atk_cd := 0.0


func _ready() -> void:
	add_to_group("fighters")
	queue_redraw()


func setup(g: Node, player: bool, col: Color) -> void:
	game = g
	is_player = player
	tint = col


func hit_rect() -> Rect2:
	var s := body_scale
	return Rect2(position + Vector2(-20.0, -108.0) * s, Vector2(40.0, 110.0) * s)


func _physics_process(delta: float) -> void:
	anim_t += delta
	iframe = maxf(0.0, iframe - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	fire_cd = maxf(0.0, fire_cd - delta)
	thunder_cd = maxf(0.0, thunder_cd - delta)
	laser_cd = maxf(0.0, laser_cd - delta)
	shield_t = maxf(0.0, shield_t - delta)
	if shield_t <= 0.0:
		shield_hp = 0.0
	flash = maxf(0.0, flash - delta * 4.0)
	ai_atk_cd = maxf(0.0, ai_atk_cd - delta)

	if state == St.DEAD:
		death_t += delta
		vel.y += GRAVITY * delta
		vel.x = move_toward(vel.x, 0.0, 900.0 * delta)
		position += vel * delta
		_ground_clamp()
		queue_redraw()
		return

	if frozen:
		vel.y += GRAVITY * delta
		position += vel * delta
		_ground_clamp()
		if on_ground and state != St.BLOCK:
			state = St.IDLE
		_animate(delta)
		queue_redraw()
		return

	energy = minf(MAX_EN, energy + en_regen * delta)

	if stun > 0.0:
		stun -= delta
		vel.x = move_toward(vel.x, 0.0, 700.0 * delta)
	else:
		if is_player:
			_player_input(delta)
		else:
			_ai_input(delta)

	vel.y += GRAVITY * delta
	position += vel * delta
	_ground_clamp()

	state_t += delta
	_tick_state(delta)
	_animate(delta)
	queue_redraw()


func _ground_clamp() -> void:
	if position.y >= GROUND_Y:
		position.y = GROUND_Y
		if vel.y > 0.0:
			vel.y = 0.0
		on_ground = true
	else:
		on_ground = false
	position.x = clampf(position.x, 40.0, 760.0)


func _tick_state(delta: float) -> void:
	match state:
		St.ATTACK:
			var wind: float = float(atk.windup)
			var act: float = float(atk.active)
			if state_t >= wind and state_t < wind + act and not atk_hit:
				_do_attack_hit()
			if state_t >= wind + act + float(atk.recover):
				state = St.IDLE
				state_t = 0.0
		St.DASH:
			vel.x = facing * 640.0
			if state_t > 0.19:
				state = St.IDLE
				vel.x *= 0.35
		St.CAST:
			if state_t >= cast_t:
				state = St.IDLE
				state_t = 0.0
		St.HURT:
			if stun <= 0.0:
				state = St.IDLE
				state_t = 0.0
		St.BLOCK:
			if not is_player:
				block_t -= delta
				if block_t <= 0.0:
					state = St.IDLE


func _player_input(delta: float) -> void:
	if opponent == null:
		return
	if state == St.DASH:
		return
	var mv := 0.0
	if Input.is_action_pressed(act + "left"):
		mv -= 1.0
	if Input.is_action_pressed(act + "right"):
		mv += 1.0

	if state == St.ATTACK or state == St.CAST:
		vel.x = move_toward(vel.x, 0.0, 2200.0 * delta)
		return

	if mv != 0.0:
		facing = mv

	if Input.is_action_just_pressed(act + "dash") and dash_cd <= 0.0:
		_start_dash(0.0)
		return
	if Input.is_action_just_pressed(act + "punch"):
		_start_attack("punch")
		return
	if Input.is_action_just_pressed(act + "kick"):
		_start_attack("kick")
		return
	if Input.is_action_just_pressed(act + "fire") and _cast_fire():
		return
	if Input.is_action_just_pressed(act + "thunder") and _cast_thunder():
		return
	if Input.is_action_just_pressed(act + "shield") and _cast_shield():
		return
	if Input.is_action_just_pressed(act + "laser") and _cast_laser():
		return
	if Input.is_action_just_pressed(act + "ult") and _cast_ult():
		return
	if Input.is_action_just_pressed(act + "jump") and on_ground:
		vel.y = JUMP_V
		on_ground = false
		if state == St.IDLE or state == St.RUN:
			state = St.JUMP

	if Input.is_action_pressed(act + "block") and on_ground:
		if state != St.BLOCK:
			state = St.BLOCK
			state_t = 0.0
		vel.x = move_toward(vel.x, 0.0, 2400.0 * delta)
		return
	if state == St.BLOCK:
		state = St.IDLE

	if not on_ground:
		state = St.JUMP
		if mv != 0.0:
			vel.x = mv * WALK * 0.9
	elif mv != 0.0:
		vel.x = mv * WALK
		state = St.RUN
	else:
		vel.x = move_toward(vel.x, 0.0, 2200.0 * delta)
		if state == St.RUN:
			state = St.IDLE


func _ai_input(delta: float) -> void:
	if opponent == null:
		return
	if state == St.DASH:
		return
	if state == St.ATTACK or state == St.CAST:
		vel.x = move_toward(vel.x, 0.0, 2200.0 * delta)
		return

	var d: Vector2 = opponent.position - position
	var dist: float = absf(d.x)
	var dir: float = signf(d.x)
	if dir != 0.0:
		facing = dir

	ai_t -= delta
	if ai_t <= 0.0:
		ai_t = randf_range(0.16, 0.36) / aggression
		ai_move = 0.0

		if dist < 100.0 and opponent.state == St.ATTACK and randf() < 0.4 * aggression:
			state = St.BLOCK
			block_t = 0.3
			vel.x = 0.0
			return

		if _danger_close() and dash_cd <= 0.0 and randf() < 0.55:
			if randf() < 0.5 and on_ground:
				vel.y = JUMP_V
				on_ground = false
			else:
				_start_dash(-dir)
			return

		if dist > 165.0 and fire_cd <= 0.0 and energy >= 30.0 and randf() < 0.55:
			_cast_fire()
			return
		if dist > 120.0 and thunder_cd <= 0.0 and energy >= 45.0 and randf() < 0.3 * aggression:
			_cast_thunder()
			return
		if shield_t <= 0.0 and energy >= 35.0 and hp < max_hp * 0.55 and randf() < 0.25 * aggression:
			_cast_shield()
			return
		if dist > 250.0 and laser_cd <= 0.0 and energy >= 60.0 and randf() < 0.3 * aggression:
			_cast_laser()
			return
		if can_ult and energy >= 100.0 and randf() < 0.3:
			_cast_ult()
			return

		if dist < 92.0:
			if ai_atk_cd <= 0.0:
				if randf() < 0.42:
					_start_attack("kick")
				else:
					_start_attack("punch")
				ai_atk_cd = randf_range(0.28, 0.62) / aggression
				return
			ai_move = -dir
		elif dist > 118.0:
			ai_move = dir
		else:
			ai_move = dir if randf() < 0.6 else -dir

		if not opponent.on_ground and dist < 130.0 and on_ground and randf() < 0.3:
			vel.y = JUMP_V
			on_ground = false
			return

	state = St.IDLE if state == St.BLOCK else state
	vel.x = ai_move * WALK * 0.95
	if not on_ground:
		state = St.JUMP
	elif absf(vel.x) > 12.0:
		state = St.RUN
	elif state != St.BLOCK:
		state = St.IDLE


func _danger_close() -> bool:
	for p in game.projectiles:
		if p.shooter == self:
			continue
		if absf(p.position.x - position.x) < 150.0 and absf(p.position.y - (position.y - 60.0)) < 95.0:
			return true
	return false


func _start_dash(dir: float) -> void:
	dash_cd = 0.85
	iframe = 0.2
	state = St.DASH
	state_t = 0.0
	if dir != 0.0:
		facing = dir
	vel.x = facing * 640.0
	game.effects.spawn_burst(position + Vector2(0, -55), tint, 8, 140.0)


func _start_attack(name: String) -> void:
	atk = PUNCH if name == "punch" else KICK
	atk_hit = false
	state = St.ATTACK
	state_t = 0.0


func _do_attack_hit() -> void:
	atk_hit = true
	var reach: float = float(atk.reach) * body_scale
	var x0: float = position.x + facing * 10.0
	var x1: float = position.x + facing * reach
	var rect := Rect2(Vector2(minf(x0, x1), position.y - 104.0 * body_scale), Vector2(absf(x1 - x0), 78.0 * body_scale))
	if opponent != null and opponent.state != St.DEAD and rect.intersects(opponent.hit_rect()):
		var dmg: float = float(atk.dmg) * dmg_scale
		opponent.take_hit(dmg, position, float(atk.kb), float(atk.stun), String(atk.name))
		energy = minf(MAX_EN, energy + float(atk.energy))
		game.on_hit(self, dmg)
		game.effects.spawn_ring(opponent.position + Vector2(0, -66), 34.0, Color(1, 1, 1, 0.9), 0.22)
		game.shake_add(3.0 if atk.name == "punch" else 6.0)


func _cast_fire() -> bool:
	if fire_cd > 0.0 or energy < 30.0:
		return false
	energy -= 30.0
	fire_cd = 0.55
	state = St.CAST
	state_t = 0.0
	cast_t = 0.22
	var from := position + Vector2(facing * 28.0, -76.0)
	game.spawn_fireball(self, from, facing)
	return true


func _cast_thunder() -> bool:
	if thunder_cd > 0.0 or energy < 45.0:
		return false
	energy -= 45.0
	thunder_cd = 2.1
	state = St.CAST
	state_t = 0.0
	cast_t = 0.42
	game.schedule_thunder(self, opponent, 0.42)
	return true


func _cast_shield() -> bool:
	if shield_t > 0.0 or energy < 35.0:
		return false
	energy -= 35.0
	shield_t = 3.2
	shield_hp = 70.0 * body_scale
	state = St.CAST
	state_t = 0.0
	cast_t = 0.28
	game.effects.spawn_ring(position + Vector2(0.0, -56.0), 74.0, Color(0.5, 0.95, 1.0), 0.35)
	return true


func _cast_laser() -> bool:
	if laser_cd > 0.0 or energy < 60.0:
		return false
	energy -= 60.0
	laser_cd = 3.6
	state = St.CAST
	state_t = 0.0
	cast_t = 0.5
	game.schedule_laser(self, 0.32)
	return true


func _cast_ult() -> bool:
	if energy < 100.0:
		return false
	energy = 0.0
	state = St.CAST
	state_t = 0.0
	cast_t = 0.7
	game.cast_ultimate(self)
	return true


func take_hit(dmg: float, from_pos: Vector2, kb: float, stun_time: float, kind: String) -> void:
	if state == St.DEAD or iframe > 0.0:
		return
	var dir := signf(position.x - from_pos.x)
	if dir == 0.0:
		dir = 1.0
	var in_front := signf(from_pos.x - position.x) == facing
	if shield_t > 0.0 and shield_hp > 0.0:
		var absorbed: float = minf(shield_hp, dmg)
		shield_hp -= absorbed
		dmg -= absorbed
		game.effects.spawn_ring(position + Vector2(0.0, -56.0), 56.0, Color(0.55, 0.95, 1.0), 0.22)
		if dmg <= 0.0:
			iframe = 0.1
			flash = 0.5
			game.effects.spawn_text(position + Vector2(0.0, -126.0), "SHIELD", Color(0.55, 0.95, 1.0), 16)
			return
	if state == St.BLOCK and in_front:
		dmg *= 0.12
		kb *= 0.3
		stun_time *= 0.35
		game.effects.spawn_ring(position + Vector2(facing * 22.0, -70.0), 26.0, Color(0.6, 0.9, 1.0), 0.25)
		game.effects.spawn_text(position + Vector2(0, -120), "BLOCK", Color(0.6, 0.9, 1.0), 18)
	hp -= dmg
	iframe = 0.13
	flash = 1.0
	vel.x = dir * kb * kb_resist
	if kb > 320.0 and kb_resist > 0.6:
		vel.y = -240.0
	stun = maxf(stun, stun_time)
	state = St.HURT
	state_t = 0.0
	game.effects.spawn_hit_spark(position + Vector2(0, -72.0), dir, tint)
	if hp <= 0.0:
		hp = 0.0
		_die()


func _die() -> void:
	state = St.DEAD
	death_t = 0.0
	vel = Vector2(-facing * 150.0, -320.0)
	game.effects.spawn_burst(position + Vector2(0, -70.0), tint, 24, 340.0)
	game.effects.spawn_ring(position + Vector2(0, -70.0), 80.0, tint, 0.5)
	game.shake_add(12.0)
	died.emit(self)


func _animate(delta: float) -> void:
	var t_f1 := 52.0
	var t_f2 := -55.0
	var t_b1 := 58.0
	var t_b2 := -45.0
	var t_lf1 := 78.0
	var t_lf2 := 88.0
	var t_lb1 := 102.0
	var t_lb2 := 94.0
	var t_lean := 0.0
	var t_bob := 0.0

	match state:
		St.IDLE:
			t_bob = sin(anim_t * 3.0) * 1.2
		St.BLOCK:
			t_f1 = 38.0
			t_f2 = -82.0
			t_b1 = 44.0
			t_b2 = -72.0
			t_lean = -4.0
			t_bob = sin(anim_t * 3.0) * 0.8
		St.RUN:
			walk_phase += delta * 12.0
			var s := sin(walk_phase)
			var c := cos(walk_phase)
			t_lf1 = 85.0 + s * 34.0
			t_lf2 = 95.0 + s * 20.0
			t_lb1 = 95.0 - s * 34.0
			t_lb2 = 85.0 - s * 20.0
			t_f1 = 55.0 - s * 28.0
			t_f2 = -40.0 - s * 18.0
			t_b1 = 60.0 + s * 28.0
			t_b2 = -30.0 + s * 18.0
			t_lean = 7.0
			t_bob = absf(c) * 1.8
		St.JUMP:
			t_lf1 = 58.0
			t_lf2 = 132.0
			t_lb1 = 72.0
			t_lb2 = 120.0
			t_f1 = -25.0
			t_f2 = -45.0
			t_b1 = -35.0
			t_b2 = -65.0
			t_lean = 5.0
		St.ATTACK:
			if String(atk.get("name", "")) == "punch":
				var w: float = float(atk.get("windup", 0.06))
				var prog: float = clampf((state_t - w * 0.6) / (w * 2.6 + 0.05), 0.0, 1.0)
				t_f1 = lerpf(48.0, 2.0, prog)
				t_f2 = lerpf(-58.0, 1.0, prog)
				t_b1 = 66.0
				t_b2 = -30.0
				t_lean = 9.0 * prog
			else:
				var w2: float = float(atk.get("windup", 0.14))
				var prog2: float = clampf((state_t - w2 * 0.6) / (w2 * 2.4 + 0.05), 0.0, 1.0)
				t_lf1 = lerpf(88.0, -4.0, prog2)
				t_lf2 = lerpf(92.0, 3.0, prog2)
				t_lb1 = 96.0
				t_lb2 = 86.0
				t_f1 = 72.0
				t_f2 = -18.0
				t_b1 = 38.0
				t_b2 = -84.0
				t_lean = -13.0 * prog2
		St.HURT:
			t_f1 = 104.0
			t_f2 = 62.0
			t_b1 = 112.0
			t_b2 = 72.0
			t_lf1 = 78.0
			t_lf2 = 62.0
			t_lb1 = 102.0
			t_lb2 = 72.0
			t_lean = -15.0
		St.CAST:
			t_f1 = 22.0
			t_f2 = -72.0
			t_b1 = 72.0
			t_b2 = -28.0
			t_lean = 5.0
			t_bob = sin(anim_t * 22.0) * 0.9
		St.DASH:
			t_lf1 = 66.0
			t_lf2 = 116.0
			t_lb1 = 112.0
			t_lb2 = 70.0
			t_f1 = 92.0
			t_f2 = 22.0
			t_b1 = 84.0
			t_b2 = 14.0
			t_lean = 24.0
		St.DEAD:
			t_f1 = 122.0
			t_f2 = 142.0
			t_b1 = 132.0
			t_b2 = 152.0
			t_lf1 = 120.0
			t_lf2 = 150.0
			t_lb1 = 130.0
			t_lb2 = 158.0
			t_lean = -32.0

	var k := clampf(delta * 17.0, 0.0, 1.0)
	a_f1 = lerpf(a_f1, t_f1, k)
	a_f2 = lerpf(a_f2, t_f2, k)
	a_b1 = lerpf(a_b1, t_b1, k)
	a_b2 = lerpf(a_b2, t_b2, k)
	l_f1 = lerpf(l_f1, t_lf1, k)
	l_f2 = lerpf(l_f2, t_lf2, k)
	l_b1 = lerpf(l_b1, t_lb1, k)
	l_b2 = lerpf(l_b2, t_lb2, k)
	lean = lerpf(lean, t_lean, k)
	bob = lerpf(bob, t_bob, k)


func _dir(deg: float) -> Vector2:
	return Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)))


func _limb(pts: Array[Vector2], col: Color, w: float) -> void:
	var packed := PackedVector2Array(pts)
	draw_polyline(packed, col, w, true)
	for p in pts:
		draw_circle(p, w * 0.5, col)


func _draw() -> void:
	var alpha := 1.0
	if state == St.DEAD:
		alpha = clampf(1.0 - (death_t - 1.4) * 0.8, 0.15, 1.0)
	var col := tint
	if flash > 0.0:
		col = tint.lerp(Color(1, 1, 1), minf(flash, 1.0))
	col.a = alpha

	# ground shadow
	var air := clampf((GROUND_Y - position.y) / 260.0, 0.0, 1.0)
	draw_set_transform(Vector2(0.0, GROUND_Y - position.y), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 26.0 * (1.0 - air * 0.45), Color(0, 0, 0, 0.30 * (1.0 - air * 0.5)))

	draw_set_transform(Vector2(0.0, -bob), 0.0, Vector2(facing * body_scale, body_scale))

	if energy >= 99.5 and state != St.DEAD:
		var pl := 0.5 + 0.5 * sin(anim_t * 7.0)
		draw_circle(Vector2(0, -56), 42.0 + pl * 6.0, Color(tint.r, tint.g, tint.b, 0.10 + pl * 0.10))
		draw_arc(Vector2(0, -56), 46.0 + pl * 8.0, 0.0, TAU, 32, Color(tint.r, tint.g, tint.b, 0.35), 2.0, true)

	var hip := Vector2(0, -52)
	var neck := hip + Vector2(lean, -34.0)
	var head := neck + Vector2(lean * 0.55, -13.0)
	var shoulder := neck + Vector2(0, 3.0)

	var back_col := col.darkened(0.35)
	var dim := col.darkened(0.15)

	# back leg + back arm
	var b_knee := hip + _dir(l_b1) * 28.0
	var b_foot := b_knee + _dir(l_b2) * 26.0
	_limb([hip, b_knee, b_foot], back_col, 6.0)
	var b_elbow := shoulder + _dir(a_b1) * 22.0
	var b_hand := b_elbow + _dir(a_b2) * 20.0
	_limb([shoulder, b_elbow, b_hand], back_col, 5.5)

	# torso
	_limb([hip, neck], dim, 9.0)

	# head
	draw_circle(head, 12.0, col)
	draw_circle(head, 12.0, Color(0.06, 0.07, 0.12, alpha))
	draw_arc(head, 11.0, 0.0, TAU, 26, col, 3.5, true)
	if state != St.DEAD:
		var eye := Color(1, 1, 1, alpha * 0.9)
		draw_circle(head + Vector2(3.4, -3.2), 1.35, eye)
		draw_circle(head + Vector2(8.4, -3.2), 1.35, eye)
		if is_boss:
			var crown := Color(1.0, 0.85, 0.3, alpha)
			for i in 3:
				var bx: float = -8.0 + float(i) * 8.0
				var tri := PackedVector2Array([
					head + Vector2(bx - 4.5, -9.0),
					head + Vector2(bx, -20.0),
					head + Vector2(bx + 4.5, -9.0),
				])
				draw_colored_polygon(tri, crown)

	# front leg
	var f_knee := hip + _dir(l_f1) * 28.0
	var f_foot := f_knee + _dir(l_f2) * 26.0
	_limb([hip, f_knee, f_foot], col, 6.5)

	# front arm
	var f_elbow := shoulder + _dir(a_f1) * 22.0
	var f_hand := f_elbow + _dir(a_f2) * 20.0
	_limb([shoulder, f_elbow, f_hand], col, 6.0)

	if state == St.CAST:
		var pl2 := 0.5 + 0.5 * sin(anim_t * 26.0)
		var c := Color(tint.r, tint.g, tint.b, 0.5 + pl2 * 0.5)
		draw_circle(f_hand, 9.0 + pl2 * 4.0, Color(c.r, c.g, c.b, 0.35))
		draw_circle(f_hand, 4.5, Color(1, 1, 1, 0.95))

		if shield_t > 0.0:
			var sp := 0.5 + 0.5 * sin(anim_t * 11.0)
			var strength: float = clampf(shield_hp / (70.0 * body_scale), 0.0, 1.0)
			draw_circle(Vector2(0, -56), 54.0, Color(0.45, 0.9, 1.0, 0.10 + 0.10 * sp))
			draw_arc(Vector2(0, -56), 54.0, 0.0, TAU, 36, Color(0.55, 0.95, 1.0, 0.25 + 0.45 * strength), 2.5, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
