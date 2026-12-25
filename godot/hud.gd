class_name Hud
extends Control

enum Mode {SOLO, VERSUS}
enum Phase {TITLE, COUNTDOWN, FIGHT, ROUND_END, GAME_OVER}

const BTN_SOLO := Rect2(170, 462, 200, 54)
const BTN_VS := Rect2(430, 462, 200, 54)

const POWERS := [
	{"kind": "fire", "cost": 30.0, "cdmax": 0.55, "col": Color(1.0, 0.6, 0.2), "key": "Q", "key2": ";"},
	{"kind": "bolt", "cost": 45.0, "cdmax": 2.1, "col": Color(0.6, 0.82, 1.0), "key": "E", "key2": "'"},
	{"kind": "shield", "cost": 35.0, "cdmax": 1.0, "col": Color(0.5, 0.95, 1.0), "key": "R", "key2": "["},
	{"kind": "laser", "cost": 60.0, "cdmax": 3.6, "col": Color(1.0, 0.45, 0.3), "key": "X", "key2": "]"},
	{"kind": "ult", "cost": 100.0, "cdmax": 1.0, "col": Color(1.0, 0.78, 0.25), "key": "F", "key2": "\\"},
]

var game: Node
var blink := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	blink += delta
	queue_redraw()


func _font() -> Font:
	return ThemeDB.fallback_font


