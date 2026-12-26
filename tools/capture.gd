extends SceneTree
# Usage: godot --path Godot -s ../tools/capture.gd -- /absolute/output/path
const VIEWS = {
	"shore": [Vector3(390, 11, -456), Vector3(441, 3, -432)],
	"westlake": [Vector3(264, 32, -533), Vector3(350, 1, -587)],
	"stadium": [Vector3(428, 23, -211), Vector3(309, 4, -267)],
	"track": [Vector3(325, 2.1, -184), Vector3(304, 5, -254)],
	"library": [Vector3(34, 21, 107), Vector3(0, 12, -9)],
	"gate": [Vector3(717, 5.5, 362), Vector3(710, 9, 310)],
	"lake": [Vector3(432, 38, -504), Vector3(469, 2, -586)],
	"hall": [Vector3(741, 21, 140), Vector3(710, 14, 38)],
	"gardens": [Vector3(-31, 33, -588), Vector3(0, 3, -707)],
	"island": [Vector3(587, 14, -498), Vector3(539, 2, -551)],
	"avenue": [Vector3(-130, 11, -408), Vector3(-50, 3, -410)],
	"housing": [Vector3(-320, 30, -922), Vector3(-340, 8, -1006)],
	"laboratory": [Vector3(13, 39, -265), Vector3(73, 16, -342)],
	"apartments": [Vector3(-354, 59, -467), Vector3(-377, 22, -551)],
	"reading": [Vector3(-391, 26, -574), Vector3(-431, 3, -616)],
	"evening": [Vector3(34, 14, 63), Vector3(0, 11, -9), 20.6, 0],
	"snow": [Vector3(571, 7, -540), Vector3(534, 2, -552), 10., 2],
	"rain": [Vector3(710, 5.5, 349), Vector3(710, 9, 310), 17.3, 1]
}

func _initialize():
	shoot.call_deferred()

func shoot():
	var out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stage = load("res://campus.tscn").instantiate()
	stage.test = "capture"
	root.add_child(stage)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/spawn.png")
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	stage.ui.hide()
	stage.player.hide()
	for key in VIEWS:
		if OS.get_cmdline_user_args().size()>1 and key not in OS.get_cmdline_user_args().slice(1): continue
		stage.cam.position = VIEWS[key][0]
		stage.cam.look_at(VIEWS[key][1])
		if VIEWS[key].size()>2:
			stage.photomode = true
			stage.light_hour = VIEWS[key][2]
			stage.change_weather(VIEWS[key][3])
			stage.step_sky(.1)
		for i in 2:
			await RenderingServer.frame_post_draw
		print("Geometry ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		print(key, " ", root.get_texture().get_image().save_png(out + "/" + key + ".png"))
	quit()
