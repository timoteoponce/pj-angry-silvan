extends RefCounted
## Procedural drawings of the characters, used by the game, the HUD and the menus.
## All functions draw on a CanvasItem `ci` around centre `c`, facing right.

enum { SILVAN, ULISES, EMILIA, PIPO, LUNA }

const NAMES := ["Silvan", "Ulises", "Emilia", "Pipo", "Luna"]
const TAGLINES := [
	"The baby bird. Small, fluffy and ANGRY.",
	"The funny one. Loudest laugh in the forest.",
	"The smart one. A wizard with a spellbook.",
	"The bouncy one. Never, ever sits still.",
	"The sleepy owl. Wakes up in a whirl.",
]
const POWERS := [
	"TANTRUM DASH: tap mid-air to rocket forward",
	"HA-HA BLAST: tap to laugh so loud things fly",
	"TRIPLE SPELL: tap to split into three",
	"BOING BOUNCE: tap to turn into a super-bouncy ball",
	"WHIRLWIND: tap to spin a tornado that sucks things in",
]
const COLORS := [Color(0.93, 0.35, 0.2), Color(0.18, 0.62, 0.92), Color(0.58, 0.36, 0.88), Color(0.15, 0.72, 0.62), Color(0.93, 0.42, 0.62)]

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
# Animation knobs, also set by the caller before drawing and reset afterwards:
static var wing := 0.0  # 0 folded .. 1 fully raised (flapping = animate this)
static var beak := 0.0  # 0..1 extra beak opening (talking, laughing, squawking)
static var expr := 0  # Grumblebug face: 0 grumpy, 1 scared, 2 laughing
static var phase := 0.0  # per-character offset so wiggles don't all move in sync


static func reset_anim() -> void:
	blink = false
	wing = 0.0
	beak = 0.0
	expr = 0
	phase = 0.0


static func now() -> float:
	return Time.get_ticks_msec() * 0.001 + phase


## A bird wing on the near side: folded against the body, swings up and back as `wing` rises.
static func _wing(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pivot := c + Vector2(-r * 0.12, r * 0.12)
	var ang := -0.35 + wing * 1.9
	var tipc := pivot + Vector2(-r * 0.42, 0).rotated(ang)
	var pts := ellipse(tipc, r * 0.46, r * 0.24, ang, 18)
	blob(ci, pts, col.darkened(0.18), OUTLINE, maxf(2.0, r * 0.06))
	for i in 2:
		var f := pivot + Vector2(-r * (0.55 + i * 0.22), r * 0.05).rotated(ang)
		ci.draw_line(f, f + Vector2(r * 0.18, -r * 0.04).rotated(ang), col.darkened(0.4), maxf(1.5, r * 0.05))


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
		PIPO:
			_pipo(ci, c, r, mood, look)
		LUNA:
			_luna(ci, c, r, mood, look)
		_:
			_emilia(ci, c, r, mood, look)


static func _tail(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for i in 3:
		var a := PI + (i - 1) * 0.35 + sin(now() * 4.0 + i) * 0.05
		var tip := c + Vector2(cos(a), sin(a)) * r * 1.35
		var pts := PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.12), tip, c + Vector2(-r * 0.7, r * 0.18)])
		blob(ci, pts, col.darkened(0.25), OUTLINE, 2.0)


static func _feet(ci: CanvasItem, c: Vector2, r: float, big: bool) -> void:
	var col := Color(1, 0.62, 0.1)
	for sx in [-1.0, 1.0]:
		var hip: Vector2 = c + Vector2(sx * r * 0.25, r * 0.8)
		if big:
			# clown feet!
			var foot: Vector2 = hip + Vector2(sx * r * 0.08 + r * 0.12, r * 0.28)
			ci.draw_line(hip, foot, col.darkened(0.2), r * 0.1)
			blob(ci, ellipse(foot + Vector2(r * 0.12, 0), r * 0.3, r * 0.12), col, OUTLINE, 2.0)
		else:
			ci.draw_line(hip, hip + Vector2(sx * r * 0.05, r * 0.3), col, r * 0.12)
			for k in 3:
				var toe: Vector2 = hip + Vector2(sx * r * 0.05, r * 0.3)
				ci.draw_line(toe, toe + Vector2((k - 1) * r * 0.1 + r * 0.06, r * 0.07), col, r * 0.06)


