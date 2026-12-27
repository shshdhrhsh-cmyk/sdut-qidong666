extends SceneTree

var failures = 0

func _initialize():
	run.call_deferred()

func check(ok: bool, msg: String):
	if not ok:
		failures += 1
		printerr("FAILED ", msg)

func key(code: Key, down: bool):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key):
	key(code, true)
	key(code, false)

func run():
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(1)
		return
	await scene_changed
	var g = current_scene
	check(g.scene_file_path == "res://campus.tscn" and not g.qa, "normal entry")
	check(g.grove.tree_count == 12574, "tree count")
	check(g.find_child("ToyIsland", true, false) == null, "isolated sandbox")
	var args = OS.get_cmdline_user_args()
	if not args.is_empty():
		await measure_walk(g, args[0])
		quit(1 if failures else 0)
		return
	var shadow_range = g.daylight.directional_shadow_max_distance
	var shadow_mode = g.daylight.directional_shadow_mode
	var shadow_split = g.daylight.directional_shadow_split_1
	var first_far = g.grove.distant_groups[0][0]
	var far_mesh = first_far.mesh
	var fine_vertices = far_mesh.surface_get_array_len(0)
	var decor = g.rounded_scenery[0][0]
	var hedge = g.grove.hedge_groups[0].multimesh
	var original_decor = decor.mesh
	var original_hedge = hedge.mesh
	var original_count = decor.instance_count
	var graphical = DisplayServer.get_name() != "headless"
	for index in [0, 1, 4]:
		tap(KEY_1 + index)
		for i in 25:
			await physics_frame
		check(g.place == index and g.player.position.distance_to(g.SPAWNS[index]) < 1, "warp " + str(index))
		var start = g.player.position
		if graphical:
			key(KEY_W, true)
			for i in 25:
				await physics_frame
			key(KEY_W, false)
			var travel = start.distance_to(g.player.position)
			print("Place ", index + 1, " walked ", travel)
			check(travel > 1 and travel < 3, "walk " + str(index))
		tap(KEY_C)
		check(g.reduced and root.msaa_3d == Viewport.MSAA_DISABLED, "smooth")
		check(decor.mesh != original_decor and decor.instance_count == original_count, "decor LOD")
		check(decor.mesh.material == original_decor.material, "shared material")
		check(hedge.mesh != original_hedge, "hedge LOD")
		check(g.finishes[0].get_shader_parameter("economy"), "smooth material")
		check(first_far.mesh.surface_get_array_len(0) < fine_vertices, "far LOD")
		check(g.daylight.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "two cascades")
		if graphical:
			key(KEY_W, true)
			for i in 25:
				await physics_frame
			key(KEY_W, false)
			check(g.player.position.distance_to(start) > 3, "smooth walk")
		tap(KEY_C)
		check(g.daylight.directional_shadow_mode == shadow_mode, "restore shadow mode")
		check(g.daylight.directional_shadow_max_distance == shadow_range, "restore shadow range")
		check(g.daylight.directional_shadow_split_1 == shadow_split, "restore first split")
		check(decor.mesh == original_decor and hedge.mesh == original_hedge, "restore scenery")
		check(not g.finishes[0].get_shader_parameter("economy"), "restore material")
		check(first_far.mesh == far_mesh, "restore far mesh")
		check(not g.reduced and root.msaa_3d == Viewport.MSAA_2X, "fine")
	print("Walk checks, graphical=", graphical, " failures ", failures)
	quit(1 if failures else 0)

# Also runs on the untouched V1.4.1 main scene. Sample the normal player
# camera with HUD and fog, independently of the new mesh and shadow checks.
func measure_walk(g, directory: String):
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(directory) != OK:
		check(false, "requires a window and writable output directory")
		return
	var out = FileAccess.open(directory.path_join("walk.csv"), FileAccess.WRITE)
	if not out:
		check(false, "open walk.csv")
		return
	out.store_csv_line(["quality", "shortcut", "walked", "camera", "draw_calls", "primitives"])
	for quality in ["fine", "smooth"]:
		if quality == "smooth":
			tap(KEY_C)
		check(g.reduced == (quality == "smooth"), "select quality")
		for index in [0, 1, 4]:
			tap(KEY_1 + index)
			for i in 25:
				await physics_frame
			var start = g.player.position
			key(KEY_W, true)
			for i in 25:
				await physics_frame
			key(KEY_W, false)
			var travel = start.distance_to(g.player.position)
			check(g.place == index and travel > 1 and travel < 3, "walk")
			# Use the same two draws even with --disable-render-loop.
			for i in 2:
				RenderingServer.force_draw(false)
			var draws = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var primitives = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			check(draws > 0 and primitives > 0, "render counters")
			var row = PackedStringArray([quality, str(index + 1), str(travel), str(g.cam.position), str(draws), str(primitives)])
			out.store_csv_line(row)
			out.flush()
			print(row)
			if index == 0:
				var im = root.get_texture().get_image()
				check(im.save_png(directory.path_join(quality + "_walk.png")) == OK, "walk image")
