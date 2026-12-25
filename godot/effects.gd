class_name Effects
extends Node2D

var parts: Array = []
var bolts: Array = []
var rings: Array = []
var texts: Array = []
var meteors: Array = []
var telegraphs: Array = []
var beams: Array = []


func _process(delta: float) -> void:
	for p in parts:
		p.t -= delta
		p.pos += p.vel * delta
		p.vel.y += 900.0 * delta
		p.vel *= 0.97
	parts = parts.filter(func(p: Dictionary) -> bool: return p.t > 0.0)

	for b in bolts:
		b.t -= delta
	bolts = bolts.filter(func(b: Dictionary) -> bool: return b.t > 0.0)

	for r in rings:
		r.t -= delta
	rings = rings.filter(func(r: Dictionary) -> bool: return r.t > 0.0)

	for t in texts:
		t.t -= delta
		t.pos.y -= 46.0 * delta
	texts = texts.filter(func(t: Dictionary) -> bool: return t.t > 0.0)

	for m in meteors:
		m.t += delta
		var k: float = clampf(m.t / m.delay, 0.0, 1.0)
		m.pos = m.from.lerp(m.to, k * k * 0.65 + k * 0.35)
	meteors = meteors.filter(func(m: Dictionary) -> bool: return m.t < m.delay)

	for g in telegraphs:
		g.t -= delta
	telegraphs = telegraphs.filter(func(g: Dictionary) -> bool: return g.t > 0.0)

	for bm in beams:
		bm.t -= delta
	beams = beams.filter(func(bm: Dictionary) -> bool: return bm.t > 0.0)

	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font

	for g in telegraphs:
		var a: float = clampf(g.t / g.max, 0.0, 1.0)
		var rad: float = g.r * (1.0 - a * 0.75)
		draw_circle(Vector2(g.pos.x, g.pos.y - 2.0), rad, Color(0.45, 0.6, 1.0, 0.10 + (1.0 - a) * 0.12))
		draw_arc(Vector2(g.pos.x, g.pos.y - 2.0), rad, 0.0, TAU, 32, Color(0.6, 0.8, 1.0, 0.45), 2.0, true)

	for r in rings:
		var a: float = clampf(r.t / r.max, 0.0, 1.0)
		var rad: float = lerpf(r.r0, r.r1, 1.0 - a)
		var c: Color = r.col
		c.a *= a
		draw_arc(r.pos, rad, 0.0, TAU, 40, c, 3.0, true)

	for p in parts:
		var a: float = clampf(p.t / p.max, 0.0, 1.0)
		var c: Color = p.col
		c.a *= a
		draw_circle(p.pos, p.size * (0.35 + a * 0.65), c)

	for m in meteors:
		var k: float = clampf(m.t / m.delay, 0.0, 1.0)
		var head: Vector2 = m.pos
		for i in range(5):
			var f: float = float(i) / 5.0
			var c := Color(1.0, 0.55 - f * 0.3, 0.15, 0.35 - f * 0.25)
			draw_circle(head - m.dir * f * 26.0, 14.0 - f * 8.0, c)
		draw_circle(head, 13.0, Color(1.0, 0.85, 0.45))
		draw_circle(head, 7.0, Color(1.0, 1.0, 0.9))

	for b in bolts:
		var a: float = clampf(b.t / b.max, 0.0, 1.0)
		var pts: PackedVector2Array = b.pts
		draw_polyline(pts, Color(0.55, 0.75, 1.0, 0.35 * a), 14.0, true)
		draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.85 * a), 6.0, true)
		draw_polyline(pts, Color(1.0, 1.0, 1.0, a), 2.5, true)

	for bm in beams:
		var ba: float = clampf(bm.t / bm.max, 0.0, 1.0)
		var w: float = bm.width * (0.55 + ba * 0.45)
		var c: Color = bm.col
		draw_line(bm.a, bm.b, Color(c.r, c.g, c.b, 0.28 * ba), w * 2.6, true)
		draw_line(bm.a, bm.b, Color(c.r, c.g, c.b, 0.75 * ba), w * 1.3, true)
		draw_line(bm.a, bm.b, Color(1.0, 1.0, 1.0, ba), w * 0.45, true)
		draw_circle(bm.a, w * 1.5 * ba + 4.0, Color(1.0, 1.0, 1.0, 0.8 * ba))
		draw_circle(bm.b, w * 1.9 * ba + 6.0, Color(c.r, c.g, c.b, 0.5 * ba))

	for t in texts:
		var a: float = clampf(t.t / t.max, 0.0, 1.0)
		var c: Color = t.col
		c.a *= a
		var w: float = font.get_string_size(t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size).x
		draw_string(font, t.pos - Vector2(w * 0.5, 0.0), t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size, c)


