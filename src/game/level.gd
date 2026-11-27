extends Node2D
## One playable level: world, slingshot, camera, HUD, scoring, win/lose and the autopilot.

signal navigate(action: String)  # "levels", "restart", "next"
signal finished(result: Dictionary)

const Art = preload("res://src/game/art.gd")
const Bird = preload("res://src/game/bird.gd")
const Block = preload("res://src/game/block.gd")
const Enemy = preload("res://src/game/enemy.gd")
const Terrain = preload("res://src/game/terrain.gd")
const Backdrop = preload("res://src/game/backdrop.gd")
const SkyView = preload("res://src/game/sky.gd")
const Shadows = preload("res://src/game/shadows.gd")
const Sling = preload("res://src/game/sling.gd")
const Ring = preload("res://src/game/ring.gd")
const Stars = preload("res://src/ui/stars.gd")
const Levels = preload("res://src/game/levels.gd")

enum State { INTRO, AIM, DRAG, FLYING, SETTLE, DONE }

const MAX_PULL := 165.0
const POWER := 10.8
const GRAVITY := 980.0
const KEY_AIM_SPEED := 220.0
const BIRD_BONUS := 10000

var anchor := Vector2(0, -200)
var level_index := 0
var data: Dictionary
var level_width := 2000.0
var autoplay := false
var armed := false

var state := State.INTRO
var state_t := 0.0
var queue: Array = []
var current: Node = null  # bird on the slingshot
var flying: Array = []
var enemies_alive := 0
var score := 0
var two_star := 0
var three_star := 0
var pull := Vector2.ZERO
var last_pull := Vector2.ZERO
var drag_from := Vector2.ZERO
var drag_absolute := false
var trail: PackedVector2Array = PackedVector2Array()
var _win_t := -1.0
var _shake := 0.0
var _rng := RandomNumberGenerator.new()
var _auto_target := Vector2.ZERO
var _hint_t := 0.0

var _kills_this_shot := 0
var _t := 0.0
var _slowmo_t := 0.0
var _parallax: Array = []
var _top := -600.0

# camera director: "intro" (fly-over of the fort), "overview" (whole level), "follow" (chase the bird), "hold"
var cam_mode := "intro"
var _cam_t := 0.0
var _ov_pos := Vector2.ZERO
var _ov_zoom := 1.0
var _hold_pos := Vector2.ZERO

var world: Node2D
var fx: Node2D
var camera: Camera2D
var hud: CanvasLayer
var lbl_score: Label
var lbl_hint: Label
var end_box: Control


func _ready() -> void:
	data = Levels.all()[level_index]
	level_width = data.width
	_rng.seed = 1234 + level_index
	queue = data.birds.duplicate()

	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -20
	add_child(sky_layer)
	var sky := SkyView.new()
	sky_layer.add_child(sky)
	for spec in [["mountains", 0.8, -14], ["hills_far", 0.6, -13], ["hills_near", 0.35, -12], ["trees", 0.18, -11], ["bushes", 0.06, -10]]:
		var bg := Backdrop.new()
		bg.width = level_width
		bg.kind = spec[0]
		bg.factor = spec[1]
		bg.z_index = spec[2]
		bg._seed = level_index
		add_child(bg)
		_parallax.append(bg)
	world = Node2D.new()
	add_child(world)
	fx = Node2D.new()
	fx.z_index = 20
	add_child(fx)

	var ground := Terrain.new()
	ground.setup(Rect2(-5000, 0, level_width + 10000, 800), "ground")
	ground.z_index = -8
	world.add_child(ground)
	var shadows := Shadows.new()
	shadows.level = self
	shadows.z_index = -7
	world.add_child(shadows)

	var top := -600.0
	for it in data["items"]:
		match it.t:
			"rock":
				var rk := Terrain.new()
				rk.setup(Rect2(it.x - it.w / 2.0, it.y - it.h / 2.0, it.w, it.h), "rock")
				rk.z_index = -6
				world.add_child(rk)
			"block":
				var b := Block.new()
				b.level = self
				b.setup(it.mat, it.w, it.h)
				b.position = Vector2(it.x, it.y)
				b.sleeping = true
				world.add_child(b)
			"bug":
				var e := Enemy.new()
				e.level = self
				e.setup(it.r, it.v)
				e.position = Vector2(it.x, it.y)
				e.sleeping = true
				world.add_child(e)
				enemies_alive += 1
		top = minf(top, float(it.y) - 120.0)
	_compute_star_targets()

	var back := Sling.new()
	back.level = self
	back.z_index = -1
	world.add_child(back)
	var front := Sling.new()
	front.level = self
	front.front = true
	front.z_index = 5
	world.add_child(front)

	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()
	_top = top
	_compute_overview()
	get_viewport().size_changed.connect(_compute_overview)
	# open on the Grumblebugs' fort, then swoop back to the slingshot
	cam_mode = "overview" if autoplay else "intro"
	camera.zoom = Vector2.ONE * maxf(_ov_zoom * 1.35, 0.9)
	camera.position = _clamp_cam(Vector2(level_width * 0.72, -400), camera.zoom.x)

	_build_hud()
	get_tree().create_timer(0.6, false, true).timeout.connect(func(): armed = true)
	_hint_t = 4.0
	_set_hint(data.hint)
	_load_next_bird()


