extends SceneTree

# Run with --headless --fixed-fps 60. Compares scene construction and
# ambient animation CPU work separately from the rendered view checks.
func _initialize():
	run.call_deferred()

func run():
	var started = Time.get_ticks_usec()
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	var ready_us = Time.get_ticks_usec() - started
	# A real main-scene loop at rest, before isolating the ambient animation cost.
	# Fixed simulation steps, measured with the monotonic wall clock.
	game.warp(0)
	for i in 60:
		await process_frame
	var loop_times: Array[int] = []
	for i in 240:
		var begin = Time.get_ticks_usec()
		await process_frame
		loop_times.append(Time.get_ticks_usec() - begin)
	loop_times.sort()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.cat_time = 0.0
	var unique = {}
	var instances = 0
	for character in game.actors + game.companions:
		for part in character[0].find_children("*", "MeshInstance3D", true, false):
			unique[part.mesh] = true
			instances += 1
	var points = game.belt.planted + game.belt.borders
	var snapshot = [game.grove.tree_count, points.size(), hash(points), game.belt.shade.get_data().hex_encode().sha256_text()]
	var timings: Array[int] = []
	var poses = []
	for location in [0, 1, 4]:
		game.warp(location)
		for sample in 31:
			started = Time.get_ticks_usec()
			for i in 60:
				game.step_life(1.0 / 60.0)
			if sample > 0:
				timings.append(Time.get_ticks_usec() - started)
		for person in game.actors:
			poses.append(person[0].visible)
			if person[0].visible:
				poses.append(person[0].position.snapped(Vector3.ONE * 0.001))
	timings.sort()
	print("PROFILE ", JSON.stringify({
		"idle_loop_us_p50": loop_times[119], "idle_loop_us_p95": loop_times[227],
		"ready_ms": ready_us / 1000.0, "animation_us_per_tick": timings[45] / 60.0,
		"character_parts": instances, "character_meshes": unique.size(),
		"planting": snapshot, "poses": hash(poses),
	}))
	quit()
