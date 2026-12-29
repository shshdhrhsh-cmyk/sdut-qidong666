extends RefCounted
# Approximate landscaped mounds, measured in the existing local metre grid.
# Keep the pedestrian ring, courts, Qingnian Road and west bridge clear.
const MOUNDS = [
	[334., -508., 56., 40., 9.8],
	[350., -639., 46., 31., 6.8],
	[479., -679., 63., 41., 10.8],
	[583., -681., 45., 29., 6.4],
	[635., -508., 14., 27., 3.5],
	[531., -552., 19., 14., 1.85],
]
const ISLAND = Vector2(531, -552)
const BRIDGE = [Vector2(623,-557), Vector2(601,-557), Vector2(586,-543),
	Vector2(566,-543), Vector2(555,-552), Vector2(546,-552)]
const HALF_WIDTH = 2.25
const STEPS = 26
var surfaces = []

static func dry(p: Vector2) -> bool:
	if p.x < 511 or p.x > 626 or p.y < -566 or p.y > -538: return false
	if ((p-ISLAND)/Vector2(17,12)).length_squared() <= 1.: return true
	for i in BRIDGE.size()-1:
		var q = Geometry2D.get_closest_point_to_segment(p, BRIDGE[i], BRIDGE[i+1])
		if p.distance_squared_to(q) <= HALF_WIDTH*HALF_WIDTH: return true
	return false

static func height(m, u, v):
	var r = u*u + v*v
	if r >= 1.: return -.035
	var variation = .13*sin(5.*u+v) + .085*sin(6.*v-3.*u)
	if m[0]!=531.:
		# Warp the interior but preserve the exact zero-height footprint.
		var blend=maxf(0.,1.-r)
		var axis=sin(m[0]*.135)
		r=pow(u+blend*(.16*axis+.09*sin(v*4.)),2.) + pow(v+blend*.14*sin(u*4.+axis),2.)
		variation+=.095*sin(8.*v+3.*u+axis)*cos(5.*u)
	return m[4] * pow(maxf(0., 1.-r), 2.) * (1.+variation) - .035

static func bank_height(x,z):
	if x<280 or x>650 or z< -730 or z> -455: return 0.
	var y=0.
	for m in MOUNDS:
		y=maxf(y,height(m,(x-m[0])/m[2],(z-m[1])/m[3])-.1)
	return y

func build(g):
	var rng = RandomNumberGenerator.new()
	rng.seed = 1956
	var grass = ShaderMaterial.new()
	grass.shader = g.surface
	grass.set_shader_parameter("tone", Color("75a45e"))
	grass.set_shader_parameter("mode", 2)
	g.surfaces.apply(grass,2)
	g.finishes.append(grass)
	for m in MOUNDS:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in STEPS+1:
			for i in STEPS+1:
				var u = 2.*i/STEPS-1.
				var v = 2.*j/STEPS-1.
				st.add_vertex(Vector3(m[0]+u*m[2], height(m,u,v), m[1]+v*m[3]))
				if i==0 or j==0: continue
				var n = j*(STEPS+1)+i
				for k in [n-STEPS-2, n-STEPS-1, n, n-STEPS-2, n, n-1]:
					st.add_index(k)
		st.generate_normals()
		var hill = MeshInstance3D.new()
		hill.mesh = st.commit()
		hill.material_override = grass
		g.add_child(hill)
		surfaces.append(hill.mesh)
		var collision = CollisionShape3D.new()
		collision.shape = hill.mesh.create_trimesh_shape()
		g.solids.add_child(collision)
		# Loose groups on the flanks, with open sightlines to the island landing.
		for i in int(m[2]*m[3]/62.):
			var a = i*2.4
			var r = rng.randf_range(.22,.94)
			var u = cos(a)*r
			var v = sin(a)*r
			if m[0]==531 and u>0: continue
			var x = m[0]+u*m[2]
			var z = m[1]+v*m[3]
			var y = height(m,u,v)
			g.grove.plant(x,z,rng.randf_range(5.7,10.8),[0,1,2,5,6,5,3][i%7],y-.15)
			if i%3==1:
				g.oval(x+1.,y+.1,z,3.4,1.9,2.6,"797970",2)
				g.oval(x-1.,y+.2,z,4.1,2.1,3.3,"517440",2)
	# Broken rock edge, reeds and a small grove leave the bridge landing clear.
	for i in 48:
		var a = i*TAU/48.
		if cos(a)>.87: continue
		var x = ISLAND.x+cos(a)*(16.3+sin(7*a)*.85)
		var z = ISLAND.y+sin(a)*(12.+cos(9*a)*.65)
		g.oval(x,.27,z,2.7+sin(a*7.),.86+.32*sin(9*a),2.25,["9c927d","847d70","797970"][i%3],2)
		if i%3==0:
			g.oval(x,.64,z,3.6,1.33,2.7,"57713a",2)
			for k in 4:
				g.oval(x+cos(a)*2.6+.67*k,.133,z+sin(a)*2.6,1.37,.04,1.19,"56874f",3)
	for q in [Vector2(-.43,.33), Vector2(-.19,-.48), Vector2(.16,.52),Vector2(-.68,-.08)]:
		var y = height(MOUNDS[-1],q.x,q.y)
		g.grove.plant(ISLAND.x+q.x*19.,ISLAND.y+q.y*14.,rng.randf_range(6.,9.5),rng.randi_range(0,3),y-.1)
	# Scattered reed beds trace the shallow western inlet.
	for i in range(26):
		var x=271.+i*4.7
		var z=-610.
		while z< -544 and not g.wet(Vector3(x,0,z)):z+=.55
		if z>=-544 or i%7 in [3,4]:continue
		for j in 8:
			var px=x+rng.randf_range(-1.25,1.25)
			var pz=z+rng.randf_range(1.,3.2)
			if not g.wet(Vector3(px,0,pz)):continue
			var h=rng.randf_range(1.12,1.86)
			g.oval(px,.13+h*.5,pz,.25,h,.23,["738844","889453","668048"][j%3],2)
			if j%3==0:g.oval(px,h+.12,pz,.11,.37,.1,"956541",3)
	build_bridge(g)

func build_bridge(g):
	for i in BRIDGE.size()-1:
		var a = BRIDGE[i]
		var b = BRIDGE[i+1]
		var mid = (a+b)*.5
		var dir = (b-a).normalized()
		var angle = atan2(dir.x,dir.y)
		var length = a.distance_to(b)
		g.box(mid.x,.122,mid.y,4.5,.206,length+.2,g.WALK,angle)
		if i>0: g.oval(a.x,.13,a.y,5.2,.2,5.2,g.STONE)
		for side in [-1,1]:
			var offset = Vector2(dir.y,-dir.x)*side*2.1
			var center = mid+offset
			# Set rails back at bends to leave space for a moving character.
			for y in [.37,1.19]:
				g.box(center.x,y,center.y,.19,.16,length-2.1,"ede7d8",angle)
			g.block(center.x,.67,center.y,.22,1.35,length-2.1,angle)
			var spans = ceili(length/3.)
			for j in spans+1:
				var p = center+dir*(length-2.1)*(float(j)/spans-.5)
				g.box(p.x,.82,p.y,.32,1.36,.32,"ede7d8",angle)
				g.oval(p.x,1.56,p.y,.44,.29,.44,g.STONE,3)
	g.box(641,.085,-557,37,.1,5.,g.WALK)
