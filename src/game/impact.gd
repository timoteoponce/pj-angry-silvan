extends Node2D
## Comic-book impact flash: a spiky starburst with speed lines that pops and fades in a blink,
## optionally with a big tilted sound word (POP!, WHAM!, KABOOM!) that lingers a little longer.

var size := 60.0
var color := Color(1, 0.92, 0.55)
var dur := 0.24
var word := ""
var t := 0.0
var _wt := 0.0
var _rot := randf() * TAU
var _tilt := randf_range(-0.25, 0.25)

const WORD_DUR := 0.8


func _process(dt: float) -> void:
	t += dt / dur
	_wt += dt / WORD_DUR
	if t >= 1.0 and (word == "" or _wt >= 1.0):
		queue_free()
		return
	queue_redraw()


func _star(r_out: float, r_in: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var r := r_out if i % 2 == 0 else r_in
		var wob := 1.0 + 0.18 * sin(i * 2.3 + _rot * 5.0)
		pts.append(Vector2.from_angle(_rot + i * PI / n) * r * wob)
	return pts


func _draw() -> void:
	if t < 1.0:
		var grow := 0.55 + 0.6 * sqrt(t)
		var a := 1.0 - t * t
		var r := size * grow
		for i in 10:
			var d := Vector2.from_angle(_rot + 0.3 + i * TAU / 10.0)
			draw_line(d * r * (0.9 + t * 0.4), d * r * (1.35 + t * 0.6), Color(1, 1, 1, a * 0.9), 4.0 * (1.0 - t) + 1.0)
		draw_colored_polygon(_star(r, r * 0.5, 9), Color(color, a))
		draw_colored_polygon(_star(r * 0.62, r * 0.32, 9), Color(1.3, 1.3, 1.3, a))
	if word != "" and _wt < 1.0:
		# pops in with an overshoot, floats up a touch, then fades
		var k := _wt
		var sc := 1.0 + 0.5 * exp(-k * 14.0) * cos(k * 30.0) if k > 0.0 else 0.4
		var fs := int(clampf(size * 0.55, 28.0, 80.0))
		var font := ThemeDB.fallback_font
		var a := 1.0 - smoothstep(0.65, 1.0, k)
		draw_set_transform(Vector2(0, -size * 0.6 - k * 30.0), _tilt, Vector2(sc, sc))
		var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(-w / 2.0, fs * 0.35)
		draw_string_outline(font, p, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.3), Color(0.15, 0.05, 0.1, a))
		draw_string(font, p, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color.lightened(0.3), a))
		draw_string(font, p + Vector2(0, -fs * 0.08), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a * 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
