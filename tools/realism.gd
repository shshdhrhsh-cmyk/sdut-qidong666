extends SceneTree
const RUNS=[
["library",Vector3(0,2.7,118),Vector3(0,12,0),42.,10.,0],
["plaza",Vector3(-18,1.8,28),Vector3(-2,8,-5),63.,10.,0],
["hong",Vector3(724,3,124),Vector3(710,18,30),43.,10.,0],
["gate",Vector3(690,2,357),Vector3(710,8,310),52.,10.,0],
["dorm",Vector3(-388,1.9,-977),Vector3(-372,7,-1000),58.,10.,0],
["class",Vector3(-108,2,-221),Vector3(-74,7,-258),52.,10.,0],
["road",Vector3(171,1.71,-414),Vector3(230,3,-410),60.,10.,0],
["walk",Vector3(68,1.74,-400.5),Vector3(120,3,-400.5),61.,10.,0],
["grove",Vector3(-7,1.7,160),Vector3(-18,3.,100),60.,10.,0],
["lake",Vector3(496,2.9,-481),Vector3(548,4,-557),56.,10.,0],
["aerial",Vector3(-70,93,123),Vector3(0,5,-120),61.,10.,0],
["dusk",Vector3(0,2,59),Vector3(0,9,-3),58.,17.3,0],
["rain",Vector3(-164,1.65,-136),Vector3(-166,2,-93),61.,10.,1],
["night",Vector3(-387,2,-978),Vector3(-370,7,-1003),62.,20.6,0],
["snow",Vector3(-9,2.3,72),Vector3(0,8,0),57.,10.,2],
["bank",Vector3(523,2.2,-534),Vector3(506,2,-554),57.,16.8,0],
["lane",Vector3(-515,1.7,-920),Vector3(-510,4.7,-1080),60.,10.,0],
["north",Vector3(84,2.5,-144),Vector3(36,9,-37),52.,9.5,0],
["waterfront",Vector3(40,2,-86),Vector3(53,3,-148),57.,14.,0],
["north_air",Vector3(95,103,-213),Vector3(0,0,-77),59.,10.,0],
["threshold",Vector3(-66,1.69,-232),Vector3(-74,7,-259),64.,10.,0],
["pavilion",Vector3(441,2.1,-414),Vector3(435,2.8,-433),58.,15.8,0],
["arch",Vector3(19.,1.65,-149.),Vector3(33.,2.7,-158.),69.,10.,0],
["garden",Vector3(447.,1.74,-488.),Vector3(426.,1.2,-479.),63.,10.,0],
["autumn_lake",Vector3(496,2.9,-481),Vector3(548,4,-557),56.,14.5,0,2],
["wet_road",Vector3(68,1.43,-405),Vector3(120,1.82,-404),57.,15.25,1],
["bronze",Vector3(724,2.1,124),Vector3(710,18,30),43.,8.,0,2],
["north_sun",Vector3(95.,2.1,-123.),Vector3(55.,12.,-52.),53.,7.65,0],
["crossing",Vector3(-195,1.9,-400.6),Vector3(-169,2.4,-412),61.,15.,0],
["spring",Vector3(-6,1.9,84),Vector3(3,8,1),59.,9.,0,0],
["summer",Vector3(-6,1.9,84),Vector3(3,8,1),59.,9.,0,1],
["autumn",Vector3(-6,1.9,84),Vector3(3,8,1),59.,9.,0,2],
["winter",Vector3(-6,1.9,84),Vector3(3,8,1),59.,9.,2,3],
["gingko",Vector3(68,1.74,-400.5),Vector3(120,3,-400.5),61.,9.,0,2],
["sun",Vector3(-20,1.9,-404),Vector3(120,15,-416),60.,7.25,0]]
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	g.test="realism"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.hide()
	g.naiwa.hide()
	g.photomode=true
	var args=OS.get_cmdline_user_args()
	var path=args[0]+"/"
	print(RenderingServer.get_video_adapter_name())
	await physics_frame
	for item in RUNS:
		if args.size()>1 and not item[0] in args:continue
		g.cam.position=item[1]
		g.cam.look_at(item[2])
		g.cam.fov=item[3]
		g.set_season(item[6] if item.size()>6 else 1)
		g.light_hour=item[4]
		g.change_weather(item[5])
		g.step_sky(.016)
		if not g.climate:g.weather.emitting=false
		for j in (35 if g.climate else 9):await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.save_jpg(path+item[0]+".jpg",.96)
		im.resize(560,350,Image.INTERPOLATE_LANCZOS)
		im.save_jpg(path+item[0]+"_s.jpg",.92)
		print(item[0]," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
