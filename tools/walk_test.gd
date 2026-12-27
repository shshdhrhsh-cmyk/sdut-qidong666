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
	var shadow_range = g.daylight.directional_shadow_max_distance
	var shadow_mode = g.daylight.directional_shadow_mode
	var shadow_split = g.daylight.directional_shadow_split_1
	var first_far = g.grove.distant_groups[0][0]
	var far_mesh = first_far.mesh
	var fine_vertices = far_mesh.surface_get_array_len(0)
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
		check(first_far.mesh == far_mesh, "restore far mesh")
		check(not g.reduced and root.msaa_3d == Viewport.MSAA_2X, "fine")
	print("Walk checks, graphical=", graphical, " failures ", failures)
	quit(1 if failures else 0)
