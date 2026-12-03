extends Node2D
## Debris that looks physical: big fragments of broken blocks, wood splinters, ice shards, stone
## chunks, fireballs that turn into rising smoke, bug goo, sparks, dust clouds, helmets knocked
## off, and scorch marks left on the ground. A single node simulates every piece, which keeps it
## cheap. Each piece has a floor height so it bounces and settles on the ground or rock below.

const GRAV := 1500.0
const MAX_PIECES := 500
const Backdrop = preload("res://src/game/backdrop.gd")

var pieces: Array = []
var puffs: Array = []
var smokes: Array = []
var decals: Array = []
var _decal_layer: Node2D
var t := 0.0


func _ready() -> void:
	_decal_layer = Node2D.new()
	_decal_layer.z_index = -10
	_decal_layer.draw.connect(_draw_decals)
	add_child(_decal_layer)


func _add(q: Dictionary) -> void:
	if pieces.size() >= MAX_PIECES:
		pieces.pop_front()
	pieces.append(q)


func burst(pos: Vector2, kind: String, count: int, speed: float, size: float, floor_y: float, dir := Vector2.ZERO, spread := PI) -> void:
	for i in count:
		var v: Vector2
		if dir == Vector2.ZERO:
			v = Vector2.from_angle(randf() * TAU) * randf_range(speed * 0.25, speed) + Vector2(0, -speed * 0.35)
		else:
			v = Vector2.from_angle(dir.angle() + randf_range(-spread, spread) * 0.5) * randf_range(speed * 0.3, speed)
		var life := randf_range(1.1, 2.0)
		if kind == "spark":
			life = randf_range(0.25, 0.4)
		elif kind == "star":
			life = randf_range(0.5, 0.8)
		_add({
			"p": pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * size * 0.8,
			"v": v, "r": randf() * TAU, "w": randf_range(-16.0, 16.0),
			"s": size * randf_range(0.5, 1.25), "k": kind, "c": _color(kind),
			"life": life, "t": 0.0, "f": floor_y, "seed": randi() % 1000,
		})


func shatter(pos: Vector2, rot: float, size: Vector2, mat: String, base_col: Color, base_vel: Vector2, floor_y: float, force := 1.0) -> void:
	## Break a block into a handful of big tumbling fragments (a fan of polygons around a random
	## point inside it), so it visibly falls apart instead of just vanishing.
	var hx := size.x / 2.0
	var hy := size.y / 2.0
	var c := Vector2(randf_range(-0.25, 0.25) * size.x, randf_range(-0.25, 0.25) * size.y)
	var per: Array = [Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)]
	var nx := clampi(int(size.x / 45.0), 1, 5)
	var ny := clampi(int(size.y / 45.0), 1, 5)
	for i in nx:
		var u := randf_range(-hx, hx) * 0.9
		per.append(Vector2(u, -hy))
		per.append(Vector2(u * randf_range(0.7, 1.0), hy))
	for i in ny:
		var u := randf_range(-hy, hy) * 0.9
		per.append(Vector2(-hx, u))
		per.append(Vector2(hx, u * randf_range(0.7, 1.0)))
	per.sort_custom(func(a, b): return (a - c).angle() < (b - c).angle())
	var i := 0
	while i < per.size():
		var poly := PackedVector2Array([c])
		var take := 2 if per.size() - i > 3 else per.size() - i
		for k in take + 1:
			poly.append(per[(i + k) % per.size()])
		i += take
		var g := Vector2.ZERO
		for p in poly:
			g += p
		g /= poly.size()
		var rad := 0.0
		for k in poly.size():
			poly[k] -= g
			rad = maxf(rad, poly[k].length())
		if Geometry2D.triangulate_polygon(poly).is_empty():
			continue  # degenerate sliver
		var out := g.normalized() if g.length() > 1.0 else Vector2.UP
		var v := base_vel * 0.5 + out.rotated(rot) * randf_range(120.0, 320.0) * force + Vector2(0, -randf_range(150.0, 380.0) * force)
		var col := base_col.darkened(randf_range(-0.05, 0.12))
		_add({
			"p": pos + g.rotated(rot), "v": v, "r": rot, "w": randf_range(-7.0, 7.0) * force,
			"s": rad, "k": "chunk", "mat": mat, "poly": poly, "c": col,
			"life": randf_range(1.8, 2.6), "t": 0.0, "f": floor_y, "seed": randi() % 1000,
		})


