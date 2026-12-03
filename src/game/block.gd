extends "res://src/game/breakable.gd"
## A building block: wood, ice, stone or a boom crate (explodes when broken).

const MATS := {
	"wood": {"density": 0.6, "hp": 90.0, "points": 500, "color": Color(0.82, 0.55, 0.28), "friction": 0.8},
	"ice": {"density": 0.45, "hp": 45.0, "points": 300, "color": Color(0.7, 0.9, 1.0, 0.85), "friction": 0.25},
	"stone": {"density": 1.5, "hp": 220.0, "points": 800, "color": Color(0.6, 0.62, 0.66), "friction": 0.9},
	"boom": {"density": 0.6, "hp": 30.0, "points": 400, "color": Color(0.9, 0.25, 0.2), "friction": 0.7},
}

var mat := "wood"
var size := Vector2(200, 24)
var _seed := 0


func setup(material: String, w: float, h: float) -> void:
	mat = material
	size = Vector2(w, h)
	var m: Dictionary = MATS[mat]
	max_hp = m.hp * clampf(sqrt(w * h / 4800.0), 0.6, 1.6)
	hp = max_hp
	points = m.points
	mass = maxf(0.4, w * h / 1500.0 * m.density)
	var pm := PhysicsMaterial.new()
	pm.friction = m.friction
	pm.bounce = 0.05
	physics_material_override = pm
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	collision_layer = 2
	collision_mask = 1 | 2 | 4 | 8
	_seed = randi()
	_setup_body()


func _on_hurt(amount: float) -> void:
	Sfx.play(mat if mat != "boom" else "wood", 0.15, -6.0 if amount < 30 else 0.0)


func die(by_damage: bool) -> void:
	if dead:
		return
	if by_damage:
		Sfx.play(mat + "_break" if mat != "boom" else "boom")
	if mat == "boom" and level:
		level.blast.call_deferred(global_position, 300.0, 1300.0, 160.0, self)
	super.die(by_damage)


