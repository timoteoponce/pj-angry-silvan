extends RigidBody2D
## Base for anything that takes damage from hits: blocks and Grumblebugs.
## Damage comes from contact impulses (how hard something smacked into us).

const IMPULSE_THRESHOLD := 240.0
const DAMAGE_PER_IMPULSE := 0.085

var level: Node
var max_hp := 100.0
var hp := 100.0
var points := 500
var dead := false
var _pending := 0.0
var _last_hit_sound := 0
var flash := 0.0  # white hit flash, 1 -> 0
var _hit_imp := 0.0
var _hit_pos := Vector2.ZERO
var _hit_ground := false
var _last_fx := 0


func _setup_body() -> void:
	contact_monitor = true
	max_contacts_reported = 8
	can_sleep = true
	linear_damp = 0.05
	angular_damp = 0.4
	add_to_group("physics_items")


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if dead or level == null or not level.armed:
		return
	for i in state.get_contact_count():
		var imp := state.get_contact_impulse(i).length()
		if imp > IMPULSE_THRESHOLD:
			_pending += (imp - IMPULSE_THRESHOLD) * DAMAGE_PER_IMPULSE
		if imp > _hit_imp:
			_hit_imp = imp
			_hit_pos = state.get_contact_collider_position(i)
			_hit_ground = state.get_contact_collider_object(i) is StaticBody2D


func _physics_process(_dt: float) -> void:
	if dead:
		return
	if _hit_imp > 0.0:
		var now := Time.get_ticks_msec()
		if _hit_imp > 700.0 and now - _last_fx > 160 and level and level.has_method("contact_fx"):
			_last_fx = now
			level.contact_fx(self, _hit_pos, _hit_imp, _hit_ground)
		_hit_imp = 0.0
	if _pending > 0.0:
		var d := _pending
		_pending = 0.0
		take_damage(d)
	if level and (global_position.y > 700.0 or global_position.x < -2500.0 or global_position.x > level.level_width + 2500.0):
		die(false)


func take_damage(amount: float) -> void:
	if dead or amount < 2.0:
		return
	var dealt := minf(amount, hp)
	hp -= amount
	flash = clampf(amount / 40.0, 0.35, 1.0)
	set_process(true)
	if level:
		level.add_score(int(dealt / 5.0) * 10, Vector2.ZERO)
	var now := Time.get_ticks_msec()
	if now - _last_hit_sound > 120:
		_last_hit_sound = now
		_on_hurt(amount)
	queue_redraw()
	if hp <= 0.0:
		die(true)


func die(by_damage: bool) -> void:
	if dead:
		return
	dead = true
	if level:
		level.on_destroyed(self, by_damage)
	queue_free()


func _process(dt: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 6.0)
		var k := 1.0 + flash * 0.9
		modulate = Color(k, k, k)
		queue_redraw()


func hurt_ratio() -> float:
	return clampf(1.0 - hp / max_hp, 0.0, 1.0)


func _on_hurt(_amount: float) -> void:
	pass