const GROUND_VIEW := 170.0  # how much ground shows under the grass line


func _compute_overview() -> void:
	var rect := Rect2(Vector2(-480, _top - 60), Vector2(level_width + 600, -_top + 60 + GROUND_VIEW))
	var vp := get_viewport_rect().size
	_ov_zoom = minf(vp.x / rect.size.x, vp.y / rect.size.y)
	_ov_pos = Vector2(rect.get_center().x, GROUND_VIEW - vp.y / _ov_zoom / 2.0)


## Keep the view inside the level horizontally and never below the ground.
func _clamp_cam(p: Vector2, z: float) -> Vector2:
	var half := get_viewport_rect().size / z / 2.0
	var left := -700.0 + half.x
	var right := level_width + 700.0 - half.x
	p.x = clampf(p.x, left, maxf(left, right))
	p.y = GROUND_VIEW - half.y
	return p


func _update_camera(dt: float) -> void:
	_cam_t += dt
	var tz := _ov_zoom
	var tp := _ov_pos
	var speed := 3.0
	match cam_mode:
		"intro":
			tz = camera.zoom.x
			tp = camera.position
			if _cam_t > 1.3 or pull != Vector2.ZERO:
				cam_mode = "overview"
		"follow":
			tz = clampf(_ov_zoom * 1.4, _ov_zoom, 1.05)
			var b = null
			for f in flying:
				if is_instance_valid(f) and not f.done:
					b = f
					break
			if b:
				_hold_pos = b.global_position + b.linear_velocity * 0.12
				tp = _hold_pos
				speed = 5.0
				# zoom out (never up into empty sky) so the bird and the ground stay in view
				var need: float = GROUND_VIEW - (b.global_position.y - 220.0)
				tz = clampf(minf(tz, get_viewport_rect().size.y / need), _ov_zoom * 0.7, tz)
			else:
				cam_mode = "hold"
				_cam_t = 0.0
				tp = _hold_pos
		"hold":
			tz = clampf(_ov_zoom * 1.4, _ov_zoom, 1.05)
			tp = _hold_pos
			if _cam_t > 1.4:
				cam_mode = "overview"
		_:
			speed = 2.2
	var k := 1.0 - exp(-dt * speed)
	var z := lerpf(camera.zoom.x, tz, k)
	camera.zoom = Vector2(z, z)
	camera.position = _clamp_cam(camera.position.lerp(_clamp_cam(tp, z), k), z)
	var c := camera.get_screen_center_position()
	for bg in _parallax:
		bg.position = Vector2(c.x * bg.factor, (c.y - _ov_pos.y) * bg.factor * 0.5)


func _process(dt: float) -> void:
	_t += dt
	_update_camera(dt)
	if _slowmo_t > 0.0:
		_slowmo_t -= dt / maxf(Engine.time_scale, 0.01)
		if _slowmo_t <= 0.0:
			Engine.time_scale = 1.0
	queue_redraw()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _compute_star_targets() -> void:
	var blocks_total := 0.0
	for b in get_tree().get_nodes_in_group("physics_items"):
		if not b.is_in_group("enemies"):
			blocks_total += b.points + b.max_hp * 2.0
	var base := enemies_alive * 5000
	var spare := maxi(0, data.birds.size() - 2)
	two_star = int(base + blocks_total * 0.25)
	three_star = int(base + blocks_total * 0.5 + BIRD_BONUS * spare)


# --- birds -----------------------------------------------------------------------------------------

