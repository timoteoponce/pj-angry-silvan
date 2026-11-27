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


func _physics_process(_dt: float) -> void:
	if dead:
		return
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


func hurt_ratio() -> float:
	return clampf(1.0 - hp / max_hp, 0.0, 1.0)


func _on_hurt(_amount: float) -> void:
	pass