func _grad_rect(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


func _draw() -> void:
	var m: Dictionary = MATS[mat]
	var col: Color = m.color
	var r := Rect2(-size / 2, size)
	var edge := col.darkened(0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var horizontal := size.x >= size.y
	var long := maxf(size.x, size.y)
	var short := minf(size.x, size.y)
	match mat:
		"wood":
			_grad_rect(r, col.lightened(0.08), col.darkened(0.12))
			# boards: long pieces are made of a few planks, each with wavy grain
			var boards := clampi(int(short / 24.0), 1, 4)
			for b in boards:
				var a0 := -short / 2.0 + short * b / boards
				var a1 := -short / 2.0 + short * (b + 1) / boards
				var tone := col.darkened(rng.randf_range(-0.06, 0.1))
				var br := Rect2(Vector2(-long / 2.0, a0), Vector2(long, a1 - a0))
				if not horizontal:
					br = Rect2(Vector2(a0, -long / 2.0), Vector2(a1 - a0, long))
				draw_rect(br.grow(-1.0), Color(tone, 0.6))
				for g in 3:
					var off := lerpf(a0, a1, (g + 1) / 4.0)
					var pts := PackedVector2Array()
					var ph := rng.randf() * TAU
					var amp := (a1 - a0) * 0.08
					for k in 13:
						var u := -long / 2.0 + 5.0 + (long - 10.0) * k / 12.0
						var v := off + sin(u * 0.05 + ph) * amp
						pts.append(Vector2(u, v) if horizontal else Vector2(v, u))
					draw_polyline(pts, Color(col.darkened(0.32), 0.55), 1.5)
				if b > 0:
					var s0 := Vector2(-long / 2.0, a0) if horizontal else Vector2(a0, -long / 2.0)
					var s1 := Vector2(long / 2.0, a0) if horizontal else Vector2(a0, long / 2.0)
					draw_line(s0, s1, col.darkened(0.45), 2.0)
			# a knot and nails at both ends
			var kp := Vector2(rng.randf_range(-0.3, 0.3) * long, 0)
			if not horizontal:
				kp = Vector2(kp.y, kp.x)
			draw_circle(kp, short * 0.13, col.darkened(0.3))
			draw_arc(kp, short * 0.2, 0, TAU, 14, Color(col.darkened(0.3), 0.5), 1.5)
			for e in [-1.0, 1.0]:
				var np := Vector2(e * (long / 2.0 - 8.0), 0)
				if not horizontal:
					np = Vector2(0, e * (long / 2.0 - 8.0))
				draw_circle(np, 3.0, Color(0.3, 0.3, 0.33))
				draw_circle(np + Vector2(-0.8, -0.8), 1.3, Color(0.8, 0.8, 0.85))
		"ice":
			_grad_rect(r, Color(0.86, 0.97, 1.0, 0.92), Color(0.55, 0.8, 0.95, 0.85))
			# inner facets catch the light differently
			for k in 3:
				var a := Vector2(rng.randf_range(-0.5, 0.5) * size.x, -size.y / 2)
				var b := Vector2(rng.randf_range(-0.5, 0.5) * size.x, size.y / 2)
				var c := Vector2(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.5, 0.5) * size.y)
				var w := Vector2(maxf(6.0, minf(30.0, size.x * 0.3)), 0)
				draw_colored_polygon(PackedVector2Array([a, a + w, c]), Color(1, 1, 1, 0.12))
				draw_colored_polygon(PackedVector2Array([c, b + w, b]), Color(1, 1, 1, 0.08))
			for k in int(size.x * size.y / 1500.0) + 1:
				var p := Vector2(rng.randf_range(-0.4, 0.4) * size.x, rng.randf_range(-0.4, 0.4) * size.y)
				draw_circle(p, rng.randf_range(1.5, 3.0), Color(1, 1, 1, 0.5))
			draw_line(-size / 2 + Vector2(6, 6), Vector2(size.x / 2 - 6, -size.y / 2 + 6), Color(1, 1, 1, 0.85), 3.0)
			draw_line(Vector2(-size.x / 2 + 6, -size.y / 2 + 6), Vector2(-size.x / 2 + 6, size.y / 2 - 6), Color(1, 1, 1, 0.6), 3.0)
			draw_line(Vector2(-size.x * 0.2, -size.y * 0.4), Vector2(size.x * 0.05, size.y * 0.1).limit_length(long), Color(1, 1, 1, 0.35), 2.0)
			edge = Color(0.35, 0.6, 0.85)
		"stone":
			draw_rect(r, col.darkened(0.3))  # mortar
			var rows := maxi(1, int(round(size.y / 30.0)))
			var bh := size.y / rows
			for i in rows:
				var y0 := -size.y / 2 + bh * i
				var per := maxi(1, int(round(size.x / 56.0)))
				var bw := size.x / per
				var shift := bw * 0.5 if i % 2 == 1 and per > 1 else 0.0
				var x := -size.x / 2 - shift
				while x < size.x / 2:
					var xa := maxf(x, -size.x / 2) + 1.5
					var xb := minf(x + bw, size.x / 2) - 1.5
					if xb - xa > 4.0:
						var bc := col.darkened(rng.randf_range(-0.08, 0.12))
						var brick := Rect2(xa, y0 + 1.5, xb - xa, bh - 3.0)
						_grad_rect(brick, bc.lightened(0.06), bc.darkened(0.08))
						draw_line(brick.position, Vector2(brick.end.x, brick.position.y), Color(1, 1, 1, 0.22), 2.0)
						draw_line(Vector2(brick.position.x, brick.end.y), brick.end, Color(0, 0, 0, 0.18), 2.0)
						for k in 2:
							var p := Vector2(rng.randf_range(brick.position.x + 3, brick.end.x - 3), rng.randf_range(brick.position.y + 3, brick.end.y - 3))
							draw_circle(p, rng.randf_range(1.5, 3.5), bc.darkened(0.2))
					x += bw
		"boom":
			# a wooden crate with metal corners, hazard stripes and a big BOOM label
			var wood := Color(0.72, 0.42, 0.22)
			_grad_rect(r, wood.lightened(0.05), wood.darkened(0.15))
			for k in 3:
				var y := -size.y / 2 + size.y * (k + 1) / 4.0
				draw_line(Vector2(-size.x / 2, y), Vector2(size.x / 2, y), wood.darkened(0.35), 2.0)
			draw_line(-size / 2 + Vector2(4, 4), size / 2 - Vector2(4, 4), wood.darkened(0.3), 5.0)
			var band := Rect2(-size.x / 2, -size.y * 0.2, size.x, size.y * 0.4)
			draw_rect(band, col)
			var sw := size.y * 0.4
			var x := -size.x / 2 - sw
			while x < size.x / 2:
				var pts := PackedVector2Array([Vector2(x, band.end.y), Vector2(x + sw * 0.5, band.end.y), Vector2(x + sw, band.position.y), Vector2(x + sw * 0.5, band.position.y)])
				for q in pts.size():
					pts[q].x = clampf(pts[q].x, -size.x / 2, size.x / 2)
				draw_colored_polygon(pts, Color(1, 0.85, 0.2))
				x += sw
			var font := ThemeDB.fallback_font
			var fs := int(clampf(minf(short * 0.36, size.x / 3.6), 9.0, 26.0))
			draw_string_outline(font, Vector2(-size.x / 2, fs * 0.35), "BOOM", HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 6, Color(0.15, 0.05, 0.05))
			draw_string(font, Vector2(-size.x / 2, fs * 0.35), "BOOM", HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(1, 1, 1))
			for cx in [-1.0, 1.0]:
				for cy in [-1.0, 1.0]:
					var cp := Vector2(cx * size.x / 2, cy * size.y / 2)
					draw_colored_polygon(PackedVector2Array([cp, cp + Vector2(-cx * 14, 0), cp + Vector2(0, -cy * 14)]), Color(0.45, 0.45, 0.5))
					draw_circle(cp + Vector2(-cx * 5, -cy * 5), 2.0, Color(0.85, 0.85, 0.9))
			edge = Color(0.3, 0.12, 0.05)
	# bevel: light top/left, dark bottom/right -> chunky 3D look
	var bv := clampf(minf(size.x, size.y) * 0.16, 3.0, 8.0)
	var light := Color(1, 1, 1, 0.2 if mat != "ice" else 0.45)
	var dark := Color(0, 0, 0, 0.22)
	draw_rect(Rect2(r.position, Vector2(size.x, bv)), light)
	draw_rect(Rect2(r.position + Vector2(0, bv), Vector2(bv, size.y - bv)), light)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - bv), Vector2(size.x, bv)), dark)
	draw_rect(Rect2(Vector2(r.end.x - bv, r.position.y), Vector2(bv, size.y - bv)), dark)
	draw_rect(r, edge, false, 3.0)
	# cracks spread from impact points as it gets damaged; chips knocked off the corners
	var h := hurt_ratio()
	if h > 0.15:
		var crng := RandomNumberGenerator.new()
		crng.seed = _seed + 17
		var crack := Color(0.1, 0.05, 0.02, 0.7) if mat != "ice" else Color(1, 1, 1, 0.95)
		var n := 1 + int(h * 4.0)
		for c in n:
			var p := Vector2(crng.randf_range(-0.5, 0.5) * size.x, -size.y / 2 if c % 2 == 0 else size.y / 2)
			var dir := Vector2(crng.randf_range(-0.6, 0.6), 1.0 if c % 2 == 0 else -1.0).normalized()
			var steps := 2 + int(h * 5.0)
			var pts := PackedVector2Array([p])
			for k in steps:
				dir = dir.rotated(crng.randf_range(-0.7, 0.7))
				p += dir * minf(size.x, size.y) * crng.randf_range(0.2, 0.35)
				p = p.clamp(-size / 2, size / 2)
				pts.append(p)
				if crng.randf() < 0.35:
					var q := p + dir.rotated(crng.randf_range(0.8, 1.4) * (1.0 if crng.randf() < 0.5 else -1.0)) * minf(size.x, size.y) * 0.25
					draw_line(p, q.clamp(-size / 2, size / 2), crack, 1.5)
			draw_polyline(pts, crack, 2.5 if mat != "ice" else 2.0)
		if h > 0.5 and mat != "ice":
			for k in 2:
				var cp := Vector2((1.0 if k == 0 else -1.0) * size.x / 2, (-1.0 if k == 0 else 1.0) * size.y / 2)
				var cs := minf(size.x, size.y) * 0.35 * h
				draw_colored_polygon(PackedVector2Array([cp, cp + Vector2(-signf(cp.x) * cs, 0), cp + Vector2(-signf(cp.x) * cs * 0.4, -signf(cp.y) * cs * 0.6), cp + Vector2(0, -signf(cp.y) * cs)]), Color(0, 0, 0, 0.35))
