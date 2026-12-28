extends SceneTree
var g
func _initialize():run.call_deferred()
func shot(n,w,h):
	for j in 6:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	var wid=roundi(im.get_height()*float(w)/h)
	im=im.get_region(Rect2i((im.get_width()-wid)/2,0,wid,im.get_height()))
	im.resize(w,h,Image.INTERPOLATE_LANCZOS)
	var path=OS.get_cmdline_user_args()[0]+"/"+n
	im.save_webp(path+".webp",false,.93)
	im.resize(w/2,h/2,Image.INTERPOLATE_LANCZOS)
	im.save_png(path+"_s.png")
func run():
	g=load("res://campus.tscn").instantiate()
	g.test="postcard"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.hide()
	g.warp(0)
	await physics_frame
	g.player.position=Vector3(0,.05,78)
	g.naiwa.gesture(KEY_U,0.)
	g.naiwa.perform(g,.01)
	g.naiwa.animator.play("Wave")
	g.naiwa.animator.advance(.57)
	g.naiwa.animator.active=false
	g.cam.attributes=CameraAttributesPractical.new()
	g.cam.attributes.dof_blur_far_enabled=true
	g.cam.attributes.dof_blur_far_distance=4.
	g.cam.attributes.dof_blur_far_transition=8.
	g.cam.attributes.dof_blur_amount=.26
	g.cam.fov=35
	g.cam.position=g.player.position+Vector3(.55,1.25,2.83)
	g.cam.look_at(g.player.position+Vector3.UP*1.39)
	await shot("frog",780,600)
	g.guardian.change()
	g.cam.fov=35
	g.guardian.front=true
	g.guardian.facing=PI
	g.guardian.pose(.8)
	g.light_hour=16.35
	g.set_light()
	g.player.position=Vector3(0,39.,78)
	g.cam.position=g.player.position+Vector3(-.45,1.31,2.16)
	g.cam.look_at(g.player.position+Vector3.UP*1.37)
	await shot("hero",780,600)
	g.guardian.hide()
	g.cam.attributes=null
	g.cam.fov=58
	g.cam.position=Vector3(65,58,102)
	g.cam.look_at(Vector3(0,18.,-10.))
	for i in 4:
		g.light_hour=g.TIMES[i]
		g.set_light()
		await shot("time"+str(i),480,328)
	quit()
