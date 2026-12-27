extends SceneTree

# Fixed daytime cameras, including the original green_views.gd viewpoints.
const VIEWS = {
	"library": [Vector3(-7, 2.2, 75), Vector3(0, 8, 20)],
	"lake": [Vector3(658, 151, -322), Vector3(480, 0, -568)],
	"road": [Vector3(265, 42, -348), Vector3(92, 1, -430)],
	"trees": [Vector3(-68, 1.9, 210), Vector3(-82, 2.5, 176)],
}

func _initialize():
	run.call_deferred()

func run():
	var args = OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Pass a capture directory after -- and use a rendering device.")
		quit(1)
		return
	var directory = args[0]
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		quit(1)
		return
	var data = FileAccess.open(directory.path_join("views.csv"), FileAccess.WRITE)
	if not data:
		quit(1)
		return
	data.store_csv_line(["quality", "view", "width", "height", "draw_calls", "primitives"])
	var g = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	g.test = "walk_views"
	root.add_child(g)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.ui.hide()
	g.naiwa.hide()
	g.light_hour = 14.5
	g.set_light()
	g.cam.environment.fog_enabled = false
	g.cam.fov = 53.
	print(Engine.get_version_info().string, " ", RenderingServer.get_video_adapter_name())
	for quality in ["fine", "smooth"]:
		if quality == "smooth":
			g.low_detail()
		for key in VIEWS:
			g.cam.position = VIEWS[key][0]
			g.cam.look_at(VIEWS[key][1])
			for frame in 4:
				await RenderingServer.frame_post_draw
			var draws = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var primitives = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			var im = root.get_texture().get_image()
			if draws <= 0 or im.save_png(directory.path_join(quality + "_" + key + ".png")) != OK:
				quit(1)
				return
			var row = PackedStringArray([quality, key, str(im.get_width()), str(im.get_height()), str(draws), str(primitives)])
			print(",".join(row))
			data.store_csv_line(row)
			data.flush()
	quit()
