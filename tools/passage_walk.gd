extends SceneTree
## Headless integration check using the normal campus scene and player capsule.
var g

func _initialize():
	run.call_deferred()

func run():
	g = load("res://campus.tscn").instantiate()
	g.test = "passage"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	for p in g.belt.planted:
		if absf(p.y-65)<12 and absf(p.x-66)<10:
			fail("Planting inside gallery")
			return
	g.warp(0)
	g.select_role(g.Role.ATRI)
	for waypoint in [Vector3(20,0,65), Vector3(66,0,65)]:
		if not await walk(waypoint): return
	if g.district() != "风途 · 旅行设计展" or g.indoor != "":
		fail("Expected continuous entry")
		return
	g.change_weather(1)
	g.step_sky(.016)
	if g.weather.visible:
		fail("Rain inside")
		return
	for side in [-1,1]:
		if not g.player.test_move(g.player.global_transform, Vector3(0,0,side*3)):
			fail("Missing display collision")
			return
	if not g.player.test_move(g.player.global_transform, Vector3(5,0,0)):
		fail("Missing seat collision")
		return
	if not await walk(Vector3(47,0,65)): return
	g.step_sky(.016)
	if g.passage.sheltered(g.player.position) or not g.weather.visible:
		fail("Expected outdoor weather")
		return
	print("PASS: entrance, display boundaries, seat, exit and rain")
	quit()

func walk(target: Vector3) -> bool:
	for frame in 620:
		await physics_frame
		var delta = target - g.player.position
		delta.y = 0
		if delta.length() < .12:
			print("Reached ",g.player.position)
			return true
		g.player.velocity = delta.normalized()*5.8 + Vector3.DOWN*3
		g.player.move_and_slide()
	fail("Blocked before "+str(target))
	return false

func fail(reason):
	push_error(reason+" at "+str(g.player.position))
	quit(1)
