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
	await _wait(0.5)
	await _pad(JOY_BUTTON_A)  # PLAY
	await _wait(0.4)
	_expect(current is LevelSelect, "pad Cross on PLAY opens level select")
	await _pad(JOY_BUTTON_A)  # level 1
	await _wait(0.4)
	_expect(current is Level, "pad Cross on level 1 starts it")
	await _wait(1.2)
	_expect(current.state == current.State.AIM, "bird is on the slingshot")
	Input.action_press("aim_left")
	Input.action_press("aim_down")
	await _wait(0.7)
	Input.action_release("aim_left")
	Input.action_release("aim_down")
	_expect(current.pull.x < -50.0 and current.pull.y > 50.0, "keyboard pulls the slingshot back")
	await _key(KEY_SPACE)
	await _wait(0.3)
	_expect(current.state == current.State.FLYING, "Space launches the bird")
	await _key(KEY_SPACE)
	await _wait(0.1)
	_expect(current.flying.is_empty() or current.flying[0].power_used, "Space again uses the power")
	await _wait(1.0)
	await _pad(JOY_BUTTON_B)
	await _wait(0.4)
	_expect(current is LevelSelect, "pad Circle goes back to level select")
	print("INPUT TEST OK")
	get_tree().quit()


func _expect(cond: bool, what: String) -> void:
	if cond:
		print("  ok: " + what)
	else:
		push_error("INPUT TEST FAILED: " + what)
		get_tree().quit(1)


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


func _key(k: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
