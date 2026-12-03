extends StaticBody2D
## Static ground or rock plateau, painted for the level's theme: layered soil (or sandstone or
## frozen earth) under a grass, sand or snow top with a lit edge and an overhanging lip.

const Themes = preload("res://src/game/themes.gd")

var rect := Rect2()
var style := "ground"
var th: Dictionary = Themes.get_theme(Themes.DEFAULT)


func setup(r: Rect2, s: String, theme_name := Themes.DEFAULT) -> void:
	rect = r
	style = s
	th = Themes.get_theme(theme_name)
	position = r.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	add_child(shape)
	collision_layer = 1
	collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	physics_material_override = pm


func _draw() -> void:
	var r := Rect2(-rect.size / 2, rect.size)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + int(rect.position.x)
	if style == "ground":
		_ground(r, rng)
	else:
		_rock(r, rng)


func _ground(r: Rect2, rng: RandomNumberGenerator) -> void:
	var soil: Array = th.soil
	var top := r.position.y
	var x0 := r.position.x
	var x1 := r.end.x
	draw_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, top + 520), Vector2(x0, top + 520)]),
		PackedColorArray([soil[0], soil[0], soil[1], soil[1]]))
	draw_rect(Rect2(x0, top + 520, r.size.x, r.size.y - 520), soil[1])
	# wavy strata
	for band in 4:
		var y := top + 70.0 + band * 95.0
		var pts := PackedVector2Array()
		var x := x0
		while x <= x1:
			pts.append(Vector2(x, y + sin(x * 0.004 + band) * 10.0 + sin(x * 0.011 + band * 3.0) * 5.0))
			x += 40.0
		draw_polyline(pts, Color((soil[1] as Color).darkened(0.15), 0.35), 8.0 + band * 2.0)
	# embedded stones, lit from above
	for i in 220:
		var p := Vector2(rng.randf_range(x0, x1), rng.randf_range(top + 50, top + 420))
		var s := rng.randf_range(4.0, 13.0)
		var c: Color = (soil[0] as Color).lerp(soil[1], (p.y - top) / 520.0).darkened(0.25)
		draw_circle(p, s, c)
		draw_circle(p + Vector2(-s * 0.25, -s * 0.3), s * 0.45, c.lightened(0.18))
	match th.ground:
		"grass":
			# roots dangling into the dirt
			for i in 160:
				var p := Vector2(rng.randf_range(x0, x1), top + 24.0)
				var pts := PackedVector2Array([p])
				for k in 4:
					p += Vector2(rng.randf_range(-6, 6), rng.randf_range(6, 14))
					pts.append(p)
				draw_polyline(pts, Color((soil[1] as Color).darkened(0.2), 0.6), 2.0)
			_top_band(r, th.grass, 26.0, 10.0, rng, (soil[0] as Color).darkened(0.25))
		"sand":
			_top_band(r, th.grass, 34.0, 6.0, rng, (soil[0] as Color).darkened(0.1))
			for i in 260:
				var p := Vector2(rng.randf_range(x0, x1), top + rng.randf_range(6.0, 26.0))
				draw_line(p, p + Vector2(rng.randf_range(14, 30), 0), Color((th.grass as Color).darkened(0.12), 0.6), 2.0)
		"snow":
			_top_band(r, th.grass, 36.0, 14.0, rng, Color(0.62, 0.72, 0.88))
			for i in 300:
				var p := Vector2(rng.randf_range(x0, x1), top + rng.randf_range(3.0, 30.0))
				draw_circle(p, rng.randf_range(1.0, 2.2), Color(1, 1, 1, 0.9))


