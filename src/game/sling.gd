extends Node2D
## The slingshot: drawn in two layers (back prong behind the bird, front prong and band in front).

const WOOD := Color(0.55, 0.33, 0.15)
const WOOD_DARK := Color(0.36, 0.2, 0.08)
const BAND := Color(0.32, 0.12, 0.05)
const FORK := Vector2(0, -122)
const BACK_TIP := Vector2(-28, -214)
const FRONT_TIP := Vector2(30, -207)

var front := false
var level: Node


func _process(_dt: float) -> void:
	queue_redraw()


func _branch(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	draw_line(a, b, WOOD_DARK, w + 6.0)
	draw_line(a, b, col, w)
	var side := (b - a).normalized().orthogonal() * w * 0.22
	draw_line(a + side, b + side, col.lightened(0.25), w * 0.25)
	draw_circle(b, w * 0.5 + 3.0, WOOD_DARK)
	draw_circle(b, w * 0.5, col)
	draw_circle(b + Vector2(-2, -2), w * 0.22, col.lightened(0.3))


func _band_end(b: Node) -> Vector2:
	var p: Vector2 = b.position
	var a: float = (p - level.anchor).angle() if p.distance_to(level.anchor) > 5 else PI
	return p - Vector2(b.radius * 0.85, 0).rotated(a)


func _draw() -> void:
	var b = level.sling_bird()
	if not front:
		# trunk
		draw_colored_polygon(PackedVector2Array([Vector2(-20, 4), Vector2(20, 4), Vector2(13, FORK.y), Vector2(-13, FORK.y)]), WOOD_DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(-15, 2), Vector2(15, 2), Vector2(9, FORK.y), Vector2(-9, FORK.y)]), WOOD)
		draw_line(Vector2(-6, 0), Vector2(-4, FORK.y), WOOD.lightened(0.2), 4.0)
		_branch(FORK + Vector2(-4, 4), BACK_TIP, 18.0, WOOD.darkened(0.12))
		if b:
			var e := _band_end(b)
			draw_line(BACK_TIP + Vector2(0, 6), e, BAND, 10.0)
			draw_circle(e, b.radius * 0.6, BAND.darkened(0.25))
		# leather wrap on the fork
		draw_rect(Rect2(FORK + Vector2(-14, -4), Vector2(28, 16)), Color(0.4, 0.22, 0.1))
	else:
		_branch(FORK + Vector2(4, 4), FRONT_TIP, 20.0, WOOD)
		if b:
			draw_line(FRONT_TIP + Vector2(0, 6), _band_end(b), BAND, 11.0)
		else:
			draw_line(BACK_TIP + Vector2(0, 6), FRONT_TIP + Vector2(0, 6), BAND, 7.0)
		draw_rect(Rect2(FRONT_TIP + Vector2(-12, 2), Vector2(24, 10)), Color(0.4, 0.22, 0.1))