func spawn_bird(kind: int, clone := false) -> Node:
	var b := Bird.new()
	b.level = self
	b.setup(kind, clone)
	b.z_index = 2
	b.add_to_group("birds")
	world.add_child(b)
	if clone:
		flying.append(b)
	return b


func sling_bird() -> Node:
	return current if current and state in [State.AIM, State.DRAG, State.INTRO] else null


func _queue_pos(i: int) -> Vector2:
	return Vector2(-110 - i * 82, -24)


func _load_next_bird() -> bool:
	if queue.is_empty():
		current = null
		return false
	var kind: int = queue.pop_front()
	if cam_mode != "intro":
		cam_mode = "overview"
	current = spawn_bird(kind)
	current.position = _queue_pos(0) + Vector2(0, -Bird.RADIUS[kind] + 24)
	state = State.INTRO
	state_t = 0.0
	pull = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(current, "position", anchor + Vector2(0, -90), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(current, "position", anchor, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if state == State.INTRO:
			state = State.AIM
			state_t = 0.0)
	if _hint_t <= 0.0:
		_set_hint("%s - %s" % [Art.NAMES[kind], Art.POWERS[kind]])
	queue_redraw()
	return true


func _launch() -> void:
	if current == null:
		return
	last_pull = pull
	trail.clear()
	var b := current
	current = null
	b.position = anchor + pull
	b.launch(-pull * POWER)
	flying = [b]
	_kills_this_shot = 0
	cam_mode = "follow"
	_cam_t = 0.0
	state = State.FLYING
	state_t = 0.0
	pull = Vector2.ZERO
	Sfx.play("launch", 0.05)
	_set_hint("%s - %s" % [Art.NAMES[b.kind], Art.POWERS[b.kind]])
	queue_redraw()


func _use_power() -> void:
	for b in flying:
		if is_instance_valid(b) and b.can_use_power():
			b.use_power()
			return


func focus_point() -> Vector2:
	for b in flying:
		if is_instance_valid(b):
			return b.global_position
	return anchor


# --- input -----------------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if state == State.DONE or autoplay:
		return
	if e.is_action_pressed("back"):
		navigate.emit("levels")
		return
	if e.is_action_pressed("restart"):
		navigate.emit("restart")
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if state == State.AIM:
				drag_from = get_global_mouse_position()
				drag_absolute = drag_from.distance_to(anchor) < 110.0
				state = State.DRAG
				Sfx.play("stretch", 0.05, -4.0)
			elif state == State.FLYING:
				_use_power()
		elif state == State.DRAG:
			if pull.length() > 25.0:
				_launch()
			else:
				state = State.AIM
				pull = Vector2.ZERO
				current.position = anchor
		return
	if e is InputEventMouseMotion and state == State.DRAG:
		var m := get_global_mouse_position()
		pull = (m - anchor) if drag_absolute else (m - drag_from) * 1.2
		pull = pull.limit_length(MAX_PULL)
		return
	if e.is_action_pressed("fire"):
		if state in [State.AIM, State.DRAG] and pull.length() > 25.0:
			_launch()
		elif state == State.AIM and last_pull.length() > 25.0:
			pull = last_pull
			_launch()
		elif state == State.FLYING:
			_use_power()


func _keyboard_aim(dt: float) -> void:
	var v := Controls.aim_vector()
	if v == Vector2.ZERO:
		return
	if pull == Vector2.ZERO and last_pull != Vector2.ZERO:
		pull = last_pull
	pull = (pull + v * KEY_AIM_SPEED * dt).limit_length(MAX_PULL)


# --- loop ------------------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	state_t += dt
	if _hint_t > 0.0:
		_hint_t -= dt
		if _hint_t <= 0.0 and (current or not flying.is_empty()):
			var b: Node = current if current else flying[0]
			if is_instance_valid(b):
				_set_hint("%s - %s" % [Art.NAMES[b.kind], Art.POWERS[b.kind]])
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt * 30.0)
		camera.offset = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake
	match state:
		State.AIM, State.DRAG:
			if autoplay:
				if state_t > 0.4:
					_auto_launch()
			elif state != State.DRAG or Controls.aim_vector() != Vector2.ZERO:
				_keyboard_aim(dt)
			if current:
				current.position = anchor + pull
			queue_redraw()
		State.FLYING:
			flying = flying.filter(func(b): return is_instance_valid(b) and not b.done)
			if autoplay:
				_auto_power()
			if flying.is_empty():
				state = State.SETTLE
				state_t = 0.0
				if _kills_this_shot == 0 and enemies_alive > 0:
					_giggle()
		State.SETTLE:
			if _win_t < 0.0 and state_t > 0.8 and (_world_settled() or state_t > 4.0):
				if not _load_next_bird():
					if enemies_alive > 0:
						_finish(false)
	if _win_t >= 0.0 and state != State.DONE:
		_win_t -= dt
		if _win_t < 0.0:
			_finish(true)