## SILVAN: a tiny round fluffball, still wearing half his eggshell, with huge baby eyes and a big temper.
static func _silvan(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[SILVAN]
	# one little tuft of a tail
	blob(ci, PackedVector2Array([c + Vector2(-r * 0.75, -r * 0.1), c + Vector2(-r * 1.18, -r * 0.42), c + Vector2(-r * 0.9, r * 0.12)]), col.darkened(0.25), OUTLINE, 2.0)
	_feet(ci, c, r, false)
	# fluffy silhouette: bumps of down all around the top and back
	for i in 9:
		var a := PI * 0.55 + PI * 1.15 * i / 8.0
		var p := c + Vector2(cos(a) * r * 0.97, sin(a) * r * 0.92)
		ci.draw_circle(p, r * 0.2 + 2.5, OUTLINE)
		ci.draw_circle(p, r * 0.2, col.darkened(0.22))
	body(ci, c, r, r * 0.94, col)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.2, r * 0.32), r * 0.55, r * 0.42), Color(1, 0.9, 0.77))
	# bottom half of his eggshell, still stuck on (zigzag rim)
	var shell := PackedVector2Array()
	for i in 13:
		var a := PI * 0.06 + PI * 0.88 * i / 12.0
		shell.append(c + Vector2(cos(a) * r * 1.02, sin(a) * r * 0.98))
	for i in range(1, 10):
		var x := lerpf(-r * 0.98, r * 0.98, float(i) / 10.0)
		shell.append(c + Vector2(x, r * (0.42 if i % 2 == 1 else 0.24)))
	blob(ci, shell, Color(0.99, 0.97, 0.9), Color(0.55, 0.5, 0.42), 2.5)
	ci.draw_circle(c + Vector2(-r * 0.45, r * 0.7), r * 0.08, Color(0.85, 0.8, 0.7))
	ci.draw_circle(c + Vector2(r * 0.3, r * 0.78), r * 0.06, Color(0.85, 0.8, 0.7))
	_wing(ci, c + Vector2(-r * 0.18, r * 0.22), r * 0.72, col)
	# a single curly feather on top + the eggshell cap
	ci.draw_arc(c + Vector2(r * 0.12, -r * 1.2), r * 0.2, PI * 0.2, PI * 1.6, 10, OUTLINE, r * 0.12, true)
	ci.draw_arc(c + Vector2(r * 0.12, -r * 1.2), r * 0.2, PI * 0.2, PI * 1.6, 10, col.darkened(0.2), r * 0.07, true)
	var cap := PackedVector2Array()
	var n := 9
	for i in n + 1:
		var a := PI + PI * i / n
		cap.append(c + Vector2(cos(a) * r * 0.6, sin(a) * r * 0.42) + Vector2(-r * 0.25, -r * 0.62))
	for i in range(1, n):
		var x := lerpf(r * 0.6, -r * 0.6, float(i) / n)
		cap.append(c + Vector2(x - r * 0.25, -r * 0.62 + (r * 0.13 if i % 2 == 1 else r * 0.02)))
	blob(ci, cap, Color(0.99, 0.97, 0.9), Color(0.55, 0.5, 0.42), 2.5)
	# huge baby eyes under furious little brows, rosy cheeks
	var e1 := c + Vector2(r * 0.2, -r * 0.12)
	var e2 := c + Vector2(r * 0.66, -r * 0.1)
	eye(ci, e1, r * 0.3, look)
	eye(ci, e2, r * 0.26, look)
	if not blink:
		ci.draw_circle(e1 + look * r * 0.1 + Vector2(r * 0.08, r * 0.08), r * 0.05, Color.WHITE)
	ci.draw_circle(c + Vector2(r * 0.72, r * 0.3), r * 0.13, Color(1, 0.45, 0.5, 0.55))
	var bw := r * 0.15
	ci.draw_line(c + Vector2(-r * 0.12, -r * 0.55), c + Vector2(r * 0.4, -r * 0.34), OUTLINE, bw)
	ci.draw_line(c + Vector2(r * 0.95, -r * 0.5), c + Vector2(r * 0.55, -r * 0.35), OUTLINE, bw)
	# little beak, shouting open when angry
	var beak_open := r * maxf(0.22 if mood == 1 else 0.0, beak * 0.3)
	blob(ci, PackedVector2Array([c + Vector2(r * 0.78, r * 0.08), c + Vector2(r * 1.18, r * 0.16), c + Vector2(r * 0.78, r * 0.26)]), Color(1, 0.78, 0.15), OUTLINE, 2.0)
	if beak_open > 0.01:
		blob(ci, PackedVector2Array([c + Vector2(r * 0.78, r * 0.26), c + Vector2(r * 1.08, r * 0.26 + beak_open), c + Vector2(r * 0.78, r * 0.38)]), Color(1, 0.7, 0.1), OUTLINE, 2.0)
	if mood == 2:
		_dizzy(ci, c, r)


## ULISES: big, round and goofy. Floppy crest, freckles, clown feet and an enormous laughing beak.
static func _ulises(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[ULISES]
	var tt := now()
	_tail(ci, c, r, col)
	_feet(ci, c, r, true)
	# floppy three-feather crest that bounces around
	for i in 3:
		var base := c + Vector2(-r * 0.25 + i * r * 0.22, -r * 0.85)
		var flop := sin(tt * 5.0 + i * 0.9) * r * 0.18
		var tip := base + Vector2(-r * 0.35 + i * r * 0.15 + flop, -r * (0.75 + 0.15 * (i % 2)))
		var mid := base.lerp(tip, 0.5) + Vector2(r * 0.12, 0)
		var line := PackedVector2Array([base, mid, tip])
		ci.draw_polyline(line, OUTLINE, r * 0.2, true)
		ci.draw_polyline(line, col.lightened(0.15), r * 0.12, true)
		ci.draw_circle(tip, r * 0.12, OUTLINE)
		ci.draw_circle(tip, r * 0.09, Color(1, 0.85, 0.25))
	body(ci, c, r * 1.08, r, col)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.05, r * 0.42), r * 0.72, r * 0.48), Color(0.85, 0.95, 1.0))
	_wing(ci, c + Vector2(-r * 0.15, r * 0.05), r * 1.05, col)
	# goofy mismatched eyes with bouncing eyebrows
	var e1 := c + Vector2(r * 0.12, -r * 0.32)
	var e2 := c + Vector2(r * 0.55, -r * 0.3)
	var laughing := mood == 1 or beak > 0.5
	if laughing:
		ci.draw_arc(e1, r * 0.17, PI * 1.15, PI * 1.85, 10, OUTLINE, r * 0.1, true)
		ci.draw_arc(e2, r * 0.15, PI * 1.15, PI * 1.85, 10, OUTLINE, r * 0.1, true)
	else:
		eye(ci, e1, r * 0.24, look)
		eye(ci, e2, r * 0.16, look)
	var lift := absf(sin(tt * 3.0)) * r * 0.08
	ci.draw_arc(e1 + Vector2(0, -r * 0.22 - lift), r * 0.2, PI * 1.2, PI * 1.8, 8, OUTLINE, r * 0.08, true)
	ci.draw_arc(e2 + Vector2(0, -r * 0.18 - lift * 0.5), r * 0.18, PI * 1.2, PI * 1.8, 8, OUTLINE, r * 0.08, true)
	# freckles
	for p in [Vector2(-0.05, 0.02), Vector2(0.08, 0.08), Vector2(-0.12, 0.12)]:
		ci.draw_circle(c + p * r * 2.0 + Vector2(r * 0.05, 0), r * 0.035, col.darkened(0.45))
	# huge open laughing beak
	var open := r * (0.32 + 0.23 * maxf(1.0 if mood == 1 else 0.0, beak))
	var top := PackedVector2Array([c + Vector2(r * 0.45, -r * 0.02), c + Vector2(r * 1.45, r * 0.1), c + Vector2(r * 0.5, r * 0.22)])
	var mouth := PackedVector2Array([c + Vector2(r * 0.5, r * 0.18), c + Vector2(r * 1.25, r * 0.2 + open * 0.3), c + Vector2(r * 0.55, r * 0.2 + open)])
	blob(ci, mouth, Color(0.75, 0.1, 0.2), OUTLINE, 2.0)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.72, r * 0.25 + open * 0.55), r * 0.13, r * 0.07), Color(1, 0.45, 0.5))
	blob(ci, PackedVector2Array([c + Vector2(r * 0.55, r * 0.2 + open), c + Vector2(r * 1.2, r * 0.22 + open * 0.35), c + Vector2(r * 0.6, r * 0.32 + open)]), Color(1, 0.6, 0.1), OUTLINE, 2.0)
	blob(ci, top, Color(1, 0.65, 0.12), OUTLINE, 2.5)
	ci.draw_circle(c + Vector2(r * 1.0, r * 0.04), r * 0.04, OUTLINE)  # nostril
	if mood == 2:
		_dizzy(ci, c, r)


