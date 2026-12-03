extends Node2D
## Parallax scenery layers. The level moves each layer by `factor` x camera so far things drift
## slowly (depth). Far layers fade into the theme's haze colour (aerial perspective) and every
## surface is lit from the sun's side. Static layers draw once; animated ones (trees and bushes
## in the wind, windmills, balloon and flocks) redraw every frame.
## `kind`: mountains_far, mountains, sky_life, hills_far, windmills, hills_near, trees, bushes.

const Themes = preload("res://src/game/themes.gd")

const ANIMATED := ["sky_life", "windmills", "trees", "bushes"]

var width := 2000.0
var kind := "hills_far"
var factor := 0.5
var theme_name := Themes.DEFAULT
var _seed := 1
var t := 0.0
var th: Dictionary
var _light := 1.0  # +1: sun on the right, -1: sun on the left


static func wind(x: float, time: float) -> float:
	## Shared breeze: slow gusts that roll across the level from left to right.
	return sin(time * 1.3 - x * 0.0035) * 0.6 + sin(time * 0.45) * 0.4


func _ready() -> void:
	th = Themes.get_theme(theme_name)
	_light = 1.0 if th.sun_pos.x >= 0.5 else -1.0
	set_process(kind in ANIMATED)


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + kind.hash()
	var haze: Color = th.haze
	match kind:
		"mountains_far":
			var c: Array = th.mtn
			_range(rng, 380.0, 640.0, (c[0] as Color).lerp(haze, 0.5), (c[1] as Color).lerp(haze, 0.45), 0.55)
			_haze(-520.0, 0.75)
		"mountains":
			var c: Array = th.mtn
			_range(rng, 300.0, 560.0, (c[0] as Color).lerp(haze, 0.15), (c[1] as Color).lerp(haze, 0.12), 0.85)
			_haze(-380.0, 0.55)
		"sky_life":
			_sky_life(rng)
		"hills_far":
			_hills(rng, -170.0, 0.0021, 170.0, (th.hills_far as Color).lerp(haze, 0.25), 1.3, true)
			_haze(-260.0, 0.35)
		"windmills":
			if th.windmills:
				_windmills(rng)
		"hills_near":
			_hills(rng, -70.0, 0.0038, 90.0, th.hills_near, 0.2, false)
			_haze(-120.0, 0.12)
		"trees":
			_trees(rng)
		"bushes":
			_bushes(rng)


# --- helpers ---------------------------------------------------------------------------------------

func _haze(top: float, amount: float) -> void:
	## Aerial perspective: the bottom of a far layer fades into the haze near the horizon.
	var h: Color = th.haze
	var x0 := -4500.0
	var x1 := width + 4500.0
	draw_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, 60), Vector2(x0, 60)]),
		PackedColorArray([Color(h, 0.0), Color(h, 0.0), Color(h, amount), Color(h, amount)]))


func _edge(a: Vector2, b: Vector2, n: int, amp: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	## Points from a towards b (b excluded), jiggled sideways; the jiggle is zero at both ends.
	var pts := PackedVector2Array()
	var nrm := (b - a).orthogonal().normalized()
	var off := 0.0
	for i in n:
		var f := float(i) / n
		off = clampf(off + rng.randf_range(-1.0, 1.0) * amp * 0.6, -amp, amp)
		pts.append(a.lerp(b, f) + nrm * off * sin(PI * f))
	return pts


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([ca, cb, cc, cd]))


# --- mountains -------------------------------------------------------------------------------------

func _range(rng: RandomNumberGenerator, hmin: float, hmax: float, lit: Color, shade: Color, detail: float) -> void:
	var x := -4500.0
	while x < width + 4500.0:
		var h := rng.randf_range(hmin, hmax)
		var w := rng.randf_range(h * 1.1, h * 1.8)
		if th.mesa:
			_mesa(rng, x, w, h * 0.6, lit, shade, detail)
		else:
			_peak(rng, x, w, h, lit, shade, detail)
		x += w * rng.randf_range(0.45, 0.75)


