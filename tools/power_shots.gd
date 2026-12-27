extends SceneTree
var g
var u
var out
func _initialize():run.call_deferred()
func snap(n,pos=null,aim=null):
	if pos!=null:
		g.cam.position=pos
		g.cam.look_at(aim)
	for i in 5:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png(out+"/"+n+".png")
	im.resize(704,440)
	im.save_png(out+"/"+n+"_s.png")
func run():
	g=load("res://campus.tscn").instantiate()
	g.test="hero"
	root.add_child(g)
	out=OS.get_cmdline_user_args()[0]
	u=g.guardian
	await process_frame
	g.process_mode=Node.PROCESS_MODE_DISABLED
	g.cam.environment.fog_enabled=true
	g.ui.hide()
	g.warp(0)
	u.change()
	var p=g.player
	p.position=Vector3(0,.07,58)
	g.yaw=0.
	u.front=true
	u.pose(.8)
	var at=p.position
	await snap("front",at+Vector3(.95,1.44,3.53),at+Vector3.UP*1.02)
	await snap("face",at+Vector3(.18,1.75,.78),at+Vector3.UP*1.705)
	g.yaw=0.
	u.front=false
	u.facing=0.
	u.pose(.1)
	await snap("back",at+Vector3(.72,1.85,3.54),at+Vector3.UP*1.)
	p.position=Vector3(-12,52,98)
	at=p.position
	p.velocity=Vector3(0.,0.,-92.)
	u.flying=true
	u.boost=true
	for i in 19:u.pose(.02)
	await snap("speed",at+Vector3(-2.25,1.83,-1.96),at+Vector3.UP*1.07)
	await snap("top",at+Vector3(-1.87,2.27,2.67),at+Vector3.UP*1.07)
	p.position=Vector3(0,15,34)
	at=p.position
	p.velocity=Vector3.ZERO
	u.boost=false
	g.pitch=.11
	u.firing=true
	for i in 17:u.pose(.02)
	g.cam.position=at+Vector3(.61,1.92,4.)
	g.cam.rotation=Vector3(-g.pitch,0.,0.)
	u.heat(.02)
	await snap("beam",at+Vector3(-3.9,2.,-2.5),at+Vector3(0.,1.4,-1.2))
	u.reset_motion()
	g.ui.show()
	g.notice_timer=0.
	g.warp(9)
	g.first_person=false
	g.zoom=4.15
	u.flying=true
	g.pitch=.08
	p.position.y=8.
	g.test="hero"
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	g._process(.02)
	u.firing=true
	g._process(.02)
	await snap("game")
	g.first_person=true
	g._process(.02)
	await snap("eyes")
	u.firing=false
	u.strike=.193
	g._process(.02)
	await snap("glove")
	u.reset_motion()
	g.first_person=false
	g.warp(0)
	g.zoom=3.
	u.front=true
	u.facing=PI
	g.pitch=.02
	p.position=Vector3(0,.07,58)
	g._process(.02)
	await snap("posed")
	g.ui.hide()
	u.front=false
	u.facing=0.
	u.strike=.212
	u.pose(.016)
	await snap("punch",p.position+Vector3(2,1.51,-2.53),p.position+Vector3(0,1.13,-.36))
	g.ui.show()
	u.change()
	g._process(.02)
	await snap("frog")
	quit()