func _world_settled() -> bool:
	for b in get_tree().get_nodes_in_group("physics_items"):
		if not b.sleeping and b.linear_velocity.length() > 14.0:
			return false
	return true


# --- scoring & destruction -------------------------------------------------------------------------

func add_score(points: int, at: Vector2, color := Color.WHITE) -> void:
	if state == State.DONE and at == Vector2.ZERO:
		return
	score += points
	if lbl_score:
		lbl_score.text = "%s" % _fmt(score)
	if at != Vector2.ZERO:
		popup_text(at, _fmt(points), color, 34 if points < 5000 else 48)


func on_destroyed(body: Node, by_damage: bool) -> void:
	var pos: Vector2 = body.global_position
	wake_area(pos, 260.0)
	if body.is_in_group("enemies"):
		enemies_alive -= 1
		_kills_this_shot += 1
		if not autoplay and enemies_alive > 0:
			Engine.time_scale = 0.35
			_slowmo_t = 0.22
		add_score(body.points, pos + Vector2(0, -40), Color(0.75, 1, 0.4))
		_burst(pos, Color(0.5, 0.75, 0.25), 26, 520.0, 10.0)
		poof(pos, Color(0.8, 1, 0.6))
		if enemies_alive <= 0 and _win_t < 0.0:
			_win_t = 1.6
	elif by_damage:
		var col: Color = Block.MATS[body.mat].color
		add_score(body.points, pos, Color(1, 1, 0.8))
		_burst(pos, col, 18, 380.0, 9.0)


func wake_area(pos: Vector2, radius: float) -> void:
	for b in get_tree().get_nodes_in_group("physics_items"):
		if is_instance_valid(b) and not b.dead and b.global_position.distance_to(pos) < radius + 150.0:
			b.sleeping = false


func blast(pos: Vector2, radius: float, strength: float, damage: float, source: Node) -> void:
	var ring := Ring.new()
	ring.position = pos
	ring.radius = radius
	ring.color = Color(1, 0.95, 0.6) if not (source is Bird) else Color(0.7, 0.9, 1.0)
	fx.add_child(ring)
	_shake = 14.0
	if not (source is Bird):
		_burst(pos, Color(1, 0.6, 0.15), 40, 700.0, 14.0)
		poof(pos, Color(0.4, 0.35, 0.35))
	for b in get_tree().get_nodes_in_group("physics_items"):
		if b == source or not is_instance_valid(b) or b.dead:
			continue
		var d: Vector2 = b.global_position - pos
		var dist := d.length()
		if dist > radius:
			continue
		var f := 1.0 - dist / radius
		b.sleeping = false
		var dir := d.normalized() if dist > 1.0 else Vector2.UP
		b.apply_central_impulse((dir + Vector2(0, -0.35)).normalized() * strength * f * sqrt(b.mass))
		b.take_damage(damage * f)
	wake_area(pos, radius)


func _finish(won: bool) -> void:
	if state == State.DONE:
		return
	state = State.DONE
	var spare: Array = queue.duplicate()
	if current:
		spare.push_front(current.kind)
	if won:
		Sfx.play("win", 0.0)
		for i in spare.size():
			await get_tree().create_timer(0.35, false).timeout
			score += BIRD_BONUS
			lbl_score.text = _fmt(score)
			popup_text(_queue_pos(i) + Vector2(0, -80) if not (i == 0 and current) else anchor + Vector2(0, -60), _fmt(BIRD_BONUS), Art.COLORS[spare[i]], 44)
			Sfx.play("star", 0.1, -4.0)
	else:
		Sfx.play("bug_giggle", 0.0)
		await get_tree().create_timer(0.3, false).timeout
		Sfx.play("lose", 0.0)
	var stars := 0
	if won:
		stars = 1 + int(score >= two_star) + int(score >= three_star)
		Game.record(level_index, score, stars)
	await get_tree().create_timer(0.6, false).timeout
	_show_end(won, stars)
	finished.emit({"won": won, "score": score, "stars": stars, "level": level_index})


