extends Node2D

const VIEW_W := 800.0
const VIEW_H := 600.0
const GROUND_Y := 520.0

enum Phase {TITLE, COUNTDOWN, FIGHT, WAVE_CLEAR, GAME_OVER}

var phase: int = Phase.TITLE
var phase_t := 0.0
var wave := 1
var score := 0
var best := 0
var combo := 0
var comboT := 0.0
var shake := 0.0

var world: Node2D
var actors: Node2D
var effects: Effects
var cam: Camera2D
var hud: Hud
var player: Fighter
var enemy: Fighter
var projectiles: Array[Fireball] = []
var pending_thunder: Array[Dictionary] = []
var pending_meteor: Array[Dictionary] = []
var stars: Array[Vector2] = []
var buildings: Array[Rect2] = []


func _ready() -> void:
	randomize()
	_setup_input()

	world = Node2D.new()
	add_child(world)

	actors = Node2D.new()
	world.add_child(actors)

	effects = Effects.new()
	world.add_child(effects)

	cam = Camera2D.new()
	cam.position = Vector2(VIEW_W * 0.5, VIEW_H * 0.5)
	add_child(cam)
	cam.make_current()

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	layer.add_child(hud)

	for i in 80:
		stars.append(Vector2(randf_range(0.0, VIEW_W), randf_range(10.0, 360.0)))
	var bx := -20.0
	while bx < VIEW_W + 40.0:
		var w := randf_range(38.0, 90.0)
		var h := randf_range(40.0, 150.0)
		buildings.append(Rect2(bx, GROUND_Y - h, w, h))
		bx += w + randf_range(4.0, 22.0)

	queue_redraw()


func _setup_input() -> void:
	var map := {
		"p_start": [KEY_SPACE, KEY_ENTER],
		"p_left": [KEY_A, KEY_LEFT],
		"p_right": [KEY_D, KEY_RIGHT],
		"p_jump": [KEY_W, KEY_UP],
		"p_block": [KEY_S, KEY_DOWN],
		"p_punch": [KEY_J],
		"p_kick": [KEY_K],
		"p_dash": [KEY_SHIFT],
		"p_fire": [KEY_Q],
		"p_thunder": [KEY_E],
		"p_ult": [KEY_F],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(k)
			InputMap.action_add_event(action, ev)


func _process(delta: float) -> void:
	phase_t += delta
	shake = maxf(0.0, shake - delta * 30.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))

	if comboT > 0.0:
		comboT -= delta
		if comboT <= 0.0:
			combo = 0

	if Input.is_action_just_pressed("p_start"):
		_advance()

	match phase:
		Phase.COUNTDOWN:
			if phase_t >= 2.4:
				phase = Phase.FIGHT
				phase_t = 0.0
				_set_frozen(false)
		Phase.FIGHT:
			_update_fight(delta)
		Phase.WAVE_CLEAR:
			if phase_t >= 2.0:
				_next_wave()
		Phase.GAME_OVER:
			pass


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _advance() -> void:
	if phase == Phase.TITLE or phase == Phase.GAME_OVER:
		start_game()


func start_game() -> void:
	wave = 1
	score = 0
	combo = 0
	comboT = 0.0
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()
	pending_thunder.clear()
	pending_meteor.clear()
	effects.clear_all()
	if player != null and is_instance_valid(player):
		player.queue_free()
	player = null
	enemy = null
	_begin_wave()


