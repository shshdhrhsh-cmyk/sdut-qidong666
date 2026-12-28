extends SceneTree
const P=Vector3(-371.,0.,-1008.)
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	g.test="reel"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.hide()
	g.naiwa.visible=false
	g.muted=false
	g.light_hour=14.5
	g.set_light()
	g.cam.environment.fog_enabled=false
	g.cam.fov=48.
	var f=g.festival
	f.wait=120.
	if f.crate:f.crate.visible=false
	var b=f.breach
	var hits=0
	for i in 515:
		await process_frame
		g.cam.position=P+Vector3(26.-i*.034,29.-3.*sin(i*.008),54.)
		g.cam.look_at(P+Vector3(0.,10.,0.))
		if i>=375:
			g.cam.position=Vector3(18.-(i-375)*.09,49.,46.)
			g.cam.look_at(Vector3(0.,21.,-17.))
			if i==395:f.shell(Vector3(0,47,-19),Vector3.DOWN*125.,11)
			if i==489:f.restore_all()
		if i in [22,76,156,177,223,236]:
			var x=14. if i<200 else (-14. if i==223 else -24.)
			var y=17. if i<100 else 4.
			f.shell(P+Vector3(x,y,14.5),Vector3.FORWARD*125.,10)
		f.tick(1./30.)
		if b.count!=hits:
			print("Frame ",i," hits ",b.count," sections ",b.fall.dropped)
			hits=b.count
		if i==145:print("Partial ",b.fall.dropped)
		if i==348:
			print("Chain ",b.fall.dropped," heaps ",b.fall.heaps.size())
			f.restore_all()
	print("Reset ",b.repairs.size()," queue ",b.fall.queue.size())
	g.queue_free()
	await process_frame
	await process_frame
	quit()