func _peak(rng: RandomNumberGenerator, x: float, w: float, h: float, lit: Color, shade: Color, detail: float) -> void:
	var peak := Vector2(x + w * rng.randf_range(0.4, 0.6), -h)
	var base_l := Vector2(x, 40)
	var base_r := Vector2(x + w, 40)
	var left := _edge(base_l, peak, 10, h * 0.05, rng)
	var right := _edge(peak, base_r, 10, h * 0.05, rng)
	var sil := left.duplicate()
	sil.append_array(right)
	sil.append(base_r)
	# body with a vertical gradient: rock at the top, hazier towards the base
	draw_colored_polygon(sil, lit)
	_quad(Vector2(x, -h * 0.45), Vector2(x + w, -h * 0.45), base_r, base_l, Color(lit, 0.0), Color(lit, 0.0), Color(th.haze, 0.35), Color(th.haze, 0.35))
	# snow cap along the ridge
	var cap_y := peak.y + h * 0.32
	if th.snowcap and h > 330.0:
		var pi := left.size()
		var i0 := pi
		var i1 := pi
		while i0 > 0 and sil[i0 - 1].y < cap_y:
			i0 -= 1
		while i1 < sil.size() - 1 and sil[i1 + 1].y < cap_y:
			i1 += 1
		var cap := PackedVector2Array()
		for i in range(i0, i1 + 1):
			cap.append(sil[i])
		var a := sil[i1]
		var b := sil[i0]
		var n := 7
		for j in range(1, n):
			var f := float(j) / n
			var p := a.lerp(b, f)
			p.y = cap_y + (h * 0.09 if j % 2 == 1 else -h * 0.03) * rng.randf_range(0.5, 1.2)
			cap.append(p)
		if cap.size() >= 3 and not Geometry2D.triangulate_polygon(cap).is_empty():
			draw_colored_polygon(cap, Color(0.97, 0.98, 1.0).lerp(th.haze, 0.2))
	# the face turned away from the sun sits in bluish shadow, split by a jagged spine
	var foot := Vector2(peak.x + w * 0.06 * _light, 40)
	var spine := _edge(peak, foot, 9, w * 0.04, rng)
	spine.append(foot)
	var face := PackedVector2Array()
	if _light > 0.0:
		face.append_array(left)
		face.append_array(spine)
	else:
		face.append_array(right)
		face.append(base_r)
		var rs := spine.duplicate()
		rs.reverse()
		face.append_array(rs)
	if not Geometry2D.triangulate_polygon(face).is_empty():
		draw_colored_polygon(face, Color(shade.darkened(0.15).lerp(Color(0.15, 0.2, 0.4), 0.3), 0.55))
	# a few gullies on the lit face
	if detail > 0.6:
		for k in 3:
			var top := peak.lerp(Vector2(peak.x + w * 0.3 * _light, 40), rng.randf_range(0.15, 0.4))
			var g := _edge(top, top + Vector2(w * 0.05 * _light, h * 0.4), 5, w * 0.02, rng)
			draw_polyline(g, Color(shade, 0.35), 3.0, true)


func _mesa(rng: RandomNumberGenerator, x: float, w: float, h: float, lit: Color, shade: Color, _detail: float) -> void:
	var inset := w * 0.18
	var tl := Vector2(x + inset, -h)
	var tr := Vector2(x + w - inset, -h)
	var sil := _edge(Vector2(x, 40), tl, 8, w * 0.03, rng)
	sil.append_array(_edge(tl, tr, 6, h * 0.03, rng))
	sil.append_array(_edge(tr, Vector2(x + w, 40), 8, w * 0.03, rng))
	sil.append(Vector2(x + w, 40))
	draw_colored_polygon(sil, lit)
	# sandstone strata
	var y := -h + 18.0
	var i := 0
	while y < 30.0:
		var f := (y + h) / (h + 40.0)
		var xl := lerpf(tl.x, x, f) + 4.0
		var xr := lerpf(tr.x, x + w, f) - 4.0
		var th_ := rng.randf_range(6.0, 16.0)
		draw_rect(Rect2(xl, y, xr - xl, th_), Color(shade, 0.25 if i % 2 == 0 else 0.12))
		y += th_ + rng.randf_range(10.0, 28.0)
		i += 1
	# shadowed side face
	var face := PackedVector2Array()
	if _light > 0.0:
		face = PackedVector2Array([Vector2(x, 40), tl, tl + Vector2(w * 0.12, 0), Vector2(x + w * 0.3, 40)])
	else:
		face = PackedVector2Array([tr - Vector2(w * 0.12, 0), tr, Vector2(x + w, 40), Vector2(x + w * 0.7, 40)])
	draw_colored_polygon(face, Color(shade.darkened(0.2), 0.5))
	draw_line(tl, tr, lit.lightened(0.2), 4.0)


