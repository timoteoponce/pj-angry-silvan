extends SceneTree
## Dev helper: renders the game offscreen at 1600x900 and saves PNGs at the given frames.
##   godot --path . --script res://tools/shot.gd -- <out_prefix> <frame,frame,...> [hold=action:from:to ...] [game args]
## hold= presses an input action between two frames (e.g. hold=fire:150:280 to charge a shot).
func _initialize():
	var args := OS.get_cmdline_user_args()
	var prefix: String = args[0]
	var frames: Array = Array(args[1].split(",")).map(func(s): return int(s))
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.size_2d_override = Vector2i(1920, 1080)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.add_child(load("res://src/main.tscn").instantiate())
	var holds: Array = []
	for a in args:
		if a.begins_with("hold="):
			var h: PackedStringArray = a.substr(5).split(":")
			holds.append([h[0], int(h[1]), int(h[2])])
	var f := 0
	while f <= frames.max():
		await process_frame
		f += 1
		for h in holds:
			if f == h[1] or f == h[2]:
				var e := InputEventAction.new()
				e.action = h[0]
				e.pressed = f == h[1]
				Input.parse_input_event(e)
				vp.push_input(e)
		if f in frames:
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s_%04d.png" % [prefix, f])
	print("shots saved")
	quit()
