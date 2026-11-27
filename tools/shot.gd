extends SceneTree
## Dev helper: renders the game offscreen at 1600x900 and saves PNGs at the given frames.
##   godot --path . --script res://tools/shot.gd -- <out_prefix> <frame,frame,...> [game args]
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
	var f := 0
	while f <= frames.max():
		await process_frame
		f += 1
		if f in frames:
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s_%04d.png" % [prefix, f])
	print("shots saved")
	quit()
