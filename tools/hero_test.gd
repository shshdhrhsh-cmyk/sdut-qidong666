extends SceneTree
var game
var u
var errors=0
func _initialize():run.call_deferred()
func check(ok,desc):
	if not ok:
		printerr("FAIL ",desc)
		errors+=1
	else:print("OK ",desc)
func press(code,ctrl=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	e.ctrl_pressed=ctrl
	game._input(e)
func click(code,down=true,at=Vector2.ZERO):
	var e=InputEventMouseButton.new()
	e.button_index=code
	e.position=at
	e.pressed=down
	game._input(e)
func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.festival.wait=1000.
	u=game.guardian
	var p=game.player
	var f=game.festival
	var b=f.breach
	var dt=1./60.
	game.set_process(false)
	game.set_physics_process(false)
	await physics_frame
	for i in 40:
		p.velocity=Vector3.DOWN*3.
		p.move_and_slide()
	check(game.role==game.Role.ATRI and game.atri.visible,"default atri")
	press(96)
	check(not u.active and not u.visible and game.naiwa.visible,"switch to frog")
	check(p.is_on_floor(),"player grounded")
	press(KEY_BACKSPACE)
	check(game.naiwa.titan,"original titan")
	press(96)
	check(u.active and not game.naiwa.titan and game.shop.factor==1 and not game.naiwa.visible,"switch from titan")
	check(u.rig.get_bone_count()==21,"21 joints")
	press(KEY_TAB,true)
	check(not u.active and not game.shop.opened,"Ctrl Tab")
	press(KEY_ESCAPE)
	click(MOUSE_BUTTON_LEFT,true,Vector2(218,50))
	check(game.deck.opened,"open role selector")
	await RenderingServer.frame_post_draw
	click(MOUSE_BUTTON_LEFT,true,game.deck.hits["role1"].get_center())
	check(u.active,"click switch")
	game.qa=false
	print("Mouse captured ",Input.mouse_mode)
	press(KEY_X)
	check(u.flying,"takeoff")
	press(KEY_M)
	check(game.overview and u.flying,"map preserves flight")
	press(KEY_M)
	check(not game.overview and u.flying,"resume flight")
	for i in 40:
		u.physics(dt,Vector3.ZERO,false)
	check(p.position.y>1.8,"rises off ground")
	var h=p.position.y
	for i in 30:u.physics(dt,Vector3.ZERO,false)
	check(abs(p.position.y-h)<.1,"hover")
	game.pitch=0.
	p.position.y=55.
	var pos=p.position
	for i in 45:
		u.physics(dt,Vector3.FORWARD,true)
		u.pose(dt)
	check(pos.z-p.position.z>40. and u.lean<-.8,"boost & prone pose")
	press(KEY_Q)
	check(u.diving,"dive activated")
	for i in 170:
		if u.diving:u.physics(dt,Vector3.ZERO,false)
	check(not u.flying and not u.diving and p.is_on_floor(),"dive impact")
	press(KEY_F7)
	game.warp(9)
	p.position.y=8.
	game.pitch=.06
	game.test="powers"
	u.flying=true
	game._process(dt)
	game.test=""
	check(game.guardian.visible and not game.naiwa.visible,"third-person player")
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	click(MOUSE_BUTTON_LEFT)
	print("Firing event ",u.firing," mouse mode ",Input.mouse_mode)
	check(u.firing,"hold laser input")
	u.heat(dt)
	check(u.blocked and u.lines[0].visible and u.lines[2].visible and b.count>0,"twin rays damage building")
	click(MOUSE_BUTTON_LEFT,false)
	check(not u.firing,"release laser input")
	press(KEY_F7)
	check(b.count==0 and b.repairs.is_empty() and not u.lines[0].visible,"F7 restore + stop laser")
	press(KEY_V)
	check(game.first_person and not u.visible and not game.naiwa.visible,"first-person")
	click(MOUSE_BUTTON_RIGHT)
	check(u.strike==0.,"punch trigger")
	u.strike=.17
	game.test="powers"
	u.tick(.05)
	check(u.glove.visible,"first-person glove")
	game.test=""
	press(KEY_V)
	press(KEY_TAB)
	check(not u.glove.visible and game.shop.opened,"shop pause")
	press(KEY_TAB)
	press(KEY_P)
	check(game.photomode and not game.naiwa.visible,"photo mode")
	press(KEY_X)
	check(not u.visible,"hide in photo")
	press(KEY_P)
	game.warp(12)
	check(not u.flying and u.active,"teleport resets flight")
	game.door_enter(2)
	check(game.first_person,"indoor")
	press(KEY_X)
	check(not u.flying,"no indoor flight")
	game.door_leave()
	press(KEY_F10)
	check(f.gear==10,"hero equips cannon")
	press(KEY_X)
	check(f.gear<0 and u.flying,"flight clears equipment")
	press(96)
	check(game.atri.visible and not u.active and not u.flying,"atri after flight")
	press(96)
	check(not u.active and game.naiwa.visible and not u.visible and not u.flying,"frog restored")
	press(96)
	p.position=Vector3(578,18,-557)
	press(KEY_X)
	press(KEY_X)
	check(u.flying,"water hover protection")
	press(96)
	check(not game.wet(p.position) and not u.active,"dry return over lake")
	press(96)
	press(KEY_PERIOD)
	check(game.naiwa.combo>=0 and not game.naiwa.kicking,"frog punch")
	game.naiwa.combat_step(game,1.2)
	press(KEY_PERIOD)
	check(game.naiwa.kicking,"frog kick")
	print("POWER CHECKS: ",errors)
	quit(1 if errors else 0)
