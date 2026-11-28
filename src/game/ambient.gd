extends Node2D
## Foreground life in world space: grass and flowers swaying in the breeze (and pushed aside by
## birds rushing past), butterflies, leaves blowing through and floating pollen.
## Only what the camera can see is drawn.

const Backdrop = preload("res://src/game/backdrop.gd")

var level: Node
var tops: Array = []  # [x0, x1, y] grassy surfaces: the ground and rock tops
var t := 0.0
var _butterflies: Array = []
var _leaves: Array = []
var _motes: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 6:
		_butterflies.append({
			"home": Vector2(rng.randf_range(-300.0, level.level_width), rng.randf_range(-260.0, -80.0)),
			"col": [Color(1, 0.55, 0.2), Color(0.95, 0.4, 0.8), Color(0.4, 0.7, 1.0), Color(1, 0.9, 0.3)][i % 4],
			"ph": rng.randf() * TAU, "p": Vector2.ZERO, "scare": Vector2.ZERO,
		})
	for i in 10:
		_leaves.append({"p": Vector2(INF, 0), "v": Vector2.ZERO, "r": 0.0, "ph": rng.randf() * TAU,
			"col": Color(0.45, 0.7, 0.25).lerp(Color(0.85, 0.6, 0.2), rng.randf())})
	for i in 40:
		_motes.append(Vector2(rng.randf(), rng.randf()))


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
	_draw_grass(view, bird_pos)
	# pollen glinting in the sunlight
	for m in _motes:
		var p := view.position + Vector2(fmod(m.x * view.size.x + t * 25.0, view.size.x), fmod(m.y * view.size.y - t * 12.0 + view.size.y * 10.0, view.size.y))
		var tw := 0.5 + 0.5 * sin(t * 3.0 + m.x * 50.0)
		draw_circle(p, 2.5 + tw * 1.5, Color(1, 1, 0.85, 0.35 + tw * 0.35))
	for l in _leaves:
		draw_set_transform(l.p, l.r, Vector2(1.0, absf(sin(l.r * 1.7)) * 0.7 + 0.3))
		draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(0, -6), Vector2(12, 0), Vector2(0, 6)]), l.col)
		draw_line(Vector2(-12, 0), Vector2(12, 0), l.col.darkened(0.35), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for b in _butterflies:
		_butterfly(b.p, b.col, t * 16.0 + b.ph)


func _draw_grass(view: Rect2, bird_pos: Vector2) -> void:
	var x0 := view.position.x - 40.0
	var x1 := view.end.x + 40.0
	for top in tops:
		var a: float = maxf(top[0], x0)
		var b: float = minf(top[1], x1)
		var y: float = top[2]
		var x := floorf(a / 13.0) * 13.0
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
			var g := Color(0.3, 0.62, 0.2).lerp(Color(0.45, 0.78, 0.28), rnd)
			draw_line(base, base.lerp(tip, 0.5) + Vector2(sin(bend) * 2.0, 0), g, 4.0)
			draw_line(base.lerp(tip, 0.5) + Vector2(sin(bend) * 2.0, 0), tip, g.lightened(0.1), 3.0)
			if rnd > 0.93:
				# a flower on a taller stem
				var fh := h * 1.6
				var fp := base + Vector2(sin(bend * 1.2) * fh, -cos(bend) * fh)
				draw_line(base, fp, Color(0.25, 0.55, 0.18), 3.0)
				var fc: Color = [Color(1, 0.45, 0.55), Color(1, 0.9, 0.3), Color(1, 1, 1), Color(0.7, 0.5, 1.0)][int(rnd * 1000.0) % 4]
				for k in 5:
					draw_circle(fp + Vector2.from_angle(k * TAU / 5.0 + bend) * 5.5, 4.5, fc)
				draw_circle(fp, 3.5, Color(1, 0.75, 0.2))
			x += 13.0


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
