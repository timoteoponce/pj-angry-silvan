extends Control
## Title screen: meet Silvan, Ulises, Emilia, Pipo and Luna.

signal play

const Art = preload("res://src/game/art.gd")
const SkyView = preload("res://src/game/sky.gd")

var _t := 0.0
var _play_btn: Button


func _ready() -> void:
	theme = Game.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sky := SkyView.new()
	sky.show_behind_parent = true
	add_child(sky)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 60)
	v.add_child(spacer)
	var title := Label.new()
	title.text = "ANGRY SILVAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 150)
	title.add_theme_color_override("font_color", Color(1, 0.62, 0.2))
	title.add_theme_color_override("font_outline_color", Color(0.35, 0.08, 0.02))
	title.add_theme_constant_override("outline_size", 28)
	v.add_child(title)
	var sub := Label.new()
	sub.text = "The Grumblebugs stole the berry stash. Fling the birds and get it back!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 34)
	v.add_child(sub)
	var gap0 := Control.new()
	gap0.custom_minimum_size = Vector2(0, 40)
	v.add_child(gap0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	v.add_child(row)
	_play_btn = Button.new()
	_play_btn.text = "  PLAY  "
	_play_btn.custom_minimum_size = Vector2(340, 110)
	_play_btn.add_theme_font_size_override("font_size", 56)
	_play_btn.pressed.connect(func():
		Sfx.play("click")
		play.emit())
	row.add_child(_play_btn)
	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(200, 110)
	quit.pressed.connect(func(): get_tree().quit())
	row.add_child(quit)
	var hint := Label.new()
	hint.text = "Mouse, keyboard or gamepad    -    F11 fullscreen"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 22)
	v.add_child(hint)
	get_tree().create_timer(0.25).timeout.connect(func(): if is_instance_valid(_play_btn): _play_btn.grab_focus())


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	var sz := size
	var ground := sz.y - 190.0
	draw_rect(Rect2(0, ground, sz.x, 190), Color(0.55, 0.36, 0.2))
	draw_rect(Rect2(0, ground, sz.x, 30), Color(0.36, 0.72, 0.26))
	var x := 0.0
	while x < sz.x:
		draw_line(Vector2(x, ground + 4), Vector2(x + 6, ground - 10), Color(0.3, 0.62, 0.2), 4.0)
		x += 22.0
	var cx := sz.x / 2.0
	var font := get_theme_default_font()
	for i in Art.NAMES.size():
		var spot := cx + (i - 2) * 330.0
		var r: float = [62.0, 80.0, 70.0, 64.0, 68.0][i]
		draw_colored_polygon(Art.ellipse(Vector2(spot + 6, ground + 6), r * 0.9, 10), Color(0.1, 0.2, 0.05, 0.3))
		Art.idle(self, i, Vector2(spot, ground), r, _t + i * 1.9, Vector2(1, 0))
		var name_pos := Vector2(spot - 160, ground + 66)
		draw_string_outline(font, name_pos, Art.NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 320, 44, 12, Color(0.12, 0.1, 0.2))
		draw_string(font, name_pos, Art.NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 320, 44, Art.COLORS[i].lightened(0.4))
		var lines: PackedStringArray = (Art.TAGLINES[i] as String).split(". ")
		lines.append(Art.POWERS[i].split(":")[0])
		for j in lines.size():
			var p := name_pos + Vector2(0, 34 + j * 25)
			var col := Color(1, 0.85, 0.3) if j == lines.size() - 1 else Color.WHITE
			draw_string_outline(font, p, lines[j], HORIZONTAL_ALIGNMENT_CENTER, 320, 19, 7, Color(0.12, 0.1, 0.2))
			draw_string(font, p, lines[j], HORIZONTAL_ALIGNMENT_CENTER, 320, 19, col)
	Art.bug(self, Vector2(sz.x - 90, ground - 44 - absf(sin(_t * 2.0)) * 10), 42, 2)
	Art.bug(self, Vector2(90, ground - 28 - absf(sin(_t * 2.6)) * 8), 26, 1, 0.0, Vector2(1, 0))
