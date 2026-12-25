class_name Hud
extends Control

enum Mode {SOLO, VERSUS}
enum Phase {TITLE, COUNTDOWN, FIGHT, ROUND_END, GAME_OVER}

const BTN_SOLO := Rect2(170, 462, 200, 54)
const BTN_VS := Rect2(430, 462, 200, 54)

const ROMAN := ["I", "II", "III", "IV", "V"]

const TOUCH_BTNS := [
	{"act": "p_left", "c": Vector2(88, 470), "r": 48.0, "lbl": "<", "size": 28},
	{"act": "p_right", "c": Vector2(208, 470), "r": 48.0, "lbl": ">", "size": 28},
	{"act": "p_jump", "c": Vector2(148, 356), "r": 36.0, "lbl": "JUMP", "size": 13},
	{"act": "p_punch", "c": Vector2(712, 470), "r": 48.0, "lbl": "PUNCH", "size": 14},
	{"act": "p_kick", "c": Vector2(600, 470), "r": 48.0, "lbl": "KICK", "size": 14},
	{"act": "p_block", "c": Vector2(600, 356), "r": 36.0, "lbl": "BLOCK", "size": 12},
	{"act": "p_dash", "c": Vector2(706, 356), "r": 36.0, "lbl": "DASH", "size": 12},
	{"act": "p_fire", "c": Vector2(770, 250), "r": 28.0, "pw": "fire"},
	{"act": "p_lightning", "c": Vector2(770, 316), "r": 28.0, "pw": "lightning"},
	{"act": "p_speed", "c": Vector2(770, 382), "r": 28.0, "pw": "speed"},
]
const TOUCH_HOLD := ["p_left", "p_right", "p_block"]
const TOUCH_LINGER := 0.09
const TOUCH_PAUSE_C := Vector2(400, 470)
const TOUCH_PAUSE_R := 24.0

const PAUSE_BTNS := {
	"resume": Rect2(300, 246, 200, 46),
	"restart": Rect2(300, 304, 200, 46),
	"title": Rect2(300, 362, 200, 46),
	"sound": Rect2(232, 436, 160, 40),
	"full": Rect2(408, 436, 160, 40),
}

const POWERS := [
	{"kind": "fire", "cost": 30.0, "cdmax": 0.55, "col": Color(1.0, 0.6, 0.2), "key": "Q", "key2": ";"},
	{"kind": "lightning", "cost": 45.0, "cdmax": 2.1, "col": Color(0.6, 0.82, 1.0), "key": "E", "key2": "'"},
	{"kind": "speed", "cost": 35.0, "cdmax": 5.5, "col": Color(1.0, 0.92, 0.45), "key": "R", "key2": "["},
]

var game: Node
var blink := 0.0
var touch_held := {}
var touch_linger := {}
var portrait := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	blink += delta
	var ws := DisplayServer.window_get_size()
	portrait = ws.y > ws.x
	for act in touch_linger.keys():
		touch_linger[act] = float(touch_linger[act]) - delta
		if float(touch_linger[act]) <= 0.0:
			touch_linger.erase(act)
			Input.action_release(String(act))
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if game == null or not game.touch_mode or game.paused or game.phase == Phase.TITLE:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var b: Variant = _touch_at(event.position)
			if b != null:
				_touch_down(event.index, String(b.act))
				get_viewport().set_input_as_handled()
		else:
			if touch_held.has(event.index):
				_touch_up(event.index)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if not touch_held.has(event.index):
			return
		var cur := String(touch_held[event.index])
		if cur != "p_left" and cur != "p_right":
			return
		var nb: Variant = _touch_at(event.position)
		if nb == null:
			return
		var next := String(nb.act)
		if next == cur or (next != "p_left" and next != "p_right"):
			return
		_touch_up(event.index)
		_touch_down(event.index, next)


func _touch_at(pos: Vector2) -> Variant:
	for b in TOUCH_BTNS:
		if pos.distance_to(Vector2(b.c)) <= float(b.r) + 14.0:
			return b
	return null


func _touch_down(index: int, act: String) -> void:
	if touch_held.has(index):
		_touch_up(index)
	touch_held[index] = act
	touch_linger.erase(act)
	Input.action_press(act)
	if not TOUCH_HOLD.has(act):
		touch_linger[act] = TOUCH_LINGER