func trinket(pos: Vector2, kind: String, size: float, floor_y: float) -> void:
	## A helmet or crown popping off a Grumblebug.
	_add({"p": pos, "v": Vector2(randf_range(-160, 160), -randf_range(650, 850)), "r": 0.0, "w": randf_range(-12.0, 12.0),
		"s": size, "k": kind, "c": Color.WHITE, "life": 3.0, "t": 0.0, "f": floor_y, "seed": 0})


func dust(pos: Vector2, count: int, size: float, color := Color(0.86, 0.78, 0.62)) -> void:
	for i in count:
		if puffs.size() > 200:
			puffs.pop_front()
		var side := -1.0 if i % 2 == 0 else 1.0
		puffs.append({
			"p": pos + Vector2(randf_range(-0.5, 0.5) * size, randf_range(-0.3, 0.1) * size),
			"v": Vector2(side * randf_range(60, 260), randf_range(-120, -20)) * (size / 40.0),
			"r": size * randf_range(0.35, 0.7), "t": 0.0, "life": randf_range(0.5, 0.9), "c": color,
		})


func ground_wave(pos: Vector2, floor_y: float, strength: float, color := Color(0.86, 0.78, 0.62)) -> void:
	## A ring of dust rolling out along the ground from a heavy landing or an explosion.
	var n := int(6 + strength * 10.0)
	for i in n:
		if puffs.size() > 200:
			puffs.pop_front()
		var side := -1.0 if i % 2 == 0 else 1.0
		var sp := randf_range(300.0, 900.0) * strength
		puffs.append({
			"p": Vector2(pos.x + side * randf_range(0, 30), floor_y - randf_range(4, 18)),
			"v": Vector2(side * sp, -randf_range(10, 60)),
			"r": randf_range(18.0, 34.0) * (0.6 + strength * 0.6), "t": 0.0, "life": randf_range(0.7, 1.2), "c": color,
		})


func fireball(pos: Vector2, size: float) -> void:
	## Explosion: a rolling fireball that cools into a column of smoke.
	for i in int(10 + size / 10.0):
		var a := randf() * TAU
		var d := randf_range(0.0, 0.6) * size
		smokes.append({"p": pos + Vector2.from_angle(a) * d * 0.4, "v": Vector2.from_angle(a) * d * randf_range(2.0, 4.0) + Vector2(0, -randf_range(40, 160)),
			"r": randf_range(0.3, 0.55) * size, "t": 0.0, "life": randf_range(0.5, 0.9), "k": "fire"})
	smoke(pos + Vector2(0, -size * 0.2), 10, size * 0.6, Color(0.28, 0.25, 0.25))


func smoke(pos: Vector2, count: int, size: float, color := Color(0.5, 0.48, 0.46)) -> void:
	for i in count:
		smokes.append({"p": pos + Vector2(randf_range(-0.5, 0.5) * size, randf_range(-0.3, 0.3) * size), "v": Vector2(randf_range(-40, 40), -randf_range(40, 110)),
			"r": randf_range(0.35, 0.6) * size, "t": -randf_range(0.0, 0.35), "life": randf_range(1.8, 3.2), "k": "smoke", "c": color})
	while smokes.size() > 220:
		smokes.pop_front()


