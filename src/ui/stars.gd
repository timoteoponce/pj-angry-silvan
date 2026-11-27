extends Control
## Row of 3 stars (filled = earned). Optionally pops them in one by one.

const Art = preload("res://src/game/art.gd")

var earned := 0
var shown := 3
var star_size := 50.0


func _init(e := 0, size_px := 50.0) -> void:
	earned = e
	star_size = size_px
	custom_minimum_size = Vector2(size_px * 3.4, size_px * 1.15)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func reveal(count: int) -> void:
	shown = 0
	earned = count
	for i in 3:
		await get_tree().create_timer(0.35).timeout
		shown = i + 1
		if i < count:
			Sfx.play("star", 0.0)
		queue_redraw()


func _draw() -> void:
	var w := size.x / 3.0
	for i in 3:
		var c := Vector2(w * (i + 0.5), size.y / 2 + (0.0 if i == 1 else star_size * 0.08))
		var r := star_size * (0.55 if i == 1 else 0.48)
		var on := i < earned and i < shown
		var pts := Art.star_points(c, r, r * 0.45)
		draw_colored_polygon(pts, Color(1, 0.82, 0.15) if on else Color(0.2, 0.18, 0.3, 0.75))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, Color(0.45, 0.25, 0.05) if on else Color(0.55, 0.5, 0.7), 3.0, true)
