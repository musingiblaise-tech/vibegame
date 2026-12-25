extends Node2D

const VIEW_W := 800.0
const VIEW_H := 600.0
const GROUND_Y := 520.0

enum Mode {SOLO, VERSUS}
enum Phase {TITLE, COUNTDOWN, FIGHT, ROUND_END, GAME_OVER}

var mode := Mode.SOLO
var phase := Phase.TITLE
var phase_t := 0.0
var wave := 1
var weapon_lvl := 1
var upgrade_flash := 0.0
var touch_mode := false
var round_num := 1
var rounds := [0, 0]
var match_winner := 0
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
var projectiles: Array[Node2D] = []
var pickups: Array[Pickup] = []
var pending_lightning: Array[Dictionary] = []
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
	touch_mode = _detect_touch()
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
		"p_solo": [KEY_SPACE, KEY_ENTER, KEY_1],
		"p_vs": [KEY_2],
		"p_left": [KEY_A],
		"p_right": [KEY_D],
		"p_jump": [KEY_W],
		"p_block": [KEY_S],
		"p_punch": [KEY_J],
		"p_kick": [KEY_K],
		"p_dash": [KEY_SHIFT],
		"p_fire": [KEY_Q],
		"p_lightning": [KEY_E],
		"p_speed": [KEY_R],
		"p2_left": [KEY_LEFT],
		"p2_right": [KEY_RIGHT],
		"p2_jump": [KEY_UP],
		"p2_block": [KEY_DOWN],
		"p2_punch": [KEY_PERIOD, KEY_KP_1],
		"p2_kick": [KEY_SLASH, KEY_KP_2],
		"p2_dash": [KEY_COMMA, KEY_KP_3],
		"p2_fire": [KEY_SEMICOLON, KEY_KP_4],
		"p2_lightning": [KEY_APOSTROPHE, KEY_KP_5],
		"p2_speed": [KEY_BRACKETLEFT, KEY_KP_6],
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
	if upgrade_flash > 0.0:
		upgrade_flash = maxf(0.0, upgrade_flash - delta)
	shake = maxf(0.0, shake - delta * 30.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))

	if comboT > 0.0:
		comboT -= delta
		if comboT <= 0.0:
			combo = 0

	if phase == Phase.TITLE or phase == Phase.GAME_OVER:
		if Input.is_action_just_pressed("p_vs"):
			start_game(Mode.VERSUS)
		elif Input.is_action_just_pressed("p_solo"):
			start_game(Mode.SOLO)

	match phase:
		Phase.COUNTDOWN:
			if phase_t >= 2.2:
				phase = Phase.FIGHT
				phase_t = 0.0
				_set_frozen(false)
		Phase.FIGHT:
			_update_fight(delta)
		Phase.ROUND_END:
			if phase_t >= (1.5 if mode == Mode.VERSUS else 2.0):
				if mode == Mode.SOLO:
					wave += 1
					_begin_wave()
				else:
					round_num += 1
					_begin_round()
		Phase.GAME_OVER:
			pass