func scorch(pos: Vector2, w: float, kind := "scorch", color := Color(0.12, 0.08, 0.06)) -> void:
	decals.append({"p": pos, "w": w, "t": 0.0, "life": 14.0, "k": kind, "c": color, "seed": randi() % 1000})
	if decals.size() > 30:
		decals.pop_front()


func _color(kind: String) -> Color:
	match kind:
		"wood":
			return Color(0.82, 0.55, 0.28).lerp(Color(0.6, 0.36, 0.16), randf())
		"ice":
			return Color(0.75, 0.93, 1.0, 0.9).lerp(Color(0.95, 1, 1, 0.9), randf())
		"stone":
			return Color(0.62, 0.64, 0.68).lerp(Color(0.45, 0.46, 0.5), randf())
		"boom":
			return Color(1.3, 0.85, 0.25).lerp(Color(1.2, 0.35, 0.1), randf())
		"goo":
			return Color(0.55, 0.85, 0.3).lerp(Color(0.4, 0.7, 0.2), randf())
		"spark":
			return Color(1.4, 1.3, 0.8)
		"star":
			return Color.from_hsv(randf(), 0.35, 1.0)
	return Color.WHITE


func _process(dt: float) -> void:
	t += dt
	var i := 0
	while i < pieces.size():
		var q: Dictionary = pieces[i]
		q.t += dt
		if q.t >= q.life:
			pieces.remove_at(i)
			continue
		var g := GRAV
		match q.k:
			"spark":
				g = 300.0
				q.v *= 1.0 - minf(1.0, dt * 6.0)
			"boom":
				g = 380.0
				q.v *= 1.0 - minf(1.0, dt * 1.5)
			"star":
				g = 60.0
				q.v *= 1.0 - minf(1.0, dt * 3.0)
		q.v.y += g * dt
		q.p += q.v * dt
		q.r += q.w * dt
		var lift: float = q.s * 0.45 if q.k == "chunk" else 0.0
		if q.p.y + lift > q.f and q.k != "spark" and q.k != "star":
			q.p.y = q.f - lift
			if q.k == "goo":
				q.v = Vector2.ZERO
				q.w = 0.0
			else:
				var hard: bool = q.v.y > 500.0 and q.k == "chunk"
				q.v = Vector2(q.v.x * 0.55, -absf(q.v.y) * 0.3)
				q.w *= 0.5
				if hard:
					dust(Vector2(q.p.x, q.f), 2, 18.0)
				if absf(q.v.y) < 40.0:
					q.v.y = 0.0
					q.w *= 0.3
					q.v.x *= 0.8
		i += 1
	i = 0
	while i < puffs.size():
		var d: Dictionary = puffs[i]
		d.t += dt
		if d.t >= d.life:
			puffs.remove_at(i)
			continue
		d.v *= 1.0 - minf(1.0, dt * 3.0)
		d.p += d.v * dt
		i += 1
	i = 0
	while i < smokes.size():
		var s: Dictionary = smokes[i]
		s.t += dt
		if s.t >= s.life:
			smokes.remove_at(i)
			continue
		if s.t > 0.0:
			if s.k == "fire":
				s.v *= 1.0 - minf(1.0, dt * 5.0)
				s.v.y -= 120.0 * dt
			else:
				s.v.x += Backdrop.wind(s.p.x, t) * 30.0 * dt
				s.v *= 1.0 - minf(1.0, dt * 0.6)
			s.p += s.v * dt
		i += 1
	i = 0
	while i < decals.size():
		decals[i].t += dt
		if decals[i].t >= decals[i].life:
			decals.remove_at(i)
			continue
		i += 1
	_decal_layer.queue_redraw()
	queue_redraw()


