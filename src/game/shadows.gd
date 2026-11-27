extends Node2D
## Soft contact shadows on the ground under every body: sells the depth (2.5D look).

var level: Node


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	for group in ["physics_items", "birds"]:
		for b in get_tree().get_nodes_in_group(group):
			if not is_instance_valid(b) or b.is_queued_for_deletion():
				continue
			var p: Vector2 = b.global_position
			var h := -p.y
			if h < -20.0 or h > 1400.0:
				continue
			var w: float
			if "size" in b:
				var sz: Vector2 = b.size
				w = absf(sz.x * cos(b.rotation)) + absf(sz.y * sin(b.rotation))
			else:
				w = b.radius * 2.0
			var k := 1.0 / (1.0 + h / 500.0)
			var a := 0.28 / (1.0 + h / 220.0)
			var pts := PackedVector2Array()
			for i in 20:
				var ang := TAU * i / 20.0
				pts.append(Vector2(p.x + cos(ang) * w * 0.55 * k + 8.0, 6.0 + sin(ang) * 9.0 * k))
			draw_colored_polygon(pts, Color(0.1, 0.2, 0.05, a))