func _touch_up(index: int) -> void:
	if not touch_held.has(index):
		return
	var act := String(touch_held[index])
	touch_held.erase(index)
	if touch_linger.has(act):
		return
	Input.action_release(act)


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
	if game.paused:
		_draw_pause()
		return

	_draw_bars()
	if game.touch_mode:
		_draw_touch()
	else:
		_draw_power_row(game.player, false, false)
		if game.mode == Mode.VERSUS:
			_draw_power_row(game.enemy, true, true)
	_draw_hint()
	if not game.touch_mode:
		_txt_c(80.0, "ESC pause   ·   F11 fullscreen   ·   M sound", 11, Color(0.7, 0.8, 0.95, 0.5))
	if game.touch_mode and portrait:
		draw_rect(Rect2(214, 116, 372, 24), Color(0.05, 0.06, 0.12, 0.75))
		_txt_c(133.0, "rotate your phone sideways for a bigger view", 14, Color(1.0, 0.88, 0.5, 0.9))

	if game.upgrade_flash > 0.0:
		var ua: float = clampf(game.upgrade_flash / 0.9, 0.0, 1.0)
		_txt_c(150.0, "WEAPON UPGRADE " + ROMAN[mini(game.weapon_lvl, 5) - 1], 26, Color(1.0, 0.86, 0.4, ua))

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
		_txt(Vector2(24, 93), _weapon_text(p), 13, _weapon_col(p))
		if game.mode == Mode.SOLO:
			_txt(Vector2(24, 111), _upgrade_text(game.wave, p.weapon_lvl), 11, Color(1.0, 0.88, 0.55, 0.6))
	if e != null and is_instance_valid(e):
		var frac2: float = e.hp / e.max_hp
		_bar(Vector2(476, 22), Vector2(300, 18), frac2, Color(1.0, 0.35, 0.4) if not e.is_boss else Color(0.8, 0.4, 1.0), true)
		_bar(Vector2(476, 44), Vector2(300, 8), e.energy / Fighter.MAX_EN, Color(1.0, 0.6, 0.4), true)
		var lbl2 := "PLAYER 2" if game.mode == Mode.VERSUS else ("BOSS" if e.is_boss else "RIVAL")
		_txt_r(776.0, 74.0, lbl2, 14, Color(1.0, 0.8, 0.8, 0.8) if not e.is_boss else Color(1.0, 0.8, 0.4))
		_txt_r(776.0, 93.0, _weapon_text(e), 13, _weapon_col(e))

	if game.mode == Mode.SOLO:
		if e != null and is_instance_valid(e) and e.is_boss:
			_txt_c(36.0, "WAVE %d  ·  BOSS" % game.wave, 17, Color(1.0, 0.8, 0.35))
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


func _weapon_text(f: Fighter) -> String:
	var base := "FISTS" if f.weapon == "" else String(Pickup.META[f.weapon].label)
	if f.weapon_lvl > 1:
		return "%s %s" % [base, ROMAN[mini(f.weapon_lvl, 5) - 1]]
	return base


func _weapon_col(f: Fighter) -> Color:
	var c := Color(1.0, 1.0, 1.0, 0.3)
	if f.weapon != "":
		c = Pickup.META[f.weapon].col
	if f.weapon_lvl > 1:
		c = c.lerp(Color(1.0, 0.85, 0.4), 0.22 * float(f.weapon_lvl - 1))
	return Color(c.r, c.g, c.b, 0.9)


func _upgrade_text(wave: int, lvl: int) -> String:
	if lvl >= Fighter.MAX_WEAPON_LVL:
		return "WEAPON MAXED"
	var next_wave: int = (int(wave / 5) + 1) * 5
	return "UPGRADE ON WAVE %d" % next_wave


func _power_def(kind: String) -> Dictionary:
	for it in POWERS:
		if String(it.kind) == kind:
			return it
	return {}


func _power_cd(f: Fighter, kind: String) -> Vector2:
	match kind:
		"fire":
			return Vector2(f.fire_cd, 0.55)
		"lightning":
			return Vector2(f.lightning_cd, 2.1)
		"speed":
			return Vector2(f.speed_cd, 5.5)
	return Vector2.ZERO


