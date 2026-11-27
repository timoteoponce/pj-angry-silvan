extends Control
## Screen-space sky: gradient, rotating sun rays and drifting clouds (used by levels and menus).

var t := 0.0
var _clouds := []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 8:
		_clouds.append([rng.randf(), rng.randf_range(0.05, 0.5), rng.randf_range(0.6, 1.3), rng.randf_range(6.0, 16.0)])


func _process(dt: float) -> void:
	t += dt
	position = Vector2.ZERO
	size = get_viewport_rect().size
	queue_redraw()


func _draw() -> void:
	var s := size
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
		PackedColorArray([Color(0.26, 0.55, 0.93), Color(0.33, 0.62, 0.95), Color(0.85, 0.95, 1.0), Color(0.8, 0.93, 1.0)]))
	var sun := Vector2(s.x * 0.8, s.y * 0.17)
	for i in 12:
		var a := t * 0.08 + TAU * i / 12.0
		var d1 := Vector2(cos(a - 0.09), sin(a - 0.09))
		var d2 := Vector2(cos(a + 0.09), sin(a + 0.09))
		draw_colored_polygon(PackedVector2Array([sun + d1 * 80, sun + d1 * 330, sun + d2 * 330, sun + d2 * 80]), Color(1, 1, 0.85, 0.12))
	for i in 4:
		draw_circle(sun, 130 - i * 22, Color(1, 0.96, 0.65, 0.14 + i * 0.08))
	draw_circle(sun, 68, Color(1, 0.9, 0.4))
	draw_circle(sun + Vector2(-18, -18), 28, Color(1, 0.97, 0.7))
	for c in _clouds:
		var x := fmod(c[0] * (s.x + 600) + t * c[3], s.x + 600) - 300
		var p := Vector2(x, c[1] * s.y)
		var k: float = c[2]
		var shade := Color(0.86, 0.91, 0.98)
		for j in 5:
			var off := Vector2((j - 2) * 46 * k, -(36 - absf(j - 2) * 14) * k)
			draw_circle(p + off + Vector2(0, 8 * k), 44 * k - absf(j - 2) * 6 * k, shade)
		for j in 5:
			var off := Vector2((j - 2) * 46 * k, -(36 - absf(j - 2) * 14) * k)
			draw_circle(p + off, 44 * k - absf(j - 2) * 6 * k, Color.WHITE)
