extends Node2D
## Parallax scenery layers. The level moves each layer by `factor` x camera so far things drift
## slowly (depth). `kind`: "mountains", "sky_life", "hills_far", "hills_near", "trees", "bushes".
## Everything but the mountains is animated: trees and bushes sway in the wind, windmills turn,
## flocks of birds and a hot-air balloon drift across the sky.

var width := 2000.0
var kind := "hills_far"
var factor := 0.5
var _seed := 1
var t := 0.0


static func wind(x: float, time: float) -> float:
	## Shared breeze: slow gusts that roll across the level from left to right.
	return sin(time * 1.3 - x * 0.0035) * 0.6 + sin(time * 0.45) * 0.4


func _ready() -> void:
	set_process(kind != "mountains" and kind != "hills_near")


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + kind.hash()
	match kind:
		"mountains":
			_mountains(rng)
		"sky_life":
			_sky_life(rng)
		"hills_far":
			_hills(-170.0, 0.0021, 170.0, Color(0.6, 0.8, 0.62), Color(0.7, 0.86, 0.7), 1.3)
			_windmills(rng)
		"hills_near":
			_hills(-70.0, 0.0038, 90.0, Color(0.42, 0.7, 0.36), Color(0.52, 0.78, 0.42), 0.2)
		"trees":
			_trees(rng)
		"bushes":
			_bushes(rng)


func _mountains(rng: RandomNumberGenerator) -> void:
	var x := -4500.0
	while x < width + 4500.0:
		var h := rng.randf_range(450.0, 750.0)
		var w := rng.randf_range(500.0, 800.0)
		var peak := Vector2(x + w * 0.5 + rng.randf_range(-80, 80), -h)
		var base_l := Vector2(x, 40)
		var base_r := Vector2(x + w, 40)
		draw_colored_polygon(PackedVector2Array([base_l, peak, base_r]), Color(0.55, 0.62, 0.8))
		draw_colored_polygon(PackedVector2Array([peak, base_r, Vector2(peak.x + 30, 40)]), Color(0.47, 0.53, 0.72))
		var s := 0.28
		var snow := PackedVector2Array([peak, peak.lerp(base_r, s), peak.lerp(base_r, s * 0.7) + Vector2(-25, 15),
			peak + Vector2(0, h * s * 0.7), peak.lerp(base_l, s * 0.75) + Vector2(20, 10), peak.lerp(base_l, s)])
		draw_colored_polygon(snow, Color(0.96, 0.97, 1.0))
		x += w * rng.randf_range(0.55, 0.8)


static func _hill_y(x: float, base: float, freq: float, amp: float, phase: float) -> float:
	return base - amp * (0.5 + 0.5 * sin(x * freq + phase)) - amp * 0.35 * sin(x * freq * 2.7 + phase * 2.0)


func _hills(base: float, freq: float, amp: float, col: Color, top_col: Color, phase: float) -> void:
	var pts := PackedVector2Array()
	var x := -4500.0
	while x <= width + 4500.0:
		pts.append(Vector2(x, _hill_y(x, base, freq, amp, phase)))
		x += 40.0
	var outline := pts.duplicate()
	pts.append(Vector2(width + 4500.0, 60))
	pts.append(Vector2(-4500.0, 60))
	draw_colored_polygon(pts, col)
	draw_polyline(outline, top_col, 10.0)


func _trees(rng: RandomNumberGenerator) -> void:
	var x := -2500.0
	while x < width + 2500.0:
		var h := rng.randf_range(140.0, 240.0)
		var g := Color(0.22, 0.52, 0.22).lerp(Color(0.36, 0.64, 0.24), rng.randf())
		var sw := wind(x, t) * h * 0.06 + sin(t * 2.7 + x) * 2.0
		if rng.randf() < 0.35:
			# pine: each tier leans a bit more than the one below
			draw_rect(Rect2(x - 8, -40, 16, 40), Color(0.38, 0.24, 0.13))
			for i in 3:
				var w := 80.0 - i * 18.0
				var y := -40.0 - i * h * 0.25
				var lean := sw * (0.3 + i * 0.35)
				draw_colored_polygon(PackedVector2Array([Vector2(x - w + lean * 0.5, y), Vector2(x + lean, y - h * 0.45), Vector2(x + w + lean * 0.5, y)]), g.darkened(0.1 * i))
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 11, 0), Vector2(x + 11, 0), Vector2(x + 11 + sw * 0.4, -h), Vector2(x - 11 + sw * 0.4, -h)]), Color(0.42, 0.27, 0.15))
			draw_line(Vector2(x - 4 + sw * 0.4, -h), Vector2(x - 4, 0), Color(0.5, 0.33, 0.18), 4.0)
			draw_circle(Vector2(x - 40 + sw * 0.8, -h + 28), 50, g.darkened(0.12))
			draw_circle(Vector2(x + 42 + sw * 0.8, -h + 24), 52, g.darkened(0.08))
			draw_circle(Vector2(x + sw, -h - 10), 66, g)
			draw_circle(Vector2(x - 18 + sw * 1.1, -h - 30), 30, g.lightened(0.12))
			# apples or blossoms on some trees
			if int(x) % 3 == 0:
				for k in 4:
					var fp := Vector2(x + sw + cos(k * 1.7 + x) * 45.0, -h - 10 + sin(k * 2.3 + x) * 35.0)
					draw_circle(fp, 7, Color(0.9, 0.2, 0.2) if int(x) % 2 == 0 else Color(1, 0.75, 0.85))
		x += rng.randf_range(260.0, 560.0)


