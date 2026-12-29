extends SceneTree
var g

func _initialize():
	run.call_deferred()

func shot(file, eye, target, fov):
	g.cam.position = g.passage.to_global(eye)
	g.cam.look_at(g.passage.to_global(target))
	g.cam.fov = fov
	for i in 2: await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var path = OS.get_cmdline_user_args()[0].path_join(file+".png")
	if image.save_png(path) != OK:
		quit(1)
	print(path, " calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func run():
	var args = OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		push_error("Provide an existing output directory after --")
		quit(1)
		return
	if args.has("studio"):
		studio()
	else:
		g = load("res://campus.tscn").instantiate()
		g.test = "passage"
		root.add_child(g)
		g.set_process(false)
		g.set_physics_process(false)
		g.ui.hide()
		g.warp(0)
		g.light_hour = 15.8
		g.set_light()
		if not g.reduced: g.low_detail()
		g.cam.far = 45
		g.daylight.directional_shadow_max_distance = 35
		await shot("passage", Vector3(0,1.82,24), Vector3(0,2.3,6),48)
		if args.has("outside"):
			quit()
			return
	await shot("reading",Vector3(1,1.55,0),Vector3(0,1.56,-6.15),58)
	await shot("door",Vector3(3.63,1.7,13.83),Vector3(0,1.95,7),52)
	await shot("hall", Vector3(0,1.77,8.7), Vector3(0,1.56,-2),73)
	await shot("tourer", Vector3(1.15,1.52,4.62), Vector3(5.8,.96,.2),36)
	await shot("flight", Vector3(-.85,1.72,6.06), Vector3(-5.8,1.38,.3),44)
	quit()

# Isolated closeups for machines without hardware Vulkan acceleration.
func studio():
	g = {}
	g.passage = preload("res://gallery/pavilion.gd").new()
	root.add_child(g.passage)
	g.passage.quality(OS.get_cmdline_user_args().has("smooth"))
	g.cam = Camera3D.new()
	root.add_child(g.cam)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("bccede")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff3db")
	env.ambient_light_energy=.65
	g.cam.environment=env
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-48,-64,0)
	sun.shadow_enabled=true
	sun.light_energy=1.8
	sun.directional_shadow_max_distance=30
