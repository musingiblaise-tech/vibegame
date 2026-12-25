class_name Hud
extends Control

enum Phase {TITLE, COUNTDOWN, FIGHT, WAVE_CLEAR, GAME_OVER}

const FIRE_COST := 30.0
const THUNDER_COST := 45.0
const ULT_COST := 100.0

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


func _txt_c0(y: float, s: String, size: int, col: Color) -> void:
	var w: float = _font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(_font(), Vector2(-w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_r(x: float, y: float, s: String, size: int, col: Color) -> void:
	var w: float = _font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(_font(), Vector2(x - w, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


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
	_draw_power_boxes()
	_draw_hint()

	if game.phase == Phase.COUNTDOWN:
		var n := int(3.0 - floor(game.phase_t / 0.8))
		n = clampi(n, 1, 3)
		var s := str(n)
		var pop: float = 1.0 + 0.25 * (1.0 - fmod(game.phase_t, 0.8) / 0.8)
		draw_set_transform(Vector2(400.0, 300.0), 0.0, Vector2(pop, pop))
		_txt_c0(28.0, s, 84, Color(1, 1, 1, 0.92))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif game.phase == Phase.FIGHT and game.phase_t < 0.9:
		var a: float = 1.0 - game.phase_t / 0.9
		_txt_c(300.0, "FIGHT!", 66, Color(1.0, 0.85, 0.3, a))
	elif game.phase == Phase.WAVE_CLEAR:
		draw_rect(Rect2(0, 244, 800, 112), Color(0, 0, 0, 0.45))
		_txt_c(292.0, "WAVE %d CLEARED" % game.wave, 42, Color(0.5, 1.0, 0.6))
		_txt_c(326.0, "+%d points" % (250 + game.wave * 50), 24, Color(1.0, 0.9, 0.5))
	elif game.phase == Phase.GAME_OVER:
		draw_rect(Rect2(0, 0, 800, 600), Color(0, 0, 0, 0.62))
		_txt_c(236.0, "K.O.", 84, Color(1.0, 0.35, 0.35))
		_txt_c(292.0, "YOU WERE BEATEN ON WAVE %d" % game.wave, 26, Color(1, 1, 1))
		_txt_c(338.0, "SCORE %d      BEST %d" % [game.score, game.best], 30, Color(1.0, 0.9, 0.4))
		if fmod(blink, 1.0) < 0.65:
			_txt_c(400.0, "PRESS SPACE OR CLICK TO FIGHT AGAIN", 22, Color(0.7, 0.9, 1.0))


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
		_txt(Vector2(24, 74), "YOU", 14, Color(0.75, 0.9, 1.0, 0.8))
	if e != null and is_instance_valid(e):
		var frac2: float = e.hp / e.max_hp
		_bar(Vector2(476, 22), Vector2(300, 18), frac2, Color(1.0, 0.35, 0.4), true)
		_bar(Vector2(476, 44), Vector2(300, 8), e.energy / Fighter.MAX_EN, Color(1.0, 0.6, 0.4), true)
		_txt_r(776.0, 74.0, "RIVAL", 14, Color(1.0, 0.8, 0.8, 0.8))
	_txt_c(38.0, "WAVE %d" % game.wave, 22, Color(1, 1, 1, 0.9))
	_txt_c(60.0, "SCORE %d" % game.score, 16, Color(1.0, 0.9, 0.5, 0.85))
	if game.combo >= 2:
		_txt_r(770.0, 112.0, "x%d COMBO" % game.combo, 30, Color(1.0, 0.85, 0.3))


func _draw_power_boxes() -> void:
	var p: Fighter = game.player
	if p == null or not is_instance_valid(p):
		return
	var items := [
		{"key": "Q", "name": "FIREBALL", "cost": FIRE_COST, "cd": p.fire_cd, "cdmax": 0.55, "col": Color(1.0, 0.6, 0.2)},
		{"key": "E", "name": "THUNDER", "cost": THUNDER_COST, "cd": p.thunder_cd, "cdmax": 2.1, "col": Color(0.6, 0.8, 1.0)},
		{"key": "F", "name": "METEOR", "cost": ULT_COST, "cd": 0.0, "cdmax": 1.0, "col": Color(1.0, 0.5, 0.15)},
	]
	var x := 24.0
	for it in items:
		var ready: bool = p.energy >= float(it.cost) and float(it.cd) <= 0.0
		var box := Rect2(x, 522, 120, 58)
		draw_rect(box, Color(0.08, 0.1, 0.16, 0.92))
		draw_rect(box, Color(1, 1, 1, 0.12), false, 2.0)
		var col: Color = it.col
		if not ready:
			col.a = 0.35
		draw_rect(Rect2(x + 8, 534, 26, 26), Color(col.r, col.g, col.b, 0.22))
		_txt(Vector2(x + 15, 553), String(it.key), 18, col)
		_txt(Vector2(x + 40, 548), String(it.name), 13, col)
		var frac: float = clampf(float(it.cd) / float(it.cdmax), 0.0, 1.0)
		if frac > 0.0:
			draw_rect(Rect2(x, 522, 120.0 * frac, 58), Color(0, 0, 0, 0.45))
		if not ready and frac <= 0.0:
			var need := int(float(it.cost) - p.energy)
			_txt(Vector2(x + 40, 570), "-%d EN" % need, 12, Color(1, 0.5, 0.5, 0.9))
		elif ready:
			_txt(Vector2(x + 40, 570), "%d EN" % int(it.cost), 12, Color(0.7, 0.9, 1.0, 0.8))
		x += 132.0


func _draw_hint() -> void:
	_txt(Vector2(432.0, 552.0), "A/D move   W jump   S block", 14, Color(0.7, 0.8, 0.95, 0.75))
	_txt(Vector2(432.0, 572.0), "J punch   K kick   SHIFT dash", 14, Color(0.7, 0.8, 0.95, 0.75))


func _draw_title() -> void:
	draw_rect(Rect2(0, 0, 800, 600), Color(0.02, 0.03, 0.07, 0.88))
	var pulse: float = 0.85 + 0.15 * sin(blink * 3.0)
	draw_set_transform(Vector2(400.0, 190.0), 0.0, Vector2(pulse, pulse))
	_txt_c0(24.0, "STICK POWERS", 68, Color(0.55, 0.92, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_txt_c(252.0, "stick combat with super powers", 22, Color(0.8, 0.85, 1.0, 0.85))

	var lines := [
		"A / D  move        W  jump        S  block",
		"J  punch          K  kick         SHIFT  dash",
		"",
		"Q  FIREBALL   30 energy",
		"E  THUNDER    45 energy",
		"F  METEOR STORM   full energy (ultimate)",
		"",
		"Hits and time fill your energy. Survive the waves.",
	]
	var y := 292.0
	for s in lines:
		_txt_c(y, String(s), 18, Color(0.85, 0.9, 1.0, 0.9))
		y += 27.0

	if fmod(blink, 1.0) < 0.7:
		_txt_c(522.0, "PRESS SPACE OR CLICK TO FIGHT", 26, Color(1.0, 0.85, 0.3))
