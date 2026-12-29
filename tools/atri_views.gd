extends SceneTree
var g
var a
var out
var sheet = Image.create_empty(4*300,4*390,false,Image.FORMAT_RGB8)
func _initialize():run.call_deferred()

func frame(label,t,yaw,idx):
	a.rotation.y = PI+yaw
	a.clip = ""
	a.animation(label,0)
	a.animator.seek(t,true)
	a.animator.advance(0.)
	a.pose = label if label in ["Wave","Spin","Bow"] else ""
	a.elapsed = t
	a.expression(.1)
	for i in 3:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	if idx<0:
		im.save_png(out+"/"+label+".png")
		im.resize(840,525,Image.INTERPOLATE_LANCZOS)
		im.save_png(out+"/"+label+"_s.png")
	else:
		var width=int(im.get_height()*300./390)
		im=im.get_region(Rect2i((im.get_width()-width)/2,0,width,im.get_height()))
		im.resize(300,390,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im,Rect2i(0,0,300,390),Vector2i((idx%4)*300,int(idx/4)*390))

func run():
	out=OS.get_cmdline_user_args()[0]
	g=load("res://campus.tscn").instantiate()
	g.test="atri_views"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.hide()
	g.warp(0)
	g.naiwa.hide()
	g.select_role(g.Role.ATRI)
	a=g.atri
	print("Clips ",a.animator.get_animation_list()," bones ",a.skeleton.get_bone_count()," shapes ",a.blink_id,",",a.smile_id)
	for part in a.model.find_children("*","MeshInstance3D",true,false):print(part.name," ",part.get_active_material(0).resource_name)
	await physics_frame
	g.player.position=Vector3(0,.03,78)
	g.cam.fov=35
	g.cam.position=g.player.position+Vector3(.03,.94,2.98)
	g.cam.look_at(g.player.position+Vector3.UP*.811)
	for j in 7:await RenderingServer.frame_post_draw
	var poses=[["Idle",.2,0.],["Idle",.73,PI],["Walk",.09,.83],["Walk",.585,1.42],["Run",.02,-.78],["Run",.4,1.62],["Jump",.23,1.13],["Fall",.17,-.41],["Wave",.70,0.],["Bow",.87,.54],["Spin",.72,.0],["Glide",.53,PI],["Cycle",.56,1.37],["Seat",.0,.72],["Hold",.16,-.59],["AimWalk",.18,1.23]]
	for i in poses.size():await frame(poses[i][0],poses[i][1],poses[i][2],i)
	sheet.save_png(out+"/sheet.png")
	g.cam.attributes=CameraAttributesPractical.new()
	g.cam.attributes.dof_blur_far_enabled=true
	g.cam.attributes.dof_blur_far_distance=2.6
	g.cam.attributes.dof_blur_far_transition=4.
	g.cam.attributes.dof_blur_amount=.19
	g.cam.fov=30
	g.cam.position=g.player.position+Vector3(.0,1.28,1.26)
	g.cam.look_at(g.player.position+Vector3(-.025,1.275,0))
	await frame("Wave",.70,.095,-1)
	var photo=root.get_texture().get_image()
	var w=roundi(photo.get_height()*244./285.)
	photo=photo.get_region(Rect2i((photo.get_width()-w)/2,0,w,photo.get_height()))
	photo.resize(488,570,Image.INTERPOLATE_LANCZOS)
	photo.save_webp(out+"/atri.webp",false,.965)
	g.cam.position=g.player.position+Vector3(.0,1.39,.77)
	g.cam.look_at(g.player.position+Vector3(0,1.375,0))
	await frame("Idle",1.,0.,-1)
	a.eye_time=a.next_blink+.08
	await frame("Bow",.64,0.,-1)
	quit()