func _draw_touch() -> void:
	var f: Fighter = game.player
	draw_circle(TOUCH_PAUSE_C, TOUCH_PAUSE_R, Color(0.05, 0.07, 0.12, 0.35))
	draw_arc(TOUCH_PAUSE_C, TOUCH_PAUSE_R, 0.0, TAU, 28, Color(1.0, 0.9, 0.55, 0.4), 2.0, true)
	draw_rect(Rect2(TOUCH_PAUSE_C + Vector2(-7.0, -8.0), Vector2(5.0, 16.0)), Color(1.0, 0.9, 0.55, 0.75))
	draw_rect(Rect2(TOUCH_PAUSE_C + Vector2(2.0, -8.0), Vector2(5.0, 16.0)), Color(1.0, 0.9, 0.55, 0.75))
	for b in TOUCH_BTNS:
		var act := String(b.act)
		var held: bool = touch_held.values().has(act)
		var col := Color(0.55, 0.85, 1.0)
		var ready := true
		var cd := Vector2.ZERO
		if b.has("pw"):
			var it := _power_def(String(b.pw))
			col = it.col
			cd = _power_cd(f, String(b.pw))
			ready = f != null and is_instance_valid(f) and cd.x <= 0.0 and f.energy >= float(it.cost)
		_draw_touch_btn(Vector2(b.c), float(b.r), String(b.get("lbl", "")), int(b.get("size", 12)), col, held, ready)
		if b.has("pw"):
			var ic := col
			if not ready:
				ic.a = 0.35
			_icon(String(b.pw), Vector2(b.c) + Vector2(0.0, -1.0), ic)
			if cd.x > 0.0:
				var frac: float = clampf(cd.x / cd.y, 0.0, 1.0)
				draw_arc(Vector2(b.c), float(b.r) - 3.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(1, 1, 1, 0.55), 3.0, true)


func _draw_touch_btn(c: Vector2, r: float, lbl: String, size: int, col: Color, held: bool, ready: bool) -> void:
	var a := 0.34 if held else 0.16
	if not ready:
		a *= 0.5
	draw_circle(c, r, Color(0.05, 0.07, 0.12, 0.32))
	draw_circle(c, r, Color(col.r, col.g, col.b, a))
	draw_arc(c, r, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.6 if held else 0.34), 2.5, true)
	if lbl != "":
		var w: float = _font().get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var tc := Color(1, 1, 1, 0.92 if ready else 0.45)
		draw_string(_font(), c + Vector2(-w * 0.5, float(size) * 0.36), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tc)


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
		"lightning":
			cd = f.lightning_cd
			ready = f.energy >= cost and cd <= 0.0
		"speed":
			cd = f.speed_cd
			ready = f.energy >= cost and cd <= 0.0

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
		"lightning":
			draw_polyline(PackedVector2Array([
				c + Vector2(-4, -9), c + Vector2(3, -1), c + Vector2(-2, 0), c + Vector2(4, 9),
			]), col, 3.0, true)
		"speed":
			for i in 2:
				var ox: float = -6.0 + float(i) * 7.0
				draw_polyline(PackedVector2Array([
					c + Vector2(ox - 3.0, -7), c + Vector2(ox + 3.0, 0), c + Vector2(ox - 3.0, 7),
				]), col, 2.5, true)


func _pause_btn(key: String, label: String, col: Color) -> void:
	var r: Rect2 = PAUSE_BTNS[key]
	draw_rect(r, Color(col.r, col.g, col.b, 0.12))
	draw_rect(r, Color(col.r, col.g, col.b, 0.85), false, 2.0)
	var w: float = _font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(_font(), Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + 30.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)


