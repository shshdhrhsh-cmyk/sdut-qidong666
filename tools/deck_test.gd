extends SceneTree
var g
var d
var failures=0
func _initialize():run.call_deferred()
func check(ok,title):
	print("OK " if ok else "FAIL ",title)
	if not ok:failures+=1
func key(k,ctrl=false):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=k
	e.ctrl_pressed=ctrl
	g._input(e)
func click(p):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=p
	g._input(e)
func press(id):
	await RenderingServer.frame_post_draw
	if not d.hits.has(id):
		check(false,id)
		return
	click(d.hits[id].get_center())
func snap(n):
	var path=OS.get_cmdline_user_args()[0]+"/"+n
	g.ui.queue_redraw()
	for j in 3:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png(path+".png")
	im.resize(864,roundi(864.*im.get_height()/im.get_width()),Image.INTERPOLATE_LANCZOS)
	im.save_png(path+"_s.png")
func run():
	g=load("res://campus.tscn").instantiate()
	g.test="deck"
	root.add_child(g)
	d=g.deck
	g.test=""
	g.qa=false
	g.set_process(false)
	g.set_physics_process(false)
	g.shop.owned={0:5,1:5,2:5,3:5}
	g.warp(0)
	g.pitch=.04
	g.zoom=3.6
	g.naiwa.gesture(KEY_Z,0)
	await physics_frame
	for j in 5:g._process(.016)
	await snap("campus")
	key(KEY_F1)
	check(g.manual and d.opened,"F1 menu")
	await snap("roles")
	await press("tab1")
	await snap("weather")
	var trees=g.grove.tree_count
	for i in [0,2,3,1]:
		await press("season"+str(i))
		check(g.season==i and g.grove.shader_mat.get_shader_parameter("season")==i and g.grove.tree_count==trees,"season "+str(i))
	check(g.climate==0,"changing seasons keeps weather")
	await press("hour3")
	await press("weather2")
	check(g.time_id==3 and g.climate==2 and not g.realtime,"night and snow")
	await press("next")
	check(g.clock_text()=="21:06","half hour")
	await press("auto")
	check(g.realtime,"auto")
	await press("hour1")
	await press("weather0")
	check(not g.weather.visible and not g.weather.emitting, "precipitation cleared")
	await press("tab2")
	await snap("settings")
	await press("fx1")
	await press("mouse2")
	await press("sound")
	await press("quality")
	check(d.sensitivity==2 and d.speed_fx==1 and g.muted and g.reduced,"options")
	d.path=OS.get_cmdline_user_args()[0]+"/test.cfg"
	d.save()
	d.speed_fx=0
	d.sensitivity=0
	g.record_path=OS.get_cmdline_user_args()[0]+"/test.cfg"
	DirAccess.copy_absolute(d.path,OS.get_cmdline_user_args()[0]+"/Interface.cfg")
	g.low_detail()
	d.setup(g)
	g.record_path=""
	d.path=""
	check(d.sensitivity==2 and d.speed_fx==1 and g.muted and g.reduced,"preferences restored")
	await press("quality")
	key(KEY_4)
	await snap("guide")
	key(KEY_1)
	await press("role1")
	check(not d.opened and g.guardian.active and not g.guardian.firing,"hero switch")
	key(KEY_F6)
	check(d.folded,"keyboard fold")
	key(KEY_ESCAPE)
	click(d.fold_box().get_center())
	check(not d.folded,"mouse fold")
	click(Vector2(96,46))
	await press("role0")
	check(not g.guardian.active and not d.opened,"frog switch")
	key(KEY_F6)
	g.notice_timer=0.
	g._process(.016)
	await snap("compact")
	key(KEY_F6)
	key(KEY_1,true)
	check(g.festival.crate!=null and not g.festival.has_method("start_event"),"airdrop intact, no challenges")
	key(KEY_TAB)
	check(g.shop.opened,"shop")
	key(KEY_ESCAPE)
	key(KEY_L)
	check(g.journal_open and g.manual,"journal")
	key(KEY_ESCAPE)
	key(KEY_M)
	key(KEY_F1)
	key(KEY_ESCAPE)
	check(g.overview and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"return to map")
	key(KEY_M)
	key(96)
	key(KEY_BACKSPACE)
	key(KEY_F1)
	g._process(2.)
	check(g.guardian.overdrive==60.,"skill clock paused")
	key(KEY_ESCAPE)
	print("DECK FAILURES ",failures)
	quit(1 if failures else 0)
