extends Node2D
## Foreground life in world space: grass and flowers swaying in the breeze (and pushed aside by
## birds rushing past), butterflies, leaves blowing through and floating pollen.
## Only what the camera can see is drawn. The theme decides the critters (butterflies, fireflies,
## tumbleweeds) and the particles (pollen, falling leaves, snow, blowing dust).

const Backdrop = preload("res://src/game/backdrop.gd")
const Themes = preload("res://src/game/themes.gd")

var level: Node
var th: Dictionary = Themes.get_theme(Themes.DEFAULT)
var tops: Array = []  # [x0, x1, y] grassy surfaces: the ground and rock tops
var t := 0.0
var _butterflies: Array = []
var _leaves: Array = []
var _motes: Array = []
var _flies: Array = []
var _weeds: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 6:
		_butterflies.append({
			"home": Vector2(rng.randf_range(-300.0, level.level_width), rng.randf_range(-260.0, -80.0)),
			"col": [Color(1, 0.55, 0.2), Color(0.95, 0.4, 0.8), Color(0.4, 0.7, 1.0), Color(1, 0.9, 0.3)][i % 4],
			"ph": rng.randf() * TAU, "p": Vector2.ZERO, "scare": Vector2.ZERO,
		})
	if th.critters != "butterflies":
		_butterflies.clear()
	var n_leaves := 24 if th.particles == "leaves" else (8 if th.ground == "grass" and not th.night else 0)
	var leaf: Array = th.leaf
	for i in n_leaves:
		var col := Color(0.45, 0.7, 0.25).lerp(Color(0.85, 0.6, 0.2), rng.randf())
		if th.particles == "leaves":
			col = leaf[i % leaf.size()]
		_leaves.append({"p": Vector2(INF, 0), "v": Vector2.ZERO, "r": 0.0, "ph": rng.randf() * TAU, "col": col})
	var n_motes: int = {"pollen": 40, "snow": 150, "dust": 60}.get(th.particles, 0)
	for i in n_motes:
		_motes.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
	if th.critters == "fireflies":
		for i in 34:
			_flies.append({"home": Vector2(rng.randf_range(-600.0, level.level_width + 400.0), rng.randf_range(-320.0, -30.0)), "ph": rng.randf() * TAU})
	if th.critters == "tumbleweeds":
		for i in 2:
			_weeds.append({"p": Vector2(INF, 0), "vy": 0.0, "r": 0.0, "s": rng.randf_range(26.0, 38.0), "wait": i * 3.0})


func _view() -> Rect2:
	var cam: Camera2D = level.camera
	var sz := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - sz / 2.0, sz)


func _process(dt: float) -> void:
	t += dt
	var view := _view()
	var bird_pos := Vector2(INF, INF)
	for b in level.flying:
		if is_instance_valid(b):
			bird_pos = b.global_position
			break
	for b in _butterflies:
		var ph: float = b.ph
		var target: Vector2 = b.home + Vector2(sin(t * 0.35 + ph) * 180.0, sin(t * 0.8 + ph * 2.0) * 50.0 + sin(t * 3.0 + ph) * 12.0)
		if b.p == Vector2.ZERO:
			b.p = target
		# scatter away from a bird zooming past
		var away: Vector2 = b.p - bird_pos
		if away.length() < 220.0:
			b.scare = away.normalized() * 400.0
		b.scare *= 1.0 - minf(1.0, dt * 1.2)
		b.p = b.p.lerp(target, minf(1.0, dt * 1.5)) + b.scare * dt
	for l in _leaves:
		if not view.grow(200.0).has_point(l.p):
			# blow in from the upwind edge of the screen
			l.p = Vector2(view.position.x - 60.0, view.position.y + randf() * view.size.y * 0.6)
			l.v = Vector2(randf_range(60.0, 160.0), randf_range(20.0, 60.0))
		var w := Backdrop.wind(l.p.x, t)
		l.p += (l.v + Vector2(w * 80.0, sin(t * 2.5 + l.ph) * 40.0)) * dt
		l.r += dt * (2.0 + w)
	queue_redraw()


