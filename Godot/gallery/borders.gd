extends Node3D
## Low, ornamental meadow banks along the exhibition walk. Local randomness
## keeps the surrounding campus planting and walking routes reproducible.
var rng = RandomNumberGenerator.new()
var leaves = StandardMaterial3D.new()
var flowers = StandardMaterial3D.new()
var bank = StandardMaterial3D.new()

func _ready():
	rng.seed = 415
	for mat in [leaves,flowers,bank]:
		mat.vertex_color_use_as_albedo = true
		mat.roughness = .87
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sprigs = []
	var blossoms = []
	var hills = []
	for s in [-1,1]:
		for j in 6:
			if s == 1 and j == 3: continue # existing lawn ornament
			var center = Vector3(s*(3.94+.28*sin(j*2)),0,14+j*4.65)
			var extent = Vector3(1.48+.22*cos(j),.22+.07*sin(j*1.7),2.7)
			hills.append(Transform3D(Basis.from_scale(extent),center))
			for i in 108:
				var a = rng.randf()*TAU
				var r = sqrt(rng.randf())*.97
				var p = center + Vector3(cos(a)*r,sqrt(1-r*r),sin(a)*r)*extent
				var size = rng.randf_range(.64,1.26)
				var axes = Basis(Vector3.UP,a).scaled_local(Vector3.ONE*size)
				sprigs.append(Transform3D(axes,p-Vector3.UP*.044))
				if (p.x*s < 3.85+.4*sin(p.z*1.7) or i%7==0):
					blossoms.append(Transform3D(axes,p))
	var mound = SphereMesh.new()
	mound.radius = 1
	mound.height = 2
	mound.radial_segments = 24
	mound.rings = 10
	mound.material = bank
	scatter(mound,hills,115)
	scatter(tuft(false),sprigs,86)
	scatter(tuft(true),blossoms,75)
	season(1, false)

func season(index, snow):
	leaves.albedo_color = Color("d7e3d4") if snow else Color(["87bf56","75a452","b19b50","93815b"][index])
	bank.albedo_color = Color("e4e5db") if snow else leaves.albedo_color.darkened(.41)
	flowers.albedo_color = Color("fffdf4") if snow else Color(["ffadc5","ffdc76","ff8455","e3d8be"][index])

func tuft(bloom):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (3 if bloom else 14):
		var a = i*2.39996
		var v = Vector3(cos(a),0,sin(a))
		var right = v.cross(Vector3.UP)
		var length = rng.randf_range(.2,.36)
		if bloom:
			var top = v*.079 + Vector3.UP*(.27+i*.047)
			tri(st,Vector3.ZERO,right*.014,top,Color("4c6338"))
			for k in 7:
				var dir = v.rotated(Vector3.UP,k*TAU/7)
				var edge = dir.cross(Vector3.UP)*.024
				var tip = top+dir*.051+Vector3.UP*.025
				tri(st,top,tip-edge,tip+edge,Color.WHITE)
			tri(st,top+v*.022,top-v*.02,top+Vector3.UP*.034,Color("bd702b"))
		else:
			var mid = v*.11+Vector3.UP*length*.64
			var tip = v*(.1+length*.5)+Vector3.UP*length
			var tint = Color.WHITE.darkened(.09+(i%4)*.105)
			tri(st,v*.03,mid+right*.054,mid-right*.054,tint.darkened(.2))
			tri(st,mid-right*.054,mid+right*.054,tip,tint)
	var mesh = st.commit()
	mesh.surface_set_material(0, flowers if bloom else leaves)
	return mesh

func tri(st, a, b, c, tint):
	st.set_color(tint)
	st.set_normal((Vector3.UP+c*.9).normalized())
	for p in [a,b,c]: st.add_vertex(p)

func scatter(mesh, transforms, distance):
	var node = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in mm.instance_count: mm.set_instance_transform(i,transforms[i])
	node.multimesh = mm
	node.visibility_range_end = distance
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
