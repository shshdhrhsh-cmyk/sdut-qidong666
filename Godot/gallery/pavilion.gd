extends Node3D
## Fictional walk-in design exhibition. Local +Z is the front entrance.
const SITE = Vector3(66, 0, 65)
const INK = "13383e"
const HONEY = "c28a55"
const BONE = "f5e8ca"
const BRONZE = "c19559"
const LAMP = "ffdf9e"
const GLASS = "8ad0d8"
const FLOOR = "cdc7bb"
const RED = "be4836"
var borders = preload("res://gallery/borders.gd").new()
var shell = StaticBody3D.new()
var batches = {}
var detail_nodes = []
var short_range = []
var compact = MultiMeshInstance3D.new()
var typeface = SystemFont.new()

func _ready():
	name = "Passage"
	position = SITE
	rotation.y = -PI/2
	typeface.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC"])
	add_child(shell)
	build_room()
	build_front()
	approach()
	furnish()
	finishing()
	exhibits()
	bake()

func sheltered(p: Vector3) -> bool:
	var q = to_local(p).abs()
	return q.x < 11 and q.z < 7 and q.y < 5

func collision(at: Vector3, size: Vector3):
	var c = CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.position = at
	shell.add_child(c)

func box(x, y, z, w, h, d, color, solid=false):
	var size = Vector3(w,h,d)
	var at = Vector3(x,y,z)
	if solid: collision(at,size)
	if not batches.has(color): batches[color] = []
	batches[color].append(Transform3D(Basis.from_scale(size), at))

func quality(low):
	if not is_node_ready(): return
	compact.visible = low
	for node in detail_nodes: node.visible = not low
	for item in short_range:
		item[0].visibility_range_end = item[1] if low else item[2]

