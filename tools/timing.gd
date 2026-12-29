extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	g.test="timing"
	root.add_child(g)
	g.qa=false
	Engine.max_fps=0
	g.set_physics_process(false)
	g.set_process(false)
	g.first_person=true
	g.pitch=0.
	g.yaw=0.
	g.naiwa.cancel()
	g.notice_timer=0
	for quality in ["fine","smooth"]:
		if quality=="smooth":g.low_detail()
		for place in [0,9,4,-1]:
			var at=g.SPAWNS[place] if place!=-1 else Vector3(187,0,-150)
			var samples=[]
			for i in 85:
				g.player.position=at+Vector3(0,.08,-.076*i)
				g._process(1./60.)
				await RenderingServer.frame_post_draw
				var now=Time.get_ticks_usec()
				if i>=20:samples.append(now)
			var delta=[]
			for i in range(1,samples.size()):delta.append((samples[i]-samples[i-1])/1000.)
			delta.sort()
			print(quality," ",place," frame ms P50 ",delta[32]," P95 ",delta[60]," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
