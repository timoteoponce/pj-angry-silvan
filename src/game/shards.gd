extends Node2D
## Debris that looks physical: wood splinters, ice shards, stone chunks, crate embers, bug goo,
## impact sparks and dust clouds. A single node simulates every piece, which keeps it cheap.
## Each burst has a floor height so pieces bounce and settle on the ground or rock below them.

const GRAV := 1500.0
const MAX_PIECES := 500

var pieces: Array = []
var puffs: Array = []


func burst(pos: Vector2, kind: String, count: int, speed: float, size: float, floor_y: float, dir := Vector2.ZERO, spread := PI) -> void:
	for i in count:
		if pieces.size() >= MAX_PIECES:
			pieces.pop_front()
		var v: Vector2
		if dir == Vector2.ZERO:
			v = Vector2.from_angle(randf() * TAU) * randf_range(speed * 0.25, speed) + Vector2(0, -speed * 0.35)
		else:
			v = Vector2.from_angle(dir.angle() + randf_range(-spread, spread) * 0.5) * randf_range(speed * 0.3, speed)
		var c := _color(kind)
		pieces.append({
			"p": pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * size * 0.8,
			"v": v, "r": randf() * TAU, "w": randf_range(-16.0, 16.0),
			"s": size * randf_range(0.5, 1.25), "k": kind, "c": c,
			"life": randf_range(0.25, 0.4) if kind == "spark" else (randf_range(0.5, 0.8) if kind == "star" else randf_range(1.1, 2.0)),
			"t": 0.0, "f": floor_y, "seed": randi() % 1000,
		})


func dust(pos: Vector2, count: int, size: float, color := Color(0.86, 0.78, 0.62)) -> void:
	for i in count:
		if puffs.size() > 160:
			puffs.pop_front()
		var side := -1.0 if i % 2 == 0 else 1.0
		puffs.append({
			"p": pos + Vector2(randf_range(-0.5, 0.5) * size, randf_range(-0.3, 0.1) * size),
			"v": Vector2(side * randf_range(60, 260), randf_range(-120, -20)) * (size / 40.0),
			"r": size * randf_range(0.35, 0.7), "t": 0.0, "life": randf_range(0.5, 0.9), "c": color,
		})


func _color(kind: String) -> Color:
	match kind:
		"wood":
			return Color(0.82, 0.55, 0.28).lerp(Color(0.6, 0.36, 0.16), randf())
		"ice":
			return Color(0.75, 0.93, 1.0, 0.9).lerp(Color(0.95, 1, 1, 0.9), randf())
		"stone":
			return Color(0.62, 0.64, 0.68).lerp(Color(0.45, 0.46, 0.5), randf())
		"boom":
			return Color(1.0, 0.75, 0.2).lerp(Color(1, 0.3, 0.1), randf())
		"goo":
			return Color(0.55, 0.85, 0.3).lerp(Color(0.4, 0.7, 0.2), randf())
		"spark":
			return Color(1, 0.97, 0.7)
		"star":
			return Color.from_hsv(randf(), 0.35, 1.0)
	return Color.WHITE


func _process(dt: float) -> void:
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
		if q.p.y > q.f and q.k != "spark" and q.k != "star":
			q.p.y = q.f
			if q.k == "goo":
				q.v = Vector2.ZERO
				q.w = 0.0
			else:
				q.v = Vector2(q.v.x * 0.55, -absf(q.v.y) * 0.32)
				q.w *= 0.5
				if absf(q.v.y) < 40.0:
					q.v.y = 0.0
					q.w = 0.0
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
	queue_redraw()


func _draw() -> void:
	for d in puffs:
		var k: float = d.t / d.life
		var r: float = d.r * (0.6 + 1.1 * sqrt(k))
		var c: Color = d.c
		draw_circle(d.p, r, Color(c, 0.45 * (1.0 - k)))
		draw_circle(d.p + Vector2(-r * 0.2, -r * 0.25), r * 0.6, Color(c.lightened(0.3), 0.4 * (1.0 - k)))
	for q in pieces:
		var fade := clampf((q.life - q.t) / 0.35, 0.0, 1.0)
		var c: Color = q.c
		c.a *= fade
		var s: float = q.s
		draw_set_transform(q.p, q.r, Vector2.ONE)
		match q.k:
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
				draw_circle(Vector2.ZERO, s * 0.3, Color(1, 1, 0.8, c.a))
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
			"spark":
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var tail: Vector2 = q.v * 0.03
				draw_line(q.p - tail, q.p, c, maxf(2.0, s * 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
