extends SceneTree
# Verify material bindings, both quality paths and the physical shore.
var errors=0
func expect(ok,what):
	if not ok:
		printerr("FAIL ",what)
		errors+=1
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	g.test="scenery"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.hide()
	g.naiwa.hide()
	g.photomode=true
	await physics_frame
	var pool=g.water_mesh
	expect(pool.material==g.water_mirror,"quality water")
	expect(g.grove.tree_count==12574,"tree total")
	expect(g.grove.shader_mat.get_shader_parameter("spray") is Texture2D,"spray")
	for mat in g.finishes:
		var mode=mat.get_shader_parameter("mode")
		if mode in [0,1,2,3,7,8,9,10,11,12]:
			for n in ["scan","relief","micro"]:expect(mat.get_shader_parameter(n) is Texture2D,"missing "+str(mode)+" "+n)
	for side in [-1,1]:
		for i in range(4,24):
			var dir=Vector3(sin(.04*i)*side,0,cos(.04*i))
			var p=Vector3(0,0,-146)+dir*95.
			expect(not g.wet(p) and g.surface_lift(p)>.122,"apron "+str(p))
		for i in range(10):
			var a=.119+(i+.5)*.067
			var p=Vector3(102.1*side*sin(a),1.45,-95.-64.35*cos(a))
			var forward=Vector3(-side*64.35*sin(a),0.,102.1*cos(a)).normalized()
			var test=PhysicsRayQueryParameters3D.create(p-forward*1.7,p+forward*1.7)
			expect(g.get_world_3d().direct_space_state.intersect_ray(test).is_empty(),"arch "+str(i))
	expect(g.wet(Vector3(54.,0.,-112.)),"pool interior")
	expect(not g.wet(Vector3(0.,0.,-112.)),"central walkway")
	expect(g.surface_lift(Vector3(68,0,-400.5))>.069,"east-west sidewalk")
	for season in [0,1,2,3]:
		g.set_season(season)
		for climate in [1,2,0]:
			g.change_weather(climate)
			g.cam.position=Vector3(496.,2.9,-481.)
			g.cam.look_at(Vector3(548.,4.,-557.))
			g.step_sky(.016)
			expect(g.weather.visible==(climate!=0),"rain state")
			expect((g.road_surface.next_pass!=null)==(climate==1),"wet asphalt")
			expect(g.meadow.grass.get_shader_parameter("season")==season,"grass season")
			expect(g.grove.shader_mat.get_shader_parameter("season")==season,"tree season")
			await RenderingServer.frame_post_draw
			g.low_detail()
			expect(pool.material==g.water_simple and g.road_surface.next_pass==null,"smooth reflections")
			expect(not g.cam.environment.ssil_enabled and not g.cam.environment.ssr_enabled,"smooth lighting")
			expect(not g.meadow.nodes[0].visible,"smooth grass")
			await RenderingServer.frame_post_draw
			g.low_detail()
			expect(g.meadow.nodes[0].visible and pool.material==g.water_mirror,"fine restored")
			expect(g.cam.environment.ssil_enabled and g.cam.environment.ssr_enabled,"fine lighting")
	g.set_season(1)
	g.change_weather(0)
	print("Scene checks 4 seasons x 3 weather states x 2 quality modes, failures ",errors)
	quit(1 if errors else 0)
