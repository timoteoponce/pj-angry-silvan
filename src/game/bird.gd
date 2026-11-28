extends RigidBody2D
## One of our heroes. Sits frozen on the slingshot until launched, then flies under physics.
## Each bird has a one-shot power triggered mid-flight.

const Art = preload("res://src/game/art.gd")

const RADIUS := [27.0, 37.0, 31.0]
const MASS := [2.8, 5.0, 3.0]

var kind := Art.SILVAN
var radius := 26.0
var level: Node
var launched := false
var power_used := false
var is_clone := false
var done := false
var hit_something := false
var mood := 0
var _flight_t := 0.0
var _still_t := 0.0
var _trail_t := 0.0
var _dash_t := 0.0
var _blink_t := 2.0
var _prev_vel := Vector2.ZERO
var tension := 0.0  # how hard the slingshot is pulling (set by the level), > 1 when overcharged
# jelly: a damped wobble along an axis; positive amp stretches, negative squashes
var _jelly_amp := 0.0
var _jelly_dir := Vector2.RIGHT
var _jelly_t := 10.0
var _last_hit_ms := 0


func setup(k: int, clone := false) -> void:
	kind = k
	is_clone = clone
	radius = RADIUS[k] * (0.75 if clone else 1.0)
	mass = MASS[k] * (0.7 if clone else 1.0)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	pm.bounce = 0.2
	physics_material_override = pm
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 1.0
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = not clone
	body_entered.connect(_on_body_entered)


func launch(velocity: Vector2) -> void:
	freeze = false
	launched = true
	linear_velocity = velocity
	angular_velocity = 0.0
	mood = 1
	tension = 0.0
	jelly(velocity, 0.45)
	Sfx.play(["silvan", "ulises", "emilia"][kind], 0.05)


func jelly(dir: Vector2, amp: float) -> void:
	if dir.length() > 0.01:
		_jelly_dir = dir.normalized()
	_jelly_amp = amp
	_jelly_t = 0.0


func _jelly_k() -> float:
	return _jelly_amp * exp(-_jelly_t * 7.0) * cos(_jelly_t * 30.0)


func can_use_power() -> bool:
	return launched and not power_used and not done and not is_clone


func use_power() -> void:
	if not can_use_power():
		return
	power_used = true
	mood = 1
	match kind:
		Art.SILVAN:
			# Tantrum dash: rocket forward, heavier and flatter for a moment
			var dir := linear_velocity.normalized() if linear_velocity.length() > 50.0 else Vector2.RIGHT
			linear_velocity = dir * maxf(linear_velocity.length() * 1.9, 1700.0)
			mass *= 2.5
			gravity_scale = 0.15
			_dash_t = 0.45
			Sfx.play("silvan_rage", 0.05)
			level.popup_text(global_position + Vector2(0, -50), "GRRRAAH!", Art.COLORS[kind], 40)
		Art.ULISES:
			# Ha-ha blast: a laugh so loud it shoves and cracks everything nearby
			Sfx.play("ulises_yell", 0.0, 3.0)
			level.blast(global_position, 340.0, 1500.0, 110.0, self)
			level.popup_text(global_position + Vector2(0, -70), "HA HA HA!!", Art.COLORS[kind], 56)
			linear_velocity *= 0.4
		Art.EMILIA:
			# Triple spell: split into three magical copies
			Sfx.play("emilia_magic", 0.0)
			level.popup_text(global_position + Vector2(0, -60), "Abracadabra!", Art.COLORS[kind], 40)
			for ang in [-0.22, 0.22]:
				var b = level.spawn_bird(kind, true)
				b.global_position = global_position + Vector2(0, 40 * signf(ang)).rotated(linear_velocity.angle())
				b.launched = true
				b.mood = 1
				b.linear_velocity = linear_velocity.rotated(ang) * 1.05
			level.sparkles(global_position, Art.COLORS[kind].lightened(0.4))
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	# direct impact: the faster and heavier the bird, the harder the smack
	if launched and body.has_method("take_damage"):
		var dmg := _prev_vel.length() * mass * 0.035 * (1.6 if body.is_in_group("enemies") else 1.0)
		if dmg > 8.0:
			body.take_damage.call_deferred(dmg)
	var speed := _prev_vel.length()
	var now := Time.get_ticks_msec()
	if launched and speed > 260.0 and now - _last_hit_ms > 120:
		_last_hit_ms = now
		jelly(_prev_vel, -clampf(speed / 2600.0, 0.15, 0.5))
		level.bird_hit(self, global_position + _prev_vel.normalized() * radius, speed, body)
	if launched and not hit_something:
		hit_something = true
		level.feathers(global_position, Art.COLORS[kind])
		if _dash_t > 0.0 or power_used and kind == Art.SILVAN:
			_dash_t = 0.0
			gravity_scale = 1.0
			mass = MASS[kind]
			linear_velocity *= 0.5
		mood = 2 if kind != Art.ULISES else 1


