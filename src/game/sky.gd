extends Control
## Screen-space sky (levels and menus): a three-stop gradient, the sun (or the moon and stars at
## night) with a soft glow and slow rays, thin high streaks and drifting, shaded cumulus clouds.

const Themes = preload("res://src/game/themes.gd")

var theme_name := Themes.DEFAULT
var t := 0.0
var _th: Dictionary
var _clouds := []
var _stars := []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_th = Themes.get_theme(theme_name)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 9:
		var puffs := []
		for j in rng.randi_range(5, 8):
			puffs.append([rng.randf_range(-1.0, 1.0), rng.randf_range(-0.5, 0.2), rng.randf_range(0.5, 1.0)])
		_clouds.append({"x": rng.randf(), "y": rng.randf_range(0.04, 0.48), "k": rng.randf_range(0.6, 1.3),
			"v": rng.randf_range(5.0, 15.0), "puffs": puffs})
	for i in 160:
		_stars.append(Vector3(rng.randf(), rng.randf() * 0.7, rng.randf()))


func _process(dt: float) -> void:
	t += dt
	position = Vector2.ZERO
	size = get_viewport_rect().size
	queue_redraw()


func _draw() -> void:
	var s := size
	var sky: Array = _th.sky
	var mid := s.y * 0.55
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, mid), Vector2(0, mid)]),
		PackedColorArray([sky[0], sky[0], sky[1], sky[1]]))
	draw_polygon(PackedVector2Array([Vector2(0, mid), Vector2(s.x, mid), s, Vector2(0, s.y)]),
		PackedColorArray([sky[1], sky[1], sky[2], sky[2]]))
	var sp: Vector2 = _th.sun_pos
	var sun := Vector2(s.x * sp.x, s.y * sp.y)
	var sr: float = _th.sun_r
	var sc: Color = _th.sun
	if _th.night:
		for st in _stars:
			var tw := 0.55 + 0.45 * sin(t * (1.5 + st.z * 3.0) + st.z * 40.0)
			var p := Vector2(st.x * s.x, st.y * s.y)
			draw_circle(p, 1.2 + st.z * 1.8, Color(1, 1, 0.92, tw * (0.4 + 0.6 * st.z)))
			if st.z > 0.93:
				draw_line(p + Vector2(-6, 0) * tw, p + Vector2(6, 0) * tw, Color(1, 1, 1, tw * 0.6), 1.5)
				draw_line(p + Vector2(0, -6) * tw, p + Vector2(0, 6) * tw, Color(1, 1, 1, tw * 0.6), 1.5)
		# shooting star every few seconds
		var ph := fmod(t, 7.0)
		if ph < 0.8:
			var a := Vector2(s.x * 0.15 + ph * s.x * 0.35, s.y * 0.08 + ph * s.y * 0.12)
			draw_line(a, a - Vector2(140, 48), Color(1, 1, 1, 0.0), 1.0)
			for i in 8:
				var f := i / 8.0
				draw_line(a - Vector2(140, 48) * f, a - Vector2(140, 48) * (f + 0.125), Color(1, 1, 0.9, (1.0 - f) * (1.0 - ph / 0.8)), 3.0 - f * 2.0)
		for i in 5:
			draw_circle(sun, sr * (3.2 - i * 0.45), Color(0.7, 0.8, 1.0, 0.035 + i * 0.015))
		draw_circle(sun, sr, sc)
		for c in [[Vector2(-0.3, -0.2), 0.22], [Vector2(0.25, 0.15), 0.16], [Vector2(-0.1, 0.4), 0.12], [Vector2(0.35, -0.35), 0.09]]:
			draw_circle(sun + c[0] * sr, sr * c[1], sc.darkened(0.12))
		draw_arc(sun, sr, 0, TAU, 48, Color(1, 1, 1, 0.5), 2.0, true)
	else:
		for i in 12:
			var a := t * 0.06 + TAU * i / 12.0
			var d1 := Vector2.from_angle(a - 0.08)
			var d2 := Vector2.from_angle(a + 0.08)
			draw_polygon(PackedVector2Array([sun + d1 * sr * 1.2, sun + d1 * sr * 5.5, sun + d2 * sr * 5.5, sun + d2 * sr * 1.2]),
				PackedColorArray([Color(sc, 0.14), Color(sc, 0.0), Color(sc, 0.0), Color(sc, 0.14)]))
		for i in 6:
			draw_circle(sun, sr * (3.0 - i * 0.33), Color(sc, 0.05 + i * 0.03))
		draw_circle(sun, sr, sc.lightened(0.2))
		draw_circle(sun, sr * 0.8, Color(1, 1, 0.95, 0.6))
	# thin high-altitude streaks near the horizon
	for i in 4:
		var y := s.y * (0.5 + i * 0.07)
		var x := fmod(i * 523.0 + t * (3.0 + i), s.x + 1200.0) - 600.0
		var w := 500.0 + i * 140.0
		var c := Color(_th.cloud, 0.18 - i * 0.03)
		draw_colored_polygon(_lens(Vector2(x, y), w, 7.0 - i), c)
		draw_colored_polygon(_lens(Vector2(x + w * 0.9, y + 14), w * 0.6, 5.0), c)
	for cl in _clouds:
		var k: float = cl.k
		var x := fmod(cl.x * (s.x + 700) + t * cl.v, s.x + 700) - 350
		var p := Vector2(x, cl.y * s.y)
		var lit: Color = _th.cloud
		var shade: Color = _th.cloud_shade
		var far: float = 1.0 - cl.y  # higher clouds are smaller and paler
		for pf in cl.puffs:
			draw_circle(p + Vector2(pf[0] * 90, pf[1] * 50 + 14) * k, 40 * k * pf[2] + 8 * k, shade)
		for pf in cl.puffs:
			draw_circle(p + Vector2(pf[0] * 90, pf[1] * 50) * k, 40 * k * pf[2], lit.lerp(shade, 0.15 * far))
		for pf in cl.puffs:
			if pf[1] < -0.1:
				draw_circle(p + Vector2(pf[0] * 90 - 8, pf[1] * 50 - 10) * k, 22 * k * pf[2], Color(1, 1, 1, 0.35 if not _th.night else 0.08))


func _lens(c: Vector2, w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * w * 0.5, sin(a) * h))
	return pts