func _draw() -> void:
	var view := _view()
	var bird_pos := Vector2(INF, INF)
	for b in level.flying:
		if is_instance_valid(b):
			bird_pos = b.global_position
	if th.ground != "snow":
		_draw_grass(view, bird_pos)
	for wd in _weeds:
		_tumbleweed(wd.p, wd.s, wd.r)
	_draw_motes(view)
	for f in _flies:
		var p: Vector2 = f.home + Vector2(sin(t * 0.5 + f.ph) * 90.0, sin(t * 0.9 + f.ph * 2.0) * 40.0)
		if not view.grow(50.0).has_point(p):
			continue
		var glow := maxf(0.0, sin(t * 2.2 + f.ph * 3.0))
		draw_circle(p, 16.0, Color(1.2, 1.6, 0.4, 0.12 * glow))
		draw_circle(p, 7.0, Color(1.4, 1.8, 0.5, 0.35 * glow))
		draw_circle(p, 3.0, Color(1.8, 2.0, 0.9, 0.3 + 0.7 * glow))
	for l in _leaves:
		draw_set_transform(l.p, l.r, Vector2(1.0, absf(sin(l.r * 1.7)) * 0.7 + 0.3))
		draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(0, -6), Vector2(12, 0), Vector2(0, 6)]), l.col)
		draw_line(Vector2(-12, 0), Vector2(12, 0), l.col.darkened(0.35), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for b in _butterflies:
		_butterfly(b.p, b.col, t * 16.0 + b.ph)


func _draw_motes(view: Rect2) -> void:
	var sz := view.size
	for m in _motes:
		var tw := 0.5 + 0.5 * sin(t * 3.0 + m.x * 50.0)
		match th.particles:
			"pollen":  # glinting in the sunlight
				var p := view.position + Vector2(fmod(m.x * sz.x + t * 25.0, sz.x), fmod(m.y * sz.y - t * 12.0 + sz.y * 10.0, sz.y))
				draw_circle(p, 2.5 + tw * 1.5, Color(1, 1, 0.85, 0.35 + tw * 0.35))
			"snow":  # big near flakes fall faster than small far ones
				var depth: float = 0.4 + m.z
				var drift := Backdrop.wind(m.x * sz.x, t) * 60.0 * depth
				var p := view.position + Vector2(fposmod(m.x * sz.x + t * 20.0 * depth + drift + sin(t * 1.5 + m.y * 20.0) * 18.0, sz.x),
					fposmod(m.y * sz.y + t * 70.0 * depth, sz.y))
				draw_circle(p, 2.0 + 3.5 * m.z, Color(1, 1, 1, 0.55 + 0.4 * m.z))
			"dust":  # streaks of sand blowing past
				var p := view.position + Vector2(fposmod(m.x * sz.x + t * (300.0 + 200.0 * m.z), sz.x + 200.0) - 100.0, sz.y * (0.45 + 0.55 * m.y))
				var len: float = 30.0 + 50.0 * m.z
				draw_line(p, p + Vector2(len, -len * 0.05), Color(0.98, 0.88, 0.68, 0.18 + 0.2 * m.z), 2.0 + m.z * 2.0)


func _tumbleweed(p: Vector2, s: float, r: float) -> void:
	draw_set_transform(Vector2(p.x, 2.0), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, s, Color(0.3, 0.2, 0.1, 0.18 * clampf(1.0 + p.y / 200.0, 0.0, 1.0)))
	draw_set_transform(p, r, Vector2.ONE)
	var col := Color(0.62, 0.46, 0.26)
	for i in 9:
		var a := i * 1.3
		var pts := PackedVector2Array()
		for k in 9:
			var b := a + k * 0.7
			pts.append(Vector2.from_angle(b) * s * (0.55 + 0.45 * sin(k * 1.9 + i)))
		draw_polyline(pts, col.darkened(0.1 * (i % 3)), 2.5, true)
	draw_arc(Vector2.ZERO, s, 0, TAU, 20, Color(col, 0.6), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_grass(view: Rect2, bird_pos: Vector2) -> void:
	var x0 := view.position.x - 40.0
	var x1 := view.end.x + 40.0
	var sand: bool = th.ground == "sand"
	var step := 40.0 if sand else 13.0
	var base_g: Color = Color(0.3, 0.62, 0.2) if not sand else Color(0.62, 0.58, 0.3)
	var tip_g: Color = Color(0.45, 0.78, 0.28) if not sand else Color(0.78, 0.7, 0.38)
	if th.particles == "leaves":
		base_g = Color(0.5, 0.58, 0.2)
		tip_g = Color(0.7, 0.72, 0.3)
	for top in tops:
		var a: float = maxf(top[0], x0)
		var b: float = minf(top[1], x1)
		var y: float = top[2]
		var x := floorf(a / step) * step
		while x < b:
			var hsh := absf(sin(x * 12.9898) * 43758.5453)
			var rnd := hsh - floorf(hsh)
			var h := 12.0 + rnd * 16.0
			var bend := Backdrop.wind(x, t) * 0.45 + sin(t * 3.1 + x * 0.05) * 0.08
			var d := x - bird_pos.x
			if absf(d) < 120.0 and absf(bird_pos.y - y) < 160.0:
				bend += signf(d) * (1.0 - absf(d) / 120.0) * 0.9
			var base := Vector2(x, y + 4.0)
			var tip := base + Vector2(sin(bend) * h, -cos(bend) * h)
			if sand and rnd < 0.6:
				x += step
				continue
			var g := base_g.lerp(tip_g, rnd)
			draw_line(base, base.lerp(tip, 0.5) + Vector2(sin(bend) * 2.0, 0), g, 4.0)
			draw_line(base.lerp(tip, 0.5) + Vector2(sin(bend) * 2.0, 0), tip, g.lightened(0.1), 3.0)
			if rnd > 0.93 and th.flowers:
				# a flower on a taller stem
				var fh := h * 1.6
				var fp := base + Vector2(sin(bend * 1.2) * fh, -cos(bend) * fh)
				draw_line(base, fp, Color(0.25, 0.55, 0.18), 3.0)
				var fc: Color = [Color(1, 0.45, 0.55), Color(1, 0.9, 0.3), Color(1, 1, 1), Color(0.7, 0.5, 1.0)][int(rnd * 1000.0) % 4]
				for k in 5:
					draw_circle(fp + Vector2.from_angle(k * TAU / 5.0 + bend) * 5.5, 4.5, fc)
				draw_circle(fp, 3.5, Color(1, 0.75, 0.2))
			x += step


func _butterfly(p: Vector2, col: Color, flap: float) -> void:
	var k := absf(sin(flap))
	for sx in [-1.0, 1.0]:
		draw_set_transform(p, 0.0, Vector2(sx * (0.25 + 0.75 * k), 1.0))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -2), Vector2(13, -13), Vector2(16, -3), Vector2(2, 1)]), col)
		draw_colored_polygon(PackedVector2Array([Vector2(1, 1), Vector2(12, 4), Vector2(9, 12), Vector2(0, 4)]), col.darkened(0.15))
		draw_circle(Vector2(10, -7), 2.5, Color(1, 1, 1, 0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(p + Vector2(0, -5), p + Vector2(0, 6), Color(0.15, 0.1, 0.1), 3.0)
	draw_line(p + Vector2(0, -5), p + Vector2(-4, -11), Color(0.15, 0.1, 0.1), 1.5)
	draw_line(p + Vector2(0, -5), p + Vector2(4, -11), Color(0.15, 0.1, 0.1), 1.5)
