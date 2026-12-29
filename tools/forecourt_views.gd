extends SceneTree
## Render the same two walking views without moving the player.
func _initialize():
	run.call_deferred()

func run():
	var g = load("res://campus.tscn").instantiate()
	g.test = "forecourt"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.hide()
	g.warp(0)
	g.light_hour = 15.3
	g.set_light()
	var directory = OS.get_cmdline_user_args()[0]
	for quality in ["smooth","fine"]:
		if g.reduced != (quality=="smooth"): g.low_detail()
		g.cam.far = 104
		g.cam.fov = 61
		g.daylight.directional_shadow_max_distance = 44
		for view in [["court",Vector3(2,1.7,30),Vector3(0,10,0)],["garden",Vector3(16,1.65,22),Vector3(25,1.57,14)]]:
			g.cam.position = view[1]
			g.cam.look_at(view[2])
			var start = Time.get_ticks_msec()
			for frame in 2: await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			var file = view[0]+"-"+quality+".png"
			if img.save_png(directory.path_join(file))!=OK:
				quit(1)
				return
			print(file," ms ",Time.get_ticks_msec()-start," calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