# --- hills -----------------------------------------------------------------------------------------

static func _hill_y(x: float, base: float, freq: float, amp: float, phase: float) -> float:
	return base - amp * (0.5 + 0.5 * sin(x * freq + phase)) - amp * 0.35 * sin(x * freq * 2.7 + phase * 2.0)


func _hills(rng: RandomNumberGenerator, base: float, freq: float, amp: float, col: Color, phase: float, far: bool) -> void:
	var step := 30.0
	var x := -4500.0
	var bottom := col.darkened(0.18).lerp(th.haze, 0.2)
	var ridge := PackedVector2Array()
	while x <= width + 4500.0:
		var y0 := _hill_y(x, base, freq, amp, phase)
		var y1 := _hill_y(x + step, base, freq, amp, phase)
		var slope := (y1 - y0) / step
		var lit := clampf(0.5 + slope * 3.0 * _light, 0.0, 1.0)
		var top := col.darkened(0.1).lerp(col.lightened(0.12), lit)
		var slope2 := (_hill_y(x + step * 2.0, base, freq, amp, phase) - y1) / step
		var top2 := col.darkened(0.1).lerp(col.lightened(0.12), clampf(0.5 + slope2 * 3.0 * _light, 0.0, 1.0))
		_quad(Vector2(x, y0), Vector2(x + step + 0.5, y1), Vector2(x + step + 0.5, 60), Vector2(x, 60), top, top2, bottom, bottom)
		ridge.append(Vector2(x, y0))
		x += step
	draw_polyline(ridge, col.lightened(0.22), 6.0 if far else 8.0, true)
	# rows of tiny trees, fences and fields on the far hills give them scale
	if far:
		x = -4500.0
		while x < width + 4500.0:
			x += rng.randf_range(40.0, 220.0)
			var y := _hill_y(x, base, freq, amp, phase)
			match th.trees:
				"cactus":
					if rng.randf() < 0.35:
						draw_line(Vector2(x, y + 4), Vector2(x, y - 22), col.darkened(0.3), 6.0)
				"snowpine", "pine":
					for k in rng.randi_range(1, 3):
						var px := x + k * 14.0
						var py := _hill_y(px, base, freq, amp, phase) + 4.0
						draw_colored_polygon(PackedVector2Array([Vector2(px - 8, py), Vector2(px, py - 30), Vector2(px + 8, py)]), col.darkened(0.35))
				_:
					for k in rng.randi_range(1, 4):
						var px := x + k * 16.0
						var py := _hill_y(px, base, freq, amp, phase) + 2.0
						var r := rng.randf_range(9.0, 15.0)
						draw_line(Vector2(px, py + 4), Vector2(px, py - r), col.darkened(0.45), 3.0)
						draw_circle(Vector2(px, py - r - 4), r, col.darkened(0.28))
						draw_circle(Vector2(px + r * 0.3 * _light, py - r - 7), r * 0.6, col.darkened(0.12))
	else:
		# soft dapple of light patches
		x = -4500.0
		while x < width + 4500.0:
			x += rng.randf_range(120.0, 400.0)
			var y := _hill_y(x, base, freq, amp, phase)
			var pts := PackedVector2Array()
			for i in 16:
				var a := TAU * i / 16.0
				pts.append(Vector2(x + cos(a) * 60.0, y + 30.0 + sin(a) * 12.0))
			draw_colored_polygon(pts, Color(col.lightened(0.1), 0.35))


