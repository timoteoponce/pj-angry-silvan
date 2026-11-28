extends Node2D
## Comic-book impact flash: a spiky starburst with speed lines that pops and fades in a blink.

var size := 60.0
var color := Color(1, 0.92, 0.55)
var dur := 0.24
var t := 0.0
var _rot := randf() * TAU


func _process(dt: float) -> void:
	t += dt / dur
	if t >= 1.0:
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
	var grow := 0.55 + 0.6 * sqrt(t)
	var a := 1.0 - t * t
	var r := size * grow
	for i in 10:
		var d := Vector2.from_angle(_rot + 0.3 + i * TAU / 10.0)
		draw_line(d * r * (0.9 + t * 0.4), d * r * (1.35 + t * 0.6), Color(1, 1, 1, a * 0.9), 4.0 * (1.0 - t) + 1.0)
	draw_colored_polygon(_star(r, r * 0.5, 9), Color(color, a))
	draw_colored_polygon(_star(r * 0.62, r * 0.32, 9), Color(1, 1, 1, a))
