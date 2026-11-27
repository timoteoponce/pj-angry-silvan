extends Node
## Input actions, same device support as PJ-Racing but simplified to one player:
## keyboard by default (arrows or WASD + Space/Enter), plus any gamepad (SDL / PS-style layout:
## Cross = fire/ok, Circle = back, Triangle = restart, Start = menu, D-pad or left stick = aim).
## Mouse / touch dragging always works too.

const KEYS := {
	"aim_left": [KEY_LEFT, KEY_A], "aim_right": [KEY_RIGHT, KEY_D],
	"aim_up": [KEY_UP, KEY_W], "aim_down": [KEY_DOWN, KEY_S],
	"fire": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E],
	"restart": [KEY_R], "back": [KEY_ESCAPE, KEY_BACKSPACE],
}
const PAD := {
	"aim_left": [JOY_BUTTON_DPAD_LEFT], "aim_right": [JOY_BUTTON_DPAD_RIGHT],
	"aim_up": [JOY_BUTTON_DPAD_UP], "aim_down": [JOY_BUTTON_DPAD_DOWN],
	"fire": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER], "restart": [JOY_BUTTON_Y, JOY_BUTTON_BACK],
	"back": [JOY_BUTTON_B, JOY_BUTTON_START],
}
const AXES := {
	"aim_left": [JOY_AXIS_LEFT_X, -1.0], "aim_right": [JOY_AXIS_LEFT_X, 1.0],
	"aim_up": [JOY_AXIS_LEFT_Y, -1.0], "aim_down": [JOY_AXIS_LEFT_Y, 1.0],
}


func _ready() -> void:
	for a in KEYS:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.3)
		for k in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b in PAD.get(a, []):
			_pad_button(a, b)
		if AXES.has(a):
			var m := InputEventJoypadMotion.new()
			m.device = -1
			m.axis = AXES[a][0]
			m.axis_value = AXES[a][1]
			InputMap.action_add_event(a, m)
	# Godot's ui_accept / ui_cancel are keyboard-only: let any pad confirm (Cross/Start) and go back (Circle).
	for b in [JOY_BUTTON_A, JOY_BUTTON_START]:
		_pad_button("ui_accept", b)
	_pad_button("ui_cancel", JOY_BUTTON_B)


func _pad_button(action: String, button: int) -> void:
	var e := InputEventJoypadButton.new()
	e.device = -1
	e.button_index = button
	InputMap.action_add_event(action, e)


## Aim direction from keyboard / d-pad / stick (x right, y down).
func aim_vector() -> Vector2:
	return Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")


func using_pad() -> bool:
	return not Input.get_connected_joypads().is_empty()
