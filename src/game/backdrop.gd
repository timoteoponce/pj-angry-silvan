extends Node2D
## Parallax scenery layers. The level moves each layer by `factor` x camera so far things drift
## slowly (depth). `kind`: "mountains", "hills_far", "hills_near", "trees", "bushes".

var width := 2000.0
var kind := "hills_far"
var factor := 0.5
var _seed := 1


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + kind.hash()
	match kind:
		"mountains":
			_mountains(rng)
		"hills_far":
			_hills(-170.0, 0.0021, 170.0, Color(0.6, 0.8, 0.62), Color(0.7, 0.86, 0.7), 1.3)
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


func _hills(base: float, freq: float, amp: float, col: Color, top_col: Color, phase: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var x := -4500.0
	while x <= width + 4500.0:
		var y := base - amp * (0.5 + 0.5 * sin(x * freq + phase)) - amp * 0.35 * sin(x * freq * 2.7 + phase * 2.0)
		pts.append(Vector2(x, y))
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
		if rng.randf() < 0.35:
			# pine
			draw_rect(Rect2(x - 8, -40, 16, 40), Color(0.38, 0.24, 0.13))
			for i in 3:
				var w := 80.0 - i * 18.0
				var y := -40.0 - i * h * 0.25
				draw_colored_polygon(PackedVector2Array([Vector2(x - w, y), Vector2(x, y - h * 0.45), Vector2(x + w, y)]), g.darkened(0.1 * i))
		else:
			draw_rect(Rect2(x - 11, -h, 22, h), Color(0.42, 0.27, 0.15))
			draw_line(Vector2(x - 4, -h), Vector2(x - 4, 0), Color(0.5, 0.33, 0.18), 4.0)
			draw_circle(Vector2(x - 40, -h + 28), 50, g.darkened(0.12))
			draw_circle(Vector2(x + 42, -h + 24), 52, g.darkened(0.08))
			draw_circle(Vector2(x, -h - 10), 66, g)
			draw_circle(Vector2(x - 18, -h - 30), 30, g.lightened(0.12))
		x += rng.randf_range(260.0, 560.0)


func _bushes(rng: RandomNumberGenerator) -> void:
	var x := -2500.0
	while x < width + 2500.0:
		var g := Color(0.3, 0.6, 0.25).lerp(Color(0.4, 0.7, 0.3), rng.randf())
		var s := rng.randf_range(0.7, 1.3)
		draw_circle(Vector2(x - 30 * s, -12), 30 * s, g.darkened(0.1))
		draw_circle(Vector2(x + 30 * s, -12), 28 * s, g.darkened(0.05))
		draw_circle(Vector2(x, -26 * s), 36 * s, g)
		for i in 3:
			var fp := Vector2(x + rng.randf_range(-40, 40) * s, -rng.randf_range(10, 50) * s)
			draw_circle(fp, 6, [Color(1, 0.4, 0.5), Color(1, 0.9, 0.3), Color(1, 1, 1)][i])
		x += rng.randf_range(300.0, 700.0)