func _draw_pause() -> void:
	draw_rect(Rect2(0, 0, 800, 600), Color(0.02, 0.03, 0.07, 0.82))
	_txt_c(186.0, "PAUSED", 56, Color(0.55, 0.92, 1.0))
	if game.mode == Mode.SOLO:
		_txt_c(224.0, "wave %d  ·  score %d  ·  best %d" % [game.wave, game.score, game.best], 18, Color(1.0, 0.9, 0.6, 0.85))
	else:
		_txt_c(224.0, "round %d  ·  %d - %d" % [game.round_num, game.rounds[0], game.rounds[1]], 18, Color(1.0, 0.9, 0.6, 0.85))
	_pause_btn("resume", "RESUME", Color(0.4, 0.95, 1.0))
	_pause_btn("restart", "RESTART", Color(1.0, 0.85, 0.4))
	_pause_btn("title", "TITLE SCREEN", Color(1.0, 0.6, 0.9))
	_pause_btn("sound", "SOUND: " + ("OFF" if game.muted else "ON"), Color(0.7, 0.85, 1.0))
	_pause_btn("full", "FULLSCREEN", Color(0.7, 0.85, 1.0))
	_txt_c(512.0, "ESC or P  resume      F11  fullscreen      M  mute", 14, Color(0.8, 0.88, 1.0, 0.6))
	if game.touch_mode:
		_txt_c(536.0, "tap a button to choose", 13, Color(0.8, 0.88, 1.0, 0.5))


func _draw_hint() -> void:
	if game.touch_mode:
		if game.mode == Mode.SOLO:
			_txt_c(596.0, "tap the buttons to move, jump, punch, kick, block, dash and cast powers", 12, Color(0.7, 0.8, 0.95, 0.7))
		else:
			_txt_c(596.0, "player 1 taps the buttons · player 2 uses the keyboard", 12, Color(0.8, 0.88, 1.0, 0.75))
	elif game.mode == Mode.SOLO:
		_txt_c(596.0, "A/D move   W jump   S block   J punch   K kick   SHIFT dash      Q fireball   E lightning   R super speed", 12, Color(0.7, 0.8, 0.95, 0.7))
	else:
		_txt_c(595.0, "P1  WASD · J punch · K kick · SHIFT dash · Q E R        P2  arrows · . punch · / kick · , dash · ; ' [", 11, Color(0.8, 0.88, 1.0, 0.75))


func _clock(sec: float) -> String:
	var s := int(maxf(0.0, sec))
	return "%d:%02d" % [s / 60, s % 60]


func _draw_game_over() -> void:
	draw_rect(Rect2(0, 0, 800, 600), Color(0, 0, 0, 0.66))
	if game.mode == Mode.VERSUS:
		_txt_c(200.0, "PLAYER %d WINS" % game.match_winner, 54, Color(0.6, 1.0, 0.7))
		_txt_c(250.0, "ROUNDS   %d  -  %d" % [game.rounds[0], game.rounds[1]], 26, Color(1, 1, 1))
		_txt_c(300.0, "damage dealt %d   ·   best combo x%d   ·   time %s" % [int(game.dmg_dealt), game.best_combo, _clock(game.run_time)], 17, Color(0.85, 0.9, 1.0, 0.8))
		if fmod(blink, 1.0) < 0.65:
			_txt_c(380.0, "PRESS SPACE OR CLICK TO FIGHT AGAIN", 22, Color(0.7, 0.9, 1.0))
			_txt_c(410.0, "PRESS 2 FOR TWO PLAYERS", 18, Color(1.0, 0.85, 0.4, 0.9))
		_txt_c(452.0, "ESC FOR THE TITLE SCREEN", 15, Color(0.8, 0.88, 1.0, 0.55))
	else:
		_txt_c(190.0, "K.O.", 76, Color(1.0, 0.35, 0.35))
		_txt_c(240.0, "YOU WERE BEATEN ON WAVE %d" % game.wave, 24, Color(1, 1, 1))
		_txt_c(288.0, "SCORE %d      BEST %d" % [game.score, game.best], 30, Color(1.0, 0.9, 0.4))
		if game.new_best and fmod(blink, 0.8) < 0.55:
			_txt_c(318.0, "NEW BEST!", 20, Color(1.0, 0.85, 0.3))
		_txt_c(352.0, "waves cleared %d   ·   kills %d   ·   best combo x%d" % [maxi(0, game.wave - 1), game.kills, game.best_combo], 17, Color(0.85, 0.9, 1.0, 0.8))
		_txt_c(378.0, "damage %d   ·   powers cast %d   ·   time %s" % [int(game.dmg_dealt), game.powers_used, _clock(game.run_time)], 17, Color(0.85, 0.9, 1.0, 0.8))
		if fmod(blink, 1.0) < 0.65:
			_txt_c(432.0, "PRESS SPACE OR CLICK TO FIGHT AGAIN", 22, Color(0.7, 0.9, 1.0))
			_txt_c(462.0, "PRESS 2 TO CHALLENGE A FRIEND", 18, Color(1.0, 0.85, 0.4, 0.9))
		_txt_c(500.0, "ESC FOR THE TITLE SCREEN", 15, Color(0.8, 0.88, 1.0, 0.55))


