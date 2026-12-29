extends SceneTree
## Run with an X11 or desktop display and --fixed-fps 60.
var g
var failed = false

func _initialize():
	run.call_deferred()

func press(code, down):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func move(code, ticks):
	press(code,true)
	for i in ticks: await physics_frame
	press(code,false)
	print(OS.get_keycode_string(code), " ", g.player.position, " ",g.district())

func check(ok, msg):
	if not ok:
		failed = true
		push_error(msg)

func run():
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(1)
		return
	await scene_changed
	g = current_scene
	check(not g.qa and g.scene_file_path=="res://campus.tscn","Main scene")
	press(KEY_1,true)
	press(KEY_1,false)
	for i in 24: await physics_frame
	check(g.player.position.distance_to(g.SPAWNS[0])<1, "Key 1")
	check(g.role == g.Role.ATRI, "Expected default walking avatar")
	var initial = g.reduced
	for i in 2:
		press(KEY_C,true)
		press(KEY_C,false)
		await process_frame
		check(g.terrace.dense.visible != g.reduced, "Border quality switch")
		check(g.terrace.foliage.multimesh.mesh == g.terrace.leaf_lods[int(g.reduced)], "Leaf detail")
		check(g.terrace.blooms.multimesh.mesh == g.terrace.flower_lods[int(g.reduced)], "Flower detail")
		check(g.passage.compact.visible == g.reduced, "Compact props")
		for node in g.passage.detail_nodes:
			check(node.visible != g.reduced, "Exclusive prop batches")
		for item in g.passage.short_range:
			check(item[0].visibility_range_end == (item[1] if g.reduced else item[2]), "Detail distance")
		check(g.reduced == (not initial if i==0 else initial), "Quality key")
	await move(KEY_W,83)
	await move(KEY_D,683)
	check(g.district()=="风途 · 旅行设计展" and g.indoor=="", "Enter")
	check(g.player.position.distance_to(g.passage.position)<.5,"Reached central aisle")
	for i in 4:
		g.set_season(i)
		await process_frame
		check(g.terrace.blooms.visible==(i!=3), "Seasonal flower visibility")
	g.set_season(1)
	g.change_weather(2)
	await process_frame
	check(not g.weather.visible and not g.terrace.blooms.visible, "Shelter and snow cover")
	await move(KEY_A,196)
	check(g.weather.visible and not g.passage.sheltered(g.player.position), "Outside")
	print("Keyboard gallery walk ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