func _bushes(rng: RandomNumberGenerator) -> void:
	var x := -2500.0
	while x < width + 2500.0:
		var g := Color(0.3, 0.6, 0.25).lerp(Color(0.4, 0.7, 0.3), rng.randf())
		var s := rng.randf_range(0.7, 1.3)
		var sw := wind(x, t) * 5.0 * s
		var br := 1.0 + sin(t * 1.7 + x) * 0.03
		draw_circle(Vector2(x - 30 * s + sw * 0.5, -12), 30 * s * br, g.darkened(0.1))
		draw_circle(Vector2(x + 30 * s + sw * 0.5, -12), 28 * s * br, g.darkened(0.05))
		draw_circle(Vector2(x + sw, -26 * s), 36 * s * br, g)
		for i in 3:
			var fp := Vector2(x + rng.randf_range(-40, 40) * s + sw, -rng.randf_range(10, 50) * s)
			draw_circle(fp, 6, [Color(1, 0.4, 0.5), Color(1, 0.9, 0.3), Color(1, 1, 1)][i])
		x += rng.randf_range(300.0, 700.0)


func _windmills(rng: RandomNumberGenerator) -> void:
	var x := rng.randf_range(-600.0, 400.0)
	while x < width + 2500.0:
		var y := _hill_y(x, -170.0, 0.0021, 170.0, 1.3) + 10.0
		var h := 150.0
		var wall := Color(0.95, 0.93, 0.88)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 26, y), Vector2(x + 26, y), Vector2(x + 15, y - h), Vector2(x - 15, y - h)]), wall)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 4, y), Vector2(x + 26, y), Vector2(x + 15, y - h), Vector2(x + 2, y - h)]), wall.darkened(0.12))
		draw_rect(Rect2(x - 8, y - 34, 16, 34), Color(0.5, 0.32, 0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 24, y - h), Vector2(x, y - h - 34), Vector2(x + 24, y - h)]), Color(0.75, 0.3, 0.25))
		var hub := Vector2(x, y - h - 6)
		var spin := t * 1.4 + x
		for i in 4:
			var d := Vector2.from_angle(spin + i * PI / 2.0)
			var n := d.orthogonal()
			draw_colored_polygon(PackedVector2Array([hub + d * 14 + n * 3, hub + d * 95 + n * 3, hub + d * 95 + n * 20, hub + d * 22 + n * 16]), Color(0.98, 0.97, 0.94, 0.95))
			draw_line(hub, hub + d * 98, Color(0.45, 0.3, 0.2), 4.0)
		draw_circle(hub, 7, Color(0.45, 0.3, 0.2))
		x += rng.randf_range(1800.0, 2800.0)


func _sky_life(rng: RandomNumberGenerator) -> void:
	var span := width + 6000.0
	# hot-air balloon, drifting slowly and bobbing
	var bx := fmod(rng.randf() * span + t * 14.0, span) - 3000.0
	var bp := Vector2(bx, -820.0 + sin(t * 0.6) * 25.0)
	var cols := [Color(0.95, 0.35, 0.3), Color(1, 0.85, 0.3), Color(0.3, 0.6, 0.95)]
	var rr := 70.0
	# teardrop envelope with vertical stripes (nested ellipses)
	draw_colored_polygon(PackedVector2Array([bp + Vector2(-rr * 0.75, rr * 0.5), bp + Vector2(rr * 0.75, rr * 0.5), bp + Vector2(rr * 0.22, rr * 1.05), bp + Vector2(-rr * 0.22, rr * 1.05)]), cols[0])
	for i in 3:
		var k := 1.0 - i * 0.33
		var e := PackedVector2Array()
		for j in 32:
			var a := TAU * j / 32.0
			e.append(bp + Vector2(cos(a) * rr * k, sin(a) * rr))
		draw_colored_polygon(e, cols[i])
	draw_circle(bp + Vector2(-rr * 0.35, -rr * 0.45), rr * 0.18, Color(1, 1, 1, 0.35))
	draw_line(bp + Vector2(-14, rr * 1.03), bp + Vector2(-14, rr * 1.5), Color(0.35, 0.25, 0.2), 2.0)
	draw_line(bp + Vector2(14, rr * 1.03), bp + Vector2(14, rr * 1.5), Color(0.35, 0.25, 0.2), 2.0)
	draw_rect(Rect2(bp + Vector2(-16, rr * 1.5), Vector2(32, 22)), Color(0.6, 0.4, 0.2))
	draw_rect(Rect2(bp + Vector2(-16, rr * 1.5), Vector2(32, 6)), Color(0.45, 0.28, 0.14))
	# flocks of little birds flapping across the sky
	for f in 3:
		var speed := rng.randf_range(50.0, 90.0)
		var fx := fmod(rng.randf() * span + t * speed, span) - 3000.0
		var fy := rng.randf_range(-1150.0, -700.0) + sin(t * 0.5 + f) * 30.0
		for b in 5:
			var p := Vector2(fx - absf(b - 2) * 40.0 - b * 6.0, fy + absf(b - 2) * 22.0 + (b - 2) * 6.0)
			var flap := sin(t * 9.0 + b * 1.3) * 9.0
			draw_polyline(PackedVector2Array([p + Vector2(-14, -flap), p, p + Vector2(14, -flap)]), Color(0.2, 0.22, 0.32, 0.8), 3.5, true)
