extends "res://src/game/breakable.gd"
## A Grumblebug. Pop them all to clear the level.

const Art = preload("res://src/game/art.gd")

var radius := 30.0
var variant := 0
var _blink := 0.0
var _laugh_t := 0.0
var _scared := false
var _hop_t := randf_range(1.0, 6.0)
var _hop := 0.0  # visual-only hop (doesn't move the physics body, so forts stay put)
var _blink_t := randf_range(1.0, 4.0)


func laugh(dur := 1.8) -> void:
	_laugh_t = dur + randf() * 0.4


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
	_laugh_t = maxf(0.0, _laugh_t - dt)
	_blink_t -= dt
	if _blink_t < -0.12:
		_blink_t = randf_range(1.5, 4.5)
	# scared when a bird is flying at us
	_scared = false
	if level:
		for b in level.flying:
			if is_instance_valid(b) and not b.hit_something:
				var d: Vector2 = global_position - b.global_position
				if d.length() < 650.0 and d.dot(b.linear_velocity) > 0.0:
					_scared = true
	# idle: a little hop now and then (only while resting)
	_hop_t -= dt
	if _hop_t <= 0.0:
		_hop_t = randf_range(2.5, 7.0)
		if linear_velocity.length() < 5.0:
			_hop = 0.001
	if _hop > 0.0:
		_hop += dt * 2.6
		if _hop >= 1.0:
			_hop = 0.0
	_blink += dt
	if _blink > 0.033:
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
	var tt := Time.get_ticks_msec() * 0.001 + get_instance_id() % 7
	var br := sin(tt * 4.0) * 0.035
	br += flash * 0.22 * cos(flash * 18.0)  # jelly wobble when smacked
	var up := 0.0
	var rot := 0.0
	Art.expr = 0
	if flash > 0.2:
		Art.expr = 1
	elif _laugh_t > 0.0:
		Art.expr = 2
		br += sin(tt * 30.0) * 0.06
		up = absf(sin(tt * 9.0)) * radius * 0.25
		rot = sin(tt * 9.0) * 0.12
	elif _scared:
		Art.expr = 1
		rot = sin(tt * 50.0) * 0.04  # trembling
	if _hop > 0.0:
		up += sin(_hop * PI) * radius * 0.5
		br -= sin(_hop * PI * 2.0) * 0.08
	Art.blink = _blink_t < 0.0
	Art.phase = float(get_instance_id() % 13)
	draw_set_transform(Vector2(0, radius * br - up).rotated(-rotation), rot, Vector2(1.0 + br, 1.0 - br))
	Art.bug(self, Vector2.ZERO, radius, variant, hurt_ratio(), look)
	Art.reset_anim()
