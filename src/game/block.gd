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


func _draw() -> void:
	var m: Dictionary = MATS[mat]
	var col: Color = m.color
	var r := Rect2(-size / 2, size)
	var edge := col.darkened(0.45)
	match mat:
		"wood":
			draw_rect(r, col)
			var rng := RandomNumberGenerator.new()
			rng.seed = _seed
			var horizontal := size.x >= size.y
			for i in 3:
				if horizontal:
					var y := lerpf(-size.y / 2, size.y / 2, (i + 1) / 4.0)
					draw_line(Vector2(-size.x / 2 + 6, y), Vector2(size.x / 2 - 6 - rng.randf() * 30, y), col.darkened(0.2), 2.0)
				else:
					var x := lerpf(-size.x / 2, size.x / 2, (i + 1) / 4.0)
					draw_line(Vector2(x, -size.y / 2 + 6), Vector2(x, size.y / 2 - 6 - rng.randf() * 30), col.darkened(0.2), 2.0)
			draw_circle(Vector2(size.x * 0.2, 0) if horizontal else Vector2(0, size.y * 0.2), minf(size.x, size.y) * 0.12, col.darkened(0.3))
		"ice":
			draw_rect(r, col)
			draw_line(-size / 2 + Vector2(6, 6), Vector2(size.x / 2 - 6, -size.y / 2 + 6), Color(1, 1, 1, 0.8), 3.0)
			draw_line(Vector2(-size.x / 2 + 6, -size.y / 2 + 6), Vector2(-size.x / 2 + 6, size.y / 2 - 6), Color(1, 1, 1, 0.6), 3.0)
			edge = Color(0.35, 0.6, 0.85)
		"stone":
			draw_rect(r, col)
			# brick seams
			var rows := maxi(1, int(size.y / 30.0))
			for i in range(1, rows):
				var yy := -size.y / 2 + size.y * i / rows
				draw_line(Vector2(-size.x / 2, yy), Vector2(size.x / 2, yy), col.darkened(0.25), 2.0)
			if size.x > size.y:
				var cols := maxi(1, int(size.x / 60.0))
				for i in range(1, cols):
					var xx := -size.x / 2 + size.x * i / cols
					draw_line(Vector2(xx, -size.y / 2), Vector2(xx, size.y / 2), col.darkened(0.25), 2.0)
			var rng := RandomNumberGenerator.new()
			rng.seed = _seed
			for i in int(size.x * size.y / 900.0) + 2:
				var p := Vector2(rng.randf_range(-0.42, 0.42) * size.x, rng.randf_range(-0.4, 0.4) * size.y)
				draw_circle(p, rng.randf_range(2.0, 5.0), col.darkened(rng.randf_range(0.1, 0.3)))
		"boom":
			draw_rect(r, col)
			draw_rect(Rect2(-size.x / 2, -size.y * 0.12, size.x, size.y * 0.24), Color(1, 0.85, 0.2))
			var s := minf(size.x, size.y) * 0.32
			draw_colored_polygon(PackedVector2Array([Vector2(-s * 0.15, -s), Vector2(s * 0.15, -s), Vector2(s * 0.08, s * 0.3), Vector2(-s * 0.08, s * 0.3)]), Color(0.15, 0.1, 0.1))
			draw_circle(Vector2(0, s * 0.62), s * 0.16, Color(0.15, 0.1, 0.1))
	# bevel: light top/left, dark bottom/right -> chunky 3D look
	var bv := clampf(minf(size.x, size.y) * 0.16, 3.0, 8.0)
	var light := Color(1, 1, 1, 0.28 if mat != "ice" else 0.5)
	var dark := Color(0, 0, 0, 0.22)
	draw_rect(Rect2(r.position, Vector2(size.x, bv)), light)
	draw_rect(Rect2(r.position + Vector2(0, bv), Vector2(bv, size.y - bv)), light)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - bv), Vector2(size.x, bv)), dark)
	draw_rect(Rect2(Vector2(r.end.x - bv, r.position.y), Vector2(bv, size.y - bv)), dark)
	draw_rect(r, edge, false, 3.0)
	# cracks as it gets damaged
	var h := hurt_ratio()
	if h > 0.3:
		var crack := Color(0, 0, 0, 0.55) if mat != "ice" else Color(1, 1, 1, 0.9)
		var a := Vector2(-size.x * 0.3, -size.y * 0.5)
		draw_polyline(PackedVector2Array([a, a + Vector2(size.x * 0.08, size.y * 0.35), a + Vector2(size.x * 0.02, size.y * 0.6), a + Vector2(size.x * 0.12, size.y)]), crack, 2.0)
	if h > 0.6:
		var crack2 := Color(0, 0, 0, 0.55) if mat != "ice" else Color(1, 1, 1, 0.9)
		var b := Vector2(size.x * 0.25, size.y * 0.5)
		draw_polyline(PackedVector2Array([b, b + Vector2(-size.x * 0.1, -size.y * 0.4), b + Vector2(0, -size.y * 0.7), b + Vector2(-size.x * 0.06, -size.y)]), crack2, 2.0)
