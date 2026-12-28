extends SceneTree
var g
var u
var fails=0
func _initialize():run.call_deferred()
func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g.consume_input(e)
func check(ok,msg):
	print("OK " if ok else "FAIL ",msg)
	if not ok:fails+=1
func snapshot(name):
	if OS.get_cmdline_user_args().is_empty():return
	g.ui.queue_redraw()
	for i in 3:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	var path=OS.get_cmdline_user_args()[0]+"/"+name
	im.save_png(path+".png")
	im.resize(720,450)
	im.save_png(path+"_s.png")
func run():
	g=load("res://campus.tscn").instantiate()
	g.test="ultimate"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	u=g.guardian
	u.change()
	await physics_frame
	press(KEY_BACKSPACE)
	check(u.overdrive==60 and u.sprint_speed()==46.5,"activation")
	press(KEY_X)
	g.player.position=Vector3(45.,62.,50.)
	g.pitch=.24
	g.yaw=.23
	u.lift=0.
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	for i in 24:
		await physics_frame
		u.physics(1./60.,Vector3.FORWARD.rotated(Vector3.UP,g.yaw),true)
		u.tick(1./60.)
	check(absf(g.player.velocity.length()-275.)<.1,"flight 275")
	g.player.position=Vector3(45.,66.,85.)
	g.notice_timer=0.
	g._process(1./60.)
	await snapshot("flight")
	press(KEY_BACKSPACE)
	check(u.overdrive==0. and g.player.velocity.length()<110.01,"cancel and clamp")
	press(KEY_BACKSPACE)
	u.overdrive=.01
	u.tick(.02)
	check(u.overdrive==0. and u.sprint_speed()==15.5,"expire")
	press(KEY_BACKSPACE)
	u.change()
	check(not u.active and u.overdrive==0.,"change resets")
	u.change()
	g.warp(9)
	press(KEY_BACKSPACE)
	u.flying=true
	g.pitch=0.
	g.yaw=0.
	g.player.position.y=8.
	g.player.velocity=Vector3.FORWARD*275.
	var start=g.player.position
	for i in 21:
		await physics_frame
		u.physics(1./60.,Vector3.FORWARD,true)
		g.festival.breach.pump(g)
	var distance=start.z-g.player.position.z
	print("crossing distance ",distance)
	check(distance>95. and g.festival.breach.count>0,"crossing without slowdown")
	g.festival.restore_all()
	await physics_frame
	g.warp(9)
	g.first_person=true
	for mode in 2:
		if mode==1:press(KEY_BACKSPACE)
		g.cam.position=Vector3(-357.,12.,-994.)
		g.cam.rotation=Vector3.ZERO
		u.blast_cd=0.
		u.heat(.08)
		var best=0
		for state in g.festival.breach.fall.damage.values():
			for n in state.hits.values():best=maxi(n,best)
		print("damage ",best)
		check(best==(1 if mode==0 else 3),"beam damage")
		g.festival.restore_all()
		await physics_frame
	print("ULTIMATE FAILURES ",fails)
	quit(1 if fails else 0)
