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

var paused := false
var muted := false
var audio: GameAudio
var settings_path := "user://stick_powers.cfg"
var new_best := false
var run_time := 0.0
var kills := 0
var best_combo := 0
var dmg_dealt := 0.0
var powers_used := 0

const WebRecovery := preload("res://web_recovery.gd")

var world: Node2D
var actors: Node2D
var effects: Effects
var cam: Camera2D
var hud: Hud
var player: Fighter
var enemy: Fighter
var projectiles: Array[Node2D] = []
var pickups: Array[Pickup] = []
var orbs: Array[Orb] = []
var pending_lightning: Array[Dictionary] = []
var stars: Array[Vector2] = []
var buildings: Array[Rect2] = []


func _ready() -> void:
	randomize()
	Engine.max_fps = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_load_settings()
	WebRecovery.install()

	audio = GameAudio.new()
	add_child(audio)
	audio.set_muted(muted)

	world = Node2D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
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
		"p_pause": [KEY_ESCAPE, KEY_P],
		"p_full": [KEY_F11],
		"p_mute": [KEY_M],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(k)
			InputMap.action_add_event(action, ev)

	_joy_button("p_jump", JOY_BUTTON_A)
	_joy_button("p_kick", JOY_BUTTON_B)
	_joy_button("p_punch", JOY_BUTTON_X)
	_joy_button("p_speed", JOY_BUTTON_Y)
	_joy_button("p_block", JOY_BUTTON_LEFT_SHOULDER)
	_joy_button("p_dash", JOY_BUTTON_RIGHT_SHOULDER)
	_joy_button("p_pause", JOY_BUTTON_START)
	_joy_button("p_left", JOY_BUTTON_DPAD_LEFT)
	_joy_button("p_right", JOY_BUTTON_DPAD_RIGHT)
	_joy_button("p_jump", JOY_BUTTON_DPAD_UP)
	_joy_button("p_block", JOY_BUTTON_DPAD_DOWN)
	_joy_axis("p_left", JOY_AXIS_LEFT_X, -1.0)
	_joy_axis("p_right", JOY_AXIS_LEFT_X, 1.0)
	_joy_axis("p_fire", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_joy_axis("p_lightning", JOY_AXIS_TRIGGER_LEFT, 1.0)


func _joy_button(action: String, button: int) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	InputMap.action_add_event(action, ev)


func _joy_axis(action: String, axis: int, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("p_full"):
		toggle_fullscreen()
	if Input.is_action_just_pressed("p_mute"):
		toggle_mute()
	if Input.is_action_just_pressed("p_pause"):
		if paused:
			set_paused(false)
		elif phase == Phase.GAME_OVER:
			to_title()
		elif phase != Phase.TITLE:
			set_paused(true)
	if paused:
		shake = maxf(0.0, shake - delta * 30.0)
		cam.offset = Vector2.ZERO
		return

	phase_t += delta
	if phase == Phase.FIGHT:
		run_time += delta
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
		_ui_click(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_ui_click(event.position)


func _ui_click(pos: Vector2) -> void:
	if paused:
		_click_pause_menu(pos)
		return
	if phase == Phase.TITLE:
		if Hud.BTN_SOLO.has_point(pos):
			sfx("ui")
			start_game(Mode.SOLO)
		elif Hud.BTN_VS.has_point(pos):
			sfx("ui")
			start_game(Mode.VERSUS)
		else:
			sfx("ui")
			start_game(mode)
	elif phase == Phase.GAME_OVER:
		sfx("ui")
		start_game(mode)
	elif touch_mode and pos.distance_to(Hud.TOUCH_PAUSE_C) <= Hud.TOUCH_PAUSE_R + 12.0:
		set_paused(true)


func _click_pause_menu(pos: Vector2) -> void:
	if paused and Hud.PAUSE_BTNS["resume"].has_point(pos):
		sfx("ui")
		set_paused(false)
	elif paused and Hud.PAUSE_BTNS["restart"].has_point(pos):
		sfx("ui")
		set_paused(false)
		start_game(mode)
	elif paused and Hud.PAUSE_BTNS["title"].has_point(pos):
		sfx("ui")
		set_paused(false)
		to_title()
	elif paused and Hud.PAUSE_BTNS["sound"].has_point(pos):
		toggle_mute()
	elif paused and Hud.PAUSE_BTNS["full"].has_point(pos):
		toggle_fullscreen()


func set_paused(v: bool) -> void:
	if v == paused:
		return
	paused = v
	get_tree().paused = v
	_release_all_input()
	if not v:
		audio.start_music()


func to_title() -> void:
	set_paused(false)
	phase = Phase.TITLE
	phase_t = 0.0
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()
	pending_lightning.clear()
	_clear_pickups()
	_clear_orbs()
	effects.clear_all()
	for f in [player, enemy]:
		if f != null and is_instance_valid(f):
			f.queue_free()
	player = null
	enemy = null


func _release_all_input() -> void:
	for action in ["p_left", "p_right", "p_jump", "p_block", "p_dash", "p_punch", "p_kick", "p_fire", "p_lightning", "p_speed",
			"p2_left", "p2_right", "p2_jump", "p2_block", "p2_dash", "p2_punch", "p2_kick", "p2_fire", "p2_lightning", "p2_speed"]:
		if InputMap.has_action(action):
			Input.action_release(action)
	if hud != null and is_instance_valid(hud):
		hud.touch_held.clear()
		hud.touch_linger.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all_input()
		if phase == Phase.FIGHT or phase == Phase.COUNTDOWN:
			set_paused(true)


func sfx(name: String, pitch := 1.0) -> void:
	if audio != null:
		audio.play(name, pitch)


func toggle_mute() -> void:
	muted = not muted
	audio.set_muted(muted)
	_save_settings()


func toggle_fullscreen() -> void:
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK:
		best = int(cfg.get_value("game", "best", 0))
		muted = bool(cfg.get_value("game", "muted", false))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best)
	cfg.set_value("game", "muted", muted)
	cfg.save(settings_path)


func start_game(m: int) -> void:
	mode = m
	paused = false
	get_tree().paused = false
	score = 0
	wave = 1
	weapon_lvl = 1
	round_num = 1
	rounds = [0, 0]
	match_winner = 0
	combo = 0
	comboT = 0.0
	run_time = 0.0
	new_best = false
	kills = 0
	best_combo = 0
	dmg_dealt = 0.0
	powers_used = 0
	if audio != null:
		audio.start_music()
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()
	pending_lightning.clear()
	_clear_pickups()
	_clear_orbs()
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
	if orbs.is_empty() and randf() < 0.45:
		_spawn_orb(randf_range(240.0, 560.0), "hp" if randf() < 0.4 else "en")

	if wave % 5 == 0 and wave > 1 and weapon_lvl < Fighter.MAX_WEAPON_LVL:
		weapon_lvl += 1
		var wcol := Color(1.0, 0.86, 0.4)
		upgrade_flash = 3.0
		effects.spawn_text(player.position + Vector2(0.0, -168.0), "WEAPON UPGRADE " + Hud.ROMAN[weapon_lvl - 1], wcol, 22)
		effects.spawn_ring(player.position + Vector2(0.0, -70.0), 96.0, wcol, 0.6)
		effects.spawn_burst(player.position + Vector2(0.0, -70.0), wcol, 26, 320.0)
		shake_add(7.0)
		sfx("upgrade")
	player.weapon_lvl = weapon_lvl

	sfx("wave", 0.9 + 0.1 * float(mini(wave, 8)))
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
	_clear_orbs()
	_spawn_pickup(320.0)
	_spawn_pickup(480.0)

	sfx("wave")
	phase = Phase.COUNTDOWN
	phase_t = 0.0
	_set_frozen(true)


func _clear_pickups() -> void:
	for pk in pickups:
		if is_instance_valid(pk):
			pk.queue_free()
	pickups.clear()


func _clear_orbs() -> void:
	for o in orbs:
		if is_instance_valid(o):
			o.queue_free()
	orbs.clear()


func _spawn_orb(x: float, kind: String) -> void:
	var o := Orb.new()
	o.kind = kind
	o.position = Vector2(clampf(x, 60.0, 740.0), GROUND_Y)
	actors.add_child(o)
	orbs.append(o)


func _collect_orb(f: Fighter, o: Orb) -> void:
	if o.kind == "hp":
		f.hp = minf(f.max_hp, f.hp + 22.0)
		effects.spawn_text(f.position + Vector2(0.0, -150.0), "+22 HP", Color(0.5, 1.0, 0.6), 20)
		sfx("heal")
	else:
		f.energy = minf(Fighter.MAX_EN, f.energy + 34.0)
		effects.spawn_text(f.position + Vector2(0.0, -150.0), "+34 ENERGY", Color(0.55, 0.85, 1.0), 20)
		sfx("energy")
	effects.spawn_ring(f.position + Vector2(0.0, -60.0), 40.0, o.col(), 0.3)
	o.queue_free()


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
	sfx("pickup")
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

	var i := 0
	while i < pickups.size():
		var pk = pickups[i]
		if not is_instance_valid(pk):
			pickups.remove_at(i)
			continue
		var taken := false
		for f in [player, enemy]:
			if f == null or not is_instance_valid(f) or f.state == Fighter.St.DEAD:
				continue
			if absf(f.position.x - pk.position.x) < 38.0 and absf(f.position.y - pk.position.y) < 96.0:
				pickups.remove_at(i)
				_pick_up(f, pk)
				taken = true
				break
		if not taken:
			i += 1

	i = 0
	while i < orbs.size():
		var o = orbs[i]
		if not is_instance_valid(o):
			orbs.remove_at(i)
			continue
		var grabbed := false
		for f in [player, enemy]:
			if f == null or not is_instance_valid(f) or f.state == Fighter.St.DEAD:
				continue
			if absf(f.position.x - o.position.x) < 34.0 and absf(f.position.y - o.position.y) < 90.0:
				orbs.remove_at(i)
				_collect_orb(f, o)
				grabbed = true
				break
		if not grabbed:
			i += 1

	i = 0
	while i < projectiles.size():
		var p = projectiles[i]
		if not is_instance_valid(p) or not p.tick(delta):
			projectiles.remove_at(i)
			if is_instance_valid(p):
				p.queue_free()
			continue
		i += 1


func _do_lightning(e: Dictionary) -> void:
	var x: float = float(e.x)
	effects.spawn_bolt(x, Color(0.8, 0.92, 1.0))
	shake_add(10.0)
	sfx("bolt")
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


func on_hit(attacker, dmg: float) -> void:
	if attacker == null or not is_instance_valid(attacker) or not attacker.is_main:
		return
	var a: Fighter = attacker
	combo += 1
	comboT = 2.4
	best_combo = maxi(best_combo, combo)
	dmg_dealt += dmg
	if mode == Mode.SOLO:
		score += int(dmg * 3.0)
	if combo >= 2:
		effects.spawn_text(a.position + Vector2(0.0, -170.0), "x%d" % combo, Color(1.0, 0.9, 0.35), 22)


func on_power(caster, kind: String) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.is_main:
		return
	powers_used += 1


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
		kills += 1
		combo = 0
		_set_frozen(true)
		if mode == Mode.SOLO:
			var kind := "hp" if (player != null and player.hp < player.max_hp * 0.55) else "en"
			if randf() < 0.65:
				_spawn_orb(f.position.x, kind)
			elif randf() < 0.5:
				_spawn_orb(f.position.x, "en" if kind == "hp" else "hp")
	elif f == player:
		phase = Phase.GAME_OVER
		phase_t = 0.0
		new_best = score > best
		best = maxi(best, score)
		_save_settings()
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
