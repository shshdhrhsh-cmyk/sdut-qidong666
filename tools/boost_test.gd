extends SceneTree
# Run in a window with --fixed-fps 60. Input capture needs a display.
var game
var fails=0
const STEP=1./60.
func check(ok,msg):
	print("OK " if ok else "FAIL ",msg)
	if not ok:fails+=1
func _initialize():run.call_deferred()
func drive(index,angle,height,frames):
	game.warp(index)
	var u=game.guardian
	var p=game.player
	var f=game.festival
	var b=f.breach
	game.pitch=0.
	game.yaw=angle
	u.flying=true
	p.position.y=height
	var start=p.position
	var dir=Vector3.FORWARD.rotated(Vector3.UP,angle)
	var target=110.
	p.velocity=dir*target
	var minv=target
	var minstep=target
	var peak=0
	for i in frames:
		await physics_frame
		var old=p.position
		u.physics(STEP,dir,true)
		u.tick(STEP)
		f.effects.step(STEP)
		b.pump(game)
		peak=maxi(peak,b.pending.size()-b.cursor)
		minv=minf(minv,p.velocity.dot(dir))
		minstep=minf(minstep,(p.position-old).dot(dir)/STEP)
	var distance=(p.position-start).dot(dir)
	print("COURSE ",index," yaw ",angle," hits ",b.count," m ",distance," min speed ",minv," min step speed ",minstep," pending peak ",peak)
	check(b.count>0 and minv>target*.98 and minstep>target*.98 and distance>frames*target*STEP*.99,"full speed through buildings")
	game.warp(index)
	f.restore_all()
	await physics_frame
	check(b.repairs.is_empty() and b.pending.is_empty(),"repair")
func heat_test():
	var u=game.guardian
	var f=game.festival
	var b=f.breach
	game.warp(0)
	game.first_person=true
	game.player.position=Vector3(0.,151.,0.)
	game.cam.position=Vector3(0.,153.,0.)
	game.cam.rotation=Vector3.ZERO
	u.flying=true
	# High test wall beyond the old 285 m limit.
	game.block(0,153,-385,180,20,16)
	await physics_frame
	var eye=game.cam.position
	u.firing=true
	u.tick(STEP)
	check(u.blocked and b.count==1 and absf(u.dot.z+377.)<.1,"377 m laser impact")
	await physics_frame
	var probe=eye+Vector3.RIGHT*3.5
	var hit=f.ray(probe,probe+Vector3.FORWARD*379.)
	check(hit.is_empty(),"laser opens a wider channel")
	var rim=eye+Vector3.RIGHT*5.
	check(not f.ray(rim,rim+Vector3.FORWARD*379.).is_empty(),"outside of cut intact")
	u.firing=false
	f.restore_all()
	await physics_frame
	check(not f.ray(probe,probe+Vector3.FORWARD*379.).is_empty(),"repaired wall blocks beam")
	for hz in [30,60,120]:
		u.blast_cd=0.
		u.firing=true
		for i in 2*hz:
			game.cam.position.x=-70.+i*70./hz
			u.tick(1./hz)
			f.effects.step(1./hz)
			b.pump(game)
		print("LASER ",hz," fps, 2 s sweep: ",b.count," hits")
		check(b.count==25,"steady frequency")
		u.firing=false
		f.restore_all()
		await physics_frame
	game.first_person=false
	game.warp(9)
	game.player.position.y=8.
	game.pitch=0.
	game.zoom=3.42
	u.flying=true
	u.firing=true
	var peak=0
	for i in 180:
		await physics_frame
		game.yaw=.72*sin(i*.038)
		game._process(STEP)
		peak=maxi(peak,b.pending.size()-b.cursor)
	# Once the entire target has dropped the beam passes through open air.
	# Keep the cadence assertion above on the fixed test wall and verify that
	# the swept dormitory was actually cleared across its original width.
	print("CAMPUS SWEEP hits ",b.count," peak pending ",peak," dropped ",b.fall.dropped)
	var open=0
	for offset in [-24.,-8.,8.,24.]:
		var at=Vector3(-371.+offset,14.,-994.)
		if not f.ray(at,at+Vector3.FORWARD*26.):open+=1
	check(b.count>=8 and peak<32 and b.fall.dropped>=4 and open==4,"campus sweep")
	u.firing=false
	f.restore_all()
	check(b.repairs.is_empty() and b.pending.is_empty(),"sweep reset")

func key(k,down):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run_ground():
	game.warp(9)
	game.pitch=0.
	var p=game.player
	var f=game.festival
	var b=f.breach
	var start=p.position
	var wall=start+Vector3(0.,3.,-6.)
	game.block(wall.x,wall.y,wall.z,12.,7.,1.)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	key(KEY_W,true)
	for i in 68:
		await physics_frame
		game._physics_process(STEP)
	check(b.count==0 and start.z-p.position.z<5.6 and start.z-p.position.z>4.,"walking does not break wall")
	key(KEY_SHIFT,true)
	var old=p.position
	for i in 19:
		await physics_frame
		game._physics_process(STEP)
		if i==0:check(old.z-p.position.z>.25,"no pause on initial contact")
		game.guardian.tick(STEP)
		b.pump(game)
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	print("SPRINT ground m ",old.z-p.position.z," hits ",b.count)
	check(b.count>0 and old.z-p.position.z>4.85,"ground sprint through wall")
	game.warp(9)
	f.restore_all()
	await physics_frame
	check(not f.ray(start+Vector3.UP,start+Vector3.UP+Vector3.FORWARD*7.).is_empty(),"ground repair")

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.test="boost"
	game.muted=true
	game.guardian.change()
	await physics_frame
	await drive(9,0.,8.,66)
	await drive(9,.26,10.,68)
	await drive(0,.12,9.,60)
	await heat_test()
	await run_ground()
	print("BOOST FAILURES ",fails)
	quit(1 if fails else 0)

