extends RefCounted
## Procedural drawings of the characters, used by the game, the HUD and the menus.
## All functions draw on a CanvasItem `ci` around centre `c`, facing right.

enum { SILVAN, ULISES, EMILIA }

const NAMES := ["Silvan", "Ulises", "Emilia"]
const TAGLINES := [
	"The baby bird. Small, fluffy and ANGRY.",
	"The funny one. Loudest laugh in the forest.",
	"The smart one. A wizard with a spellbook.",
]
const POWERS := [
	"TANTRUM DASH: tap mid-air to rocket forward",
	"HA-HA BLAST: tap to laugh so loud things fly",
	"TRIPLE SPELL: tap to split into three",
]
const COLORS := [Color(0.93, 0.35, 0.2), Color(0.18, 0.62, 0.92), Color(0.58, 0.36, 0.88)]

const OUTLINE := Color(0.12, 0.08, 0.1)


static func ellipse(c: Vector2, rx: float, ry: float, rot := 0.0, n := 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


static func blob(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline := OUTLINE, w := 3.0) -> void:
	ci.draw_colored_polygon(pts, fill)
	if w > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, outline, w, true)


static var blink := false  # set by the caller before drawing a character


## Shaded round body: dark rim, main colour, glossy highlight, outline. Gives the cartoon a 3D feel.
static func body(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	ci.draw_colored_polygon(ellipse(c, rx, ry, rot, 36), col.darkened(0.3))
	ci.draw_colored_polygon(ellipse(c + Vector2(-rx * 0.06, -ry * 0.08), rx * 0.92, ry * 0.9, rot, 36), col)
	ci.draw_colored_polygon(ellipse(c + Vector2(-rx * 0.1, -ry * 0.16), rx * 0.7, ry * 0.62, rot, 30), col.lightened(0.1))
	ci.draw_colored_polygon(ellipse(c + Vector2(-rx * 0.36, -ry * 0.46), rx * 0.3, ry * 0.16, -0.55, 20), Color(1, 1, 1, 0.45))
	var o := ellipse(c, rx, ry, rot, 36)
	o.append(o[0])
	ci.draw_polyline(o, OUTLINE, maxf(2.5, rx * 0.075), true)


static func eye(ci: CanvasItem, p: Vector2, r: float, look: Vector2) -> void:
	if blink:
		ci.draw_circle(p, r, Color(0, 0, 0, 0.15))
		ci.draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), OUTLINE, maxf(2.0, r * 0.28))
		return
	ci.draw_circle(p, r, Color.WHITE)
	ci.draw_arc(p, r, 0, TAU, 20, OUTLINE, maxf(1.5, r * 0.15), true)
	ci.draw_circle(p + look * r * 0.35, r * 0.5, OUTLINE)
	ci.draw_circle(p + look * r * 0.35 + Vector2(-r * 0.15, -r * 0.18), r * 0.15, Color.WHITE)


static func star_points(c: Vector2, r_out: float, r_in: float, rot := -PI / 2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var r := r_out if i % 2 == 0 else r_in
		var a := rot + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## Draw one of the birds. `mood`: 0 normal, 1 action (power used / flying), 2 hurt/dizzy.
static func bird(ci: CanvasItem, kind: int, c: Vector2, r: float, mood := 0, look := Vector2(1, 0)) -> void:
	match kind:
		SILVAN:
			_silvan(ci, c, r, mood, look)
		ULISES:
			_ulises(ci, c, r, mood, look)
		_:
			_emilia(ci, c, r, mood, look)


static func _tail(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for i in 3:
		var a := PI + (i - 1) * 0.35
		var tip := c + Vector2(cos(a), sin(a)) * r * 1.35
		var pts := PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.12), tip, c + Vector2(-r * 0.7, r * 0.18)])
		blob(ci, pts, col.darkened(0.25), OUTLINE, 2.0)


