extends Node
## Progress (unlocked levels, best stars/scores), shared UI theme and command-line flags.

const SAVE_PATH := "user://progress.cfg"

var unlocked := 1
var best_stars := {}
var best_score := {}
var no_save := false
var theme: Theme


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	no_save = "--autotest" in args or "--input-test" in args or "--auto" in args
	_load()
	theme = _make_theme()


func _load() -> void:
	if no_save:
		return
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		unlocked = int(cf.get_value("progress", "unlocked", 1))
		best_stars = cf.get_value("progress", "stars", {})
		best_score = cf.get_value("progress", "score", {})


func _save() -> void:
	if no_save:
		return
	var cf := ConfigFile.new()
	cf.set_value("progress", "unlocked", unlocked)
	cf.set_value("progress", "stars", best_stars)
	cf.set_value("progress", "score", best_score)
	cf.save(SAVE_PATH)


func record(level: int, score: int, stars: int) -> void:
	if stars > 0:
		unlocked = maxi(unlocked, level + 2)
	best_stars[level] = maxi(int(best_stars.get(level, 0)), stars)
	best_score[level] = maxi(int(best_score.get(level, 0)), score)
	_save()


func stars_of(level: int) -> int:
	return int(best_stars.get(level, 0))


func toggle_fullscreen() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _box(col: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = border
	s.set_border_width_all(4)
	s.set_corner_radius_all(18)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 30
	t.set_stylebox("normal", "Button", _box(Color(0.98, 0.55, 0.16), Color(0.55, 0.22, 0.05)))
	t.set_stylebox("hover", "Button", _box(Color(1.0, 0.68, 0.25), Color(0.55, 0.22, 0.05)))
	t.set_stylebox("pressed", "Button", _box(Color(0.85, 0.4, 0.1), Color(0.55, 0.22, 0.05)))
	t.set_stylebox("focus", "Button", _box(Color(1, 1, 1, 0), Color(1, 1, 1)))
	t.set_stylebox("disabled", "Button", _box(Color(0.55, 0.55, 0.6), Color(0.3, 0.3, 0.35)))
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(1, 0.95, 0.85))
	t.set_color("font_outline_color", "Button", Color(0.35, 0.12, 0.02))
	t.set_constant("outline_size", "Button", 6)
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_color("font_outline_color", "Label", Color(0.12, 0.1, 0.2))
	t.set_constant("outline_size", "Label", 8)
	var panel := _box(Color(0.2, 0.16, 0.32, 0.94), Color(1, 0.8, 0.3))
	panel.content_margin_left = 50
	panel.content_margin_right = 50
	panel.content_margin_top = 30
	panel.content_margin_bottom = 36
	t.set_stylebox("panel", "PanelContainer", panel)
	return t
