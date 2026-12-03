extends Control
## Soft dark edges around the screen: draws the eye to the middle and gives a filmic look.

var strength := 0.3


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var s := size
	var e := Color(0, 0, 0.04, strength)
	var c := Color(0, 0, 0.04, 0.0)
	var ix := s.x * 0.22
	var iy := s.y * 0.26
	var o := [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
	var i := [Vector2(ix, iy), Vector2(s.x - ix, iy), Vector2(s.x - ix, s.y - iy), Vector2(ix, s.y - iy)]
	for k in 4:
		var n := (k + 1) % 4
		draw_polygon(PackedVector2Array([o[k], o[n], i[n], i[k]]), PackedColorArray([e, e, c, c]))
