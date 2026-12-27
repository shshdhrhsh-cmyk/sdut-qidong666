extends SceneTree
# Run with --headless --fixed-fps 60. Uses the actual player capsule and loaded campus.
var game
var errors = []

func _initialize():
	run.call_deferred()

func check(ok, description):
	if not ok:
		errors.append(description)
		printerr("FAILED ", description)

func press(code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._input(event)

func traverse(route):
	var player = game.player
	if route[0]!=game.lakeside.ISLAND:
		player.position = Vector3(route[0].x, .35, route[0].y)
	player.velocity = Vector3.ZERO
	for point in route:
		var reached = false
		for i in 1800:
			await physics_frame
			var delta = point-Vector2(player.position.x,player.position.z)
			if delta.length()<.18:
				reached = true
				break
			var step = delta.normalized()*9.
			player.velocity = Vector3(step.x,player.velocity.y-.367,step.y)
			player.move_and_slide()
			if game.wet(player.position):
				check(false, "Water on path at "+str(player.position))
				return
		if not reached:
			for ix in player.get_slide_collision_count():
				var col = player.get_slide_collision(ix).get_collider_shape()
				if col is CollisionShape3D and col.shape is BoxShape3D:
					print("contact ", col.position, " ", col.shape.size)
			check(false, "Obstacle at "+str(player.position)+" towards "+str(point))
			return

func run():
	game = load("res://campus.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	check(game.place==9, "21号公寓")
	for i in game.SPAWNS.size():
		game.warp(i)
		check(not game.wet(game.player.position), "Dry spawn "+str(i))
	for obj in game.festival.objects:
		if obj.kind=="tree":check(not game.wet(obj.base),"Tree in water at "+str(obj.base))
	press(KEY_1)
	check(game.place==0, "Library shortcut")
	press(KEY_M)
	check(game.overview, "Map")
	press(KEY_M)
	press(KEY_B)
	check(game.riding, "Bicycle")
	press(KEY_B)
	press(KEY_P)
	check(game.photomode, "Camera")
	press(KEY_ESCAPE)
	for i in game.DOORS.size():
		game.player.position = game.DOORS[i]
		press(KEY_E)
		check(game.room_no==i, "Enter "+str(i))
		press(KEY_Q)
		check(game.room_no==-1, "Leave "+str(i))
	press(KEY_0)
	press(KEY_N)
	check(game.guiding, "Guided walk")
	for i in 4:
		press(KEY_T)
		check(game.time_id==(i+2)%4,"Time preset "+str(i))
	for expected in [1,2,0]:
		press(KEY_G)
		check(game.climate==expected,"Weather preset "+str(expected))
	for reduced in [true,false]:
		press(KEY_C)
		check(game.reduced==reduced,"Detail mode")
	game.set_physics_process(false)
	game.set_process(false)
	check(game.wet(Vector3(578,0,-557)), "Lake outside bridge")
	var island = [Vector2(658,-557)] + game.lakeside.BRIDGE + [game.lakeside.ISLAND]
	await traverse(island)
	check(game.player.position.y>1.45,"Island floor")
	check(game.district()=="稷下湖 · 湖心岛","Island location")
	island.reverse()
	await traverse(island)
	await traverse([Vector2(403,-515),Vector2(403,-622)])
	await traverse([Vector2(710,-105),Vector2(710,-54)])
	await traverse([Vector2(710,348),Vector2(710,172)])
	await traverse([Vector2(4,31),Vector2(4,-.8)])
	await traverse([Vector2(-359,-663),Vector2(-359,-418)])
	await traverse([Vector2(-490,-612),Vector2(-359,-612)])
	await traverse([Vector2(370,-133),Vector2(370,-176),Vector2(318,-176),Vector2(318,-240),Vector2(455,-240)])
	await traverse([Vector2(370,69),Vector2(370,7)])
	await traverse([Vector2(944,138),Vector2(944,193)])
	await traverse([Vector2(563,-109),Vector2(592,-82)])
	await traverse([Vector2(627,-202),Vector2(774,-202)])
	for side in [-1,1]:
		await traverse([Vector2(side*16,-245),Vector2(side*69,-245)])
		await traverse([Vector2(side*132,-497),Vector2(side*54,-497)])
		await traverse([Vector2(side*132,-581),Vector2(side*54,-581)])
	await traverse(game.WALK_POINTS)
	print("Campus checks completed, failures: ",errors.size())
	quit(0 if errors.is_empty() else 1)