static func _silvan(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[SILVAN]
	_tail(ci, c, r * 0.9, col)
	# tiny feet
	ci.draw_line(c + Vector2(-r * 0.2, r * 0.85), c + Vector2(-r * 0.25, r * 1.1), Color(1, 0.7, 0.1), r * 0.12)
	ci.draw_line(c + Vector2(r * 0.2, r * 0.85), c + Vector2(r * 0.25, r * 1.1), Color(1, 0.7, 0.1), r * 0.12)
	body(ci, c, r, r * 0.96, col)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.18, r * 0.42), r * 0.6, r * 0.45), Color(1, 0.9, 0.77))
	# fluffy down tufts
	for i in 3:
		var p := c + Vector2(-r * 0.15 + i * r * 0.18, -r * 0.92)
		ci.draw_arc(p, r * 0.2, PI * 1.1, PI * 1.9, 8, col.darkened(0.3), 2.5, true)
	# eggshell cap (he only just hatched!)
	var shell := PackedVector2Array()
	var n := 9
	for i in n + 1:
		var a := PI + PI * i / n
		var rr := r * 0.78
		shell.append(c + Vector2(cos(a) * rr, sin(a) * rr * 0.7) + Vector2(0, -r * 0.45))
	var zig := PackedVector2Array()
	for i in range(1, n):
		var x := lerpf(r * 0.78, -r * 0.78, float(i) / n)
		zig.append(c + Vector2(x, -r * 0.45 + (r * 0.16 if i % 2 == 1 else r * 0.03)))
	shell.append_array(zig)
	blob(ci, shell, Color(0.99, 0.97, 0.9), Color(0.7, 0.65, 0.55), 2.5)
	ci.draw_circle(c + Vector2(-r * 0.25, -r * 0.85), r * 0.07, Color(0.85, 0.8, 0.7))
	# eyes + furious eyebrows
	var e1 := c + Vector2(r * 0.22, -r * 0.12)
	var e2 := c + Vector2(r * 0.62, -r * 0.1)
	eye(ci, e1, r * 0.24, look)
	eye(ci, e2, r * 0.21, look)
	var bw := r * 0.17
	ci.draw_line(c + Vector2(-r * 0.05, -r * 0.48), c + Vector2(r * 0.42, -r * 0.27), OUTLINE, bw)
	ci.draw_line(c + Vector2(r * 0.88, -r * 0.46), c + Vector2(r * 0.5, -r * 0.28), OUTLINE, bw)
	# beak
	var beak_open := r * (0.22 if mood == 1 else 0.06)
	blob(ci, PackedVector2Array([c + Vector2(r * 0.7, r * 0.1), c + Vector2(r * 1.2, r * 0.18), c + Vector2(r * 0.7, r * 0.3)]), Color(1, 0.78, 0.15), OUTLINE, 2.0)
	if mood == 1:
		blob(ci, PackedVector2Array([c + Vector2(r * 0.7, r * 0.3), c + Vector2(r * 1.1, r * 0.3 + beak_open), c + Vector2(r * 0.7, r * 0.42)]), Color(1, 0.7, 0.1), OUTLINE, 2.0)
	if mood == 2:
		_dizzy(ci, c, r)


static func _ulises(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[ULISES]
	_tail(ci, c, r, col)
	# spiky crest
	for i in 4:
		var base := c + Vector2(-r * 0.3 + i * r * 0.2, -r * 0.85)
		var tip := base + Vector2(-r * 0.15 + i * r * 0.05, -r * (0.45 + 0.1 * (i % 2)))
		blob(ci, PackedVector2Array([base + Vector2(-r * 0.12, 0), tip, base + Vector2(r * 0.12, 0)]), col.darkened(0.15), OUTLINE, 2.0)
	body(ci, c, r * 1.05, r, col)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.1, r * 0.45), r * 0.7, r * 0.42), Color(0.85, 0.95, 1.0))
	# cheeky raised eyebrows and happy squint eyes
	var e1 := c + Vector2(r * 0.15, -r * 0.3)
	var e2 := c + Vector2(r * 0.55, -r * 0.28)
	if mood == 1:
		ci.draw_arc(e1, r * 0.17, PI * 1.15, PI * 1.85, 10, OUTLINE, r * 0.1, true)
		ci.draw_arc(e2, r * 0.15, PI * 1.15, PI * 1.85, 10, OUTLINE, r * 0.1, true)
	else:
		eye(ci, e1, r * 0.2, look)
		eye(ci, e2, r * 0.18, look)
	ci.draw_arc(e1 + Vector2(0, -r * 0.18), r * 0.2, PI * 1.2, PI * 1.8, 8, OUTLINE, r * 0.08, true)
	ci.draw_arc(e2 + Vector2(0, -r * 0.18), r * 0.18, PI * 1.2, PI * 1.8, 8, OUTLINE, r * 0.08, true)
	# huge open laughing beak
	var open := r * (0.55 if mood == 1 else 0.32)
	var top := PackedVector2Array([c + Vector2(r * 0.45, -r * 0.02), c + Vector2(r * 1.45, r * 0.1), c + Vector2(r * 0.5, r * 0.22)])
	var mouth := PackedVector2Array([c + Vector2(r * 0.5, r * 0.18), c + Vector2(r * 1.25, r * 0.2 + open * 0.3), c + Vector2(r * 0.55, r * 0.2 + open)])
	blob(ci, mouth, Color(0.75, 0.1, 0.2), OUTLINE, 2.0)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.72, r * 0.25 + open * 0.55), r * 0.13, r * 0.07), Color(1, 0.45, 0.5))
	blob(ci, PackedVector2Array([c + Vector2(r * 0.55, r * 0.2 + open), c + Vector2(r * 1.2, r * 0.22 + open * 0.35), c + Vector2(r * 0.6, r * 0.32 + open)]), Color(1, 0.6, 0.1), OUTLINE, 2.0)
	blob(ci, top, Color(1, 0.65, 0.12), OUTLINE, 2.5)
	if mood == 2:
		_dizzy(ci, c, r)


