extends SceneTree
class Probe extends "res://campus.gd":
	var hits=0
	func amenities():
		var colliders=[]
		for co in solids.get_children():
			if co.shape is BoxShape3D:
				var r=co.transform*AABB(-co.shape.size*.5,co.shape.size)
				if r.end.y>.26 and r.position.y<2.8:colliders.append(r)
		for group in [REST_STOPS,DRINK_STOPS,RECYCLING,WALK_LIGHTS]:
			var half=[3.2,.86,2.74,.32][[REST_STOPS,DRINK_STOPS,RECYCLING,WALK_LIGHTS].find(group)]
			for site in group:
				var x=site[0]
				var z=site[1]
				var area=AABB(Vector3(x-half,.28,z-.8),Vector3(2*half,2.46,3 if half>.4 else 1.6))
				for r in colliders:
					if area.intersects(r):
						print("obstruction ",site," ",r)
						hits+=1
				if wet(Vector3(x,0,z)):print("water ",site);hits+=1
		super.amenities()
func _initialize():call_deferred("run")
func run():
	var g=Probe.new()
	g.test="facilities"
	root.add_child(g)
	g.manual=false
	print("machines ",g.machines.size()," stations ",g.RECYCLING.size()," lamps ",g.lamp_points.size())
	for item in g.machines:
		g.player.position=Vector3(item[0].x,.11,item[0].y+1.36)
		g.near_action()
		if g.action_text!="tea":print("missed ",item[0]," ",g.action_text);g.hits+=1
		item[1].disabled=true
		g.near_action()
		if g.action_text=="tea":g.hits+=1
		item[1].disabled=false
	g.shop.boost=0.
	g.interact()
	if g.shop.boost!=60.:g.hits+=1
	for item in g.REST_STOPS:
		g.player.position=Vector3(item[0]+.54,.11,item[1]+1.32)
		g.near_action()
		if g.action_text!="sit":print("seat ",item," ",g.action_text);g.hits+=1
	print("Failures ",g.hits)
	quit(1 if g.hits else 0)
