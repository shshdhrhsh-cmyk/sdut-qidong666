extends SceneTree
var errors=0
func check(ok,message):
	if ok:return
	errors+=1
	if errors<12:printerr("FAILED ",message)
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	g.test="greenbelt"
	root.add_child(g)
	var b=g.belt
	var f=g.festival
	var found=0
	var movable
	var near_spawn=INF
	var nearest=Vector2.ZERO
	for o in f.objects:
		if o.kind!="tree":continue
		found+=1
		var p=Vector2(o.base.x,o.base.z)
		check(not b.on_lane(p) and not g.wet(o.base),"obstructed "+str(p))
		check(o.parts.size()>=2,"LOD registration "+str(p))
		movable=o
	for p in b.planted+b.borders:
		check(not b.protected_area(p.x,p.y),"critical area "+str(p))
		check(not b.on_lane(p) and not g.wet(Vector3(p.x,0,p.y)),"road or water "+str(p))
		for v in g.SPAWNS+g.DOORS:
			var d=Vector2(v.x,v.z).distance_to(p)
			if d<near_spawn:
				near_spawn=d
				nearest=p
		for group in [g.REST_STOPS,g.DRINK_STOPS,g.RECYCLING]:
			for xy in group:
				check(Vector2(xy[0],xy[1]).distance_to(p)>1.8,"facility "+str(p))
	print("Closest new planting to a spawn or door ",near_spawn," m ",nearest)
	check(near_spawn>=6.,"spawn or door")
	check(found==g.grove.tree_count and found>10000,"active trees")
	f.shift(movable,movable.pos,true)
	var gpu=DisplayServer.get_name()!="headless"
	check(movable.gone,"hide state")
	if gpu:
		for row in movable.parts:
			var hidden=row[0].get_instance_transform(row[1])
			check(hidden.origin.y<0. and hidden.basis.x.length()<.002,"hide")
	g.low_detail()
	f.restore_all()
	g.low_detail()
	check(not movable.gone,"restore state")
	if gpu:
		for row in movable.parts:check(row[0].get_instance_transform(row[1]).origin.is_equal_approx(row[2].origin),"restore")
	print("Greenbelt checks ",found," trees, failures ",errors)
	quit(1 if errors else 0)