func _draw_decals() -> void:
	for d in decals:
		var a := clampf((d.life - d.t) / 3.0, 0.0, 1.0)
		var w: float = d.w
		var rng := RandomNumberGenerator.new()
		rng.seed = d.seed
		var c: Color = d.c
		for k in 7:
			var off := Vector2(rng.randf_range(-0.6, 0.6) * w, rng.randf_range(-2.0, 3.0))
			_decal_layer.draw_set_transform(d.p + off, 0.0, Vector2(1.0, 0.16))
			_decal_layer.draw_circle(Vector2.ZERO, w * rng.randf_range(0.25, 0.5), Color(c, 0.35 * a))
		_decal_layer.draw_set_transform(d.p, 0.0, Vector2(1.0, 0.14))
		_decal_layer.draw_circle(Vector2.ZERO, w * 0.55, Color(c, 0.5 * a))
	_decal_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	# smoke at the back, fire in front of it
	for s in smokes:
		if s.t < 0.0 or s.k != "smoke":
			continue
		var k: float = s.t / s.life
		var r: float = s.r * (0.6 + 1.6 * sqrt(k))
		var a := (1.0 - k) * minf(1.0, s.t * 4.0)
		var c: Color = s.c
		draw_circle(s.p, r, Color(c, 0.5 * a))
		draw_circle(s.p + Vector2(-r * 0.25, -r * 0.3), r * 0.6, Color(c.lightened(0.25), 0.35 * a))
	for d in puffs:
		var k: float = d.t / d.life
		var r: float = d.r * (0.6 + 1.1 * sqrt(k))
		var c: Color = d.c
		draw_circle(d.p, r, Color(c, 0.45 * (1.0 - k)))
		draw_circle(d.p + Vector2(-r * 0.2, -r * 0.25), r * 0.6, Color(c.lightened(0.3), 0.4 * (1.0 - k)))
	for s in smokes:
		if s.k != "fire":
			continue
		var k: float = s.t / s.life
		var r: float = s.r * (0.7 + 0.8 * k)
		# white-hot -> yellow -> orange -> sooty red (over-bright colours shine through night tint)
		var c := Color(1.6, 1.5, 1.1).lerp(Color(1.5, 0.9, 0.2), minf(1.0, k * 2.5))
		if k > 0.4:
			c = c.lerp(Color(0.7, 0.15, 0.05), (k - 0.4) / 0.6)
		draw_circle(s.p, r, Color(c, 1.0 - k * k))
		draw_circle(s.p + Vector2(0, r * 0.15), r * 0.55, Color(1.6, 1.6, 1.2, (1.0 - k) * 0.6))
	for q in pieces:
		var fade := clampf((q.life - q.t) / 0.35, 0.0, 1.0)
		var c: Color = q.c
		c.a *= fade
		var s: float = q.s
		var speed: float = q.v.length()
		if speed > 650.0 and q.k in ["wood", "stone", "ice", "chunk"]:
			draw_line(q.p, q.p - q.v * 0.035, Color(c, 0.25 * fade), s * 0.8)
		draw_set_transform(q.p, q.r, Vector2.ONE)
		match q.k:
			"chunk":
				var poly: PackedVector2Array = q.poly
				draw_colored_polygon(poly, c)
				var edge := c.darkened(0.5) if q.mat != "ice" else Color(0.4, 0.65, 0.9, c.a)
				var closed := poly.duplicate()
				closed.append(poly[0])
				draw_polyline(closed, Color(edge, c.a), 2.5, true)
				# broken faces: the edges through the inside are lighter (fresh wood, raw stone)
				draw_line(poly[0], poly[1], Color(c.lightened(0.3), c.a), 2.0)
				draw_line(poly[0], poly[poly.size() - 1], Color(c.lightened(0.3), c.a), 2.0)
				if q.mat == "wood":
					draw_line(poly[1].lerp(poly[0], 0.5), poly[2].lerp(poly[0], 0.3), Color(c.darkened(0.3), c.a), 1.5)
			"wood":
				var w := s * 2.4
				var h := s * 0.6
				var pts := PackedVector2Array([Vector2(-w * 0.5, -h * 0.5), Vector2(w * 0.35, -h * 0.5), Vector2(w * 0.5, 0), Vector2(w * 0.3, h * 0.5), Vector2(-w * 0.5, h * 0.5)])
				draw_colored_polygon(pts, c)
				draw_line(Vector2(-w * 0.4, 0), Vector2(w * 0.3, 0), Color(c.darkened(0.3), c.a), 1.5)
				pts.append(pts[0])
				draw_polyline(pts, Color(0.3, 0.17, 0.06, c.a), 2.0)
			"ice":
				var pts := PackedVector2Array([Vector2(0, -s * 1.3), Vector2(s * 0.7, s * 0.6), Vector2(-s * 0.6, s * 0.4)])
				draw_colored_polygon(pts, c)
				draw_line(pts[0], pts[2], Color(1, 1, 1, c.a), 2.0)
				pts.append(pts[0])
				draw_polyline(pts, Color(0.4, 0.65, 0.9, c.a), 1.5)
			"stone":
				var pts := PackedVector2Array()
				var rng := RandomNumberGenerator.new()
				rng.seed = q.seed
				for j in 6:
					pts.append(Vector2.from_angle(j * TAU / 6.0) * s * rng.randf_range(0.7, 1.15))
				draw_colored_polygon(pts, c)
				draw_circle(Vector2(-s * 0.25, -s * 0.25), s * 0.3, Color(1, 1, 1, 0.18 * c.a))
				pts.append(pts[0])
				draw_polyline(pts, Color(0.25, 0.25, 0.3, c.a), 2.0)
			"boom":
				draw_circle(Vector2.ZERO, s * 0.6 * (1.0 - q.t / q.life * 0.6), c)
				draw_circle(Vector2.ZERO, s * 0.3, Color(1.5, 1.5, 1.0, c.a))
			"goo":
				var on_floor: bool = q.p.y >= q.f - 0.5
				if on_floor:
					draw_set_transform(q.p, 0.0, Vector2(1.8, 0.45))
				draw_circle(Vector2.ZERO, s * 0.8, c)
				draw_circle(Vector2(-s * 0.25, -s * 0.25), s * 0.25, Color(1, 1, 1, 0.5 * c.a))
			"star":
				var k: float = maxf(0.15, 1.0 - q.t / q.life)
				var pts := PackedVector2Array()
				for j in 8:
					pts.append(Vector2.from_angle(j * TAU / 8.0) * s * (1.0 if j % 2 == 0 else 0.4) * k)
				draw_colored_polygon(pts, c)
			"helmet":
				var pts := PackedVector2Array()
				for j in 13:
					pts.append(Vector2.from_angle(PI + PI * j / 12.0) * s)
				draw_colored_polygon(pts, Color(0.62, 0.66, 0.72, c.a))
				draw_rect(Rect2(-s * 1.1, -s * 0.05, s * 2.2, s * 0.22), Color(0.45, 0.48, 0.55, c.a))
				draw_circle(Vector2(-s * 0.35, -s * 0.55), s * 0.18, Color(1, 1, 1, 0.5 * c.a))
				pts.append(pts[0])
				draw_polyline(pts, Color(0.12, 0.08, 0.1, c.a), 3.0)
			"crown":
				var pts := PackedVector2Array([Vector2(-s, s * 0.4), Vector2(-s, -s * 0.5), Vector2(-s * 0.5, 0), Vector2(0, -s * 0.8), Vector2(s * 0.5, 0), Vector2(s, -s * 0.5), Vector2(s, s * 0.4)])
				draw_colored_polygon(pts, Color(1.2, 0.85, 0.2, c.a))
				draw_circle(Vector2(0, s * 0.05), s * 0.16, Color(0.9, 0.15, 0.25, c.a))
				pts.append(pts[0])
				draw_polyline(pts, Color(0.12, 0.08, 0.1, c.a), 3.0)
			"spark":
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var tail: Vector2 = q.v * 0.03
				draw_line(q.p - tail, q.p, c, maxf(2.0, s * 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