func _txt(pos: Vector2, s: String, size: int, col: Color) -> void:
	draw_string(_font(), pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_c(y: float, s: String, size: int, col: Color) -> void:
	var w: float = _font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(_font(), Vector2(400.0 - w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_r(x: float, y: float, s: String, size: int, col: Color) -> void:
	var w: float = _font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(_font(), Vector2(x - w, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_c0(y: float, s: String, size: int, col: Color) -> void:
	var w: float = _font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(_font(), Vector2(-w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _bar(pos: Vector2, sz: Vector2, frac: float, col: Color, right_to_left: bool) -> void:
	draw_rect(Rect2(pos + Vector2(2, 2), sz), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(pos, sz), Color(0.12, 0.13, 0.2, 0.9))
	var w: float = sz.x * clampf(frac, 0.0, 1.0)
	var fill := Rect2(pos, Vector2(w, sz.y))
	if right_to_left:
		fill = Rect2(Vector2(pos.x + sz.x - w, pos.y), Vector2(w, sz.y))
	draw_rect(fill, col)
	draw_rect(fill, col.lightened(0.5))
	draw_rect(Rect2(pos, sz), Color(1, 1, 1, 0.18), false, 2.0)


func _draw() -> void:
	if game == null:
		return
	if game.phase == Phase.TITLE:
		_draw_title()
		return

	_draw_bars()
	_draw_power_row(game.player, false, false)
	if game.mode == Mode.VERSUS:
		_draw_power_row(game.enemy, true, true)
	_draw_hint()

	if game.phase == Phase.COUNTDOWN:
		var n := int(3.0 - floor(game.phase_t / 0.74))
		n = clampi(n, 1, 3)
		var pop: float = 1.0 + 0.25 * (1.0 - fmod(game.phase_t, 0.74) / 0.74)
		draw_set_transform(Vector2(400.0, 300.0), 0.0, Vector2(pop, pop))
		_txt_c0(28.0, str(n), 84, Color(1, 1, 1, 0.92))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif game.phase == Phase.FIGHT and game.phase_t < 0.9:
		var a: float = 1.0 - game.phase_t / 0.9
		_txt_c(300.0, "FIGHT!", 66, Color(1.0, 0.85, 0.3, a))
	elif game.phase == Phase.ROUND_END:
		draw_rect(Rect2(0, 244, 800, 112), Color(0, 0, 0, 0.45))
		if game.mode == Mode.SOLO:
			var boss: bool = game.enemy != null and is_instance_valid(game.enemy) and game.enemy.is_boss
			var title := "BOSS DOWN!" if boss else "WAVE %d CLEARED" % game.wave
			_txt_c(292.0, title, 42, Color(0.5, 1.0, 0.6))
			_txt_c(326.0, "+%d points" % (250 + game.wave * 50), 24, Color(1.0, 0.9, 0.5))
		else:
			_txt_c(292.0, "ROUND %d" % game.round_num, 42, Color(0.5, 1.0, 0.6))
			_txt_c(326.0, "%d  -  %d" % [game.rounds[0], game.rounds[1]], 26, Color(1.0, 0.9, 0.5))
	elif game.phase == Phase.GAME_OVER:
		_draw_game_over()


func _draw_bars() -> void:
	var p: Fighter = game.player
	var e: Fighter = game.enemy
	if p != null and is_instance_valid(p):
		var frac: float = p.hp / p.max_hp
		var col := Color(0.3, 1.0, 0.55)
		if frac < 0.35:
			col = Color(1.0, 0.45, 0.35)
		elif frac < 0.65:
			col = Color(1.0, 0.85, 0.3)
		_bar(Vector2(24, 22), Vector2(300, 18), frac, col, false)
		_bar(Vector2(24, 44), Vector2(300, 8), p.energy / Fighter.MAX_EN, Color(0.4, 0.75, 1.0), false)
		var lbl := "PLAYER 1" if game.mode == Mode.VERSUS else "YOU"
		_txt(Vector2(24, 74), lbl, 14, Color(0.75, 0.9, 1.0, 0.8))
	if e != null and is_instance_valid(e):
		var frac2: float = e.hp / e.max_hp
		_bar(Vector2(476, 22), Vector2(300, 18), frac2, Color(1.0, 0.35, 0.4) if not e.is_boss else Color(0.8, 0.4, 1.0), true)
		_bar(Vector2(476, 44), Vector2(300, 8), e.energy / Fighter.MAX_EN, Color(1.0, 0.6, 0.4), true)
		var lbl2 := "PLAYER 2" if game.mode == Mode.VERSUS else ("BOSS" if e.is_boss else "RIVAL")
		_txt_r(776.0, 74.0, lbl2, 14, Color(1.0, 0.8, 0.8, 0.8) if not e.is_boss else Color(1.0, 0.8, 0.4))

	if game.mode == Mode.SOLO:
		if e != null and is_instance_valid(e) and e.is_boss:
			_txt_c(36.0, "WAVE %d  ·  BOSS" % game.wave, 20, Color(1.0, 0.8, 0.35))
		else:
			_txt_c(38.0, "WAVE %d" % game.wave, 22, Color(1, 1, 1, 0.9))
		_txt_c(60.0, "SCORE %d" % game.score, 16, Color(1.0, 0.9, 0.5, 0.85))
		if game.combo >= 2:
			_txt_r(770.0, 112.0, "x%d COMBO" % game.combo, 30, Color(1.0, 0.85, 0.3))
	else:
		_txt_c(38.0, "ROUND %d" % game.round_num, 22, Color(1, 1, 1, 0.9))
		for i in 2:
			var won1: bool = int(game.rounds[0]) > i
			draw_circle(Vector2(32.0 + float(i) * 16.0, 63.0), 5.0, Color(0.4, 1.0, 0.6) if won1 else Color(1, 1, 1, 0.15))
			var won2: bool = int(game.rounds[1]) > i
			draw_circle(Vector2(768.0 - float(i) * 16.0, 63.0), 5.0, Color(1.0, 0.5, 0.65) if won2 else Color(1, 1, 1, 0.15))


func _draw_power_row(f: Fighter, right: bool, p2: bool) -> void:
	if f == null or not is_instance_valid(f):
		return
	var x0 := 732.0 if right else 24.0
	var step := -50.0 if right else 50.0
	for i in POWERS.size():
		var it: Dictionary = POWERS[i]
		_draw_power_box(Vector2(x0 + step * float(i), 532.0), it, f, p2)


func _draw_power_box(pos: Vector2, it: Dictionary, f: Fighter, p2: bool) -> void:
	var box := Rect2(pos, Vector2(44, 44))
	var kind := String(it.kind)
	var cost: float = float(it.cost)
	var cd := 0.0
	var cdmax: float = float(it.cdmax)
	var ready := false
	match kind:
		"fire":
			cd = f.fire_cd
			ready = f.energy >= cost and cd <= 0.0
		"bolt":
			cd = f.thunder_cd
			ready = f.energy >= cost and cd <= 0.0
		"shield":
			if f.shield_t > 0.0:
				cd = 1.0
			ready = f.energy >= cost and f.shield_t <= 0.0
		"laser":
			cd = f.laser_cd
			ready = f.energy >= cost and cd <= 0.0
		"ult":
			ready = f.energy >= 99.9

	var col: Color = it.col
	var ic := col
	if not ready:
		ic.a = 0.32
	draw_rect(box, Color(0.07, 0.09, 0.14, 0.92))
	_icon(kind, pos + Vector2(22, 18), ic)

	var key := String(it.key2) if p2 else String(it.key)
	_txt(pos + Vector2(5, 39), key, 11, Color(1, 1, 1, 0.85 if ready else 0.35))

	var ef: float = clampf(f.energy / cost, 0.0, 1.0)
	draw_rect(Rect2(pos + Vector2(4, 41), Vector2(36.0 * ef, 2.0)), Color(col.r, col.g, col.b, 0.6))

	if cd > 0.0:
		var h: float = 44.0 * clampf(cd / cdmax, 0.0, 1.0)
		draw_rect(Rect2(pos, Vector2(44, h)), Color(0, 0, 0, 0.55))

	draw_rect(box, Color(col.r, col.g, col.b, 0.6 if ready else 0.18), false, 2.0)


func _icon(kind: String, c: Vector2, col: Color) -> void:
	match kind:
		"fire":
			draw_circle(c, 9.0, Color(col.r, col.g, col.b, col.a * 0.3))
			draw_circle(c, 6.0, col)
			draw_circle(c, 2.5, Color(1, 1, 1, col.a))
		"bolt":
			var pts := PackedVector2Array([
				c + Vector2(-4, -9), c + Vector2(2, -1), c + Vector2(-2, 0), c + Vector2(4, 9),
			])
			draw_polyline(pts, col, 3.0, true)
		"shield":
			draw_arc(c, 8.0, 0.0, TAU, 24, col, 2.5, true)
			draw_circle(c, 3.0, Color(col.r, col.g, col.b, col.a * 0.5))
		"laser":
			draw_line(c + Vector2(-9, 0), c + Vector2(9, 0), col, 4.0, true)
			draw_circle(c + Vector2(9, 0), 3.0, Color(1, 1, 1, col.a))
		"ult":
			draw_circle(c + Vector2(1, 2), 6.0, col)
			draw_line(c + Vector2(-2, -3), c + Vector2(-10, -10), Color(col.r, col.g, col.b, col.a * 0.7), 3.0, true)


func _draw_hint() -> void:
	if game.mode == Mode.SOLO:
		_txt_c(596.0, "A/D move   W jump   S block   J punch   K kick   SHIFT dash      Q  E  R  X  F  =  powers", 12, Color(0.7, 0.8, 0.95, 0.7))
	else:
		_txt_c(595.0, "P1  WASD · J punch · K kick · SHIFT dash · Q E R X F       P2  arrows · . punch · / kick · , dash · ; ' [ ] \\", 11, Color(0.8, 0.88, 1.0, 0.75))


func _draw_game_over() -> void:
	draw_rect(Rect2(0, 0, 800, 600), Color(0, 0, 0, 0.62))
	if game.mode == Mode.VERSUS:
		_txt_c(236.0, "PLAYER %d WINS" % game.match_winner, 58, Color(0.6, 1.0, 0.7))
		_txt_c(292.0, "ROUNDS   %d  -  %d" % [game.rounds[0], game.rounds[1]], 28, Color(1, 1, 1))
		if fmod(blink, 1.0) < 0.65:
			_txt_c(380.0, "PRESS SPACE OR CLICK TO FIGHT AGAIN", 22, Color(0.7, 0.9, 1.0))
			_txt_c(410.0, "PRESS 2 FOR TWO PLAYERS", 18, Color(1.0, 0.85, 0.4, 0.9))
	else:
		_txt_c(236.0, "K.O.", 84, Color(1.0, 0.35, 0.35))
		_txt_c(292.0, "YOU WERE BEATEN ON WAVE %d" % game.wave, 26, Color(1, 1, 1))
		_txt_c(338.0, "SCORE %d      BEST %d" % [game.score, game.best], 30, Color(1.0, 0.9, 0.4))
		if fmod(blink, 1.0) < 0.65:
			_txt_c(400.0, "PRESS SPACE OR CLICK TO FIGHT AGAIN", 22, Color(0.7, 0.9, 1.0))
			_txt_c(430.0, "PRESS 2 TO CHALLENGE A FRIEND", 18, Color(1.0, 0.85, 0.4, 0.9))


func _draw_title() -> void:
	draw_rect(Rect2(0, 0, 800, 600), Color(0.02, 0.03, 0.07, 0.9))
	var pulse: float = 0.85 + 0.15 * sin(blink * 3.0)
	draw_set_transform(Vector2(400.0, 118.0), 0.0, Vector2(pulse, pulse))
	_txt_c0(22.0, "STICK POWERS", 60, Color(0.55, 0.92, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_txt_c(186.0, "stick combat with super powers", 19, Color(0.8, 0.85, 1.0, 0.85))
	_txt_c(222.0, "1 / SPACE = solo waves        2 = two players", 20, Color(1.0, 0.85, 0.35))

	var p1 := [
		"PLAYER 1",
		"A D   move      W   jump",
		"S   block      SHIFT   dash",
		"J   punch      K   kick",
		"Q   FIREBALL      30",
		"E   THUNDER       45",
		"R   SHIELD        35",
		"X   LASER BEAM    60",
		"F   METEOR STORM  full",
	]
	var p2 := [
		"PLAYER 2",
		"left right  move    up  jump",
		"down  block       ,  dash",
		".  punch        /  kick",
		";  FIREBALL    '  THUNDER",
		"[  SHIELD      ]  LASER",
		"\\  METEOR STORM",
		"",
		"numpad 1-7 and 0 also work",
	]
	var y := 262.0
	for i in p1.size():
		var c := Color(0.4, 0.95, 1.0) if i == 0 else Color(0.85, 0.9, 1.0, 0.88)
		_txt(Vector2(72, y), String(p1[i]), 15, c)
		var c2 := Color(1.0, 0.6, 0.9) if i == 0 else Color(0.85, 0.9, 1.0, 0.88)
		_txt(Vector2(420, y), String(p2[i]), 15, c2)
		y += 22.0

	_draw_title_button(BTN_SOLO, "SOLO WAVES", "SPACE / 1", Color(0.4, 0.95, 1.0))
	_draw_title_button(BTN_VS, "TWO PLAYERS", "2", Color(1.0, 0.6, 0.9))
	_txt_c(540.0, "Bosses every 5th wave. Hits and time fill your energy.", 15, Color(0.75, 0.85, 1.0, 0.7))


func _draw_title_button(r: Rect2, label: String, key: String, col: Color) -> void:
	draw_rect(r, Color(col.r, col.g, col.b, 0.12))
	draw_rect(r, Color(col.r, col.g, col.b, 0.7), false, 2.0)
	_txt(Vector2(r.position.x + 14.0, r.position.y + 26.0), label, 18, col)
	_txt(Vector2(r.position.x + 14.0, r.position.y + 45.0), key, 13, Color(col.r, col.g, col.b, 0.65))
