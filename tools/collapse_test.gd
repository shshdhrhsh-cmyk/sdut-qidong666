extends SceneTree
var g
var b
var f
var fall
var failures=0
var peak=0
var times=[]
const P=Vector3(-371.,0.,-1008.)
var path=""
func _initialize():run.call_deferred()
func check(ok,msg):
	print("OK " if ok else "FAIL ",msg)
	if not ok:failures+=1
func snap(n):
	if not path:return
	for i in 2:await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_png(path+"/"+n+".png")
	im.resize(680,425,Image.INTERPOLATE_LANCZOS)
	im.save_png(path+"/"+n+"_s.png")
func advance(frames):
	for i in frames:
		await physics_frame
		f.effects.step(1./60.)
		var t=Time.get_ticks_usec()
		b.pump(g)
		times.append(Time.get_ticks_usec()-t)
		peak=maxi(peak,fall.chunks.size())
func hit(x,y,z,kind=9):
	return b.blast(f,P+Vector3(x,y,z),kind,Vector3.BACK)
func run():
	if OS.get_cmdline_user_args().size()>0:path=OS.get_cmdline_user_args()[0]
	g=load("res://campus.tscn").instantiate()
	g.test="collapse"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.hide()
	g.naiwa.visible=false
	g.muted=true
	g.light_hour=14.5
	g.set_light()
	g.cam.environment.fog_enabled=false
	g.cam.position=P+Vector3(26.,28.,55.)
	g.cam.look_at(P+Vector3(0.,10.,0.))
	g.cam.fov=48.
	f=g.festival
	b=f.breach
	fall=b.fall
	await advance(4)
	await snap("01")
	check(hit(14,17,8),"facade hit")
	await advance(18)
	await snap("02")
	await advance(106)
	await snap("03")
	check(fall.dropped==0,"one impact retains shell")
	check(hit(14,17,3),"second impact")
	await advance(30)
	await snap("04")
	check(fall.dropped==1 and fall.active.size()==1,"partial collapse")
	await advance(130)
	await snap("05")
	var eye=P+Vector3(14,18,16)
	check(not f.ray(eye,eye+Vector3.FORWARD*32),"fallen block cleared")
	var below=P+Vector3(14,5,16)
	check(f.ray(below,below+Vector3.FORWARD*32).size()>0,"lower floors remain solid below upper collapse")
	check(fall.heaps[0].position.y>12.,"upper rubble remains above base")
	check(hit(14,4,8) and hit(14,4,3),"attack exposed lower floors")
	await advance(116)
	check(not f.ray(below,below+Vector3.FORWARD*32),"lower floors removable")
	check(hit(-14,4,8) and hit(-23,4,8),"spread damage")
	await advance(76)
	await snap("06")
	await advance(42)
	await snap("07")
	await advance(165)
	await snap("08")
	for state in fall.damage.values():check(state.edges.is_empty(),"no orphaned edges")
	print("sections ",fall.dropped," debris ",fall.heaps.size())
	check(fall.dropped==7 and fall.active.is_empty() and fall.heaps.size()==6,"six smaller sections land")
	f.restore_all()
	await advance(5)
	await snap("09")
	check(f.ray(eye,eye+Vector3.FORWARD*32) and b.repairs.is_empty() and fall.heaps.is_empty() and fall.chunks.is_empty(),"F7 after landing")
	b.crush(f,P,22.)
	await advance(19)
	check(fall.active.size()>0,"giant attack")
	f.restore_all()
	await advance(6)
	check(fall.active.is_empty() and not fall.queue and not b.repairs and not fall.damage,"reset mid-flight")
	b.crush(f,P,22.)
	await advance(5)
	f.restore_all()
	await advance(3)
	check(not fall.queue and not b.swept and not b.repairs and not fall.active and f.ray(eye,eye+Vector3.FORWARD*32),"reset during transfer")
	for j in 48:
		hit(-29+(j*11)%60,2+(j*3)%19,7,13)
		await advance(2)
	await advance(215)
	check(peak<=56 and not fall.queue and not b.pending,"rapid fire bounded")
	f.restore_all()
	await advance(4)
	times.sort()
	print("PUMP us p95 ",times[int(times.size()*.95)]," max ",times.max()," chunks peak ",peak)
	await library_checks()
	print("COLLAPSE FAILURES ",failures)
	quit(1 if failures else 0)
func library_checks():
	g.cam.position=Vector3(18,49,46)
	g.cam.look_at(Vector3(0.,21.,-17.))
	var start=Vector3(0,47,-19)
	var stop=Vector3(0,25,-19)
	var original=f.surface_ray(start,stop)
	check(not f.ray(start,stop) and original.has("panel"),"bridge visible without body")
	await snap("10")
	f.shell(start,Vector3.DOWN*125.,11)
	for j in 55:
		await physics_frame
		f.tick(1./60.)
	check(not f.surface_ray(start,stop),"aircraft round breaks bridge")
	await snap("11")
	f.restore_all()
	await advance(4)
	check(f.surface_ray(start,stop).has("panel"),"bridge restored")
	var count=0
	var cleared=0
	for side in [-1,1]:
		for i in [2,9,15,20]:
			var a=side*(.107+i*.042)
			var dir=Vector3(sin(a),0,cos(a))
			var origin=Vector3(0,8,-146)
			var eye=origin+dir*90.
			var end=origin+dir*114.
			var target=f.surface_ray(eye,end)
			if target:
				count+=1
				b.blast(f,target.position,10,target.normal,true,target.get("panel"))
				await advance(22)
				var follow=f.surface_ray(eye,end)
				if not follow or follow.position.distance_to(eye)>target.position.distance_to(eye)+2.:cleared+=1
	print("Terrace ",count," panels, opened ",cleared)
	check(count==8 and cleared==8,"terrace residual pieces")
	var angle=.107+21*.042+.021
	var normal=Vector3(cos(angle),0,-sin(angle))
	var p=Vector3(131*sin(angle),13,131*cos(angle)-146)
	var ray=f.surface_ray(p+normal*10.,p-normal*.05)
	check(ray.has("panel"),"outer side cap")
	f.restore_all()
	await advance(5)
	check(not b.repairs and not fall.active and not fall.queue,"library reset")