# --- trees and bushes (animated) -------------------------------------------------------------------

func _trees(rng: RandomNumberGenerator) -> void:
	var x := -2500.0
	var leaf: Array = th.leaf
	while x < width + 2500.0:
		var h := rng.randf_range(140.0, 250.0)
		var g: Color = (leaf[0] as Color).lerp(leaf[1], rng.randf())
		var sw := wind(x, t) * h * 0.06 + sin(t * 2.7 + x) * 2.0
		var r := rng.randf()
		match th.trees:
			"cactus":
				_cactus(rng, x, h * 0.8, g)
			"snowpine":
				_pine(x, h * 1.1, g, sw * 0.5, true)
			_:
				if r < 0.3:
					_pine(x, h, g, sw, false)
				else:
					_leafy(rng, x, h, sw)
		x += rng.randf_range(260.0, 560.0)


func _pine(x: float, h: float, g: Color, sw: float, snowy: bool) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x - 9, 2), Vector2(x + 9, 2), Vector2(x + 5, -60), Vector2(x - 5, -60)]), Color(0.36, 0.23, 0.13))
	for i in 4:
		var w := 86.0 - i * 18.0
		var y := -36.0 - i * h * 0.2
		var lean := sw * (0.25 + i * 0.3)
		var tip := Vector2(x + lean, y - h * 0.38)
		var pts := PackedVector2Array([Vector2(x - w + lean * 0.5, y), Vector2(x - w * 0.6 + lean * 0.6, y - 10), Vector2(x - w * 0.75 + lean * 0.6, y - 6), tip,
			Vector2(x + w * 0.75 + lean * 0.6, y - 6), Vector2(x + w * 0.6 + lean * 0.6, y - 10), Vector2(x + w + lean * 0.5, y)])
		var tier := g.darkened(0.08 * i)
		draw_colored_polygon(pts, tier.darkened(0.12))
		# lit half towards the sun
		var half := PackedVector2Array([tip, Vector2(x + w * 0.75 * _light + lean * 0.6, y - 6), Vector2(x + w * _light + lean * 0.5, y), Vector2(x + lean * 0.5, y)])
		draw_colored_polygon(half, tier.lightened(0.1))
		if snowy:
			var s := PackedVector2Array([tip, Vector2(x + w * 0.42 + lean * 0.7, y - h * 0.18), Vector2(x + w * 0.15 + lean * 0.7, y - h * 0.15),
				Vector2(x - w * 0.1 + lean * 0.7, y - h * 0.2), Vector2(x - w * 0.42 + lean * 0.7, y - h * 0.17)])
			draw_colored_polygon(s, Color(0.96, 0.98, 1.0))
			draw_line(Vector2(x - w + lean * 0.5, y), Vector2(x + w + lean * 0.5, y), Color(0.95, 0.97, 1.0), 5.0)