static func _emilia(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[EMILIA]
	_tail(ci, c, r * 0.95, col)
	body(ci, c, r, r * 0.98, col)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.15, r * 0.45), r * 0.58, r * 0.42), Color(0.93, 0.86, 1.0))
	# eyes behind round glasses
	var e1 := c + Vector2(r * 0.18, -r * 0.1)
	var e2 := c + Vector2(r * 0.6, -r * 0.08)
	eye(ci, e1, r * 0.17, look)
	eye(ci, e2, r * 0.15, look)
	ci.draw_arc(e1, r * 0.26, 0, TAU, 20, Color(0.95, 0.75, 0.2), r * 0.07, true)
	ci.draw_arc(e2, r * 0.24, 0, TAU, 20, Color(0.95, 0.75, 0.2), r * 0.07, true)
	ci.draw_line(e1 + Vector2(r * 0.26, 0), e2 - Vector2(r * 0.24, 0), Color(0.95, 0.75, 0.2), r * 0.06)
	# small clever smile beak
	blob(ci, PackedVector2Array([c + Vector2(r * 0.72, r * 0.15), c + Vector2(r * 1.15, r * 0.25), c + Vector2(r * 0.72, r * 0.36)]), Color(1, 0.72, 0.2), OUTLINE, 2.0)
	# wizard hat, slightly tilted, with stars
	var brim_c := c + Vector2(-r * 0.05, -r * 0.72)
	blob(ci, ellipse(brim_c, r * 0.85, r * 0.17, -0.12), Color(0.16, 0.14, 0.45), OUTLINE, 2.5)
	var tip := c + Vector2(-r * 0.55, -r * 2.0)
	var cone := PackedVector2Array([brim_c + Vector2(-r * 0.55, 0.06 * r), tip + Vector2(r * 0.1, r * 0.3), tip, brim_c + Vector2(r * 0.5, -r * 0.1)])
	blob(ci, cone, Color(0.2, 0.18, 0.55), OUTLINE, 2.5)
	ci.draw_colored_polygon(star_points(brim_c + Vector2(-r * 0.12, -r * 0.45), r * 0.17, r * 0.07), Color(1, 0.85, 0.2))
	ci.draw_colored_polygon(star_points(brim_c + Vector2(-r * 0.38, -r * 0.85), r * 0.1, r * 0.04), Color(1, 0.85, 0.2))
	ci.draw_circle(tip, r * 0.1, Color(1, 0.85, 0.2))
	if mood == 1:
		for i in 5:
			var a := TAU * i / 5.0 + Time.get_ticks_msec() * 0.004
			ci.draw_colored_polygon(star_points(c + Vector2(cos(a), sin(a)) * r * 1.4, r * 0.14, r * 0.05), Color(0.95, 0.9, 0.4, 0.9))
	if mood == 2:
		_dizzy(ci, c, r)


static func _dizzy(ci: CanvasItem, c: Vector2, r: float) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + Time.get_ticks_msec() * 0.005
		ci.draw_colored_polygon(star_points(c + Vector2(cos(a) * r * 0.8, -r * 1.1 + sin(a) * r * 0.25), r * 0.15, r * 0.06), Color(1, 0.95, 0.3))


