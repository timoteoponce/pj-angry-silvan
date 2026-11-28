extends Node
## Screen manager (title -> level select -> level) and command-line test modes.

const Title = preload("res://src/ui/title.gd")
const LevelSelect = preload("res://src/ui/level_select.gd")
const Level = preload("res://src/game/level.gd")
const Levels = preload("res://src/game/levels.gd")

var current: Node
var ui_layer: CanvasLayer


func _ready() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	var args := OS.get_cmdline_user_args()
	if "--audio-test" in args:
		return  # handled by the Sfx autoload
	if "--autotest" in args:
		_autotest()
	elif "--input-test" in args:
		_input_test()
	elif "--level" in args:
		var i := args.find("--level")
		start_level(clampi(int(args[i + 1]) - 1 if i + 1 < args.size() else 0, 0, Levels.count() - 1), "--auto" in args)
	elif "--screen" in args and args[args.find("--screen") + 1] == "levels":
		show_levels()
	else:
		show_title()


func _swap(n: Node, in_ui: bool) -> void:
	if current:
		current.queue_free()
	current = n
	if in_ui:
		ui_layer.add_child(n)
	else:
		add_child(n)


func show_title() -> void:
	var t := Title.new()
	t.play.connect(show_levels)
	_swap(t, true)


func show_levels() -> void:
	var ls := LevelSelect.new()
	ls.pick.connect(start_level)
	ls.back.connect(show_title)
	_swap(ls, true)


func start_level(i: int, auto := false) -> void:
	var l := Level.new()
	l.level_index = i
	l.autoplay = auto
	l.navigate.connect(_on_level_nav.bind(i))
	_swap(l, false)


func _on_level_nav(action: String, i: int) -> void:
	match action:
		"levels":
			show_levels.call_deferred()
		"restart":
			start_level.call_deferred(i)
		"next":
			start_level.call_deferred(mini(i + 1, Levels.count() - 1))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		Game.toggle_fullscreen()


## Plays every level with the autopilot (./build.sh check).
func _autotest() -> void:
	var wins := 0
	for i in Levels.count():
		start_level(i, true)
		var r: Dictionary = await current.finished
		if r.won:
			wins += 1
		print("LEVEL %2d %-16s %s  score=%d stars=%d" % [i + 1, Levels.all()[i].name, "WIN " if r.won else "LOSE", r.score, r.stars])
		await get_tree().create_timer(0.2).timeout
	print("AUTOTEST OK (%d/%d levels won by autopilot)" % [wins, Levels.count()])
	get_tree().quit()


## Drives menus with a simulated gamepad and plays a shot with the keyboard (./build.sh check).
func _input_test() -> void:
	show_title()
	await _until(func(): return get_viewport().gui_get_focus_owner() != null)
	await _wait(0.2)
	_expect(await _press_until(JOY_BUTTON_A, func(): return current is LevelSelect), "pad Cross on PLAY opens level select")
	await _until(func(): return get_viewport().gui_get_focus_owner() != null and current.is_ancestor_of(get_viewport().gui_get_focus_owner()))
	await _wait(0.2)
	_expect(await _press_until(JOY_BUTTON_A, func(): return current is Level), "pad Cross on level 1 starts it")
	_expect(await _until(func(): return current.state == current.State.AIM, 6.0), "bird is on the slingshot")
	var elev0: float = current.aim_elev
	Input.action_press("aim_up")
	await _until(func(): return current.aim_elev > elev0 + 0.25)
	Input.action_release("aim_up")
	_expect(current.aim_elev > elev0 + 0.2, "keyboard raises the aim")
	await _key_event(KEY_SPACE, true)
	_expect(await _until(func(): return current.charging), "pressing Space starts charging")
	var early: float = current.pull.length()
	_expect(await _until(func(): return current.pull.length() > early + 40.0 and current.pull.y > 20.0), "holding Space stretches the band further")
	_expect(await _until(func(): return current.boost > 0.3), "holding at full stretch overcharges")
	await _key_event(KEY_SPACE, false)
	_expect(await _until(func(): return current.state == current.State.FLYING), "releasing Space launches the bird")
	await _wait(0.2)
	await _key(KEY_SPACE)
	_expect(await _until(func(): return current.flying.is_empty() or current.flying[0].power_used), "Space again uses the power")
	await _wait(1.0)
	await _pad(JOY_BUTTON_B)
	_expect(await _until(func(): return current is LevelSelect), "pad Circle goes back to level select")
	print("INPUT TEST OK")
	get_tree().quit()


func _expect(cond: bool, what: String) -> void:
	if cond:
		print("  ok: " + what)
	else:
		if current is Level:
			print("DBG state=", current.state, " elev=", current.aim_elev, " pull=", current.pull, " charging=", current.charging, " fire=", Input.is_action_pressed("fire"), " ts=", Engine.time_scale, " cam=", current.cam_mode)
		push_error("INPUT TEST FAILED: " + what)
		get_tree().quit(1)


## Polls until cond() is true (or the timeout passes, measured in real time); returns the result.
func _until(cond: Callable, timeout := 4.0) -> bool:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


## Presses a pad button, retrying a couple of times: a heavily loaded machine can drop the
## very first frames of a fresh screen.
func _press_until(button: int, cond: Callable) -> bool:
	for attempt in 3:
		await _pad(button)
		if await _until(cond, 1.5):
			return true
	return false


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _pad(button: int) -> void:
	for pressed in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = button
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame


func _key_event(k: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = pressed
	Input.parse_input_event(e)
	await get_tree().process_frame


func _key(k: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