# --- effects ---------------------------------------------------------------------------------------

func popup_text(pos: Vector2, text: String, color: Color, size := 34) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15))
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(400, size * 1.5)
	l.position = pos - Vector2(200, size * 0.75)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.4, 0.4)
	fx.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", l.position.y - 70, 1.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


func _burst(pos: Vector2, color: Color, amount: int, speed: float, size: float, lifetime := 0.9) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.95
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 1100)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	p.color = color
	fx.add_child(p)
	p.emitting = true
	get_tree().create_timer(lifetime + 0.4, false).timeout.connect(p.queue_free)


func poof(pos: Vector2, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 180.0
	p.gravity = Vector2(0, -60)
	p.scale_amount_min = 14.0
	p.scale_amount_max = 26.0
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.9))
	grad.set_color(1, Color(color, 0.0))
	p.color_ramp = grad
	fx.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0, false).timeout.connect(p.queue_free)


func feathers(pos: Vector2, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 12
	p.lifetime = 1.4
	p.explosiveness = 0.9
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 340.0
	p.gravity = Vector2(0, 160)
	p.damping_min = 120.0
	p.damping_max = 200.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.scale_amount_min = 6.0
	p.scale_amount_max = 12.0
	var grad := Gradient.new()
	grad.set_color(0, color.lightened(0.2))
	grad.set_color(1, Color(color, 0.0))
	p.color_ramp = grad
	fx.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.8, false).timeout.connect(p.queue_free)


func _giggle() -> void:
	var bugs := get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.dead)
	if bugs.is_empty():
		return
	Sfx.play("bug_giggle", 0.1)
	for i in mini(2, bugs.size()):
		var e: Node = bugs[_rng.randi() % bugs.size()]
		popup_text(e.global_position + Vector2(0, -e.radius - 30), ["hehehe", "missed!", "nyah nyah", "hihihi"][_rng.randi() % 4], Color(0.75, 1, 0.45), 30)


func sparkles(pos: Vector2, color: Color) -> void:
	_burst(pos, color, 30, 420.0, 7.0, 0.7)
	var ring := Ring.new()
	ring.position = pos
	ring.radius = 140.0
	ring.color = color
	fx.add_child(ring)


func trail_puff(pos: Vector2, _r: float) -> void:
	if trail.size() < 400:
		trail.append(pos)
		queue_redraw()


# --- drawing (trajectory, previous shot trail, birds waiting in line) ------------------------------

func _draw() -> void:
	for i in trail.size():
		draw_circle(trail[i], 5.0 if i % 3 else 8.0, Color(1, 1, 1, 0.75))
	if current and state in [State.AIM, State.DRAG] and pull.length() > 10.0:
		var p0 := anchor + pull
		var v := -pull * POWER
		for i in range(1, 22):
			var t := i * 0.065
			var p := p0 + v * t + Vector2(0, GRAVITY) * t * t * 0.5
			if p.y > 0:
				break
			draw_circle(p, 7.0 - i * 0.2, Color(1, 1, 1, 0.9 - i * 0.03))
	var idx := 0
	for k in queue:
		var r: float = Bird.RADIUS[k]
		var hop := absf(sin(_t * 3.2 + idx * 1.7)) * 14.0 if fmod(_t + idx * 0.9, 3.0) < 1.0 else 0.0
		Art.blink = fmod(_t * 1.3 + idx * 1.1, 4.0) < 0.12
		Art.bird(self, k, _queue_pos(idx) + Vector2(0, 24 - r - hop), r, 0)
		idx += 1
	Art.blink = false


