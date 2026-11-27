extends StaticBody2D
## Static ground or rock plateau.

var rect := Rect2()
var style := "ground"


func setup(r: Rect2, s: String) -> void:
	rect = r
	style = s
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
	if style == "ground":
		draw_rect(r, Color(0.55, 0.36, 0.2))
		draw_rect(Rect2(r.position.x, r.position.y + 26, r.size.x, 14), Color(0.45, 0.28, 0.15))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 28)), Color(0.36, 0.72, 0.26))
		var x := r.position.x
		while x < r.end.x:
			draw_line(Vector2(x, r.position.y + 4), Vector2(x + 6, r.position.y - 10), Color(0.3, 0.62, 0.2), 4.0)
			x += 22.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 160:
			draw_circle(Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y + 50, r.position.y + 400)), rng.randf_range(3, 9), Color(0.47, 0.3, 0.17))
	else:
		var pts := PackedVector2Array([
			r.position + Vector2(-10, 30), r.position + Vector2(18, 0), Vector2(r.end.x - 18, r.position.y),
			Vector2(r.end.x + 10, r.position.y + 30), r.end + Vector2(25, 0), Vector2(r.position.x - 25, r.end.y)])
		draw_colored_polygon(pts, Color(0.5, 0.48, 0.5))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, Color(0.28, 0.26, 0.3), 4.0, true)
		draw_rect(Rect2(r.position + Vector2(10, -4), Vector2(r.size.x - 20, 18)), Color(0.36, 0.72, 0.26))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(rect.position.x)
		for i in int(rect.size.x * rect.size.y / 3000.0) + 3:
			draw_circle(Vector2(rng.randf_range(r.position.x + 20, r.end.x - 20), rng.randf_range(r.position.y + 30, r.end.y - 10)), rng.randf_range(4, 12), Color(0.42, 0.4, 0.43))
