extends "res://src/game/breakable.gd"
## A Grumblebug. Pop them all to clear the level.

const Art = preload("res://src/game/art.gd")

var radius := 30.0
var variant := 0
var _blink := 0.0


func setup(r: float, v: int) -> void:
	radius = r
	variant = v
	max_hp = 20.0 + r * 0.8 + (70.0 if v == 1 else 0.0) + (150.0 if v == 2 else 0.0)
	hp = max_hp
	points = 5000
	mass = r * r / 400.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.15
	physics_material_override = pm
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = r
	shape.shape = circle
	add_child(shape)
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	add_to_group("enemies")
	_setup_body()


func _process(dt: float) -> void:
	super(dt)
	_blink += dt
	if _blink > 0.05:
		_blink = 0.0
		queue_redraw()


func _on_hurt(_amount: float) -> void:
	Sfx.play("bug_hit", 0.2)


func die(by_damage: bool) -> void:
	if dead:
		return
	Sfx.play("bug_pop")
	super.die(by_damage)


func _draw() -> void:
	var look := Vector2(-1, 0)
	if level and level.has_method("focus_point"):
		look = (level.focus_point() - global_position).normalized().rotated(-rotation)
	var br := sin(Time.get_ticks_msec() * 0.004 + get_instance_id() % 7) * 0.035
	br += flash * 0.22 * cos(flash * 18.0)  # jelly wobble when smacked
	draw_set_transform(Vector2(0, radius * br), 0.0, Vector2(1.0 + br, 1.0 - br))
	Art.bug(self, Vector2.ZERO, radius, variant, hurt_ratio(), look)