# --- HUD -------------------------------------------------------------------------------------------

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	var root := Control.new()
	root.theme = Game.theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 24
	bar.offset_right = -30
	bar.offset_top = 18
	bar.add_theme_constant_override("separation", 16)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	var b_levels := Button.new()
	b_levels.text = "Levels"
	b_levels.focus_mode = Control.FOCUS_NONE
	b_levels.pressed.connect(func(): navigate.emit("levels"))
	bar.add_child(b_levels)
	var b_retry := Button.new()
	b_retry.text = "Retry (R)"
	b_retry.focus_mode = Control.FOCUS_NONE
	b_retry.pressed.connect(func(): navigate.emit("restart"))
	bar.add_child(b_retry)
	var title := Label.new()
	title.text = "  %d. %s" % [level_index + 1, data.name]
	title.add_theme_font_size_override("font_size", 40)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -6)
	bar.add_child(col)
	lbl_score = Label.new()
	lbl_score.text = "0"
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_score.add_theme_font_size_override("font_size", 56)
	col.add_child(lbl_score)
	var best := Label.new()
	best.text = "Best %s" % _fmt(int(Game.best_score.get(level_index, 0)))
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	best.add_theme_font_size_override("font_size", 24)
	col.add_child(best)

	lbl_hint = Label.new()
	lbl_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lbl_hint.offset_bottom = -58
	lbl_hint.add_theme_font_size_override("font_size", 34)
	root.add_child(lbl_hint)
	var keys := Label.new()
	keys.text = "Drag with mouse  -  or arrows / WASD / stick to aim, Space / Enter / Cross to fire, again for the power  -  R retry  -  Esc levels"
	keys.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_bottom = -16
	keys.add_theme_font_size_override("font_size", 20)
	keys.modulate = Color(1, 1, 1, 0.8)
	root.add_child(keys)


func _set_hint(t: String) -> void:
	if lbl_hint:
		lbl_hint.text = t


func _show_end(won: bool, stars: int) -> void:
	var root: Control = hud.get_child(0)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.1, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	end_box = panel
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	var t := Label.new()
	t.text = "LEVEL CLEARED!" if won else "The Grumblebugs giggle..."
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 64)
	t.add_theme_color_override("font_color", Color(1, 0.85, 0.25) if won else Color(0.75, 1, 0.45))
	v.add_child(t)
	var s := Stars.new(0, 90.0)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(s)
	if won:
		s.reveal(stars)
	else:
		var sub := Label.new()
		sub.text = "Out of birds! Try again?"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sub)
	var sc := Label.new()
	sc.text = "Score  %s" % _fmt(score)
	sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc.add_theme_font_size_override("font_size", 44)
	v.add_child(sc)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	var buttons := []
	if won and level_index + 1 < Levels.count():
		buttons.append(["Next level", "next"])
	buttons.append(["Play again" if won else "Retry", "restart"])
	buttons.append(["Levels", "levels"])
	for bd in buttons:
		var b := Button.new()
		b.text = bd[0]
		b.custom_minimum_size = Vector2(220, 74)
		var action: String = bd[1]
		b.pressed.connect(func():
			Sfx.play("click")
			navigate.emit(action))
		row.add_child(b)
	(row.get_child(0) as Button).grab_focus()
	panel.pivot_offset = panel.size / 2
	panel.scale = Vector2(0.6, 0.6)
	panel.create_tween().tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


# --- autopilot (used by ./build.sh check and the title-screen demo) ----------------------------------

func _auto_launch() -> void:
	var targets := get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.dead)
	if targets.is_empty() or current == null:
		return
	targets.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var tgt: Node = targets[_rng.randi() % mini(2, targets.size())]
	_auto_target = tgt.global_position
	var speed := MAX_PULL * POWER * _rng.randf_range(0.82, 1.0)
	var p0 := anchor
	var dx := _auto_target.x - p0.x
	var dy := p0.y - _auto_target.y
	var v2 := speed * speed
	var disc := v2 * v2 - GRAVITY * (GRAVITY * dx * dx + 2.0 * dy * v2)
	var theta := PI / 4.0
	if disc >= 0.0:
		var high := _rng.randf() < 0.25
		theta = atan((v2 + (sqrt(disc) if high else -sqrt(disc))) / (GRAVITY * dx))
	theta += _rng.randf_range(-0.025, 0.025)
	var vel := Vector2(cos(theta), -sin(theta)) * speed
	pull = (-vel / POWER).limit_length(MAX_PULL)
	current.position = anchor + pull
	_launch()


func _auto_power() -> void:
	for b in flying:
		if not is_instance_valid(b) or not b.can_use_power():
			continue
		var dx: float = _auto_target.x - b.global_position.x
		var go := false
		match b.kind:
			Art.SILVAN:
				go = b.linear_velocity.y > 0.0 and dx < 520.0
			Art.EMILIA:
				go = dx < 700.0
			_:
				go = b.global_position.distance_to(_auto_target) < 170.0 or b.hit_something
		if go:
			b.use_power()
