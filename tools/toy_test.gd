extends SceneTree

var failures = 0

func _initialize():
	run.call_deferred()

func check(ok: bool, msg: String):
	if not ok:
		failures += 1
		printerr("FAILED ", msg)

func press(key: Key):
	var event = InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)

func snapshot(name: String):
	var args = OS.get_cmdline_user_args()
	if args.size() > 0 and DisplayServer.get_name() != "headless":
		await process_frame
		await process_frame
		RenderingServer.force_draw.call_deferred(false)
		await RenderingServer.frame_post_draw
		RenderingServer.force_draw(false)
		var image = root.get_texture().get_image()
		check(image.save_png(args[0].path_join(name + ".png")) == OK, "save " + name)

func run():
	var normal_rate = Engine.time_scale
	var normal_msaa = root.msaa_3d
	var toy = load("res://sandbox/play.tscn").instantiate()
	root.add_child(toy)
	await physics_frame
	var initial_count = toy.get_child_count()
	var first = toy.pieces[0]
	for layout in toy.LAYOUTS.size():
		check(toy.layout == layout, "layout")
		check(toy.pieces.size() == toy.LIMIT and toy.starts.size() == toy.LIMIT, "body budget")
		check(toy.clouds.size() == toy.DUST_LIMIT, "dust budget")
		await snapshot("toy" + str(layout))
		press(KEY_SPACE)
		for i in 24:
			await physics_frame
		check(toy.awake > 0 and toy.pieces.any(func(piece): return piece.linear_velocity.y < -0.2), "release")
		press(KEY_R)
		await physics_frame
		check(toy.awake == 0 and toy.dust_count == 0, "reset in motion")
		press(KEY_SPACE)
		for i in 60:
			await physics_frame
		check(toy.dust_count > 0 and toy.dust_count <= toy.DUST_LIMIT, "puffs")
		check(toy.clouds[0].visible and toy.clouds[0].emitting, "emitter started")
		await snapshot("drop" + str(layout))
		if DisplayServer.get_name() == "headless":
			for i in 900:
				await physics_frame
			var asleep = 0
			for piece in toy.pieces:
				if piece.sleeping:
					asleep += 1
			print("layout ", layout, " sleeping ", asleep, " active ", toy.awake, " dust ", toy.dust_count)
			check(asleep > 80 and toy.awake == 0, "settle")
		press(KEY_R)
		await physics_frame
		for i in toy.pieces.size():
			var piece = toy.pieces[i]
			check(piece.freeze and piece.visible and piece.transform.is_equal_approx(toy.starts[i]), "restore")
		press(KEY_TAB)
	for key in [KEY_5, KEY_3, KEY_2, KEY_4, KEY_1]:
		press(key)
		check(toy.layout == key - KEY_1, "direct selection")
	var resources = toy.meshes.size()
	for i in 100:
		press(KEY_TAB)
		press(KEY_R)
	check(toy.get_child_count() == initial_count and first == toy.pieces[0], "reuse")
	check(toy.meshes.size() == resources, "cached meshes")
	await process_frame
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = toy.buttons[KEY_G].get_global_rect().get_center()
	click.pressed = true
	root.push_input(click, true)
	click = click.duplicate()
	click.pressed = false
	root.push_input(click, true)
	check(toy.challenge and toy.mat_node.visible, "mat on")
	toy.radius = 15.0
	press(KEY_HOME)
	check(toy.radius == 23.0, "camera home")
	var pointer = InputEventMouseButton.new()
	pointer.button_index = MOUSE_BUTTON_RIGHT
	pointer.pressed = true
	pointer.position = toy.camera.unproject_position(Vector3(0.0, 0.0, 2.4))
	root.push_input(pointer, true)
	check(toy.mat_node.position.distance_to(Vector3(0, 0.04, 2.4)) < 0.01, "point to place")
	pointer = pointer.duplicate()
	pointer.pressed = false
	root.push_input(pointer, true)
	var origin = toy.mat_node.position
	for i in 40:
		press(KEY_RIGHT)
	check(toy.mat_node.position.length() < 7.0 and origin != toy.mat_node.position, "bounded mat")
	for i in 15:
		press(KEY_LEFT)
	await snapshot("mat")
	var chosen = toy.mat_node.position
	press(KEY_S)
	press(KEY_C)
	press(KEY_SPACE)
	press(KEY_LEFT)
	check(toy.mat_node.position == chosen, "lock on release")
	for i in 60:
		await physics_frame
	check(absf(toy.elapsed - 0.35) < 0.03 and not toy.key_light.shadow_enabled, "slow and reduced")
	press(KEY_S)
	for i in 60:
		await physics_frame
	check(toy.dust_count <= 4, "reduced puffs")
	await snapshot("smooth")
	press(KEY_C)
	for i in 900:
		if toy.settled:
			break
		await physics_frame
	await snapshot("score")
	check(toy.settled and toy.score == toy.count_landings(), "score settled")
	check(toy.score > 0, "nonempty catch")
	var marked = toy.pieces.filter(func(p): return p.get_child(1).material_override != null)
	check(marked.size() == toy.score, "highlight")
	print("Mat score ", toy.score)
	press(KEY_R)
	check(toy.pieces.all(func(p): return p.get_child(1).material_override == null), "clear highlights")
	check(toy.records.has(toy.layout) and toy.score == 0, "best score")
	press(KEY_S)
	press(KEY_C)
	toy.free()
	check(Engine.time_scale == normal_rate and root.msaa_3d == normal_msaa, "restore global settings")
	print("Toy failures ", failures)
	quit(1 if failures else 0)