func bake():
	# Flat, matte props share one material and per-instance colour in smooth mode.
	var entries = []

	for color in batches:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = .68
		match color:
			GLASS:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a = .12
				mat.roughness = .12
			BRONZE:
				mat.metallic = .58
				mat.roughness = .34
			LAMP:
				mat.emission_enabled = true
				mat.emission = Color(LAMP)
				mat.emission_energy_multiplier = 2.2
			FLOOR:
				mat.albedo_texture = preload("res://art/surfaces/granite_tile_diff_1k.jpg")
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				mat.uv1_scale = Vector3.ONE * .32
				mat.roughness = .49
				mat.normal_enabled = true
				mat.normal_texture = preload("res://art/surfaces/granite_tile_nor_gl_1k.jpg")
				mat.normal_scale = .4
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()
		if color == HONEY:
			var wood = ShaderMaterial.new()
			wood.shader = preload("res://gallery/oak.gdshader")
			mm.mesh.material = wood
		else:
			mm.mesh.material = mat
		mm.instance_count = batches[color].size()
		for i in mm.instance_count: mm.set_instance_transform(i, batches[color][i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = mm
		node.visibility_range_end = 320
		if color == GLASS: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		if color == GLASS:
			short_range.append([node,62.,320.])
		elif color not in [INK,BONE,FLOOR,HONEY,LAMP,BRONZE]:
			detail_nodes.append(node)
			for tr in batches[color]: entries.append([tr,mat.albedo_color])
	var batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = BoxMesh.new()
	var plain = StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.roughness = .68
	batch.mesh.material = plain
	batch.instance_count = entries.size()
	for i in entries.size():
		batch.set_instance_transform(i,entries[i][0])
		batch.set_instance_color(i,entries[i][1])
	compact.multimesh = batch
	compact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	compact.visibility_range_end = 55
	compact.hide()
	add_child(compact)
	batches.clear()

func lettering(text, x, y, z, scale_m, color=BONE):
	var label = Label3D.new()
	label.font = typeface
	label.font_size = 96
	label.outline_size = 0
	label.text = text
	label.modulate = Color(color)
	label.pixel_size = scale_m/96.
	label.position = Vector3(x,y,z)
	label.visibility_range_end = 88
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)
	if scale_m < .35: short_range.append([label,36.,88.])

func build_room():
	# The collision plane meets the existing lawn at zero elevation.
	box(0,-.085,0,22.4,.2,14.4,FLOOR)
	collision(Vector3(0,-.1,0),Vector3(22.4,.2,14.4))
	box(0,2.55,-7,22,.3+4.8,.28,INK,true)
	box(0,5.2,0,23.6,.32,15.8,INK,true)
	box(0,5.,0,22,.09,14,HONEY)
	for i in range(-20,21):
		box(.53*i,4.91,0,.095,.17,13.9,"87512e")
	for side in [-1,1]:
		box(11*side,2.5,0,.26,5,14,BONE,true)
		box(10.8*side,.23,0,.18,.42,14,INK)
		for j in range(-6,7):
			box(10.82*side,2.55,j,.12,5,.075,HONEY)
		for x in [1.45,9.9]:
			box(x*side,.019,0,.045,.008,13.92,BRONZE)
		for x in [2.,6.,9.]:
			box(x*side,4.78,0,.16,.1,12.6,INK)
			box(x*side,4.72,0,.1,.03,12.48,LAMP)
	for x in [-6,0,6]:
		var light = OmniLight3D.new()
		light.position = Vector3(x,3.95,0)
		light.light_color = Color("ffe1b7")
		light.light_energy = 1.4
		light.omni_range = 7.3
		light.distance_fade_enabled = true
		light.distance_fade_begin = 35
		add_child(light)

func build_front():
	box(0,4.16,7,22.3,1.78,.35,INK,true)
	box(0,5.2,7.98,23.6,.32,.36,BRONZE)
	box(0,3.29,7.24,22.5,.075,.55,LAMP)
	lettering("风 途    /    旅 行 设 计 展",0,4.36,7.21,.59)
	lettering("P A S S A G E      •      D E S I G N    G A L L E R Y",0,3.73,7.21,.18, LAMP)
	for s in [-1,1]:
		box(s*6.5,1.65,7,9,3.3,.07,GLASS,true)
		for j in 6:
			box(s*(2+1.8*j),1.65,7,.13,3.3,.19,INK)
		for y in [.14,1.07,3.2]:
			box(s*6.5,y,7,9,.085,.15,INK)
		for j in 11:
			box(s*(8.1+.28*j),2.52,7.37,.145,5.04,.52,HONEY)
		# Fixed open glazed doors with brass pulls.
		box(s*1.98,1.6,8,.065,3.2,2,GLASS,true)
		for y in [.12,3.12]:
			box(s*1.98,y,8,.135,.16,2.1,INK)
		box(s*1.98,1.6,9,.135,3.2,.13,INK)
		box(s*1.83,1.35,8.76,.052,.9,.052,BRONZE)
		for y in [.92,1.78]: box(s*1.9,y,8.76,.16,.05,.05,BRONZE)
		box(s*2.8,1.6,9.34,.17,3.2,.17,BRONZE,true)
	box(0,3.22,8.52,6.25,.16,3.02,INK)
	box(0,3.11,9.91,6.12,.05,.064,LAMP)
	box(0,-.058,10,6.3,.14,6,FLOOR)
	box(0,-.059,28,3.6,.14,30,FLOOR)
	for i in range(14,44,2):
		box(0,.013,i,3.6,.003,.026,INK)

func furnish():
	# Reading alcove, lined with oak shelves and cloth-bound books.
	lettering("风 途     /     P A S S A G E",0,3.48,-6.82,.56)
	lettering("从 路 面 到 云 端",0,2.69,-6.82,.27,LAMP)
	for s in [-1,1]:
		var x = 3.22*s
		box(x,1.46,-6.48,1.84,2.92,.48,"704332",true)
		for j in 5:
			var y = j*.51+.24
			box(x,y,-6.22,1.84,.064,.41,HONEY)
			for k in 15:
				var h = .26+.065*(1+sin(k*1.7+j))
				box(x-.75+k*.103,y+h*.5+.032,-6.11,.092,h,.21,[INK,RED,BONE,"617c74",HONEY][(k*3+j)%5])
		for y in [.12,.32]:
			box(1.04*s,y,-4.89,.16,.24,.65,INK)
		box(5.8*s,.09,.28,7.45,.17,6.98,INK,true)
		box(5.8*s,.178,.28,7.37,.024,6.9,BRONZE)
		box(5.8*s,.202,.28,7.28,.032,6.81,"e0d4bc")
	box(0,.405,-4.89,2.86,.084,.73,HONEY,true)
	collision(Vector3(0,.26,-4.89),Vector3(2.65,.52,.64))
	box(0,.79,-5.19,2.86,.68,.13,HONEY,true)

func exhibits():
	# The imported meshes are static museum pieces with no vehicle controllers.
	var tourer = preload("res://gallery/Tourer.glb").instantiate()
	var skylark = preload("res://gallery/Skylark.glb").instantiate()
	add_child(tourer)
	add_child(skylark)
	tourer.position = Vector3(5.8,.218,.27)
	tourer.rotation.y = .28
	skylark.position = Vector3(-5.8,.218,.27)
	collision(Vector3(5.8,.97,.27),Vector3(3.1,1.5,4.7))
	collision(Vector3(-5.8,1.31,.1),Vector3(2.04,2.21,5.92))
	collision(Vector3(-5.8,2.34,.5),Vector3(7.12,.34,1.56))
	for s in [-1,1]:
		var x = s*5.8
		box(x,.65,-6.79,6.4,1.29,.12,HONEY)
		lettering("01    /    云 雀" if s<0 else "02    /    海 岸",x,3.6,-6.81,.59)
		lettering("S K Y L A R K" if s<0 else "C O A S T",x,2.81,-6.81,.28,LAMP)
		x += 1.85*s
		box(x,.55,3.72,2.72,.72,.16,INK,true)
		box(x,.91,3.72,2.74,.035,.21,BRONZE)
		lettering("01   云雀   /   双座观光机" if s<0 else "02   海岸   /   敞篷旅行车",x,.58,3.822,.16)
	# Soft grounding also works when screen-space occlusion is disabled.
	contact(tourer,0,0,3.7,6.1,.55)
	contact(skylark,0,0,2.82,6.4,.32)
	for s in [-1,1]:
		for y in [-1.29,1.29]:
			contact(tourer,.923*s,y,.84,1.1,.86)
		contact(skylark,.86*s,-.07,.81,1,.87)
	contact(skylark,0,1.87,.68,.92,.87)

func contact(parent,x,z,w,d,opacity):
	var shadow = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(w,d)
	var mat = StandardMaterial3D.new()
	var radial = GradientTexture2D.new()
	radial.gradient = Gradient.new()
	radial.gradient.colors = PackedColorArray([Color(.105,.061,.035,opacity),Color(.105,.061,.035,0)])
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5,.5)
	radial.fill_to = Vector2(.5,1)
	mat.albedo_texture = radial
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plane.material = mat
	shadow.mesh = plane
	shadow.position = Vector3(x,.004,z)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visibility_range_end = 42
	parent.add_child(shadow)
	short_range.append([shadow,23.,42.])

