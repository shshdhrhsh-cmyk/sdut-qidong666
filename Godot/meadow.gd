extends RefCounted

# A single clump of bent leaves per instance, grouped by 64 m planting beds.
# The same material drives the season for the grass and loose leaves.
var beds={}
var nodes=[]
var grass=ShaderMaterial.new()
var litter=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()

func _init():
	grass.shader=preload("res://groundcover.gdshader")
	litter.shader=grass.shader
	litter.set_shader_parameter("fallen",true)
	rng.seed=1723

func tuft():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 41:
		var angle=rng.randf()*TAU
		var p=Vector3(cos(angle),0.,sin(angle))*sqrt(rng.randf())*1.26
		var size=rng.randf_range(.55,1.26)
		for j in 6:
			var a=rng.randf()*TAU
			var axis=Vector3(cos(a),0,sin(a))
			var t=p+axis*rng.randf_range(.005,.087)
			var side=Vector3(-axis.z,0,axis.x)*rng.randf_range(.009,.023)
			var lean=rng.randf_range(.035,.114)*size
			var h=rng.randf_range(.062,.21)*size
			var tint=rng.randf_range(.57,1.)
			st.set_normal((Vector3.UP+axis*.63).normalized())
			st.set_color(Color(tint,.0,.0,1.))
			st.add_vertex(t-side)
			st.add_vertex(t+side)
			st.set_color(Color(tint,1.,.0,1.))
			st.add_vertex(t+axis*lean+Vector3.UP*h)
	var mesh=st.commit()
	mesh.surface_set_material(0,grass)
	return mesh

func add_patch(x,z,y,scale):
	var key=Vector2i(floori(x/64.),floori(z/64.))
	if not beds.has(key):beds[key]=[]
	var b=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(scale,scale,scale))
	beds[key].append(Transform3D(b,Vector3(x,y,z)))

func build(g):
	# These sites have been checked against paths, water and building extents.
	for p in g.belt.planted:
		if g.lakeside.bank_height(p.x,p.y)>.002:continue
		add_patch(p.x,p.y,0.,rng.randf_range(.68,1.02))
	# Low planting along the promenade and verges. Skip any paving.
	for bed in [[-13.,52.,0.,1.,122],[13.,52.,0.,1.,122],[-213.,-396.8,1.,0.,1410],[-213.,-423.2,1.,0.,1410],[-528.,-1035.,0.,1.,1320],[201.2,-767.,0.,1.,1100],[-181.,-773.,0.,1.,1100],[517.,-394.,0.,1.,736]]:
		for j in range(0,bed[4],2):
			var x=bed[0]+bed[2]*j+rng.randf_range(-.42,.42)
			var z=bed[1]+bed[3]*j+rng.randf_range(-.42,.42)
			if g.surface_lift(Vector3(x,0,z))>.014 or g.wet(Vector3(x,0,z)):continue
			add_patch(x,z,0.,rng.randf_range(.36,.62))
	# Garden borders just above the raised lawn in front of Hongyuan.
	for s in [-1,1]:
		for j in 53:
			for gap in [14.,22.,55.,68.]:
				add_patch(710.+gap*s+rng.randf_range(-.48,.48),67.+j+rng.randf_range(-.5,.5),.112,rng.randf_range(.37,.7))
	var mesh=tuft()
	for key in beds:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=beds[key].size()
		for i in mm.instance_count:mm.set_instance_transform(i,beds[key][i])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end=91.
		inst.visibility_range_end_margin=4.
		g.add_child(inst)
		nodes.append(inst)
	beds.clear()

func quality(low):
	for inst in nodes:inst.visible=not low

func update(season,snow,rain):
	for mat in [grass,litter]:
		mat.set_shader_parameter("season",season)
		mat.set_shader_parameter("snow",snow)
		mat.set_shader_parameter("rain",rain)