func _top_band(r: Rect2, col: Color, depth: float, lip: float, rng: RandomNumberGenerator, under: Color) -> void:
	## The surface layer: gradient band with a scalloped, overhanging bottom edge and a lit rim.
	var top := r.position.y
	var x := r.position.x
	var pts := PackedVector2Array([Vector2(r.end.x, top), Vector2(r.position.x, top)])
	var shadow := PackedVector2Array([Vector2(r.end.x, top), Vector2(r.position.x, top)])
	while x <= r.end.x:
		var d := depth + absf(sin(x * 0.05)) * lip + rng.randf_range(0.0, lip * 0.4)
		pts.append(Vector2(x, top + d))
		shadow.append(Vector2(x, top + d + 7.0))
		x += 18.0
	draw_colored_polygon(shadow, Color(under, 0.55))
	draw_colored_polygon(pts, col.darkened(0.12))
	draw_polygon(PackedVector2Array([Vector2(r.position.x, top), Vector2(r.end.x, top), Vector2(r.end.x, top + depth * 0.7), Vector2(r.position.x, top + depth * 0.7)]),
		PackedColorArray([col.lightened(0.08), col.lightened(0.08), col, col]))
	draw_line(Vector2(r.position.x, top + 1.5), Vector2(r.end.x, top + 1.5), col.lightened(0.3), 3.0)


func _rock(r: Rect2, rng: RandomNumberGenerator) -> void:
	var rc: Array = th.rock
	var lit: Color = rc[0]
	var dark: Color = rc[1]
	var pts := PackedVector2Array([
		r.position + Vector2(-10, 30), r.position + Vector2(18, 0), Vector2(r.end.x - 18, r.position.y),
		Vector2(r.end.x + 10, r.position.y + 30), r.end + Vector2(25, 0), Vector2(r.position.x - 25, r.end.y)])
	draw_polygon(pts, PackedColorArray([lit, lit.lightened(0.08), lit.lightened(0.08), lit, dark, dark]))
	# side facets in shadow
	draw_colored_polygon(PackedVector2Array([pts[0], pts[0] + Vector2(26, 6), Vector2(r.position.x + 10, r.end.y), pts[5]]), Color(dark.darkened(0.2), 0.5))
	draw_colored_polygon(PackedVector2Array([pts[3], pts[4], Vector2(r.end.x - 6, r.end.y), pts[3] + Vector2(-24, 8)]), Color(dark.darkened(0.1), 0.35))
	if th.ground == "sand":
		var y := r.position.y + 40.0
		while y < r.end.y - 10.0:
			var hh := rng.randf_range(8.0, 18.0)
			draw_rect(Rect2(r.position.x, y, r.size.x, hh), Color(dark, 0.3))
			y += hh + rng.randf_range(14.0, 30.0)
	# cracks and lumps
	for i in int(rect.size.x * rect.size.y / 9000.0) + 2:
		var p := Vector2(rng.randf_range(r.position.x + 20, r.end.x - 20), rng.randf_range(r.position.y + 40, r.end.y - 20))
		var c := PackedVector2Array([p])
		for k in 3:
			p += Vector2(rng.randf_range(-14, 14), rng.randf_range(8, 20))
			c.append(p)
		draw_polyline(c, Color(dark.darkened(0.3), 0.7), 2.5)
	for i in int(rect.size.x * rect.size.y / 4000.0) + 3:
		var p := Vector2(rng.randf_range(r.position.x + 20, r.end.x - 20), rng.randf_range(r.position.y + 30, r.end.y - 10))
		var s := rng.randf_range(4, 12)
		draw_circle(p, s, dark.lerp(lit, 0.4))
		draw_circle(p + Vector2(-s * 0.3, -s * 0.3), s * 0.4, lit.lightened(0.1))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, dark.darkened(0.35), 4.0, true)
	var cap: Color = th.grass
	var lipd := 18.0 if th.ground != "snow" else 24.0
	var band := PackedVector2Array([r.position + Vector2(6, -4), Vector2(r.end.x - 6, r.position.y - 4)])
	var x := r.end.x - 6.0
	while x > r.position.x + 6.0:
		band.append(Vector2(x, r.position.y + lipd * 0.6 + absf(sin(x * 0.08)) * lipd * 0.6))
		x -= 14.0
	draw_colored_polygon(band, cap.darkened(0.1))
	draw_line(r.position + Vector2(8, -2.5), Vector2(r.end.x - 8, r.position.y - 2.5), cap.lightened(0.25), 3.0)