func _begin_wave() -> void:
	if enemy != null and is_instance_valid(enemy):
		enemy.queue_free()
	if player == null or not is_instance_valid(player):
		player = _make_fighter(true, Vector2(180.0, GROUND_Y), Color(0.35, 0.9, 1.0))
		player.hp = player.max_hp
		player.energy = 60.0
	else:
		player.position = Vector2(180.0, GROUND_Y)
		player.vel = Vector2.ZERO
		player.state = Fighter.St.IDLE
		player.hp = minf(player.max_hp, player.hp + 30.0)
		player.energy = maxf(player.energy, 75.0)

	enemy = _make_fighter(false, Vector2(620.0, GROUND_Y), Color(1.0, 0.42, 0.4))
	enemy.max_hp = 90.0 + 30.0 * float(wave - 1)
	enemy.hp = enemy.max_hp
	enemy.dmg_scale = 0.8 + 0.09 * float(wave - 1)
	enemy.en_regen = 8.0
	enemy.can_ult = wave >= 2
	enemy.aggression = minf(1.6, 0.78 + 0.08 * float(wave))

	player.opponent = enemy
	enemy.opponent = player

	phase = Phase.COUNTDOWN
	phase_t = 0.0
	_set_frozen(true)


func _make_fighter(is_p: bool, pos: Vector2, col: Color) -> Fighter:
	var f := Fighter.new()
	f.setup(self, is_p, col)
	f.position = pos
	actors.add_child(f)
	f.died.connect(_on_fighter_died)
	return f


func _set_frozen(v: bool) -> void:
	if player != null and is_instance_valid(player):
		player.frozen = v
	if enemy != null and is_instance_valid(enemy):
		enemy.frozen = v


func _next_wave() -> void:
	wave += 1
	_begin_wave()


func _update_fight(delta: float) -> void:
	for e in pending_thunder.duplicate():
		e.t -= delta
		if e.t <= 0.0:
			pending_thunder.erase(e)
			_do_thunder(e)

	for e in pending_meteor.duplicate():
		e.t -= delta
		if e.t <= 0.0:
			pending_meteor.erase(e)
			_do_meteor(e)

	for p in projectiles.duplicate():
		if not is_instance_valid(p):
			projectiles.erase(p)
			continue
		var alive: bool = p.tick(delta)
		if not alive:
			projectiles.erase(p)
			p.queue_free()


func _do_thunder(e: Dictionary) -> void:
	var x: float = float(e.x)
	effects.spawn_bolt(x, Color(0.75, 0.88, 1.0))
	shake_add(10.0)
	var v: Fighter = e.victim
	if v != null and is_instance_valid(v) and v.state != Fighter.St.DEAD:
		if absf(v.position.x - x) < 62.0:
			v.take_hit(float(e.dmg), Vector2(x, GROUND_Y), 240.0, 0.45, "thunder")
			on_hit(e.caster, float(e.dmg))


func _do_meteor(e: Dictionary) -> void:
	var p := Vector2(float(e.x), GROUND_Y)
	effects.spawn_burst(p, Color(1.0, 0.6, 0.2), 26, 400.0)
	effects.spawn_ring(p + Vector2(0, -6.0), 96.0, Color(1.0, 0.65, 0.25), 0.4)
	shake_add(8.0)
	var v: Fighter = e.victim
	if v != null and is_instance_valid(v) and v.state != Fighter.St.DEAD:
		if absf(v.position.x - p.x) < 74.0:
			v.take_hit(float(e.dmg), p + Vector2(0.0, -100.0), 360.0, 0.32, "meteor")
			on_hit(e.caster, float(e.dmg))


func spawn_fireball(shooter: Fighter, from: Vector2, dir: float) -> void:
	var fb := Fireball.new()
	fb.game = self
	fb.shooter = shooter
	fb.target = shooter.opponent
	fb.dmg = 13.0 * shooter.dmg_scale
	fb.position = from
	fb.vel = Vector2(dir * 650.0, 0.0)
	fb.col = shooter.tint.lightened(0.15)
	actors.add_child(fb)
	projectiles.append(fb)
	effects.spawn_burst(from, fb.col, 7, 130.0)
	shake_add(2.5)


func schedule_thunder(caster: Fighter, target: Fighter, delay: float) -> void:
	var x: float = target.position.x
	effects.spawn_telegraph(Vector2(x, GROUND_Y), 58.0, delay)
	pending_thunder.append({"t": delay, "x": x, "victim": target, "dmg": 20.0 * caster.dmg_scale, "caster": caster})


