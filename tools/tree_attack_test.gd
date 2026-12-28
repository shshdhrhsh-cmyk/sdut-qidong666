extends SceneTree
var g
var f
var u
var t
var t2
var hard
var willow
var baseline
var failures=0
const DT=1./60.
const AT=Vector3(0.,3.,218.)
func _initialize():run.call_deferred()
func check(test,msg):
	if test:print("OK ",msg)
	else:
		printerr("FAIL ",msg)
		failures+=1
func reset():
	f.restore_all()
	u.reset_motion()
	f.shift(t,AT)
	g.cam.position=AT+Vector3(0,-1.4,10.)
	g.cam.rotation=Vector3.ZERO
	g.player.position=AT+Vector3(0,-3.,10.)
	g.first_person=true
	g.yaw=0.
	g.pitch=0.
	f.safe=true
	f.wait=600.
	f.fire=0.
func run():
	g=load("res://campus.tscn").instantiate()
	g.test="tree"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	f=g.festival
	u=g.guardian
	var edge=0.
	var inner=0.
	var n=0
	var m=0
	for o in f.objects:
		if o.kind!="tree":continue
		var p=o.base
		var rim=minf(minf(p.x+729.,1280.-p.x),minf(p.z+1120.,365.-p.z))
		if rim<35.:
			edge+=o.height
			n+=1
		elif rim>80.:
			inner+=o.height
			m+=1
		if o.parts.size()>2:willow=o
		elif o.cols.size()>0:hard=o
		elif o.height>11. and o.height<15.:
			if t==null:t=o
			else:t2=o
	print("WALL mean height ",edge/n," INTERIOR ",inner/m," total ",f.timber.standing)
	check(edge/n>inner/m*1.1 and f.timber.standing==g.grove.tree_count,"density and perimeter")
	baseline=g.belt.coverage.duplicate()
	await physics_frame
	reset()
	var base=t.base
	check(f.timber.trace(base+Vector3.BACK*.8,base).is_empty(),"relocated tree has no old target")
	var mid=AT+Vector3.UP*(t.height*.68-3.)
	check(not f.timber.trace(mid+Vector3.BACK*8.,mid+Vector3.FORWARD*8.).is_empty(),"canopy")
	check(f.timber.trace(mid+Vector3.UP*22.,mid+Vector3.UP*21.).is_empty(),"sky")
	for gun in [0,1,6,7,8,9,10,11,12]:
		reset()
		f.gear=gun
		if gun<10:
			f.shoot()
		elif gun==10:
			f.safe=false
			f.trigger(true,false,DT)
			f.safe=true
		elif gun==11:f.shell(g.cam.position,Vector3.FORWARD*202.,gun)
		else:f.shell(mid+Vector3.UP*14.,Vector3.DOWN*72.,gun)
		f.gear=-1
		for i in 22:f.tick(DT)
		check(t.gone,"projectile "+str(gun))
		for b in f.shots:b[0].queue_free()
		f.shots.clear()
	reset()
	u.active=true
	u.heat(DT)
	check(t.gone,"laser trunk")
	reset()
	g.cam.position=mid+Vector3.BACK*15.
	u.heat(DT)
	check(t.gone,"laser canopy")
	reset()
	g.first_person=false
	g.cam.position.x=.61
	g.cam.look_at(AT-Vector3.UP)
	u.pose(.06)
	u.heat(DT)
	check(t.gone,"third person laser")
	reset()
	g.player.position=AT+Vector3(0,-3.,3.)
	u.strike_hit()
	check(t.gone,"heavy punch")
	reset()
	g.player.position=AT+Vector3(0,-3.,1.6)
	u.clear_sprint_path(Vector3.FORWARD*1.4)
	check(t.gone,"sprint")
	u.active=false
	for kick in [false,true]:
		reset()
		g.player.position=AT+Vector3(0,-3.,2.3)
		g.naiwa.begin_attack(g)
		g.naiwa.combat_step(g,.46)
		check(g.naiwa.kicking==kick and t.gone,"frog kick" if kick else "frog punch")
		g.naiwa.combat_step(g,.7)
	reset()
	f.shift(t2,AT+Vector3.RIGHT*4.)
	f.breach.blast(f,AT,9)
	check(t.gone and t2.gone,"splash")
	reset()
	f.breach.crush(f,AT+Vector3.RIGHT*14.,18.)
	check(t.gone,"giant frog")
	reset()
	g.block(0,4,223,6,10,1)
	await physics_frame
	u.heat(DT)
	check(not t.gone,"laser stopped by cover")
	reset()
	await physics_frame
	check(not f.ray(g.cam.position,AT).is_empty(),"F7 cover solid")
	f.gear=7
	f.shoot()
	f.gear=-1
	for i in 10:f.tick(DT)
	check(not t.gone,"bullet stopped by cover")
	f.restore_all()
	f.timber.fell(f,hard,hard.pos)
	check(hard.gone and hard.cols[0].disabled,"old solid tree collision")
	check(willow!=null,"willow registered")
	if willow!=null:
		f.timber.fell(f,willow,willow.pos)
		var gone=true
		for part in willow.parts:
			var hidden=part[0].get_instance_transform(part[1])
			if absf(hidden.origin.y+1.)>.001 or hidden.basis.x.length()>.002:gone=false
		check(gone,"branches and two LODs removed")
	g.low_detail()
	f.restore_all()
	g.low_detail()
	check(not hard.cols[0].disabled and not hard.gone,"F7 trunk collider")
	check(g.belt.coverage==baseline,"ground shade restored exactly")
	check(f.timber.standing==g.grove.tree_count and f.changed.is_empty(),"F7 tree count and repair list")
	print("TREE ATTACK FAILURES ",failures)
	quit(1 if failures else 0)