## EMILIA: tall and elegant. Wizard hat, round glasses, eyelashes, long tail feathers and a star wand.
static func _emilia(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[EMILIA]
	var tt := now()
	# two long, elegant tail feathers
	for i in 2:
		var sw := sin(tt * 2.0 + i) * r * 0.1
		var base := c + Vector2(-r * 0.7, r * (0.1 + i * 0.18))
		var tip := c + Vector2(-r * (1.75 - i * 0.25), r * (0.55 + i * 0.25) + sw)
		var pts := PackedVector2Array([base + Vector2(0, -r * 0.14), base.lerp(tip, 0.5) + Vector2(0, -r * 0.16), tip, base.lerp(tip, 0.5) + Vector2(0, r * 0.1), base + Vector2(0, r * 0.12)])
		blob(ci, pts, col.lightened(0.15 * i).darkened(0.2), OUTLINE, 2.0)
		ci.draw_circle(tip, r * 0.09, Color(1, 0.85, 0.2))
	_feet(ci, c, r * 0.9, false)
	body(ci, c, r * 0.88, r * 1.04, col)
	ci.draw_colored_polygon(ellipse(c + Vector2(r * 0.12, r * 0.45), r * 0.5, r * 0.45), Color(0.93, 0.86, 1.0))
	# wand held in the wing: rises with it, star tip twinkles
	var ang := -0.35 + wing * 1.9
	var hand := c + Vector2(-r * 0.12, r * 0.12) + Vector2(-r * 0.75, 0).rotated(ang)
	var wand_tip := hand + Vector2(r * 0.15, -r * 0.85).rotated(ang * 0.6)
	ci.draw_line(hand, wand_tip, OUTLINE, r * 0.12)
	ci.draw_line(hand, wand_tip, Color(0.45, 0.28, 0.15), r * 0.07)
	var tw := 1.0 + 0.15 * sin(tt * 9.0)
	ci.draw_colored_polygon(star_points(wand_tip, r * 0.22 * tw, r * 0.09 * tw, tt), OUTLINE)
	ci.draw_colored_polygon(star_points(wand_tip, r * 0.18 * tw, r * 0.07 * tw, tt), Color(1, 0.9, 0.3))
	_wing(ci, c, r * 0.9, col)
	# eyes with lashes behind round glasses
	var e1 := c + Vector2(r * 0.15, -r * 0.12)
	var e2 := c + Vector2(r * 0.57, -r * 0.1)
	eye(ci, e1, r * 0.17, look)
	eye(ci, e2, r * 0.15, look)
	for e in [e1, e2]:
		for k in 3:
			var a: float = PI * 1.25 + k * 0.25
			ci.draw_line(e + Vector2.from_angle(a) * r * 0.17, e + Vector2.from_angle(a) * r * 0.3, OUTLINE, r * 0.04)
	ci.draw_arc(e1, r * 0.25, 0, TAU, 20, Color(0.95, 0.75, 0.2), r * 0.07, true)
	ci.draw_arc(e2, r * 0.23, 0, TAU, 20, Color(0.95, 0.75, 0.2), r * 0.07, true)
	ci.draw_line(e1 + Vector2(r * 0.25, 0), e2 - Vector2(r * 0.23, 0), Color(0.95, 0.75, 0.2), r * 0.06)
	ci.draw_circle(c + Vector2(r * 0.55, r * 0.22), r * 0.09, Color(1, 0.5, 0.7, 0.45))
	# small clever smile beak
	if beak > 0.05:
		blob(ci, PackedVector2Array([c + Vector2(r * 0.66, r * 0.3), c + Vector2(r * 0.98, r * 0.34 + beak * r * 0.2), c + Vector2(r * 0.66, r * 0.44)]), Color(1, 0.62, 0.15), OUTLINE, 2.0)
	blob(ci, PackedVector2Array([c + Vector2(r * 0.66, r * 0.13), c + Vector2(r * 1.08, r * 0.23), c + Vector2(r * 0.66, r * 0.34)]), Color(1, 0.72, 0.2), OUTLINE, 2.0)
	# wizard hat, slightly tilted, with stars; the tip flops about
	var brim_c := c + Vector2(-r * 0.05, -r * 0.78)
	blob(ci, ellipse(brim_c, r * 0.85, r * 0.17, -0.12), Color(0.16, 0.14, 0.45), OUTLINE, 2.5)
	var tip := c + Vector2(-r * 0.55 + sin(tt * 2.3) * r * 0.12, -r * 2.05)
	var cone := PackedVector2Array([brim_c + Vector2(-r * 0.55, 0.06 * r), tip + Vector2(r * 0.1, r * 0.3), tip, brim_c + Vector2(r * 0.5, -r * 0.1)])
	blob(ci, cone, Color(0.2, 0.18, 0.55), OUTLINE, 2.5)
	ci.draw_colored_polygon(star_points(brim_c + Vector2(-r * 0.12, -r * 0.45), r * 0.17, r * 0.07), Color(1, 0.85, 0.2))
	ci.draw_colored_polygon(star_points(brim_c + Vector2(-r * 0.38, -r * 0.85), r * 0.1, r * 0.04), Color(1, 0.85, 0.2))
	ci.draw_circle(tip, r * 0.1, Color(1, 0.85, 0.2))
	if mood == 1:
		for i in 5:
			var a := TAU * i / 5.0 + tt * 4.0
			ci.draw_colored_polygon(star_points(c + Vector2(cos(a), sin(a)) * r * 1.4, r * 0.14, r * 0.05), Color(0.95, 0.9, 0.4, 0.9))
	if mood == 2:
		_dizzy(ci, c, r)


## PIPO: a bouncy little chick on spring legs, striped like a beach ball, wearing a propeller beanie.
static func _pipo(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[PIPO]
	var tt := now()
	var orange := Color(1, 0.62, 0.1)
	# spring legs
	for sx in [-1.0, 1.0]:
		var hip: Vector2 = c + Vector2(sx * r * 0.3, r * 0.72)
		var foot: Vector2 = hip + Vector2(0, r * 0.5)
		var pts := PackedVector2Array()
		for i in 7:
			var z := 0.0 if i == 0 or i == 6 else (r * 0.13 if i % 2 == 1 else -r * 0.13)
			pts.append(hip.lerp(foot, i / 6.0) + Vector2(z, 0))
		ci.draw_polyline(pts, OUTLINE, r * 0.12, true)
		ci.draw_polyline(pts, orange, r * 0.07, true)
		blob(ci, ellipse(foot + Vector2(r * 0.1, 0), r * 0.22, r * 0.1), orange, OUTLINE, 2.0)
	_tail(ci, c, r * 0.8, col)
	body(ci, c, r, r * 0.95, col)
	# beach-ball stripes curving round the body
	for k in 2:
		var cc := c + Vector2(-r * (0.75 + k * 0.5), 0)
		var rr := r * (1.15 + k * 0.5)
		var span := asin(clampf(r * 0.8 / rr, -1.0, 1.0))
		ci.draw_arc(cc, rr, -span, span, 20, [Color(1, 0.88, 0.3), Color(1, 1, 1, 0.9)][k], r * 0.17, true)
	_wing(ci, c + Vector2(-r * 0.05, r * 0.05), r * 0.85, col)
	var e1 := c + Vector2(r * 0.18, -r * 0.26)
	var e2 := c + Vector2(r * 0.6, -r * 0.22)
	if mood == 1 and int(tt * 2.0) % 3 == 0:
		# excited squeezed-shut eyes  > <
		for e in [e1, e2]:
			ci.draw_polyline(PackedVector2Array([e + Vector2(-r * 0.12, -r * 0.1), e + Vector2(r * 0.08, 0), e + Vector2(-r * 0.12, r * 0.1)]), OUTLINE, r * 0.07, true)
	else:
		eye(ci, e1, r * 0.25, look)
		eye(ci, e2, r * 0.21, look)
		if not blink:
			ci.draw_circle(e1 + Vector2(r * 0.08, r * 0.05), r * 0.05, Color.WHITE)
	ci.draw_circle(c + Vector2(r * 0.72, r * 0.12), r * 0.1, Color(1, 0.5, 0.55, 0.5))
	# grin with a tongue poking out
	var open := r * (0.1 + 0.22 * maxf(1.0 if mood == 1 else 0.0, beak))
	blob(ci, PackedVector2Array([c + Vector2(r * 0.42, r * 0.08), c + Vector2(r * 1.0, r * 0.12 + open * 0.4), c + Vector2(r * 0.48, r * 0.12 + open)]), Color(0.75, 0.12, 0.22), OUTLINE, 2.0)
	ci.draw_circle(c + Vector2(r * 0.62, r * 0.1 + open * 0.8), r * 0.09, Color(1, 0.45, 0.55))
	blob(ci, PackedVector2Array([c + Vector2(r * 0.42, -r * 0.04), c + Vector2(r * 1.05, r * 0.06), c + Vector2(r * 0.45, r * 0.12)]), orange, OUTLINE, 2.5)
	# propeller beanie: four coloured panels, a stem and spinning blades
	var cap_c := c + Vector2(-r * 0.05, -r * 0.72)
	var segs := [Color(0.95, 0.3, 0.3), Color(1, 0.85, 0.25), Color(0.3, 0.55, 0.95), Color(0.4, 0.8, 0.35)]
	for i in 4:
		var pts := PackedVector2Array([cap_c])
		for j in 7:
			var a := PI + PI * (i + j / 6.0) / 4.0
			pts.append(cap_c + Vector2(cos(a) * r * 0.55, sin(a) * r * 0.42))
		ci.draw_colored_polygon(pts, segs[i])
	ci.draw_arc(cap_c, r * 0.55, PI, TAU, 24, OUTLINE, 2.5, true)
	ci.draw_line(cap_c + Vector2(-r * 0.58, 0), cap_c + Vector2(r * 0.58, 0), OUTLINE, r * 0.08)
	var stem := cap_c + Vector2(0, -r * 0.42)
	ci.draw_line(stem, stem + Vector2(0, -r * 0.18), OUTLINE, r * 0.08)
	var spin := tt * (14.0 + wing * 30.0 + (25.0 if mood == 1 else 0.0))
	var hub := stem + Vector2(0, -r * 0.2)
	for k in 2:
		var w := cos(spin + k * PI) * r * 0.55
		blob(ci, ellipse(hub + Vector2(w * 0.5, 0), absf(w) * 0.5 + 1.0, r * 0.08), Color(1, 0.85, 0.25) if k == 0 else Color(0.95, 0.3, 0.3), OUTLINE, 2.0)
	ci.draw_circle(hub, r * 0.07, OUTLINE)
	if mood == 2:
		_dizzy(ci, c, r)


## LUNA: a sleepy owl in a striped nightcap. Huge eyes behind heavy lids, ear tufts, a tiny beak.
static func _luna(ci: CanvasItem, c: Vector2, r: float, mood: int, look: Vector2) -> void:
	var col: Color = COLORS[LUNA]
	var tt := now()
	_feet(ci, c, r * 0.9, false)
	# ear tufts
	for sx in [-1.0, 1.0]:
		var base: Vector2 = c + Vector2(sx * r * 0.45 + r * 0.1, -r * 0.7)
		var tip: Vector2 = base + Vector2(sx * r * 0.3, -r * 0.5 + sin(tt * 3.0 + sx) * r * 0.04)
		blob(ci, PackedVector2Array([base + Vector2(-r * 0.2, 0), tip, base + Vector2(r * 0.2, 0)]), col.darkened(0.2), OUTLINE, 2.5)
	body(ci, c, r * 0.98, r * 1.04, col)
	# speckled belly with little V feathers
	var belly := c + Vector2(r * 0.12, r * 0.42)
	ci.draw_colored_polygon(ellipse(belly, r * 0.55, r * 0.5), col.lightened(0.45))
	for i in 5:
		var p := belly + Vector2((i % 3 - 1) * r * 0.22 + (r * 0.11 if i >= 3 else 0.0), (-0.15 + (0.3 if i >= 3 else 0.0)) * r)
		ci.draw_polyline(PackedVector2Array([p + Vector2(-r * 0.07, -r * 0.05), p, p + Vector2(r * 0.07, -r * 0.05)]), col.darkened(0.2), r * 0.04, true)
	_wing(ci, c + Vector2(-r * 0.1, r * 0.08), r * 0.95, col)
	# heart-shaped facial disk
	var e1 := c + Vector2(r * 0.08, -r * 0.2)
	var e2 := c + Vector2(r * 0.6, -r * 0.18)
	var face := col.lightened(0.55)
	ci.draw_circle(e1, r * 0.38, face)
	ci.draw_circle(e2, r * 0.36, face)
	var awake := mood == 1
	for e in [e1, e2]:
		var er := r * 0.27
		if blink:
			ci.draw_arc(e + Vector2(0, -er * 0.2), er * 0.8, 0.2, PI - 0.2, 12, OUTLINE, r * 0.06, true)
			continue
		ci.draw_circle(e, er, Color(1, 0.78, 0.2))
		ci.draw_arc(e, er, 0, TAU, 24, OUTLINE, r * 0.05, true)
		var pr := er * (0.45 if awake else 0.62)
		ci.draw_circle(e + look * er * 0.25, pr, OUTLINE)
		ci.draw_circle(e + look * er * 0.25 + Vector2(-pr * 0.35, -pr * 0.4), pr * 0.35, Color.WHITE)
		if not awake:
			# heavy sleepy lids
			var lid := PackedVector2Array()
			var droop := 0.15 + 0.08 * sin(tt * 1.3)
			for j in 13:
				var a := PI + PI * j / 12.0
				lid.append(e + Vector2(cos(a) * (er + 1.5), sin(a) * (er + 1.5)))
			lid.append(e + Vector2(er + 1.5, er * droop))
			lid.append(e + Vector2(-er - 1.5, er * droop))
			ci.draw_colored_polygon(lid, face.darkened(0.08))
			ci.draw_line(e + Vector2(-er, er * droop), e + Vector2(er, er * droop), OUTLINE, r * 0.05)
	# tiny hooked beak (opens wide for a yawn)
	var bp := c + Vector2(r * 0.36, r * 0.02)
	if beak > 0.1:
		ci.draw_colored_polygon(ellipse(bp + Vector2(0, r * 0.18 + beak * r * 0.1), r * 0.12, r * 0.08 + beak * r * 0.14), Color(0.55, 0.1, 0.2))
	blob(ci, PackedVector2Array([bp + Vector2(-r * 0.1, -r * 0.04), bp + Vector2(r * 0.1, -r * 0.04), bp + Vector2(r * 0.02, r * 0.2)]), Color(1, 0.75, 0.2), OUTLINE, 2.0)
	# striped nightcap flopping to one side, with a pompom
	var droop := sin(tt * 1.8) * r * 0.08
	var bl := c + Vector2(-r * 0.42, -r * 0.78)
	var br := c + Vector2(r * 0.42, -r * 0.86)
	var tip := c + Vector2(-r * 1.0 + droop, -r * 1.05)
	var cap := PackedVector2Array([bl, br, c + Vector2(r * 0.15, -r * 1.55), c + Vector2(-r * 0.5, -r * 1.5), tip, c + Vector2(-r * 0.4, -r * 1.12)])
	blob(ci, cap, Color(0.3, 0.42, 0.85), OUTLINE, 2.5)
	ci.draw_line(c + Vector2(-r * 0.3, -r * 1.05), c + Vector2(r * 0.25, -r * 1.25), Color(1, 1, 1, 0.85), r * 0.1)
	ci.draw_line(c + Vector2(-r * 0.45, -r * 1.3), c + Vector2(r * 0.05, -r * 1.45), Color(1, 1, 1, 0.85), r * 0.09)
	blob(ci, ellipse(bl.lerp(br, 0.5) + Vector2(0, r * 0.02), r * 0.47, r * 0.11, -0.1), Color(0.95, 0.95, 1.0), OUTLINE, 2.0)
	ci.draw_circle(tip, r * 0.16, OUTLINE)
	ci.draw_circle(tip, r * 0.13, Color(1, 1, 1))
	if mood == 2:
		_dizzy(ci, c, r)


## Idle mannerisms: each bird has its own little routine while waiting. Draws the bird standing with
## its feet at `feet`, playing its routine at time `t`. `cheer` makes them celebrate instead.
static func idle(ci: CanvasItem, kind: int, feet: Vector2, r: float, t: float, look := Vector2(1, 0), cheer := false) -> void:
	var off := Vector2.ZERO
	var rot := 0.0
	var sc := Vector2.ONE
	var flip := 1.0
	var mood := 0
	var fx := ""
	var k := 0.0  # 0..1 progress inside the current act
	phase = 0.0
	blink = fmod(t * 1.1 + 0.5, 3.9) < 0.12
	if cheer:
		var j := absf(sin(t * 5.0))
		off.y = -j * r * 1.2
		sc = Vector2(1.0 + (1.0 - j) * 0.12, 1.0 - (1.0 - j) * 0.12)
		wing = 0.5 + 0.5 * sin(t * 24.0)
		beak = 1.0
		mood = 1
	else:
		match kind:
			SILVAN:
				var cyc := fmod(t, 5.0)
				if cyc < 1.4:  # TANTRUM: stomp stomp stomp, shaking, steam
					k = cyc / 1.4
					off.y = -absf(sin(t * 18.0)) * r * 0.18
					rot = sin(t * 36.0) * 0.07
					wing = 0.5 + 0.5 * sin(t * 30.0)
					beak = 0.8
					fx = "steam"
				elif cyc < 2.6:  # glare at the bugs with puffed cheeks
					sc = Vector2(1.06, 0.95) + Vector2(0.03, -0.03) * sin(t * 8.0)
					rot = 0.08
					look = Vector2(1, 0.1)
				elif cyc < 3.4:  # big angry jump
					k = (cyc - 2.6) / 0.8
					off.y = -sin(k * PI) * r * 1.6
					rot = -0.3 * sin(k * PI)
					wing = 0.8 if k < 0.8 else 0.2
					beak = 0.6
				else:  # huffing
					sc = Vector2(1.0 + 0.04 * sin(t * 6.0), 1.0 - 0.04 * sin(t * 6.0))
					look = Vector2(-0.3, -0.2).normalized() if fmod(t, 2.0) < 0.7 else look
			ULISES:
				var cyc := fmod(t, 6.0)
				if cyc < 1.8:  # BELLY LAUGH: whole body jiggles, rocks back
					k = cyc / 1.8
					sc = Vector2(1.0 + 0.07 * sin(t * 30.0), 1.0 - 0.07 * sin(t * 30.0))
					rot = -0.2 - 0.06 * sin(t * 15.0)
					beak = 0.6 + 0.4 * sin(t * 22.0)
					mood = 1
					fx = "haha"
				elif cyc < 3.4:  # goofy dance: sway and hop from foot to foot
					rot = sin(t * 7.0) * 0.3
					off = Vector2(sin(t * 7.0) * r * 0.2, -absf(sin(t * 7.0)) * r * 0.35)
					wing = 0.6 + 0.3 * sin(t * 14.0)
					beak = 0.4
				elif cyc < 4.4:  # turn around and look back at everyone
					flip = -1.0
					look = Vector2(1, 0.2)
				else:  # falls over laughing, wiggles, gets back up
					k = (cyc - 4.4) / 1.6
					var lie := sin(minf(k * 1.6, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.75, 1.0, k))
					rot = -1.3 * lie
					off = Vector2(-r * 0.5 * lie, r * 0.25 * lie)
					wing = (0.5 + 0.5 * sin(t * 26.0)) * lie
					beak = (0.7 + 0.3 * sin(t * 24.0)) * lie
					mood = 1 if lie > 0.3 else 0
			PIPO:
				var cyc := fmod(t, 5.5)
				if cyc < 2.0:  # boing boing boing on his spring legs
					var b := absf(sin(t * 6.5))
					off.y = -b * r * 0.9
					sc = Vector2(1.0 + (1.0 - b) * 0.15, 1.0 - (1.0 - b) * 0.15) if b < 0.3 else Vector2(0.95, 1.06)
					wing = 0.3 + 0.4 * b
					beak = 0.5
				elif cyc < 3.2:  # propeller hover
					k = (cyc - 2.0) / 1.2
					off.y = -sin(k * PI) * r * 1.3
					wing = 0.5 + 0.5 * sin(t * 30.0)
					rot = sin(t * 5.0) * 0.08
					fx = "whoosh"
				elif cyc < 4.2:  # front flip!
					k = (cyc - 3.2) / 1.0
					off.y = -sin(k * PI) * r * 1.9
					rot = k * TAU
					wing = 0.7
					mood = 1
				else:  # giggly wiggle
					rot = sin(t * 12.0) * 0.12
					beak = 0.4 + 0.4 * absf(sin(t * 10.0))
			LUNA:
				var cyc := fmod(t, 7.5)
				if cyc < 3.0:  # dozing off, head nodding
					blink = true
					sc = Vector2(1.0 + 0.03 * sin(t * 2.0), 1.0 - 0.03 * sin(t * 2.0))
					rot = 0.1 + sin(t * 0.8) * 0.06
					fx = "zzz"
				elif cyc < 3.6:  # startled awake!
					k = (cyc - 3.0) / 0.6
					off.y = -sin(k * PI) * r * 0.8
					mood = 1
					wing = 0.8
					fx = "alert"
				elif cyc < 5.2:  # swivels her head right round
					flip = -1.0 if fmod(cyc, 0.8) < 0.4 else 1.0
					mood = 1
				else:  # a huge yawn and a stretch
					k = (cyc - 5.2) / 2.3
					var y := sin(k * PI)
					beak = y
					sc = Vector2(1.0 - 0.06 * y, 1.0 + 0.1 * y)
					wing = 0.9 * y
					blink = y > 0.5
			_:
				var cyc := fmod(t, 7.0)
				if cyc < 2.2:  # levitates with sparkles, eyes calmly closed
					k = cyc / 2.2
					off.y = -sin(k * PI) * r * 0.9
					rot = sin(t * 2.0) * 0.06
					blink = k > 0.15 and k < 0.85
					fx = "float"
				elif cyc < 3.6:  # casts a spell: wand up, swirl of stars
					k = (cyc - 2.2) / 1.4
					wing = 0.6 + 0.35 * sin(t * 10.0)
					beak = 0.5
					look = Vector2(0.5, -0.8).normalized()
					fx = "spell"
				elif cyc < 5.2:  # reads, nodding along
					look = Vector2(0.4, 0.9).normalized()
					rot = 0.12 + sin(t * 4.0) * 0.04
					fx = "book"
				else:  # polite little hop
					k = (cyc - 5.2) / 1.8
					off.y = -absf(sin(k * PI * 2.0)) * r * 0.45
	var c := feet + off + Vector2(0, -r)
	ci.draw_set_transform(c, rot, Vector2(sc.x * flip, sc.y))
	bird(ci, kind, Vector2(0, r * (1.0 - sc.y)), r, mood, look)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_idle_fx(ci, fx, c, r, t, k)
	blink = false
	wing = 0.0
	beak = 0.0


static func _idle_fx(ci: CanvasItem, fx: String, c: Vector2, r: float, t: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	match fx:
		"zzz":
			for i in 3:
				var f := fmod(t * 0.6 + i / 3.0, 1.0)
				var p := c + Vector2(r * (0.4 + f * 0.9) + sin(f * 7.0) * r * 0.15, -r * (1.3 + f * 1.4))
				var fs := int(r * (0.35 + f * 0.4))
				ci.draw_string_outline(font, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(r * 0.12), Color(0.1, 0.1, 0.25, 1.0 - f))
				ci.draw_string(font, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.8, 0.85, 1.0, 1.0 - f))
		"alert":
			var p := c + Vector2(r * 0.6, -r * 1.6)
			ci.draw_string_outline(font, p, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.9), int(r * 0.2), Color(0.1, 0.1, 0.2, 1.0 - k * 0.5))
			ci.draw_string(font, p, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.9), Color(1, 0.9, 0.3, 1.0 - k * 0.5))
		"whoosh":
			for i in 3:
				var y := c.y + r * (1.0 + i * 0.25)
				var w := r * (0.9 - i * 0.2) * (0.6 + 0.4 * sin(t * 20.0 + i))
				ci.draw_line(Vector2(c.x - w, y), Vector2(c.x + w, y), Color(1, 1, 1, 0.6 - i * 0.15), 3.0)
		"steam":
			for i in 4:
				var f := fmod(t * 1.6 + i * 0.25, 1.0)
				var sx := -1.0 if i % 2 == 0 else 1.0
				var p := c + Vector2(sx * r * (0.5 + f * 0.6), -r * (1.0 + f * 1.1))
				ci.draw_circle(p, r * (0.12 + f * 0.22), Color(1, 1, 1, 0.8 * (1.0 - f)))
		"haha":
			for i in 3:
				var f := fmod(t * 1.2 + i * 0.33, 1.0)
				var p := c + Vector2(r * (0.6 + i * 0.35) + sin(f * 9.0) * r * 0.15, -r * (1.0 + f * 1.6))
				ci.draw_string_outline(font, p, "HA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.6), int(r * 0.18), Color(0.1, 0.1, 0.2, 1.0 - f))
				ci.draw_string(font, p, "HA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.6), Color(1, 0.9, 0.3, 1.0 - f))
		"float":
			for i in 6:
				var f := fmod(t * 0.9 + i / 6.0, 1.0)
				var p := c + Vector2(sin(i * 2.4 + t) * r * 0.9, r * (1.1 - f * 0.4))
				if f < 0.85:
					ci.draw_colored_polygon(star_points(p, r * 0.13 * (1.0 - f), r * 0.05 * (1.0 - f)), Color(1, 0.9, 0.5, 1.0 - f))
		"spell":
			var tip := c + Vector2(-r * 0.6, -r * 1.3)
			for i in 7:
				var a := t * 6.0 + i * TAU / 7.0
				var rad := r * (0.3 + k * 0.9)
				ci.draw_colored_polygon(star_points(tip + Vector2.from_angle(a) * rad, r * 0.14, r * 0.05, a), Color.from_hsv(fmod(i / 7.0 + t * 0.3, 1.0), 0.5, 1.0, 1.0 - k * 0.5))
		"book":
			# a floating spellbook in front of her
			var b := c + Vector2(r * 1.25, r * 0.25 + sin(t * 2.0) * r * 0.08)
			var w := r * 0.55
			var h := r * 0.42
			ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-w, -h * 0.8), b + Vector2(0, -h * 0.6), b + Vector2(0, h), b + Vector2(-w, h * 0.8)]), Color(0.98, 0.95, 0.85))
			ci.draw_colored_polygon(PackedVector2Array([b + Vector2(0, -h * 0.6), b + Vector2(w, -h * 0.8), b + Vector2(w, h * 0.8), b + Vector2(0, h)]), Color(0.94, 0.9, 0.78))
			ci.draw_polyline(PackedVector2Array([b + Vector2(-w, -h * 0.8), b + Vector2(0, -h * 0.6), b + Vector2(w, -h * 0.8), b + Vector2(w, h * 0.8), b + Vector2(0, h), b + Vector2(-w, h * 0.8), b + Vector2(-w, -h * 0.8)]), Color(0.35, 0.15, 0.4), 3.0)
			ci.draw_line(b + Vector2(0, -h * 0.6), b + Vector2(0, h), Color(0.35, 0.15, 0.4), 2.0)
			for i in 3:
				ci.draw_line(b + Vector2(-w * 0.8, -h * 0.3 + i * h * 0.35), b + Vector2(-w * 0.2, -h * 0.2 + i * h * 0.35), Color(0.5, 0.4, 0.6), 2.0)
				ci.draw_line(b + Vector2(w * 0.2, -h * 0.2 + i * h * 0.35), b + Vector2(w * 0.8, -h * 0.3 + i * h * 0.35), Color(0.5, 0.4, 0.6), 2.0)


