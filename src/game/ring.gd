extends Node2D
## Expanding shockwave ring.

var radius := 300.0
var color := Color.WHITE
var t := 0.0


func _process(dt: float) -> void:
	t += dt * 2.2
	if t >= 1.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var c := color
	c.a = 1.0 - t
	draw_arc(Vector2.ZERO, radius * (0.2 + 0.8 * t), 0, TAU, 48, c, 14.0 * (1.0 - t) + 2.0, true)
	draw_arc(Vector2.ZERO, radius * (0.1 + 0.6 * t), 0, TAU, 48, Color(c, c.a * 0.5), 6.0, true)
