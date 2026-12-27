extends SceneTree
var g
var f
var out
var camera=Vector3( -36.,19.,238.)
var center=Vector3(-101.,6.,204.)
func _initialize():run.call_deferred()
func snap(key):
	g.cam.position=camera
	g.cam.look_at(center)
	g.belt.flush_shade(0.,true)
	for i in 6:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png(out+"/"+key+".png")
	im.resize(720,450,Image.INTERPOLATE_LANCZOS)
	im.save_png(out+"/"+key+"_s.png")
func run():
	out=OS.get_cmdline_user_args()[0]
	g=load("res://campus.tscn").instantiate()
	g.test="shots"
	root.add_child(g)
	g.process_mode=Node.PROCESS_MODE_DISABLED
	f=g.festival
	g.naiwa.visible=false
	g.ui.hide()
	g.muted=true
	g.first_person=true
	g.cam.fov=42.
	g.cam.environment.fog_enabled=false
	g.light_hour=14.5
	g.set_light()
	g.cam.environment.fog_enabled=false
	await physics_frame
	await snap("before")
	var amount=f.timber.standing
	for o in f.objects:
		if o.kind!="tree" or o.gone:continue
		if absf(o.pos.x+106.)>26 or absf(o.pos.z-207.)>21:continue
		var eye=Vector3(o.pos.x,60,o.pos.z+1.8)
		g.cam.position=eye
		g.cam.look_at(o.pos)
		g.guardian.blast_cd=0.
		g.guardian.heat(.08)
		f.effects.step(.08)
	g.guardian.reset_fx()
	print("Trees removed by laser ",amount-f.timber.standing)
	f.effects.step(3.)
	await snap("after")
	f.restore_all()
	await snap("restored")
	print("F7 total ",f.timber.standing)
	quit()