func _leafy(rng: RandomNumberGenerator, x: float, h: float, sw: float) -> void:
	var leaf: Array = th.leaf
	var bark := Color(0.42, 0.27, 0.15)
	var top := Vector2(x + sw * 0.4, -h)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 13, 2), Vector2(x + 13, 2), top + Vector2(7, 0), top + Vector2(-7, 0)]), bark)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 13 * -_light, 2), Vector2(x, 2), top, top + Vector2(7 * -_light, 0)]), bark.darkened(0.25))
	draw_line(Vector2(x, -h * 0.55), Vector2(x + 50 + sw * 0.6, -h * 0.85), bark, 7.0)
	draw_line(Vector2(x, -h * 0.65), Vector2(x - 45 + sw * 0.6, -h * 0.92), bark, 6.0)
	# foliage: clusters drawn back to front, each with a shadowed underside and a sunlit cap
	var n := 11
	var clusters := []
	for i in n:
		var a := rng.randf_range(PI * 1.05, PI * 1.95)
		var d := rng.randf_range(0.2, 1.0)
		var c := Vector2(x + cos(a) * 75.0 * d, -h - 10.0 + sin(a) * 60.0 * d + 40.0)
		clusters.append([c, rng.randf_range(30.0, 46.0), rng.randi() % leaf.size()])
	clusters.sort_custom(func(p, q): return p[0].y < q[0].y)
	for cl in clusters:
		var c: Vector2 = cl[0]
		var k := clampf((-c.y) / h, 0.3, 1.3)
		var cp := c + Vector2(sw * k, 0)
		var col: Color = leaf[cl[2]]
		draw_circle(cp + Vector2(-6 * _light, 8), cl[1], col.darkened(0.3))
	for cl in clusters:
		var c: Vector2 = cl[0]
		var k := clampf((-c.y) / h, 0.3, 1.3)
		var cp := c + Vector2(sw * k, 0)
		var col: Color = leaf[cl[2]]
		draw_circle(cp, cl[1] * 0.9, col)
		draw_circle(cp + Vector2(10 * _light, -10), cl[1] * 0.55, col.lightened(0.14))
	if th.fruit and int(x) % 3 == 0:
		for k in 5:
			var fp := Vector2(x + sw + cos(k * 1.7 + x) * 55.0, -h + sin(k * 2.3 + x) * 30.0)
			var fc := Color(0.9, 0.18, 0.18) if int(x) % 2 == 0 else Color(1, 0.75, 0.85)
			draw_circle(fp, 7, fc)
			draw_circle(fp + Vector2(-2, -2), 2.5, Color(1, 1, 1, 0.6))


func _cactus(rng: RandomNumberGenerator, x: float, h: float, g: Color) -> void:
	var w := 26.0
	_capsule(Vector2(x, 0), Vector2(x, -h), w, g)
	for side in [-1.0, 1.0]:
		if rng.randf() < 0.75:
			var y := -h * rng.randf_range(0.35, 0.6)
			var reach: float = side * rng.randf_range(42.0, 58.0)
			var up := rng.randf_range(50.0, 90.0)
			_capsule(Vector2(x, y), Vector2(x + reach, y), w * 0.7, g)
			_capsule(Vector2(x + reach, y), Vector2(x + reach, y - up), w * 0.7, g)
	if rng.randf() < 0.4:
		for k in 3:
			draw_circle(Vector2(x - 8 + k * 8, -h - w * 0.4), 6, Color(1, 0.45, 0.6))


func _capsule(a: Vector2, b: Vector2, w: float, g: Color) -> void:
	draw_line(a, b, g.darkened(0.3), w + 4)
	draw_circle(b, w * 0.5 + 2, g.darkened(0.3))
	draw_line(a, b, g, w)
	draw_circle(b, w * 0.5, g)
	var n := (b - a).orthogonal().normalized() * w * 0.22 * _light
	draw_line(a + n, b + n, g.lightened(0.18), w * 0.25)
	draw_line(a - n * 1.6, b - n * 1.6, g.darkened(0.15), 2.0)