func spawn_particle(pos: Vector2, vel: Vector2, col: Color, life: float, size: float) -> void:
	parts.append({"pos": pos, "vel": vel, "col": col, "t": life, "max": life, "size": size})


func spawn_burst(pos: Vector2, col: Color, count: int, speed: float) -> void:
	for i in count:
		var ang := randf() * TAU
		var sp := speed * randf_range(0.3, 1.0)
		spawn_particle(pos, Vector2(cos(ang), sin(ang)) * sp, col, randf_range(0.22, 0.55), randf_range(2.0, 5.5))


func spawn_hit_spark(pos: Vector2, dir: float, col: Color) -> void:
	for i in 12:
		var ang := randf_range(-0.9, 0.9) + (0.0 if dir > 0.0 else PI)
		var sp := randf_range(180.0, 460.0)
		spawn_particle(pos, Vector2(cos(ang), sin(ang)) * sp, col.lerp(Color(1, 1, 1), 0.5), randf_range(0.12, 0.3), randf_range(2.0, 4.5))
	spawn_ring(pos, 26.0, Color(1, 1, 1), 0.16)


func spawn_ring(pos: Vector2, radius: float, col: Color, life: float) -> void:
	rings.append({"pos": pos, "r0": radius * 0.4, "r1": radius, "col": col, "t": life, "max": life})


func spawn_text(pos: Vector2, txt: String, col: Color, size: int) -> void:
	texts.append({"pos": pos, "txt": txt, "col": col, "t": 0.7, "max": 0.7, "size": size})


func spawn_bolt(x: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var y := -40.0
	pts.append(Vector2(x, y))
	var cur := Vector2(x, y)
	while cur.y < 516.0:
		cur += Vector2(randf_range(-16.0, 16.0), randf_range(28.0, 52.0))
		pts.append(cur)
	bolts.append({"pts": pts, "t": 0.32, "max": 0.32})
	spawn_burst(Vector2(x, 516.0), col, 18, 340.0)
	spawn_ring(Vector2(x, 516.0), 90.0, col, 0.45)


func spawn_telegraph(pos: Vector2, radius: float, delay: float) -> void:
	telegraphs.append({"pos": pos, "r": radius, "t": delay, "max": delay})


func spawn_beam(a: Vector2, b: Vector2, col: Color, life: float, width: float) -> void:
	beams.append({"a": a, "b": b, "col": col, "t": life, "max": life, "width": width})
	var steps := int(a.distance_to(b) / 26.0)
	for i in steps:
		var p: Vector2 = a.lerp(b, float(i) / float(maxi(steps, 1)))
		spawn_particle(p, Vector2(randf_range(-60.0, 60.0), randf_range(-90.0, 90.0)), col, randf_range(0.15, 0.35), randf_range(2.0, 4.0))


func spawn_meteor(x: float, delay: float) -> void:
	var to := Vector2(x, 512.0)
	var from := Vector2(x - 130.0, -120.0)
	var dir := (to - from).normalized()
	meteors.append({"from": from, "to": to, "pos": from, "dir": dir, "t": 0.0, "delay": delay})


func clear_all() -> void:
	parts.clear()
	bolts.clear()
	rings.clear()
	texts.clear()
	meteors.clear()
	telegraphs.clear()