## The Grumblebugs: grumpy beetles who stole the birds' berry stash.
## `variant`: 0 plain, 1 helmet, 2 crown (boss). `hurt` 0..1 adds bruises.
static func bug(ci: CanvasItem, c: Vector2, r: float, variant := 0, hurt := 0.0, look := Vector2(-1, 0)) -> void:
	var shell := Color(0.42, 0.62, 0.18) if variant != 2 else Color(0.62, 0.2, 0.25)
	# legs
	for i in 3:
		var x := (i - 1) * r * 0.55
		ci.draw_line(c + Vector2(x, r * 0.6), c + Vector2(x * 1.3, r * 1.0), OUTLINE, r * 0.09)
	# antennae
	ci.draw_line(c + Vector2(-r * 0.25, -r * 0.8), c + Vector2(-r * 0.55, -r * 1.35), OUTLINE, r * 0.07)
	ci.draw_line(c + Vector2(r * 0.25, -r * 0.8), c + Vector2(r * 0.55, -r * 1.35), OUTLINE, r * 0.07)
	ci.draw_circle(c + Vector2(-r * 0.55, -r * 1.35), r * 0.12, Color(0.95, 0.55, 0.15))
	ci.draw_circle(c + Vector2(r * 0.55, -r * 1.35), r * 0.12, Color(0.95, 0.55, 0.15))
	body(ci, c, r, r * 0.9, shell)
	ci.draw_line(c + Vector2(0, -r * 0.88), c + Vector2(0, r * 0.5), shell.darkened(0.45), r * 0.08)
	for p in [Vector2(-0.45, -0.35), Vector2(0.45, -0.3), Vector2(-0.35, 0.2), Vector2(0.4, 0.25)]:
		ci.draw_circle(c + p * r, r * 0.12, shell.darkened(0.3))
	# face plate
	var face := c + Vector2(0, r * 0.15)
	blob(ci, ellipse(face, r * 0.62, r * 0.48), Color(0.75, 0.85, 0.45) if variant != 2 else Color(0.9, 0.6, 0.55), OUTLINE, 2.0)
	# grumpy half-closed eyes
	for sx in [-1.0, 1.0]:
		var ep: Vector2 = face + Vector2(sx * r * 0.27, -r * 0.1)
		ci.draw_circle(ep, r * 0.17, Color.WHITE)
		ci.draw_circle(ep + look * r * 0.05, r * 0.08, OUTLINE)
		ci.draw_line(ep + Vector2(-r * 0.2, -r * 0.02 - sx * r * 0.06), ep + Vector2(r * 0.2, -r * 0.02 + sx * r * 0.06), OUTLINE, r * 0.08)
	# frowning mouth with little mandibles
	ci.draw_arc(face + Vector2(0, r * 0.35), r * 0.18, PI * 1.15, PI * 1.85, 8, OUTLINE, r * 0.06, true)
	ci.draw_line(face + Vector2(-r * 0.15, r * 0.3), face + Vector2(-r * 0.22, r * 0.45), Color.WHITE, r * 0.07)
	ci.draw_line(face + Vector2(r * 0.15, r * 0.3), face + Vector2(r * 0.22, r * 0.45), Color.WHITE, r * 0.07)
	if variant == 1:
		var helm := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			helm.append(c + Vector2(cos(a) * r * 1.02, sin(a) * r * 0.95))
		blob(ci, helm, Color(0.65, 0.68, 0.75), OUTLINE, 2.5)
		ci.draw_line(c + Vector2(-r, -r * 0.02), c + Vector2(r, -r * 0.02), Color(0.45, 0.47, 0.55), r * 0.1)
		ci.draw_circle(c + Vector2(0, -r * 0.55), r * 0.1, Color(0.85, 0.87, 0.92))
	elif variant == 2:
		var crown := PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.75), c + Vector2(-r * 0.6, -r * 1.3), c + Vector2(-r * 0.28, -r * 1.0),
			c + Vector2(0, -r * 1.45), c + Vector2(r * 0.28, -r * 1.0), c + Vector2(r * 0.6, -r * 1.3), c + Vector2(r * 0.55, -r * 0.75)])
		blob(ci, crown, Color(1, 0.8, 0.15), OUTLINE, 2.5)
		ci.draw_circle(c + Vector2(0, -r * 0.95), r * 0.09, Color(0.9, 0.15, 0.3))
	if hurt > 0.33:
		ci.draw_circle(face + Vector2(r * 0.35, -r * 0.4), r * 0.12, Color(0.45, 0.25, 0.55, 0.8))
	if hurt > 0.66:
		ci.draw_line(c + Vector2(-r * 0.6, -r * 0.5), c + Vector2(-r * 0.3, -r * 0.2), OUTLINE, 2.0)
		ci.draw_line(c + Vector2(-r * 0.3, -r * 0.2), c + Vector2(-r * 0.5, 0), OUTLINE, 2.0)