func _bushes(rng: RandomNumberGenerator) -> void:
	var x := -2500.0
	var leaf: Array = th.leaf
	while x < width + 2500.0:
		var s := rng.randf_range(0.7, 1.3)
		var sw := wind(x, t) * 5.0 * s
		var br := 1.0 + sin(t * 1.7 + x) * 0.03
		match th.ground:
			"sand":
				# dry scrub and a sun-baked boulder
				draw_colored_polygon(_blobpts(Vector2(x + 50 * s, -14 * s), 30 * s, 20 * s), Color(0.72, 0.5, 0.36))
				draw_colored_polygon(_blobpts(Vector2(x + 44 * s + 6 * _light, -20 * s), 18 * s, 10 * s), Color(0.86, 0.64, 0.48))
				for k in 7:
					var a := PI + 0.25 + k * 0.42
					draw_line(Vector2(x, 0), Vector2(x, 0) + Vector2.from_angle(a) * 40.0 * s + Vector2(sw, 0), Color(0.55, 0.5, 0.3), 3.0)
			"snow":
				var g: Color = leaf[0]
				draw_circle(Vector2(x - 26 * s + sw * 0.5, -12), 28 * s, g.darkened(0.1))
				draw_circle(Vector2(x + 22 * s + sw * 0.5, -10), 26 * s, g)
				draw_colored_polygon(_blobpts(Vector2(x, -26 * s), 50 * s, 18 * s), Color(0.95, 0.97, 1.0))
				draw_colored_polygon(_blobpts(Vector2(x - 10, -32 * s), 30 * s, 9 * s), Color(1, 1, 1))
			_:
				var g: Color = (leaf[0] as Color).lerp(leaf[leaf.size() - 1], rng.randf())
				draw_circle(Vector2(x - 30 * s + sw * 0.5, -10), 30 * s * br, g.darkened(0.25))
				draw_circle(Vector2(x + 30 * s + sw * 0.5, -10), 28 * s * br, g.darkened(0.12))
				draw_circle(Vector2(x + sw, -24 * s), 36 * s * br, g)
				draw_circle(Vector2(x + sw + 12 * s * _light, -34 * s), 20 * s * br, g.lightened(0.14))
				if th.flowers:
					for i in 3:
						var fp := Vector2(x + rng.randf_range(-40, 40) * s + sw, -rng.randf_range(10, 50) * s)
						draw_circle(fp, 6, [Color(1, 0.4, 0.5), Color(1, 0.9, 0.3), Color(1, 1, 1)][i])
		x += rng.randf_range(300.0, 700.0)


func _blobpts(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 18:
		var a := PI + PI * i / 17.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	pts.append(c + Vector2(rx, ry * 0.4))
	pts.append(c + Vector2(-rx, ry * 0.4))
	return pts


# --- windmills, balloon, flocks --------------------------------------------------------------------

func _windmills(rng: RandomNumberGenerator) -> void:
	var x := rng.randf_range(-600.0, 400.0)
	var glow := bool(th.night)
	while x < width + 2500.0:
		var y := _hill_y(x, -170.0, 0.0021, 170.0, 1.3) + 10.0
		var h := 150.0
		var wall := Color(0.95, 0.93, 0.88).lerp(th.haze, 0.25)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 26, y), Vector2(x + 26, y), Vector2(x + 15, y - h), Vector2(x - 15, y - h)]), wall)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 4 * -_light, y), Vector2(x + 26 * -_light, y), Vector2(x + 15 * -_light, y - h), Vector2(x + 2 * -_light, y - h)]), wall.darkened(0.15))
		draw_rect(Rect2(x - 8, y - 34, 16, 34), Color(0.5, 0.32, 0.2))
		var win := Color(1.7, 1.4, 0.6) if glow else Color(0.35, 0.45, 0.6)
		draw_rect(Rect2(x - 6, y - 100, 12, 14), win)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 24, y - h), Vector2(x, y - h - 34), Vector2(x + 24, y - h)]), Color(0.75, 0.3, 0.25).lerp(th.haze, 0.2))
		var hub := Vector2(x, y - h - 6)
		var spin := t * 1.4 + x
		for i in 4:
			var d := Vector2.from_angle(spin + i * PI / 2.0)
			var n := d.orthogonal()
			draw_colored_polygon(PackedVector2Array([hub + d * 14 + n * 3, hub + d * 95 + n * 3, hub + d * 95 + n * 20, hub + d * 22 + n * 16]), Color(0.98, 0.97, 0.94, 0.95).lerp(th.haze, 0.2))
			draw_line(hub, hub + d * 98, Color(0.45, 0.3, 0.2), 4.0)
		draw_circle(hub, 7, Color(0.45, 0.3, 0.2))
		x += rng.randf_range(1800.0, 2800.0)