static func _dizzy(ci: CanvasItem, c: Vector2, r: float) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + Time.get_ticks_msec() * 0.005
		ci.draw_colored_polygon(star_points(c + Vector2(cos(a) * r * 0.8, -r * 1.1 + sin(a) * r * 0.25), r * 0.15, r * 0.06), Color(1, 0.95, 0.3))


## The Grumblebugs: grumpy beetles who stole the birds' berry stash.
## `variant`: 0 plain, 1 helmet, 2 crown (boss). `hurt` 0..1 adds bruises.
static func bug(ci: CanvasItem, c: Vector2, r: float, variant := 0, hurt := 0.0, look := Vector2(-1, 0)) -> void:
	var shell := Color(0.42, 0.62, 0.18) if variant != 2 else Color(0.62, 0.2, 0.25)
	# legs
	var tt := now()
	var jitter := 6.0 if expr == 1 else 1.0
	for i in 3:
		var x := (i - 1) * r * 0.55
		var kick := sin(tt * 3.0 * jitter + i * 2.1) * r * 0.08
		ci.draw_line(c + Vector2(x, r * 0.6), c + Vector2(x * 1.3 + kick, r * 1.0), OUTLINE, r * 0.09)
	# antennae (bob around; stand straight up when scared)
	for sx in [-1.0, 1.0]:
		var sway := sin(tt * 2.6 + sx * 1.3) * r * 0.13 + (sin(tt * 40.0) * r * 0.05 if expr == 1 else 0.0)
		var tip := c + Vector2(sx * r * (0.4 if expr == 1 else 0.55) + sway, -r * (1.5 if expr == 1 else 1.35))
		var mid := c + Vector2(sx * r * 0.35 + sway * 0.3, -r * 1.1)
		ci.draw_polyline(PackedVector2Array([c + Vector2(sx * r * 0.25, -r * 0.8), mid, tip]), OUTLINE, r * 0.07, true)
		ci.draw_circle(tip, r * 0.12, Color(0.95, 0.55, 0.15))
	body(ci, c, r, r * 0.9, shell)
	ci.draw_line(c + Vector2(0, -r * 0.88), c + Vector2(0, r * 0.5), shell.darkened(0.45), r * 0.08)
	for p in [Vector2(-0.45, -0.35), Vector2(0.45, -0.3), Vector2(-0.35, 0.2), Vector2(0.4, 0.25)]:
		ci.draw_circle(c + p * r, r * 0.12, shell.darkened(0.3))
	# face plate
	var face := c + Vector2(0, r * 0.15)
	blob(ci, ellipse(face, r * 0.62, r * 0.48), Color(0.75, 0.85, 0.45) if variant != 2 else Color(0.9, 0.6, 0.55), OUTLINE, 2.0)
	for sx in [-1.0, 1.0]:
		var ep: Vector2 = face + Vector2(sx * r * 0.27, -r * 0.1)
		match expr:
			1:  # scared: wide eyes, tiny pupils, worried brows
				ci.draw_circle(ep, r * 0.22, Color.WHITE)
				ci.draw_arc(ep, r * 0.22, 0, TAU, 16, OUTLINE, r * 0.04, true)
				ci.draw_circle(ep + look * r * 0.06, r * 0.06, OUTLINE)
				ci.draw_line(ep + Vector2(-r * 0.2, -r * 0.3 + sx * r * 0.06), ep + Vector2(r * 0.2, -r * 0.3 - sx * r * 0.06), OUTLINE, r * 0.07)
			2:  # laughing: squeezed-shut eyes
				ci.draw_arc(ep + Vector2(0, r * 0.04), r * 0.13, PI * 1.1, PI * 1.9, 8, OUTLINE, r * 0.08, true)
			_:  # grumpy half-closed eyes
				if blink:
					ci.draw_line(ep + Vector2(-r * 0.17, 0), ep + Vector2(r * 0.17, 0), OUTLINE, r * 0.07)
				else:
					ci.draw_circle(ep, r * 0.17, Color.WHITE)
					ci.draw_circle(ep + look * r * 0.05, r * 0.08, OUTLINE)
				ci.draw_line(ep + Vector2(-r * 0.2, -r * 0.02 - sx * r * 0.06), ep + Vector2(r * 0.2, -r * 0.02 + sx * r * 0.06), OUTLINE, r * 0.08)
	match expr:
		1:  # "oh no" mouth + sweat drop
			ci.draw_circle(face + Vector2(0, r * 0.26), r * 0.1, OUTLINE)
			var drop := c + Vector2(r * 0.75, -r * 0.45 + fmod(tt * 0.8, 1.0) * r * 0.3)
			ci.draw_colored_polygon(PackedVector2Array([drop + Vector2(0, -r * 0.16), drop + Vector2(r * 0.08, 0), drop + Vector2(-r * 0.08, 0)]), Color(0.6, 0.85, 1.0))
			ci.draw_circle(drop, r * 0.08, Color(0.6, 0.85, 1.0))
		2:  # big laughing mouth with tongue
			blob(ci, _mouth_pts(face, r), Color(0.45, 0.08, 0.12), OUTLINE, 2.0)
			ci.draw_circle(face + Vector2(0, r * 0.33), r * 0.09, Color(1, 0.45, 0.5))
		_:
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


static func _mouth_pts(face: Vector2, r: float) -> PackedVector2Array:
	var m := PackedVector2Array()
	for i in 11:
		var a := PI * i / 10.0
		m.append(face + Vector2(cos(a) * r * 0.26, r * 0.15 + sin(a) * r * 0.25))
	return m
