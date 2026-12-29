extends SceneTree
var g
var a
var p
var out
var failures=0
func _initialize():run.call_deferred()
func check(ok,title):
	print("OK " if ok else "FAIL ",title)
	if not ok:failures+=1
func key(code,ctrl=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	e.ctrl_pressed=ctrl
	g._input(e)
func click(id):
	await RenderingServer.frame_post_draw
	if not g.deck.hits.has(id):
		check(false,id)
		return
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=g.deck.hits[id].get_center()
	g._input(e)
func draw_frames(n):
	for i in n:g._process(1./60.)
func shot(n):
	g.ui.queue_redraw()
	for i in 3:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png(out+"/"+n+".png")
	im.resize(800,500,Image.INTERPOLATE_LANCZOS)
	im.save_png(out+"/"+n+"_s.png")
func side(n):
	var save=g.cam.transform
	var f=g.cam.fov
	g.ui.hide()
	g.cam.fov=36
	g.cam.position=p.position+Vector3(2.53,1.46,-1.5)
	g.cam.look_at(p.position+Vector3.UP*.934)
	await shot(n)
	g.ui.show()
	g.cam.fov=f
	g.cam.transform=save

func run():
	out=OS.get_cmdline_user_args()[0]
	g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.festival.wait=1000.
	p=g.player
	a=g.atri
	await physics_frame
	for i in 34:
		p.velocity=Vector3.DOWN*3.
		p.move_and_slide()
	p.velocity=Vector3.ZERO
	draw_frames(19)
	check(g.role==g.Role.ATRI and a.visible and not g.naiwa.visible and not g.guardian.visible,"new game, single actor visible")
	check(a.skeleton.get_bone_count()==46 and a.animator.get_animation_list().size()==15,"all bones and 15 clips imported")
	check(a.smile_id>=0 and a.blink_id>=0,"facial expressions")
	check(a.clip=="Idle" and a.position.y>=0.,"idle")
	await shot("spawn")
	g.deck.path=out+"/Interface.cfg"
	key(KEY_F1)
	await shot("roles")
	await click("role0")
	check(g.role==0 and g.naiwa.visible and not a.visible,"frog portrait")
	key(KEY_F1)
	await click("role1")
	check(g.role==1 and g.guardian.active and not a.visible,"hero portrait")
	key(KEY_BACKSPACE)
	key(KEY_X)
	key(KEY_F1)
	await click("role2")
	check(g.role==2 and not g.guardian.flying and g.guardian.overdrive==0. and not g.guardian.active and not g.naiwa.titan,"switch cleans up hero")
	var cfg=ConfigFile.new()
	check(cfg.load(g.deck.path)==OK and cfg.get_value("view","role")==2,"role saved")
	key(96)
	key(KEY_BACKSPACE)
	check(g.naiwa.titan,"frog mode still available")
	key(KEY_TAB,true)
	key(KEY_TAB,true)
	check(g.role==2 and not g.naiwa.titan and not g.naiwa.laughing and g.shop.factor==1.,"cycle and reset")
	key(KEY_BACKSPACE)
	key(KEY_F5)
	key(KEY_PERIOD)
	check(not g.naiwa.titan and g.shop.factor==1 and g.naiwa.combo<0 and not g.guardian.active,"frog inputs isolated")
	g.warp(0)
	p.position=Vector3(0,.03,78)
	p.velocity=Vector3.ZERO
	g.notice_timer=0.
	key(KEY_U)
	draw_frames(47)
	check(a.pose=="Wave" and a.clip=="Wave" and a.smile>.6,"wave")
	await shot("gesture")
	var t=a.animator.current_animation_position
	key(KEY_P)
	draw_frames(12)
	check(g.photomode and is_equal_approx(a.animator.current_animation_position,t),"photo pose locked")
	key(KEY_X)
	check(not a.visible and not g.naiwa.visible,"hide actor in photo")
	key(KEY_X)
	key(KEY_P)
	key(KEY_F1)
	draw_frames(14)
	check(is_equal_approx(a.animator.current_animation_position,t),"settings pause")
	key(KEY_ESCAPE)
	draw_frames(105)
	check(a.pose=="" and a.clip=="Idle","gesture returns to idle")
	key(KEY_I)
	draw_frames(51)
	check(a.clip=="Bow" and a.face.get_blend_shape_value(a.blink_id)>.9,"bow and eyelids")
	key(KEY_X)
	draw_frames(52)
	check(a.clip=="Spin" and a.skeleton.get_bone_pose_rotation(a.skeleton.find_bone("Root")).angle_to(a.skeleton.get_bone_rest(a.skeleton.find_bone("Root")).basis.get_rotation_quaternion())>1.4,"twirl")
	p.velocity=Vector3(0,0,-5.8)
	draw_frames(24)
	check(a.clip=="Walk" and a.pose=="","walk interrupts gesture")
	p.velocity=Vector3(0,0,-14)
	draw_frames(19)
	check(a.clip=="Run","run")
	await shot("sprint")
	p.velocity=Vector3.ZERO
	# An airborne step far enough above the plane to clear floor snap.
	p.position.y=1.7
	p.velocity=Vector3.UP*6.
	p.move_and_slide()
	draw_frames(8)
	check(a.clip=="Jump","jump")
	p.velocity=Vector3.DOWN*2.
	draw_frames(10)
	check(a.clip=="Fall","landing")
	g.festival.jet=true
	draw_frames(10)
	check(a.clip=="Glide","jetpack")
	g.festival.clear()
	for j in 55:
		p.velocity=Vector3.DOWN*9.
		p.move_and_slide()
	p.velocity=Vector3.ZERO
	draw_frames(18)
	check(p.is_on_floor() and a.clip=="Idle","touchdown")
	key(KEY_Z)
	draw_frames(6)
	check(a.front and is_equal_approx(a.rotation.y,g.yaw+PI),"front view")
	key(KEY_V)
	draw_frames(2)
	check(g.first_person and not a.visible and absf(g.cam.position.y-p.position.y-1.35)<.01,"first person eye height")
	key(KEY_V)
	key(KEY_B)
	draw_frames(16)
	check(a.visible and g.riding and a.clip=="Cycle","bike")
	await side("cycle")
	g.naiwa.cycle_angle=PI
	g.rotor[2].rotation.x=-PI
	draw_frames(4)
	await side("cycle_b")
	key(KEY_B)
	key(KEY_F9)
	draw_frames(16)
	check(a.clip=="Aim","common equipment")
	await side("aim")
	key(KEY_Q)
	g.shop.owned[8]=1
	g.festival.equip(2)
	draw_frames(16)
	check(a.clip=="Seat" and g.festival.gear==2,"car")
	await side("car")
	key(KEY_Q)
	g.carried.visible=true
	draw_frames(16)
	check(a.clip=="Hold" and g.carried.get_parent()==a,"tray attached")
	await side("tray")
	p.velocity=Vector3.FORWARD*3.
	draw_frames(12)
	check(a.clip=="Carry","carry while walking")
	p.velocity=Vector3.ZERO
	g.carried.visible=false
	g.door_enter(0)
	draw_frames(4)
	check(not a.visible and g.indoor!="","indoor")
	g.door_leave()
	draw_frames(4)
	check(a.visible and not g.first_person,"leave building")
	g.action_id=0
	g.sit()
	draw_frames(18)
	check(g.seated and a.clip=="Seat","bench")
	key(KEY_V)
	draw_frames(5)
	await shot("bench")
	g.stand()
	g.warp(4)
	draw_frames(3)
	check(a.visible and g.role==2 and is_equal_approx(a.rotation.y,g.yaw),"warp")
	print("ATRI FAILURES ",failures)
	quit(1 if failures else 0)
