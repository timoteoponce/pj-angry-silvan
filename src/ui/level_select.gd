extends Control
## Grid of levels with earned stars. Locked levels unlock as you clear the previous one.

signal pick(index: int)
signal back

const Levels = preload("res://src/game/levels.gd")
const Stars = preload("res://src/ui/stars.gd")
const BTN := Vector2(262, 176)


func _ready() -> void:
	theme = Game.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(preload("res://src/game/sky.gd").new())
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 80
	v.offset_right = -80
	v.offset_top = 50
	v.offset_bottom = -50
	v.add_theme_constant_override("separation", 18)
	add_child(v)
	var title := Label.new()
	title.text = "Choose a level"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 80)
	v.add_child(title)
	var total := 0
	for i in Levels.count():
		total += Game.stars_of(i)
	var st := Label.new()
	st.text = "Stars: %d / %d" % [total, Levels.count() * 3]
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	center.add_child(grid)
	var all := Levels.all()
	var first: Button = null
	for i in all.size():
		var b := Button.new()
		b.custom_minimum_size = BTN
		b.add_theme_font_size_override("font_size", 26)
		var locked := i >= Game.unlocked
		b.disabled = locked
		b.text = ("%d\n%s\n" % [i + 1, all[i].name]) if not locked else ("%d\nLocked\n" % (i + 1))
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var idx := i
		b.pressed.connect(func():
			Sfx.play("click")
			pick.emit(idx))
		grid.add_child(b)
		var s := Stars.new(Game.stars_of(i), 38.0)
		s.visible = not locked
		b.add_child(s)
		s.position = Vector2(BTN.x / 2 - s.custom_minimum_size.x / 2, BTN.y - s.custom_minimum_size.y - 10)
		s.size = s.custom_minimum_size
		if not locked:
			first = b
	var back_btn := Button.new()
	back_btn.text = "Back"
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_btn.custom_minimum_size = Vector2(220, 80)
	back_btn.pressed.connect(func(): back.emit())
	v.add_child(back_btn)
	if first:
		# short delay so the press that opened this screen cannot also activate a button here
		get_tree().create_timer(0.25).timeout.connect(func(): if is_instance_valid(first): first.grab_focus())


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("back"):
		back.emit()
		get_viewport().set_input_as_handled()