func _draw_title() -> void:
	draw_rect(Rect2(0, 0, 800, 600), Color(0.02, 0.03, 0.07, 0.9))
	var pulse: float = 0.85 + 0.15 * sin(blink * 3.0)
	draw_set_transform(Vector2(400.0, 118.0), 0.0, Vector2(pulse, pulse))
	_txt_c0(22.0, "STICK POWERS", 60, Color(0.55, 0.92, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_txt_c(186.0, "stick combat with super powers", 19, Color(0.8, 0.85, 1.0, 0.85))
	if int(game.best) > 0:
		_txt_r(776.0, 40.0, "BEST %d" % game.best, 15, Color(1.0, 0.88, 0.5, 0.8))
	if not game.touch_mode:
		_txt_c(222.0, "1 / SPACE = solo waves        2 = two players", 20, Color(1.0, 0.85, 0.35))
	else:
		_txt_c(222.0, "tap a mode below to start", 20, Color(1.0, 0.85, 0.35))

	var y := 262.0
	if game.touch_mode:
		var tips := [
			"tap the on-screen buttons to play:",
			"hold  <  >  to walk          JUMP  to leap",
			"PUNCH   KICK   BLOCK   DASH   to fight",
			"the three round buttons on the right cast powers",
			"two players needs a keyboard",
		]
		for line in tips:
			_txt_c(y, String(line), 17, Color(0.85, 0.9, 1.0, 0.88))
			y += 26.0
	else:
		var p1 := [
			"PLAYER 1",
			"A D   move      W   jump",
			"S   block      SHIFT   dash",
			"J   punch      K   kick",
			"Q   FIREBALL      30",
			"E   LIGHTNING     45",
			"R   SUPER SPEED   35",
			"",
			"lightning strikes where you stand",
		]
		var p2 := [
			"PLAYER 2",
			"left right  move    up  jump",
			"down  block       ,  dash",
			".  punch        /  kick",
			";  FIREBALL",
			"'  LIGHTNING",
			"[  SUPER SPEED",
			"",
			"numpad 4 5 6 also work",
			"speed doubles movement and attacks",
		]
		for i in p1.size():
			var c := Color(0.4, 0.95, 1.0) if i == 0 else Color(0.85, 0.9, 1.0, 0.88)
			_txt(Vector2(72, y), String(p1[i]), 15, c)
			var c2 := Color(1.0, 0.6, 0.9) if i == 0 else Color(0.85, 0.9, 1.0, 0.88)
			_txt(Vector2(420, y), String(p2[i]), 15, c2)
			y += 22.0

	_draw_title_button(BTN_SOLO, "SOLO WAVES", "TAP" if game.touch_mode else "SPACE / 1", Color(0.4, 0.95, 1.0))
	_draw_title_button(BTN_VS, "TWO PLAYERS", "TAP" if game.touch_mode else "2", Color(1.0, 0.6, 0.9))
	_txt_c(538.0, "Weapons drop in the arena: sword, spear, bow. Walk over one to grab it.", 15, Color(0.9, 0.85, 0.6, 0.8))
	_txt_c(562.0, "Bosses and a weapon upgrade every 5th wave. Hits and time fill your energy.", 15, Color(0.75, 0.85, 1.0, 0.7))


func _draw_title_button(r: Rect2, label: String, key: String, col: Color) -> void:
	draw_rect(r, Color(col.r, col.g, col.b, 0.12))
	draw_rect(r, Color(col.r, col.g, col.b, 0.7), false, 2.0)
	_txt(Vector2(r.position.x + 14.0, r.position.y + 26.0), label, 18, col)
	_txt(Vector2(r.position.x + 14.0, r.position.y + 45.0), key, 13, Color(col.r, col.g, col.b, 0.65))