func _sky_life(rng: RandomNumberGenerator) -> void:
	var span := width + 6000.0
	if th.balloon:
		# hot-air balloon, drifting slowly and bobbing
		var bx := fmod(rng.randf() * span + t * 14.0, span) - 3000.0
		var bp := Vector2(bx, -820.0 + sin(t * 0.6) * 25.0)
		var cols := [Color(0.95, 0.35, 0.3), Color(1, 0.85, 0.3), Color(0.3, 0.6, 0.95)]
		var rr := 70.0
		draw_colored_polygon(PackedVector2Array([bp + Vector2(-rr * 0.75, rr * 0.5), bp + Vector2(rr * 0.75, rr * 0.5), bp + Vector2(rr * 0.22, rr * 1.05), bp + Vector2(-rr * 0.22, rr * 1.05)]), cols[0])
		for i in 3:
			var k := 1.0 - i * 0.33
			var e := PackedVector2Array()
			for j in 32:
				var a := TAU * j / 32.0
				e.append(bp + Vector2(cos(a) * rr * k, sin(a) * rr))
			draw_colored_polygon(e, cols[i])
		# shading on the side away from the sun
		var sh := PackedVector2Array()
		for j in 17:
			var a := -PI / 2 + PI * j / 16.0
			sh.append(bp + Vector2(cos(a) * rr * -_light, sin(a) * rr))
		for j in 17:
			var a := PI / 2 - PI * j / 16.0
			sh.append(bp + Vector2(cos(a) * rr * 0.45 * -_light, sin(a) * rr * 0.98))
		draw_colored_polygon(sh, Color(0.1, 0.05, 0.2, 0.22))
		draw_circle(bp + Vector2(rr * 0.35 * _light, -rr * 0.45), rr * 0.16, Color(1, 1, 1, 0.35))
		draw_line(bp + Vector2(-14, rr * 1.03), bp + Vector2(-14, rr * 1.5), Color(0.35, 0.25, 0.2), 2.0)
		draw_line(bp + Vector2(14, rr * 1.03), bp + Vector2(14, rr * 1.5), Color(0.35, 0.25, 0.2), 2.0)
		draw_rect(Rect2(bp + Vector2(-16, rr * 1.5), Vector2(32, 22)), Color(0.6, 0.4, 0.2))
		draw_rect(Rect2(bp + Vector2(-16, rr * 1.5), Vector2(32, 6)), Color(0.45, 0.28, 0.14))
	if th.flocks:
		for f in 3:
			var speed := rng.randf_range(50.0, 90.0)
			var fx := fmod(rng.randf() * span + t * speed, span) - 3000.0
			var fy := rng.randf_range(-1150.0, -700.0) + sin(t * 0.5 + f) * 30.0
			for b in 5:
				var p := Vector2(fx - absf(b - 2) * 40.0 - b * 6.0, fy + absf(b - 2) * 22.0 + (b - 2) * 6.0)
				var flap := sin(t * 9.0 + b * 1.3) * 9.0
				draw_polyline(PackedVector2Array([p + Vector2(-14, -flap), p, p + Vector2(14, -flap)]), Color(0.2, 0.22, 0.32, 0.8), 3.5, true)
	if th.night:
		# bats flitting about
		for f in 4:
			var fx := fmod(rng.randf() * span + t * 70.0, span) - 3000.0
			var p := Vector2(fx + sin(t * 3.0 + f) * 60.0, -900.0 + f * 80.0 + sin(t * 5.0 + f * 2.0) * 40.0)
			var flap := sin(t * 16.0 + f) * 10.0
			var bat := Color(0.08, 0.08, 0.12)
			draw_polyline(PackedVector2Array([p + Vector2(-24, -2 - flap), p + Vector2(-16, 2), p + Vector2(-10, -6 - flap * 0.6), p, p + Vector2(10, -6 - flap * 0.6), p + Vector2(16, 2), p + Vector2(24, -2 - flap)]), bat, 6.0, true)
			draw_circle(p, 5, Color(0.08, 0.08, 0.12))