func _detect_touch() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		var q := str(JavaScriptBridge.eval("window.location.search", true))
		if q.contains("touch=1"):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_title_or_restart(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_title_or_restart(event.position)


func _title_or_restart(pos: Vector2) -> void:
	if phase == Phase.TITLE:
		if Hud.BTN_SOLO.has_point(pos):
			start_game(Mode.SOLO)
		elif Hud.BTN_VS.has_point(pos):
			start_game(Mode.VERSUS)
		else:
			start_game(mode)
	elif phase == Phase.GAME_OVER:
		start_game(mode)


func start_game(m: int) -> void:
	mode = m
	score = 0
	wave = 1
	weapon_lvl = 1
	round_num = 1
	rounds = [0, 0]
	match_winner = 0
	combo = 0
	comboT = 0.0
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()
	pending_lightning.clear()
	_clear_pickups()
	effects.clear_all()
	for f in [player, enemy]:
		if f != null and is_instance_valid(f):
			f.queue_free()
	player = null
	enemy = null

	if mode == Mode.SOLO:
		_begin_wave()
	else:
		_begin_round()


func _begin_wave() -> void:
	if enemy != null and is_instance_valid(enemy):
		enemy.queue_free()
	if player == null or not is_instance_valid(player):
		player = _make_fighter(true, Vector2(180.0, GROUND_Y), Color(0.35, 0.9, 1.0))
		player.is_main = true
		player.energy = 60.0
	else:
		player.position = Vector2(180.0, GROUND_Y)
		player.vel = Vector2.ZERO
		player.state = Fighter.St.IDLE
		player.hp = minf(player.max_hp, player.hp + 30.0)
		player.energy = maxf(player.energy, 75.0)

	var boss: bool = wave % 5 == 0
	var ecol := Color(1.0, 0.42, 0.4)
	if boss:
		ecol = Color(0.82, 0.5, 1.0)
	enemy = _make_fighter(false, Vector2(620.0, GROUND_Y), ecol)

	if boss:
		var tier := int(wave / 5)
		enemy.is_boss = true
		enemy.body_scale = 1.3
		enemy.kb_resist = 0.45
		enemy.max_hp = 230.0 + 60.0 * float(tier - 1)
		enemy.dmg_scale = 0.9 + 0.12 * float(tier - 1)
		enemy.aggression = minf(1.6, 1.0 + 0.08 * float(tier))
		enemy.en_regen = 9.0
	else:
		enemy.max_hp = 90.0 + 30.0 * float(wave - 1)
		enemy.dmg_scale = 0.8 + 0.09 * float(wave - 1)
		enemy.en_regen = 8.0
		enemy.aggression = minf(1.6, 0.78 + 0.08 * float(wave))

	enemy.hp = enemy.max_hp
	player.opponent = enemy
	enemy.opponent = player

	if boss:
		effects.spawn_burst(enemy.position + Vector2(0.0, -80.0), ecol, 30, 420.0)
		effects.spawn_ring(enemy.position + Vector2(0.0, -70.0), 130.0, ecol, 0.7)
		shake_add(12.0)

	if pickups.is_empty():
		_spawn_pickup(randf_range(330.0, 430.0))

	if wave % 5 == 0 and wave > 1 and weapon_lvl < Fighter.MAX_WEAPON_LVL:
		weapon_lvl += 1
		var wcol := Color(1.0, 0.86, 0.4)
		upgrade_flash = 3.0
		effects.spawn_text(player.position + Vector2(0.0, -168.0), "WEAPON UPGRADE " + Hud.ROMAN[weapon_lvl - 1], wcol, 22)
		effects.spawn_ring(player.position + Vector2(0.0, -70.0), 96.0, wcol, 0.6)
		effects.spawn_burst(player.position + Vector2(0.0, -70.0), wcol, 26, 320.0)
		shake_add(7.0)
	player.weapon_lvl = weapon_lvl

	phase = Phase.COUNTDOWN
	phase_t = 0.0
	_set_frozen(true)


func _begin_round() -> void:
	for f in [player, enemy]:
		if f != null and is_instance_valid(f):
			f.queue_free()
	player = _make_fighter(true, Vector2(200.0, GROUND_Y), Color(0.35, 0.9, 1.0))
	player.is_main = true
	enemy = _make_fighter(true, Vector2(600.0, GROUND_Y), Color(1.0, 0.45, 0.85))
	enemy.act = "p2_"
	enemy.is_main = false
	player.energy = 50.0
	enemy.energy = 50.0
	player.weapon_lvl = 1
	enemy.weapon_lvl = 1
	player.opponent = enemy
	enemy.opponent = player

	_clear_pickups()
	_spawn_pickup(320.0)
	_spawn_pickup(480.0)

	phase = Phase.COUNTDOWN
	phase_t = 0.0
	_set_frozen(true)


func _clear_pickups() -> void:
	for pk in pickups:
		if is_instance_valid(pk):
			pk.queue_free()
	pickups.clear()


func _spawn_pickup(x: float) -> void:
	var kinds := ["sword", "spear", "bow"]
	var pk := Pickup.new()
	pk.kind = String(kinds[randi() % kinds.size()])
	pk.position = Vector2(x, GROUND_Y)
	actors.add_child(pk)
	pickups.append(pk)


func _pick_up(f: Fighter, pk: Pickup) -> void:
	f.weapon = pk.kind
	effects.spawn_text(f.position + Vector2(0.0, -152.0), pk.label() + "!", pk.tint(), 24)
	effects.spawn_ring(pk.position + Vector2(0.0, -36.0), 44.0, pk.tint(), 0.35)
	pickups.erase(pk)
	pk.queue_free()


func _make_fighter(is_p: bool, pos: Vector2, col: Color) -> Fighter:
	var f := Fighter.new()
	f.setup(self, is_p, col)
	f.position = pos
	actors.add_child(f)
	f.died.connect(_on_fighter_died)
	return f


func _set_frozen(v: bool) -> void:
	for f in [player, enemy]:
		if f != null and is_instance_valid(f):
			f.frozen = v


func _update_fight(delta: float) -> void:
	for e in pending_lightning.duplicate():
		e.t -= delta
		if e.t <= 0.0:
			pending_lightning.erase(e)
			_do_lightning(e)

	for pk in pickups.duplicate():
		if not is_instance_valid(pk):
			pickups.erase(pk)
			continue
		for f in [player, enemy]:
			if f == null or not is_instance_valid(f) or f.state == Fighter.St.DEAD:
				continue
			if absf(f.position.x - pk.position.x) < 38.0 and absf(f.position.y - pk.position.y) < 96.0:
				_pick_up(f, pk)
				break

	for p in projectiles.duplicate():
		if not is_instance_valid(p):
			projectiles.erase(p)
			continue
		var alive: bool = p.tick(delta)
		if not alive:
			projectiles.erase(p)
			p.queue_free()


func _do_lightning(e: Dictionary) -> void:
	var x: float = float(e.x)
	effects.spawn_bolt(x, Color(0.8, 0.92, 1.0))
	shake_add(10.0)
	var v: Fighter = e.victim
	if v != null and is_instance_valid(v) and v.state != Fighter.St.DEAD:
		if absf(v.position.x - x) < 62.0:
			v.take_hit(float(e.dmg), Vector2(x, GROUND_Y), 240.0, 0.45, "lightning")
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


func schedule_lightning(caster: Fighter, target: Fighter, delay: float) -> void:
	var x: float = target.position.x
	effects.spawn_telegraph(Vector2(x, GROUND_Y), 58.0, delay)
	pending_lightning.append({"t": delay, "x": x, "victim": target, "dmg": 20.0 * caster.dmg_scale, "caster": caster})


func spawn_arrow(shooter: Fighter, from: Vector2, dir: float, dmg: float, kb: float) -> void:
	var ar := Arrow.new()
	ar.game = self
	ar.shooter = shooter
	ar.dmg = dmg
	ar.kb = kb
	ar.position = from
	ar.vel = Vector2(dir * 780.0, -40.0)
	ar.rotation = ar.vel.angle()
	projectiles.append(ar)
	actors.add_child(ar)


func on_hit(attacker: Fighter, dmg: float) -> void:
	if attacker == null or not is_instance_valid(attacker) or not attacker.is_main:
		return
	combo += 1
	comboT = 2.4
	if mode == Mode.SOLO:
		score += int(dmg * 3.0)
	if combo >= 2:
		effects.spawn_text(attacker.position + Vector2(0.0, -170.0), "x%d" % combo, Color(1.0, 0.9, 0.35), 22)


func shake_add(v: float) -> void:
	shake = minf(shake + v, 24.0)


func _on_fighter_died(f: Fighter) -> void:
	if phase != Phase.FIGHT:
		return

	if f == enemy and f.weapon != "":
		var drop := Pickup.new()
		drop.kind = f.weapon
		drop.position = f.position
		actors.add_child(drop)
		pickups.append(drop)

	if mode == Mode.VERSUS:
		var winner := 1 if f == enemy else 2
		rounds[winner - 1] += 1
		combo = 0
		_set_frozen(true)
		phase_t = 0.0
		if int(rounds[winner - 1]) >= 2:
			match_winner = winner
			phase = Phase.GAME_OVER
		else:
			phase = Phase.ROUND_END
		return

	if f == enemy:
		phase = Phase.ROUND_END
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