func approach():
	add_child(borders)
	box(3.48,1.35,43,2.64,1.58,.18,INK,true)
	box(3.48,2.16,43,2.7,.06,.22,BRONZE)
	lettering("风 途   →",3.48,1.62,43.11,.44)
	lettering("旅行设计展    36 m",3.48,1.08,43.11,.2,LAMP)
	for s in [-1,1]:
		box(3.48+s,.29,43,.11,.58,.12,BRONZE,true)
		for j in 5:
			var z = 12.4+j*6.74
			box(s*2.12,.37,z,.16,.74,.16,INK,true)
			box(s*2.12,.76,z,.18,.16,.18,LAMP)
			box(s*2.12,.87,z,.21,.06,.21,BRONZE)
		for z in [12,25,39]:
			var lamp = OmniLight3D.new()
			lamp.light_color = Color(LAMP)
			lamp.position = Vector3(s*2.12,1,z)
			lamp.light_energy = .83
			lamp.omni_range = 3.8
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 22
			add_child(lamp)

func finishing():
	# Brass kick plates, hinges, contrasting safety markings and a flush sill.
	box(0,.021,7,3.79,.012,.17,BRONZE)
	for s in [-1,1]:
		for y in [.18,1.51,2.95]:
			box(s*2.01,y,7.06,.19,.24,.22,BRONZE)
		for y in [.11,2.99]:
			box(s*1.98,y,8,.171,.064,1.99,BRONZE)
		for j in 7:
			box(s*1.976,1.52,7.21+j*.244,.079,.049,.118,BONE)
		for j in 33:
			box(s*(2.24+j*.18),1.08,7.105,.1,.04,.025,BRONZE)
		for k in range(1,6):
			box(s*(1.07+1.8*k),.44,7,1.65,.045,.11,BRONZE)
		# Lanterns with opal shades at the entrance and in the reading nook.
		for pos in [Vector3(s*2.76,2.67,8.35),Vector3(s*1.83,2.27,-5.36)]:
			var h = (3.12 if pos.z>0 else 4.81)-pos.y
			box(pos.x,pos.y+h*.5,pos.z,.033,h,.033,BRONZE)
			box(pos.x,pos.y+.15,pos.z,.24,.126,.24,BRONZE)
			box(pos.x,pos.y,pos.z,.3,.24,.3,LAMP)
			box(pos.x,pos.y-.135,pos.z,.33,.025,.33,BRONZE)
			var lamp = OmniLight3D.new()
			lamp.position = pos-Vector3.UP*.19
			lamp.light_color = Color("ffd29c")
			lamp.light_energy = .64
			lamp.omni_range = 3.6
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 19
			add_child(lamp)
		var cx = s*3.22
		for end in [-1,1]:
			box(cx+end*.912,1.46,-6.24,.091,2.92,.61,HONEY)
			box(cx+end*.912,1.46,-5.926,.032,2.86,.024,BRONZE)
		box(cx,2.94,-6.31,1.99,.12,.82,HONEY)
		box(cx,2.86,-6.03,1.71,.022,.04,LAMP)
		for j in 5:
			var y = j*.51+.24
			box(cx,y,-6,1.8,.019,.031,BRONZE)
			for k in 15:
				var bx = cx-.75+k*.103
				box(bx,y+.113,-6,.077,.012,.016,BRONZE)
				if k%3 != 1: box(bx,y+.238,-6,.048,.066,.014,BONE)
		box(s*1.366,.6,-4.89,.094,.38,.59,INK,true)
		box(s*1.366,.81,-4.89,.156,.062,.71,HONEY)
		for z in [-4.64,-5.1]: box(s*1.04,.041,z,.175,.071,.13,BRONZE)
		for j in 12:
			box(s*(4.46+j*.49),2.09,-6.808,.068,4.18,.092,"285158")
	# Channel-tufted upholstery on a timber bench.
	for i in 3:
		var x = (i-1)*.859
		box(x,.512,-4.83,.842,.129,.544,"a8492a")
		box(x,.525,-4.552,.83,.014,.013,"eeaa66")
		for j in 7:
			box(x+(j-3)*.119,.838,-5.07,.111,.529,.122,"a8492a")
		box(x,1.109,-5.066,.83,.016,.117,"eeaa66")
	for x in [-1.55,1.55]:
		box(x,1.73,-6.8,.039,1.17,.04,BRONZE)
	for y in [1.16,2.3]:
		box(0,y,-6.8,3.13,.04,.04,BRONZE)
	# Original layered, cut-paper sunset in a brass frame.
	box(0,1.73,-6.817,3.07,1.103,.043,"e8bd88")
	for i in 80:
		var u = i/79.
		var x = 3.016*(u-.5)
		var h = .47+.167*sin(u*7.1)+.068*sin(u*11.)
		box(x,1.19+h*.5,-6.78,.039,h,.025,"a75033")
		h = .275-.124*sin(u*7.3)+.027*cos(u*18.)
		box(x,1.19+h*.5,-6.751,.039,h,.024,"296065")
		if absf(x-.55)<.241:
			box(x,1.91,-6.791,.039,2.*sqrt(.241*.241-pow(x-.55,2)),.012,"fff1c3")
