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


func _tip(base: Vector2, amount: float) -> Vector2:
	# prongs quiver after the band snaps
	var w: float = level.sling_wobble
	return base + Vector2(sin(level._t * 46.0) * w * w * 9.0 * amount, cos(level._t * 39.0) * w * w * 3.0)


func _band_end(b: Node) -> Vector2:
	var p: Vector2 = b.position
	var a: float = (p - level.anchor).angle() if p.distance_to(level.anchor) > 5 else PI
	return p - Vector2(b.radius * 0.85, 0).rotated(a)


func _band(from: Vector2, to: Vector2, base_w: float) -> void:
	# rubber gets thinner the further it stretches
	var stretch := clampf((from.distance_to(to) - 40.0) / 220.0, 0.0, 1.0)
	var w := lerpf(base_w, base_w * 0.5, stretch)
	draw_line(from, to, BAND.darkened(0.3), w + 3.0)
	draw_line(from, to, BAND, w)
	draw_line(from, to, BAND.lightened(0.25 + 0.25 * stretch), maxf(1.5, w * 0.25))


func _draw() -> void:
	var b = level.sling_bird()
	var back_tip := _tip(BACK_TIP, 0.8)
	var front_tip := _tip(FRONT_TIP, 1.0)
	# where the bands meet: the bird on the sling, or the springy empty pouch
	var end: Vector2 = _band_end(b) if b else level.anchor + level.pouch + Vector2(-6, 2)
	if not front:
		# trunk
		draw_colored_polygon(PackedVector2Array([Vector2(-20, 4), Vector2(20, 4), Vector2(13, FORK.y), Vector2(-13, FORK.y)]), WOOD_DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(-15, 2), Vector2(15, 2), Vector2(9, FORK.y), Vector2(-9, FORK.y)]), WOOD)
		draw_line(Vector2(-6, 0), Vector2(-4, FORK.y), WOOD.lightened(0.2), 4.0)
		_branch(FORK + Vector2(-4, 4), back_tip, 18.0, WOOD.darkened(0.12))
		_band(back_tip + Vector2(0, 6), end, 11.0)
		# leather pouch
		var pr: float = b.radius * 0.6 if b else 15.0
		draw_circle(end, pr + 3.0, BAND.darkened(0.45))
		draw_circle(end, pr, BAND.darkened(0.2))
		draw_circle(end + Vector2(-pr * 0.3, -pr * 0.3), pr * 0.3, BAND.lightened(0.2))
		# leather wrap on the fork
		draw_rect(Rect2(FORK + Vector2(-14, -4), Vector2(28, 16)), Color(0.4, 0.22, 0.1))
	else:
		_branch(FORK + Vector2(4, 4), front_tip, 20.0, WOOD)
		_band(front_tip + Vector2(0, 6), end, 12.0)
		draw_rect(Rect2(front_tip + Vector2(-12, 2), Vector2(24, 10)), Color(0.4, 0.22, 0.1))
