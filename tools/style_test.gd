extends SceneTree
var g
var u
func _initialize():run.call_deferred()
func snap(n):
	var path=OS.get_cmdline_user_args()[0]+"/"+n
	g.ui.queue_redraw()
	for j in 3:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png(path+".png")
	im.resize(640,400,Image.INTERPOLATE_LANCZOS)
	im.save_png(path+"_s.png")
func run():
	g=load("res://campus.tscn").instantiate()
	g.test="style"
	root.add_child(g)
	g.qa=false
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.ui.hide()
	u=g.guardian
	g.warp(0)
	u.change()
	await physics_frame
	var p=g.player
	p.position=Vector3(0,.07,58)
	g.yaw=0.
	u.front=true
	u.pose(.8)
	g.cam.position=p.position+Vector3(.09,1.78,.77)
	g.cam.look_at(p.position+Vector3.UP*1.775)
	g.cam.fov=42.
	for part in u.model.find_children("*","MeshInstance3D"):
		for i in part.mesh.get_surface_count():
			print(i,part.mesh.surface_get_material(i).resource_name,part.get_surface_override_material(i))
			if part.get_surface_override_material(i):
				var skin=part.get_surface_override_material(i)
				part.set_surface_override_material(i,null)
				await snap("before")
				part.set_surface_override_material(i,skin)
	await snap("face")
	u.front=false
	u.facing=0.
	g.cam.fov=66.
	g.pitch=.19
	u.firing=true
	g.cam.position=p.position+Vector3(.61,2.1,3.4)
	g.cam.rotation=Vector3(-g.pitch,0.,0.)
	for i in 9:
		await physics_frame
		g.festival.effects.step(.016)
		u.pose(.016)
		u.heat(.016)
	print("ground ",u.dot," burst ",u.ground_cd)
	await snap("ground")
	p.position=Vector3(2.,.07,240.)
	g.cam.position=p.position+Vector3(.61,2.1,3.4)
	for i in 27:
		await physics_frame
		g.festival.effects.step(1./60.)
		u.ground_cd=maxf(0.,u.ground_cd-1./60.)
		u.blast_cd=0.
		u.heat(1./60.)
	print("grass ",u.dot," ground timer ",u.ground_cd," damage ",g.festival.breach.count)
	await snap("grass")
	u.reset_motion()
	g.ui.show()
	g.notice_timer=0.
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	u.flying=true
	u.overdrive=60.
	g.pitch=.12
	p.position=Vector3(50.,80.,195.)
	g.yaw=.22
	for i in 40:
		await physics_frame
		u.physics(1./60.,Vector3.FORWARD.rotated(Vector3.UP,g.yaw),true)
		g._process(1./60.)
	await snap("wake")
	print("trail ",u.wake.power)
	g.first_person=true
	g.deck.folded=true
	g._process(1./60.)
	await snap("first")
	g.deck.folded=false
	g.first_person=false
	u.end_overdrive()
	for i in 15:u.tick(1./60.)
	print("clear ",u.wake.power)
	g.first_person=false
	u.reset_motion()
	u.overdrive=60.
	g.pitch=.09
	g.yaw=0.
	for i in 13:
		p.position=Vector3(0.,.08,260.-i*.775)
		p.velocity=Vector3.FORWARD*46.5
		g._process(1./60.)
		await physics_frame
	print("land ",u.wake.power)
	g.notice_timer=0.
	await snap("land")
	quit()