func cast_ultimate(caster: Fighter) -> void:
	shake_add(12.0)
	effects.spawn_burst(caster.position + Vector2(0.0, -70.0), caster.tint, 34, 460.0)
	effects.spawn_ring(caster.position + Vector2(0.0, -70.0), 130.0, caster.tint, 0.6)
	effects.spawn_text(caster.position + Vector2(0.0, -140.0), "METEOR STORM!", Color(1.0, 0.75, 0.3), 26)
	for i in 7:
		var x := randf_range(110.0, 690.0)
		var delay := 0.45 + float(i) * 0.14
		effects.spawn_meteor(x, delay)
		pending_meteor.append({"t": delay, "x": x, "victim": caster.opponent, "dmg": 12.0 * caster.dmg_scale, "caster": caster})


func on_hit(attacker: Fighter, dmg: float) -> void:
	if attacker != null and is_instance_valid(attacker) and attacker.is_player:
		combo += 1
		comboT = 2.4
		score += int(dmg * 3.0)
		if combo >= 2:
			effects.spawn_text(attacker.position + Vector2(0.0, -170.0), "x%d" % combo, Color(1.0, 0.9, 0.35), 22)


func shake_add(v: float) -> void:
	shake = minf(shake + v, 24.0)


func _on_fighter_died(f: Fighter) -> void:
	if phase != Phase.FIGHT:
		return
	if f == enemy:
		phase = Phase.WAVE_CLEAR
		phase_t = 0.0
		score += 250 + wave * 50
		combo = 0
		_set_frozen(true)
	elif f == player:
		phase = Phase.GAME_OVER
		phase_t = 0.0
		best = maxi(best, score)
		_set_frozen(true)


func _draw() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, GROUND_Y), Color(0.05, 0.06, 0.11))
	draw_rect(Rect2(0, 300, VIEW_W, 220), Color(0.07, 0.08, 0.15))
	draw_rect(Rect2(0, 410, VIEW_W, 110), Color(0.10, 0.10, 0.19))
	for s in stars:
		draw_circle(s, 1.2, Color(1, 1, 1, 0.55))
	draw_circle(Vector2(692.0, 198.0), 44.0, Color(0.95, 0.95, 1.0, 0.06))
	draw_circle(Vector2(692.0, 198.0), 32.0, Color(0.92, 0.94, 1.0, 0.9))
	draw_circle(Vector2(682.0, 190.0), 26.0, Color(0.05, 0.06, 0.11))
	for b in buildings:
		draw_rect(b, Color(0.07, 0.08, 0.14))
		for i in int(b.size.y / 26.0):
			for j in int(b.size.x / 22.0):
				if (i + j) % 3 == 0:
					var wx: float = b.position.x + 8.0 + float(j) * 22.0
					var wy: float = b.position.y + 10.0 + float(i) * 26.0
					draw_rect(Rect2(wx, wy, 8.0, 10.0), Color(1.0, 0.85, 0.45, 0.12))
	draw_rect(Rect2(0, GROUND_Y, VIEW_W, VIEW_H - GROUND_Y), Color(0.09, 0.10, 0.16))
	draw_rect(Rect2(0, GROUND_Y, VIEW_W, 4.0), Color(0.35, 0.85, 1.0, 0.85))
	draw_rect(Rect2(0, GROUND_Y + 4.0, VIEW_W, 2.0), Color(0.35, 0.85, 1.0, 0.2))
	for i in 21:
		var x := 20.0 + float(i) * 40.0
		draw_line(Vector2(x, GROUND_Y + 12.0), Vector2(x - 30.0, VIEW_H), Color(0.35, 0.6, 0.9, 0.10), 1.0)
	draw_line(Vector2(34.0, 300.0), Vector2(34.0, GROUND_Y), Color(0.4, 0.8, 1.0, 0.18), 3.0)
	draw_line(Vector2(766.0, 300.0), Vector2(766.0, GROUND_Y), Color(1.0, 0.5, 0.5, 0.18), 3.0)
