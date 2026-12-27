extends SceneTree
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var g=load("res://campus.tscn").instantiate()
	g.test="green"
	var start=Time.get_ticks_msec()
	root.add_child(g)
	print("Build ms ",Time.get_ticks_msec()-start," props ",g.festival.objects.size()," batches ",g.grove.all.size())
	g.process_mode=Node.PROCESS_MODE_DISABLED
	g.cam.far=3300.
	g.ui.hide()
	g.naiwa.visible=false
	g.cam.environment.fog_enabled=false
	g.light_hour=14.5
	g.set_light()
	g.cam.environment.fog_enabled=false
	g.cam.fov=53.
	var views={
	"wall":[492,49,215,558,7,346],
	"north":[-258,46,-975,-86,4,-1120],
	"perimeter":[-403,67,394,-211,7,286],
	"edge":[583,5.7,210,627,8.5,329],
	"plan":[275,1660,-377,275,0,-377.01,1530],
	"south":[618,203,478,590,0,128],
	"lawn":[144,108,375,-14,0,115],
	"lake":[658,151,-322,480,0,-568],
	"east":[1074,185,-72,835,0,-315],
	"walk":[-77,2.1,-400,-140,1.85,-399],
	"west":[-218,1.83,-400,-110,3.3,-393],
	"avenue":[-77,2.1,-406,-140,2.6,-397],
	"garden":[-152,13,225,-66,4,182],
	"grove":[334,2.,-603,393,6.,-561],
	"ring":[-61,4.,124,27,3.,151],
	"greenway":[668,13,-401,819,5,-444],
	"trees":[-68,1.9,210,-82,2.5,176],
	"shade":[-73,1.72,280,-75,2.,180],
	"dorm":[-373,7,-961,-373,5,-1000],
	"road":[265,42,-348,92,1,-430],
	"gate":[710,5.2,356,710,6,276],
	"pond":[518,2.2,-439,460,3.,-529],
	"library":[-7,2.2,75,0,8,20]
	}
	for key in views:
		if args.size()>2 and not key in args.slice(2):continue
		var v=views[key]
		g.cam.projection=Camera3D.PROJECTION_ORTHOGONAL if v.size()==7 else Camera3D.PROJECTION_PERSPECTIVE
		if v.size()==7:g.cam.size=v[6]
		g.cam.position=Vector3(v[0],v[1],v[2])
		if v.size()==7:g.cam.rotation=Vector3(-PI/2,0,0)
		else:g.cam.look_at(Vector3(v[3],v[4],v[5]))
		for i in 5:await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		var path=args[0]+"/"+args[1]+key
		im.save_png(path+".png")
		im.resize(720,450,Image.INTERPOLATE_LANCZOS)
		im.save_png(path+"_s.png")
		print(key," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