func _process(dt: float) -> void:
	_blink_t -= dt
	_jelly_t += dt
	if _blink_t < -0.13:
		_blink_t = randf_range(1.5, 4.0)
	queue_redraw()


func _physics_process(dt: float) -> void:
	if not launched or done:
		return
	_flight_t += dt
	_prev_vel = linear_velocity
	if _dash_t > 0.0:
		_dash_t -= dt
		if _dash_t <= 0.0:
			gravity_scale = 1.0
	_trail_t += dt
	if _trail_t > 0.05 and not hit_something:
		_trail_t = 0.0
		level.trail_puff(global_position, radius)
		if kind == Art.EMILIA:
			level.shards.burst(global_position - linear_velocity.normalized() * radius, "star", 2, 90.0, 9.0, 1e9)
	if _flight_t > 0.4 and linear_velocity.length() < 30.0:
		_still_t += dt
	else:
		_still_t = 0.0
	var gone: bool = global_position.y > 700.0 or global_position.x > level.level_width + 1500.0 or global_position.x < -1500.0
	if _still_t > 0.9 or _flight_t > 9.0 or gone:
		finish()
	queue_redraw()


func finish() -> void:
	if done:
		return
	done = true
	level.poof(global_position, Art.COLORS[kind])
	Sfx.play("poof", 0.1, -6.0)
	queue_free()


func _draw() -> void:
	var look := Vector2(1, 0)
	if not launched and level:
		look = Vector2(1, -0.2).normalized()
	var tr := Transform2D.IDENTITY
	if launched and not hit_something:
		# squash & stretch along the flight direction
		var v := linear_velocity
		var st := clampf(v.length() / 5500.0, 0.0, 0.2)
		tr = _axis_scale(v.angle() - rotation, 1.0 + st, 1.0 - st * 0.6)
	elif not launched and tension > 0.05:
		# squeezed by the band: flattened along the pull, bulging sideways
		var pull_dir: Vector2 = position - level.anchor if level else Vector2.LEFT
		var sq := clampf(tension, 0.0, 1.5) * 0.16
		tr = _axis_scale(pull_dir.angle(), 1.0 - sq, 1.0 + sq * 0.7)
		look = -pull_dir.normalized() if pull_dir.length() > 1.0 else look
	var j := _jelly_k()
	if absf(j) > 0.005:
		tr = tr * _axis_scale(_jelly_dir.angle() - rotation, 1.0 + j, 1.0 - j * 0.6)
	draw_set_transform_matrix(tr)
	Art.blink = _blink_t < 0.0 and mood != 1
	Art.phase = float(get_instance_id() % 97)
	var t := Art.now()
	if not launched:
		# on the slingshot: breathe, flutter now and then, eager when pulled
		var br := sin(t * 3.2) * 0.03
		draw_set_transform_matrix(tr * Transform2D(0.0, Vector2(1.0 - br, 1.0 + br), 0.0, Vector2(0, radius * br)))
		Art.wing = maxf(0.0, sin(t * 0.9)) ** 12 * (0.5 + 0.5 * sin(t * 30.0)) + tension * 0.25
		match kind:
			Art.SILVAN:  # grumbling, can't wait to be launched
				Art.beak = maxf(0.0, sin(t * 1.3)) ** 6 * (0.5 + 0.5 * sin(t * 25.0))
			Art.ULISES:  # can't stop chuckling
				Art.beak = maxf(0.0, sin(t * 0.7)) ** 8 * absf(sin(t * 14.0))
			Art.EMILIA:  # wand at the ready
				Art.wing = 0.3 + 0.1 * sin(t * 2.0) + tension * 0.3
	elif not hit_something:
		match kind:
			Art.SILVAN:  # tiny baby wings: flapping frantically the whole way, screaming
				Art.wing = 0.5 + 0.5 * sin(t * 38.0)
				Art.beak = 0.8 + 0.2 * sin(t * 15.0)
			Art.ULISES:  # wings spread wide, yelling his head off
				Art.wing = 0.85 + 0.1 * sin(t * 7.0)
				Art.beak = 0.6 + 0.4 * sin(t * 20.0)
			_:  # Emilia glides gracefully, wand held high
				Art.wing = 0.5 + 0.5 * sin(t * 22.0) if _flight_t < 0.35 else 0.72 + 0.05 * sin(t * 4.0)
				Art.beak = 0.2
	else:
		# tumbling: flail for a moment
		Art.wing = 0.5 + 0.5 * sin(t * 34.0) if _still_t < 0.4 and linear_velocity.length() > 80.0 else 0.15
	Art.bird(self, kind, Vector2.ZERO, radius, mood, look)
	Art.reset_anim()


static func _axis_scale(a: float, along: float, across: float) -> Transform2D:
	return Transform2D(a, Vector2.ZERO) * Transform2D(0.0, Vector2(along, across), 0.0, Vector2.ZERO) * Transform2D(-a, Vector2.ZERO)
