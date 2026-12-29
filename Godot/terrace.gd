extends Node3D
## A sculpted planting strip inside each existing raised bed.
## Separate annuals and low foliage let the winter beds keep their silhouette.
var leaf = StandardMaterial3D.new()
var flower = StandardMaterial3D.new()
var blooms = MultiMeshInstance3D.new()
var foliage = MultiMeshInstance3D.new()
var dense = MultiMeshInstance3D.new()
var rng = RandomNumberGenerator.new()

var leaf_lods = []
var flower_lods = []

func _ready():
	rng.seed = 7162
	for mat in [leaf,flower]:
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = .84
	var rows = [[],[],[]]
	for x in [-39,-24,24,39]:
		for k in 2:
			var side = 1 if k else -1
			for i in 49:
				var dx = (i-24)*.199
				var pos = Vector3(x+dx,.682,14.3+side*2.78)
				plant(rows,pos, i)
			for i in 26:
				plant(rows,Vector3(x+side*4.86,.682,14.3+(i-12.5)*.206),i)
	setup(foliage,rows[0],rosette(false),65)
	setup(blooms,rows[1],rosette(true),55)
	setup(dense,rows[2],foliage.multimesh.mesh,28)
	leaf_lods = [foliage.multimesh.mesh,rosette(false,true)]
	flower_lods = [blooms.multimesh.mesh,rosette(true,true)]
	update(1,false)

func quality(low):
	if leaf_lods.is_empty(): return
	dense.visible = not low
	foliage.multimesh.mesh = leaf_lods[int(low)]
	blooms.multimesh.mesh = flower_lods[int(low)]

func plant(rows,pos,i):
	var h = .87+.22*sin(i*.71)+rng.randf_range(-.12,.12)
	var tr = Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3.ONE*h),pos)
	rows[0].append(tr)
	if i%6 != 4: rows[1].append(tr)
	tr.origin += tr.basis.x*.135
	tr.basis = tr.basis.scaled_local(Vector3.ONE*.69)
	rows[2].append(tr)

func update(index,snow):
	leaf.albedo_color = Color("d7e5e3") if snow else Color(["97c963","75a455","bb995a","90785e"][index])
	flower.albedo_color = Color(["ffefe4","ffcd78","dd7941","dcd5b4"][index])
	blooms.visible = index!=3 and not snow

func setup(node,transforms,mesh,far_distance):
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = far_distance
	add_child(node)

func triangle(st,a,b,c,color):
	st.set_color(color)
	st.set_normal((Vector3.UP+c).normalized())
	for v in [a,b,c]: st.add_vertex(v)

func rosette(petal,low=false):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves = 10 if low else 15
	var petals = 4 if low else 6
	for j in (4 if petal else leaves):
		var dir = Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var side = dir.cross(Vector3.UP)*.053
		if petal:
			var tip = dir*.092+Vector3.UP*(.28+j*.048)
			triangle(st,Vector3.ZERO,side*.15,tip,Color("47632f"))
			for k in petals:
				var axis = dir.rotated(Vector3.UP,TAU*k/float(petals))
				var normal = axis.cross(Vector3.UP)
				var rim = tip+axis*.06+Vector3.UP*.016
				triangle(st,tip,rim+normal*(.046 if low else .034),rim-normal*(.046 if low else .034),Color.WHITE)
			triangle(st,tip+side*.36,tip-side*.36,tip+Vector3.UP*.037,Color("a24413"))
		else:
			var center = dir*.095+Vector3.UP*(.13+(j%5)*.03)
			var tip = dir*.232+Vector3.UP*(.11+(j%5)*.048)
			var tint = Color.WHITE.darkened((j%4)*.1)
			triangle(st,Vector3.ZERO,center-side,center+side,tint.darkened(.29))
			triangle(st,center-side,tip,center+side,tint)
	var mesh = st.commit()
	mesh.surface_set_material(0,flower if petal else leaf)
	return mesh
