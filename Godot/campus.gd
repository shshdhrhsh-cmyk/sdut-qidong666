extends Node3D
var lakeside=preload("res://lakeside.gd").new()
var belt=preload("res://greenbelt.gd").new()
var meadow=preload("res://meadow.gd").new()
var grove=preload("res://grove.gd").new()
var finishes=[]
var surfaces=preload("res://surfaces.gd").new()
var lamp_points=[]
var static_nodes=[]
var small_scenery=[]
var rounded_scenery=[]
const SCENERY_RANGE=330.
const FINE_SHADOW_RANGE=240.
var lamp_nodes=[]
var ride
var riding=false
var indoor=""
var seated=false
var photomode=false
var manual=false
var clouds
var light_hour=10.0
var night=0.0
var climate=0
var realtime=false
var winter=0.0
var weather
var rotor=[]
var actors=[]
var companions=[]
var frame_time=0.
var qa=false


const WALL="f2e6cc"
const STONE="c8baa7"
const GLASS="345467"
const DARK="233e4b"
const ROAD="3f464f"
const WALK="c2baac"
const WATER="265d6e"
const BRICK="b47664"
const GOLD="f4c465"
const SPOTS=["逸夫图书馆","南门","鸿远楼","第二体育场","稷下湖","教学楼中轴","大学生艺术中心","13 号教学楼","第四体育场","21 号公寓","第四餐厅","校医院","5 号教学楼","3 号教学楼","第一体育场","杏园宾馆"]
const SPAWNS=[Vector3(0,0,73),Vector3(710,0,348),Vector3(707,0,121),Vector3(370,0,-133),Vector3(504,0,-426),Vector3(0,0,-238),Vector3(0,0,-642),Vector3(-285,0,-181),Vector3(-615,0,-705),Vector3(-371,0,-974),Vector3(-375,0,-835),Vector3(-271,0,-579),Vector3(-74,0,-235),Vector3(370,0,-93),Vector3(1140,0,-79),Vector3(594,0,-239)]
var targets={}
var clean=false
var surface=Shader.new()
var batches={}
var solids=StaticBody3D.new()
var font=SystemFont.new()
var player=CharacterBody3D.new()
var naiwa=preload("res://naiwa.gd").new()
var atri=preload("res://atri.gd").new()
enum Role { FROG, HERO, ATRI }
const ROLE_NAMES = ["奶蛙","祖国人","亚托莉"]
var role = Role.FROG
var cam=Camera3D.new()
var yaw=0.0
var pitch=0.09
var zoom=8.4
var overview=false
var ui=Control.new()
var deck=preload("res://deck.gd").new()
var place=0

var water_zones=[]

var test=""
var frames=0

# Unit meshes are instanced by colour and shape.
func part(p,s,c,a=0.0,k=0):
	var id=c+str(k)
	if not batches.has(id): batches[id]=[]
	var tr=Transform3D(Basis(Vector3.UP,a).scaled_local(s),p)
	batches[id].append(tr)
	if festival.current!=null:festival.index[tr]=festival.current

func box(x,y,z,w,h,d,c,a=0.0,solid=false):
	if facade_yaw!=0.:
		var pt=facade_center+Vector2(x,z).rotated(-facade_yaw)
		x=pt.x
		z=pt.y
		a+=facade_yaw
	paving_piece(x,z,w,d,y+h*.5,a,false,c==ROAD)
	part(Vector3(x,y,z),Vector3(w,h,d),c,a)
	if solid: block(x,y,z,w,h,d,a)

func block(x,y,z,w,h,d,a=0.0):
	var co=CollisionShape3D.new()
	var sh=BoxShape3D.new()
	sh.size=Vector3(w,h,d)
	co.shape=sh
	if festival.current!=null:festival.current.cols.append(co)
	solids.add_child(co)
	co.position=Vector3(x,y,z)
	co.rotation.y=a
	if festival.current==null:festival.breach.add(Transform3D(co.basis.scaled_local(sh.size),co.position),null,0,co)

func oval(x,y,z,w,h,d,c,k=1):
	if facade_yaw!=0.:
		var pt=facade_center+Vector2(x,z).rotated(-facade_yaw)
		x=pt.x
		z=pt.y
	paving_piece(x,z,w,d,y+h*.5,0.,true)
	part(Vector3(x,y,z),Vector3(w,h,d),c,0.0,k)

const SHRUBS=["476636","557745","447545","435f37","507441","507842","517040","537447","578442","598644","5a904e","5b8146","61863e","619046","638048","708742","70934a","639049","4d6e41","506638","487347","4f7a43","447349","6d9347","517440","57713a","799847","548041","87a64b","335e42","55633e","3f6336","617f42","455c33","5c7337","466539"]
const BLOSSOMS=["e85d53","ffd96a","f59970","fff1dc","e98c52","ffeabe","cf5956","c95776","e77143","ef6a51","efe0c0","f2b6c2","f49496","f4dcb8","fa989b","ffc852","b6464d","e4aa53","ac1935","ea4756","c82948","f8b168","e9b8b5","bd5a71","faf2da","b74b61","f3b7c4","fff0eb"]
var garden_mats=[]
var water_mesh
var water_simple
var water_mirror
var road_surface
var wet_glaze
func flush():
	for id in batches:
		var kind=int(id.right(1))
		var m
		if kind==0: m=BoxMesh.new()
		elif kind==6:
			m=PlaneMesh.new()
			m.size=Vector2.ONE
			m.subdivide_width=1
			m.subdivide_depth=1
			for i in batches[id].size():
				var p=batches[id][i].origin
				batches[id][i].origin.y=surface_lift(p)-.008
		elif kind in [4,5]:
			m=TorusMesh.new()
			m.outer_radius=0.5
			m.inner_radius=0.414
			m.rings=18
			m.ring_segments=6
			if kind==4:
				for i in batches[id].size():
					batches[id][i].basis=batches[id][i].basis.rotated(Vector3.RIGHT,PI/2)
		elif kind==1 or kind==3:
			m=CylinderMesh.new()
			m.radial_segments=48 if kind==1 else 9
			m.height=1
			m.rings=0
		else:
			m=SphereMesh.new()
			m.radial_segments=9
			m.rings=4
			m.is_hemisphere=false
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(id.left(6))
		mat.roughness=0.22 if id.left(6) in [GLASS,WATER] else 0.86
		var key=id.left(6)
		if key in [STEEL,BRASS]:
			mat.metallic=.44
			mat.roughness=.32
		elif key in [ENAMEL,"256ba1","32845d","c4473c","535d67","b0dce0"]:
			mat.roughness=.27
			mat.metallic=.13
		if key in ["fff2bf","ffed92","ffd59a","f7e7bd"]: light_mats.append(mat)
		if kind==6:m.material=meadow.litter
		elif (kind==2 and (key in SHRUBS or key in BLOSSOMS)) or (kind==0 and key in ["476636","799847","557745","638048","729342","486839","577c40"]):
			var bush=ShaderMaterial.new()
			bush.shader=preload("res://garden.gdshader")
			bush.set_shader_parameter("tone",Color(key))
			bush.set_shader_parameter("blooms",key in BLOSSOMS)
			bush.set_shader_parameter("spray",preload("res://art/surfaces/spray.png"))
			bush.set_shader_parameter("grain",grove.shader_mat.get_shader_parameter("clusters"))
			garden_mats.append(bush)
			m.material=bush
		elif key in ["c89955","9c927d","847d70","797970","cfc9b8","938f86","9d6550","a45d48","985644","284051","2e5162","cb9954","87a255","aba79e","7b9e54",WALL,STONE,"ca9180","c38f86","ce9a85","b77865","b67a64","975949","245465","e3c4a6","ead7bd",WALK,ROAD,"75a45e",BRICK,"a65542","d6b598","ab6e5b","b57252",WATER,GLASS,"ac7248","a36038","ab7850","ad6b42","5c646d","4a535c","69727c","79848b","d9dbd4","e6decc","d2bda2","dbc4a6","d7c6a9","e7ddcd","c4b298","d5c7b3","bba78d","ccbaa8","c2b8ac","ece3d8","c7bba4","be9980","d5ad90","d2bea2","ceae93","c1bcb2","d7c3ab","d8cab6","d6cbbb"]:
			var finish=ShaderMaterial.new()
			finish.shader=surface
			finish.set_shader_parameter("tone",Color(key))
			var mode=3
			finishes.append(finish)
			if key in ["ac7248","a36038","ab7850","ad6b42"]: mode=6
			if key==WALK: mode=0
			if key==ROAD: mode=1
			if key in ["75a45e","7b9e54","87a255"]: mode=2
			if key==WATER: mode=4
			if key in [STONE,WALL,"b77865","ab6e5b","ca9180","c38f86","ce9a85","b67a64","e3c4a6","ead7bd","5c646d","4a535c","69727c","79848b","d9dbd4","e6decc","d2bda2","dbc4a6","d7c6a9","e7ddcd","c4b298","d5c7b3","bba78d","ccbaa8","c2b8ac","ece3d8","c7bba4","be9980","d5ad90","d2bea2","ceae93","c1bcb2","d7c3ab","d8cab6","d6cbbb"]:mode=7
			if key=="c89955":mode=11
			if key in ["9c927d","847d70","797970"]:mode=12
			if key in ["cfc9b8","cb9954"]:mode=8
			if key in ["938f86","aba79e","5c646d","4a535c","69727c","79848b"]:mode=9
			if key in ["ca9180","c38f86","ce9a85","b67a64","ab6e5b","975949"]:mode=10
			if key in [GLASS,"245465","284051","2e5162"]:
				mode=5
				finish.set_shader_parameter("blue_glass",key=="245465")
				window_mats.append(finish)
			surfaces.apply(finish,mode)
			finish.set_shader_parameter("mode",mode)
			m.material=finish
			if key==ROAD:
				road_surface=finish
				wet_glaze=ShaderMaterial.new()
				wet_glaze.shader=preload("res://rainfilm.gdshader")
				wet_glaze.render_priority=-112
				wet_glaze.set_shader_parameter("grain",grove.shader_mat.get_shader_parameter("clusters"))
			if key==WATER:
				water_mesh=m
				water_simple=finish
				water_mirror=ShaderMaterial.new()
				water_mirror.shader=preload("res://lake.gdshader")
				water_mirror.render_priority=-114
				water_mirror.set_shader_parameter("ripples",grove.shader_mat.get_shader_parameter("clusters"))
				m.material=water_mirror
		else: m.material=mat
		# Keep large geometry visible, cull street furniture by district.
		var cells={}
		for tr in batches[id]:
			var length=tr.basis.get_scale().length()
			var cell=Vector3i.ZERO
			if length<4.1:
				cell=Vector3i(floori(tr.origin.x/245),1,floori(tr.origin.z/245))
			if not cells.has(cell): cells[cell]=[]
			cells[cell].append(tr)
		# Small round decorations only. Keep one shared material and the original
		# MultiMesh, instance order and transforms when swapping prototypes.
		var rounded=[]
		for cell in cells:
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			if cell.y==1 and kind in [1,2,3]:
				if rounded.is_empty():
					for low in [false,true]:
						var prototype=m.duplicate()
						if kind==2:
							prototype.radial_segments=6 if low else 8
							prototype.rings=2 if low else 3
						elif kind==1:
							prototype.radial_segments=12 if low else 24
						else:
							prototype.radial_segments=7 if low else 9
						rounded.append(prototype)
				mm.mesh=rounded[0]
				rounded_scenery.append([mm,rounded])
			else:
				mm.mesh=m
			mm.instance_count=cells[cell].size()
			for i in mm.instance_count:
				var tr=cells[cell][i]
				mm.set_instance_transform(i,tr)
				festival.register(mm,i,tr)
				if kind!=6 and not festival.index.has(tr):festival.breach.add(tr,mm,i)
			var mi=MultiMeshInstance3D.new()
			mi.multimesh=mm
			if kind==6:
				mi.visibility_range_end=214.
				mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif cell.y==1 and key!="fff2bf":
				small_scenery.append(mi)
				mi.visibility_range_end=SCENERY_RANGE
				mi.visibility_range_end_margin=14
			add_child(mi)
			static_nodes.append(mi)
	batches.clear()

func sign3(t,x,y,z,size,c="fff4ce"):
	var l=Label3D.new()
	l.text=t
	l.font=font
	l.font_size=96
	l.pixel_size=size/96.0
	l.outline_size=3
	l.visibility_range_end=175
	l.modulate=Color(c)
	l.double_sided=false
	add_child(l)
	l.position=Vector3(x,y,z)
	festival.breach.signs.append(l)
	return l

func tree(x,z,h=8.0):
	if x>220 and x<289 and z>122 and z<240:return
	if abs(x)>7.45 and Vector2(x/96.5,(z+95)/58.).length()<1 and Vector2(x/46.,(z+80)/37.).length()>1:return
	if abs(x-247)<7 and z< -410 and z> -745:return
	if abs(x-278)<37 and abs(z+734)<7:return
	if abs(x-685)<7 and z< -110 and z> -395:return
	if abs(x-306)<7 and z< -727:return
	if abs(x-10)<191 and ((z>0 and abs(Vector2((x-10)/177.,(z-6.)/131.).length()-1.)<.06) or (z< -672 and abs(Vector2((x-10)/177.,(z+672.)/170.).length()-1.)<.05)):return
	var y=lakeside.bank_height(x,z)
	festival.begin(Vector3(x,y+3,z),"tree")
	var kind=[0,1,2,5,1,0,5,6,0].pick_random()
	grove.plant(x,z,h,kind,y)
	block(x,y+1.65,z,0.47,3.3,0.47)
	festival.current=null

func lamp(x,z):
	festival.begin(Vector3(x,2.8,z),"lamp")
	block(x,2.68,z,.45,5.36,.45)
	festival.current.light=lamp_points.size()
	lamp_points.append(Vector3(x,4.94,z))
	furnishing=true
	oval(x,2.69,z,.144,5.38,.144,STEEL,3)
	oval(x,.43,z,.278,.82,.278,STEEL,3)
	oval(x,.138,z,.41,.18,.41,STEEL,3)
	oval(x,.86,z,.29,.087,.29,BRASS,3)
	oval(x,5.13,z,.212,.28,.212,BRASS,3)
	box(x,5.34,z,1.95,.115,.15,STEEL)
	for side in [-1,1]:
		box(x+side*.87,5.36,z,.77,.146,.438,STEEL)
		box(x+side*.87,5.275,z,.674,.087,.347,"fff2bf")
	furnishing=false
	festival.current=null

func avenue(x,z,length,vertical):
	for k in [-1,1]:
		var off=k*7.73
		box(x+(off if vertical else 0),.044,z+(0 if vertical else off),.1 if vertical else length,.009,length if vertical else .1,"cfc9b8")
		for j in range(4,length,28):
			var at=j-length*.5
			var xx=x+(k*7.27 if vertical else at)
			var zz=z+(at if vertical else k*7.27)
			box(xx,.047,zz,.62,.013,.62,"384149")
			for m in range(-2,3):box(xx+m*.104,.058,zz,.05,.014,.57,"1e2528")
	var w=16 if vertical else length
	var d=length if vertical else 16
	box(x,0.018,z,w,0.04,d,ROAD)
	for side in [-1,1]:
		box(x+(10*side if vertical else 0),.029,z+(0 if vertical else 10*side),4 if vertical else w,.058,d if vertical else 4,WALK)
		# Leave the crossing aprons level. Trim follows both road axes.
		var cuts=[-1073,-844,-676,-502,-410,-112,96] if vertical else [-513,-382,-193,-167,0,187,503,710,1248]
		if not vertical and z==-112:
			# The reflecting pool interrupts this road at the library axis.
			cuts=[-513,-382,-193,-167,-91,-62,-32,0,32,62,91,187,503,710,1248]
		var start=(z if vertical else x)-length*.5
		var end=start+length
		for joint in cuts+[end+16]:
			var tail=minf(end,joint-16.)
			if tail>start:
				var mid=(start+tail)*.5
				for band in [[8.085,.19,.113,"938f86"],[11.93,.14,.085,"aba79e"],[9.24,.32,.067,"c89955"]]:
					var off=band[0]*side
					var span=tail-start
					box(x+off if vertical else mid,band[2]*.5,mid if vertical else z+off,band[1] if vertical else span,band[2],span if vertical else band[1],band[3])
			start=maxf(start,joint+16.)
		for i in range(0,length,10):
			var u=i-length*0.5+5
			var tx=x+(14*side if vertical else u)
			var tz=z+(u if vertical else 14*side)
			if abs(tx+359)<9 and -700<tz and tz< -380:continue
			if abs(tx)<108 and tz< -30 and tz> -166:continue
			if (abs(tz+410)<19 or abs(tz+112)<19 or abs(tz-96)<19) and vertical: continue
			if not vertical and (abs(tx+513)<18 or abs(tx+167)<18 or abs(tx-187)<18 or abs(tx-503)<18): continue
			if not vertical and abs(tz+410)<17 and (abs(tx-247)<12 or abs(tx-693)<14):continue
			if abs(tx-12)<8 or abs(tx-840)<10 or abs(tx-1050)<10 or abs(tx-679)<9 or abs(tx-1248)<10:continue
			if abs(tx+375)<9 and abs(tz+676)<20: continue
			if abs(tz+230)<9 or abs(tz+174)<8 or abs(tz+676)<7 or abs(tx-370)<9 or abs(tz+844)<9: continue
			if abs(tx-710)<18 or abs(tx)<19 or abs(tx+615)<11 or abs(tx+285)<9: continue
			if i%40==0: lamp(tx,tz)
			else: tree(tx,tz,randf_range(6,10))
	for i in range(0,length,12):
		var u=i-length*0.5
		box(x+(0 if vertical else u),0.042,z+(u if vertical else 0),0.18 if vertical else 4,0.012,4 if vertical else 0.18,"cb9954")

# All components of a rotated block use the same frame, including box collisions.
var facade_yaw=0.
var facade_center=Vector2.ZERO
func oriented_block(x,z,w,d,f,c,angle):
	facade_center=Vector2(x,z)
	facade_yaw=angle
	building(0,0,w,d,f,c)
	facade_yaw=0.

func information_hall():
	# NE-SW long axis, public facade looking SE towards the lake approach.
	var a=deg_to_rad(43.)
	var center=Vector2(550,-123)
	facade_center=center
	facade_yaw=a
	building(0,0,66,18,7,"c1bcb2")
	for side in [-1,1]:
		building(21*side,-14,14,10,6,"d7c6a9")
		box(29*side,13.,9.27,8.,26.,1.27,"69727c",0,true)
		for j in 7:
			box(29*side,2+j*3.7,9.96,5.9,2.47,.21,GLASS)
		box(29*side,26.2,9.2,8.65,.48,2.,STONE)
	box(0,13.72,10.,16.3,27.44,3.35,GLASS,0,true)
	for i in range(-4,5):
		box(i*1.92,13.8,11.71,.18,27.61,.29,IRON)
	for j in range(1,8):box(0,3.7*j,11.79,16.4,.18,.3,STONE)
	box(0,27.72,9.4,17.36,.6,6.55,ROOF)
	box(0,4.57,13.6,19,.48,5.6,STONE)
	box(0,6.37,11.95,15.,2.84,.39,TEAL)
	for side in [-1,1]:
		box(side*7.62,2.31,15.4,.71,4.62,.71,STONE,0,true)
		box(side*8.55,13.46,10.41,.92,26.92,2.98,STONE)
	box(0,.046,16.8,63,.071,10.6,WALK)
	facade_yaw=0.
	var face=center+Vector2(0,12.21).rotated(-a)
	sign3("信 息 楼",face.x,6.38,face.y,1.7,GOLD).rotation.y=a
	campus_names.append([center,"信息楼",39.])
	walk_link(564,-108,592,-82,8)
	for side in [-1,1]:
		var q=center+Vector2(19*side,25.8).rotated(-a)
		box(q.x,.22,q.y,16,.41,3.5,STONE,a)
		for i in range(-6,7,2):
			var plant=q+Vector2(i,0).rotated(-a)
			oval(plant.x,.86,plant.y,3.25,1.3,3.14,"557745",2)
	walk_link(548,-96,548,-82,5)

func north_faculties(s):
	# Parallel teaching bars with the connecting spine on the axis side.
	var x=74*s
	building(x,-474,84,22,5,"e6decc")
	building(x,-517,84,16,5,"d7c6a9")
	building(s*40,-497,16,24,5,"c4b298")
	box(s*40,9.57,-495,17,19.14,11,GLASS,0,true)
	for y in [3.7,7.4,11.1,14.8,18.5]:
		box(s*40,y,-495,17.4,.25,11.31,STONE)
	box(x,.035,-455,133,.056,9,WALK)
	box(x,.034,-536,133,.054,7,WALK)
	walk_link(s*139,-497,s*47,-497,4)
	walk_link(s*74,-509,s*74,-485,4)
	# Slightly fanned studio wings, straddling the same central walk.
	oriented_block(x,-559,85,17,5,"d8cab6",-.158*s)
	building(x,-605,80,17,5,"d8cab6")
	building(43*s,-582,15,31,5,"c2b8ac")
	walk_link(s*139,-581,s*50,-581,4)
	walk_link(s*139,-581,s*139,-455,5)
	walk_link(s*139,-536,s*107,-536,6)
	walk_link(s*139,-455,s*139,-424,5)
	walk_link(s*74,-550,s*74,-536,6)
	walk_link(s*74,-463,s*74,-455,6)
	walk_link(s*74,-597,s*74,-566,4)
	var q=Vector2(x,-559)+Vector2(0,9.05).rotated(.158*s)
	sign3("艺术与设计学院" if s<0 else "音乐学院",q.x,9,q.y,1.66,TEAL).rotation.y=-.158*s
	sign3("9 号教学楼" if s<0 else "8 号教学楼",x,9,-462.4,1.66,TEAL)
	for z in [-497,-581]:
		for side in [-1,1]:
			for k in [59,91,103]:
				oval(k*s,.17,z+side*5.8,8,.31,4.3,"749656",3)
				oval(k*s,.68,z+side*5.8,4.34,1.21,2.7,"61863e",2)
			box(s*117,.08,z+side*6,1.13,.15,7.4,STONE)

func east_teaching_pair():
	# The short returns face each other across the peony garden.
	for n in [1,2]:
		var z=215 if n==1 else 114
		var face=-1 if n==1 else 1
		if n==1:oriented_block(944,z,143,25,5,"d7c3ab",PI)
		else:building(944,z,143,25,5,"d7c3ab")
		for side in [-1,1]:
			building(944+side*64,z+face*20,15,15,4,"d2bda2")
		box(944,9.5,z+face*13.5,21,19,3.4,GLASS,0,true)
		for j in range(-5,6):box(944+j*2,9.55,z+face*15.33,.34,19.1,.54,STONE)
		box(944,4.3,z+face*17.2,18,.49,5.1,STONE)
		box(944,6.5,z+face*15.72,16,2.72,.37,TEAL)
		var title=str(n)+" 号教学楼"
		letters(title,944,6.5,z+face*15.98,1.54,GOLD,face)
		campus_names.append([Vector2(944,z+face*15),title,47.])
		box(944,.045,z+face*18.2,111,.065,11.2,WALK)
		walk_link(944,z+face*19,944,169,7)



func building(x,z,w,d,f,c=WALL,base=0.0):
	var h=f*3.7
	box(x,base+h/2,z,w,h,d,c,0,true)
	# Crisp overhanging cornice & dark slate parapet cap
	box(x,base+h,z,w+1.15,0.58,d+1.15,"d6cbbb")
	box(x,base+h+0.36,z,w-0.9,0.14,d-0.9,"4a535c")
	for s in [-1,1]:
		box(x,base+h+.66,z+s*d*.5,w+0.3,.82,.42,c)
		box(x,base+h+1.1,z+s*d*.5,w+0.44,.14,.56,"5c646d")
		box(x+s*w*.5,base+h+.66,z,.42,.82,d+0.3,c)
		box(x+s*w*.5,base+h+1.1,z,.56,.14,d+0.44,"5c646d")
		# 4-sided dark granite plinth
		box(x,base+.45,z+s*(d*.5+.05),w+0.12,.9,.34,"69727c")
		box(x+s*(w*.5+.05),base+.45,z,.34,.9,d+0.12,"69727c")
	# Realistic rooftop mechanical penthouse, skylight strip & HVAC bank
	if w>25:
		box(x-w*.24,base+h+1.55,z,7.4,2.95,5.4,c)
		box(x-w*.24,base+h+3.08,z,8.0,.28,6.0,"4a535c")
		box(x-w*.24,base+h+2.3,z+2.74,3.4,0.85,0.14,"233e4b")
		if w>45:
			box(x+w*.05,base+h+0.78,z,w*.32,0.72,minf(d*.28,4.6),"5c646d")
			box(x+w*.05,base+h+1.18,z,w*.30,0.18,minf(d*.24,4.0),GLASS)
		for j in 4:
			box(x+w*.24+j*1.85,base+h+.86,z,1.42,1.05,2.15,"8a8e8a")
			oval(x+w*.24+j*1.85,base+h+1.42,z,.92,.14,.92,DARK,3)
	elif w>14 and d>14:
		box(x,base+h+1.1,z,minf(w*.35,5.2),1.9,minf(d*.32,4.4),c)
		box(x,base+h+2.1,z,minf(w*.35,5.2)+.5,.22,minf(d*.32,4.4)+.5,"4a535c")
	for side in [-1,1]:
		for i in f:
			var y=base+i*3.7+2
			box(x,y,z+side*d/2.0,w-2,2.12,0.16,GLASS)
			box(x+side*w/2.0,y,z,0.16,2.08,d-3,GLASS)
			box(x,y-1.16,z+side*d/2.0,w+0.12,0.24,0.62,STONE)
			box(x+side*w/2.0,y-1.16,z,0.62,0.24,d+0.12,STONE)
		for j in range(2,int(w),4):
			box(x-w/2+j,base+h/2,z+side*d/2.0,0.85,h,0.82,c)
		if d>18:
			for k in range(3,int(d),5):
				box(x+side*w/2.0,base+h/2,z-d/2+k,0.72,h,0.72,c)
	box(x,base+2,z+d/2,6.2,4,.62,"2e5162")
	for i in [-3,-1.5,0.,1.5,3.]:
		box(x+i,base+1.98,z+d*.5+.35,.085,3.96,.12,IRON)
	box(x,base+3.12,z+d*.5+.35,6.2,.1,.11,IRON)
	for s in [-1,1]:
		box(x+s*.23,base+1.34,z+d*.5+.458,.053,.72,.068,"aeb0ac")
		box(x+s*(w*.5-.48),base+h*.5,z+d*.5+.28,.13,h,.16,"aeb0ac")
		for i in range(1,f,2):
			box(x+s*(w*.5-.48),base+i*3.7,z+d*.5+.28,.185,.11,.21,"69727c")
	box(x,base+4.05,z+d/2+1.2,8.4,0.42,3.2,WALL)
	box(x,base+4.32,z+d/2+1.2,8.7,0.12,3.45,"4a535c")
	box(x,base+3.8,z+d*.5+2.65,8.31,.13,.28,"69727c")

# Brick walk along the north rim. Each span is a chord of the shore,
# with an open pedestrian bay and a pale stone archivolt.
func reading_pool():
	var brick="a65542"
	var limestone="d7c6a9"
	for side in [-1,1]:
		for i in 39:
			var a=side*(i+.5)*.04
			var s=sin(a)
			var c=cos(a)
			box(s*97.3,.071+i%2*.0015,c*97.3-146,4.36,.111,16.6,WALK,a)
			for radius in [89.23,91.5,101.6]:
				box(s*radius,.129,c*radius-146,radius*.041,.018,.25,"938f86",a)
			if i%2==1 and i>=3 and i<32:
				oval(s*90.1,.61,c*90.1-146,.44,.97,.44,"aba79e",3)
				oval(s*90.1,1.12,c*90.1-146,.46,.08,.46,"e6decc",3)
				oval(s*90.1,.962,c*90.1-146,.446,.081,.446,"4a535c",3)
		var prev=Vector2.ZERO
		for i in 11:
			var angle=.119+i*.067
			var at=Vector2(side*102.1*sin(angle),-95.-64.35*cos(angle))
			var yaw=-atan2(side*64.35*sin(angle),102.1*cos(angle))
			var w=1.21 if i==0 or i==10 else .89
			box(at.x,1.42,at.y,w,2.84,3.45,brick,yaw,true)
			for y in [.31,2.55,2.87]:
				box(at.x,y,at.y,w+.16,.2,3.68,limestone,yaw)
			if i>0:
				var center=(at+prev)*.5
				var span=at.distance_to(prev)
				var tangent=(at-prev).normalized()*side
				var direction=-tangent.angle()
				var radius=(span-.88)*.5
				var spring=2.76
				var cap=6.05
				box(center.x,.041,center.y,span+.35,.08,5.03,WALK,direction)
				box(center.x,cap+.22,center.y,span+.24,.55,3.56,brick,direction)
				box(center.x,cap+.58,center.y,span+.29,.23,3.98,limestone,direction)
				box(center.x,cap+.75,center.y,span+.28,.14,3.86,"aba79e",direction)
				for j in 16:
					var t=span*((j+.5)/16.-.5)
					var v=center+tangent*t
					var y0=spring+sqrt(maxf(.0,radius*radius-t*t))
					box(v.x,(cap+y0)*.5,v.y,span/16.+.042,cap-y0+.115,3.45,brick,direction)
				for j in 14:
					var a=(j+.5)*PI/14.
					var v=center+tangent*(radius*cos(a))
					var point=Vector3(v.x,spring+radius*sin(a),v.y)
					var basis=Basis(Vector3.UP,direction)*Basis(Vector3.BACK,a-PI*.5)
					var scale=Vector3((radius+.32)*PI/14.,.39,3.59)
					batches[limestone+"0"].append(Transform3D(basis.scaled_local(scale),point))
				var keystone=center+Vector2(-tangent.y,tangent.x)*1.826
				box(keystone.x,spring+radius+.11,keystone.y,.47,.63,.29,"ead7bd",direction)
			prev=at
	# The north library entrance faces across the water.
	box(0,4.26,-29.,16.3,.66,10.7,limestone)
	box(0,4.68,-29.,16.6,.18,10.91,"69727c")
	for s in [-1,1]:
		box(7.57*s,2.12,-33.4,.76,4.18,1.47,limestone,0,true)
		box(7.57*s,.37,-33.4,.91,.74,1.64,"938f86")
	for i in range(-6,7,2):
		box(i,1.95,-24.64,.11,3.9,.23,"69727c")

func library():
	# Curved south facade with a recessed atrium and stepped north receding terraces (退台).
	for side in [-1,1]:
		for i in 22:
			var a=side*(0.107+i*0.042)
			var sn=sin(a)
			var cs=cos(a)
			var x=sn*131
			var z=cs*131-146
			box(x,13,z,5.8,26,30,GLASS,a,true)
			for j in 6:
				var level=2+j*4.6
				box(sn*145.22,level,cs*145.22-146,6.26,.59,3.17,"e6decc",a)
				box(sn*146.68,level-.32,cs*146.68-146,6.28,.1,.33,"69727c",a)
				if j<5:box(sn*146.1,level+3.45,cs*146.1-146,6.16,.14,.24,INK,a)
			for b in [-.014,0.,.014]:
				var t=a+b
				box(sin(t)*146.27,13,cos(t)*146.27-146,.315,26,1.83,"e6decc",t)
				box(sin(t)*146.12,13,cos(t)*146.12-146,.54,26,.28,"c7bba4",t)
			box(x,26.4,z,6.35,1.1,32,"e6decc",a)
			# Architectural dark slate roof deck & crisp parapet cap
			box(x,27.08,z,6.0,0.34,28.5,"4a535c",a)
			box(sn*145.6,27.32,cs*145.6-146,6.4,0.42,0.8,"5c646d",a)
			# North-side stepped receding terrace ("攀登的阶梯" inspired by real Luban-Prize Yifu Library)
			box(sn*113,10.5,cs*113-146,5.8,21,8.5,GLASS,a)
			box(sn*113,21.2,cs*113-146,6.2,0.65,9.2,"e6decc",a)
			box(sn*113,21.55,cs*113-146,6.0,0.18,8.4,"4a535c",a)
			box(sn*108,7.0,cs*108-146,5.8,14,7.0,GLASS,a)
			box(sn*108,14.1,cs*108-146,6.2,0.6,7.6,"e6decc",a)
			if i%2==0:
				box(sn*127,28.7,cs*127-146,0.8,4,0.8,"e6decc",a)
			box(sn*127,30.8,cs*127-146,5.7,0.6,5,"e6decc",a)
			box(sn*127,31.18,cs*127-146,5.9,0.18,5.2,"4a535c",a)
			# North terraces have their own sills, recessed glazing and stone piers.
			for level in 5:
				var r=104.4 if level<3 else 108.6
				var h=1.1+level*4.24
				box(sn*r,h,cs*r-146,5.35,.85,1.17,"e6decc",a)
				box(sn*(r-.62),h-.38,cs*(r-.62)-146,5.45,.128,.31,"aba79e",a)
				box(sn*r,h+2.78,cs*r-146,5.18,.13,.69,"69727c",a)
				for k in [-1,1]:
					var angle=a+.014*k
					box(sin(angle)*r,h+2.07,cos(angle)*r-146,.154,3.46,.65,"d7c6a9",angle)
			for r in [104.5,108.7,115.5]:
				var height=14 if r<106 else (21 if r<110 else 26)
				box(sn*r,height*.5,cs*r-146,.53,height,1.1,STONE,a)
			for r in [105.1,109.5]:
				var y=14.85 if r<106 else 21.95
				box(sn*r,y,cs*r-146,5.07,.093,.105,"69727c",a)
				for k in [-.011,.011]:box(sin(a+k)*r,y-.382,cos(a+k)*r-146,.082,.85,.108,"69727c",a+k)
			if i in [10,11,12]:
				# Projecting glass bays, framed on three sides.
				box(sn*147,18.2,cs*147-146,6.3,18.8,2.4,"245465",a)
				box(sn*147,27.8,cs*147-146,6.4,.7,3.2,"e6decc",a)
				box(sn*147,8.7,cs*147-146,6.4,.62,3.2,"e6decc",a)
				for y in [12.6,16.4,20.2,24.0]:
					box(sn*148.27,y,cs*148.27-146,6.24,.16,.16,"5c646d",a)
				box(sn*148.27,18.2,cs*148.27-146,.16,18.8,.18,"5c646d",a)
				if i!=11:
					var b=a+side*sign(i-11)*.0205
					box(sin(b)*147,18.2,cos(b)*147-146,.78,19.6,3.55,"e6decc",b)
			if i==21:
				# Solid end wall across the stepped floor slabs.
				var end=a+side*.021
				for span in [[131,31,27],[112,8,21],[106,5,14]]:
					box(sin(end)*span[0],span[2]*.5,cos(end)*span[0]-146,1.1,span[2],span[1],"e6decc",end)
				var normal=end+side*PI*.5
				for line_id in 2:
					var label=sign3(["厚 德   博 学","笃 行   至 善"][line_id],sin(end)*131.+sin(normal)*.697,23.2-3.74*line_id,cos(end)*131.-146+cos(normal)*.697,1.67,"a43829")
					label.rotation.y=normal
					label.visibility_range_end=230.
				for r in [119,122,125,137,140,143]:
					for y in [5.,13.,21.]:
						box(sin(end)*r+side*.58*cos(end),y,cos(end)*r-146-side*.58*sin(end),.22,5.7,.84,GLASS,end)
		box(13*side,13,-15,2,26,29,"e6decc",0,true)
	box(0,10,-14,25,20,21,"245465",0,true)
	for i in range(-11,12,2): box(i,10,-3.42,0.09,20,0.12,DARK)
	for i in range(4,21,4): box(0,i,-3.4,25,0.14,0.15,DARK)
	box(0,30.8,-19,28,0.6,5,"e6decc")
	box(0,31.2,-19,28.4,0.22,5.4,"4a535c")
	# Keep the crown open to the sky. The glazed atrium ends below the bridge.
	box(0,20.25,-15,24,.65,22,"e6decc")
	box(0,20.66,-15,20,.24,15,GLASS)
	for side in [-1,1]:
		box(4.45*side,25.48,-19,1.36,10.25,4.1,"e6decc")
		box(4.45*side,30.11,-19,3.1,.75,4.6,STONE)
		for y in [6,11,16]:
			box(11.7*side,y,-3,.55,1.,1.8,STONE)
	box(0,30.32,-19,27.5,.46,4.4,STONE)
	box(0,30.82,-16.38,29.,.73,.38,"e6decc")
	for j in range(-11,12):
		box(j,4.71,-1.3,.07,.22,4.61,"69727c")
	for side in [-1,1]:
		box(9.67*side,2.32,-.9,.41,4.72,2.03,"e6decc")
		box(9.67*side,.36,-.9,.62,.72,2.31,"69727c")
	box(0,5,-2,20,0.55,6,"e6decc")
	box(0,5.32,-2,20.3,0.16,6.2,"4a535c")
	for i in range(-8,9,2): box(i,2.4,-2.8,0.12,4.8,0.3,"e6decc")
	sign3("逸 夫 图 书 馆",0,14,-3.18,2.1,GOLD)
	box(0,0.04,18,100,0.09,44,WALK)
	box(0,0.04,113,15,0.08,155,WALK)
	for j in range(40,190,5): box(0,0.082,j,15,0.006,0.05,STONE)
	for i in range(-8,9):
		box(i*5,0.089,19,0.04,0.01,41,STONE)
	for s in [-1,1]:
		for j in 12:
			tree(s*16,48+11*j,randf_range(7,10))
			if j%3==0: lamp(s*8.5,46+11*j)
		for j in 14:
			oval(s*(11+j*0.93),0.41,40,1.6,0.9,1.6,"447545",2)
			oval(s*(11+j*0.93),0.83,40,0.88,0.4,0.9,"ef6a51",2)
	sign3("I", -6,1.48,36,3.2,"ffffff")
	sign3("♥",-3.05,1.5,36,3.4,"e62d3d")
	sign3("SDUT",3.2,1.48,36,3.15,"ffffff")
	box(0,1.46,35.8,14.7,2.38,0.24,"214153")
	box(0,0.29,36,15,0.5,1.5,"ae3842",0,true)
	block(0,1.35,35.8,14.7,2.4,0.3)
	# Reflecting pools and landscaped semicircular north plaza
	oval(0,0.034,-95,208,0.08,129,STONE)
	oval(0,0.042,-95,202,0.08,124,WALK)
	oval(0,0.052,-95,193,0.08,116,WATER)
	reading_pool()
	oval(0,0.086,-80,96,0.055,78,STONE)
	oval(0,0.098,-80,92,0.06,74,WALK)
	# Ornamental radial granite paving medallion & lawn rings on the north island
	oval(0,0.128,-80,44,0.04,35,"75a45e")
	oval(0,0.145,-80,30,0.04,24,WALK)
	oval(0,0.162,-80,14,0.04,11,STONE)
	for j in range(12):
		var ra=j*TAU/12.
		box(sin(ra)*31,0.132,-80+cos(ra)*25,0.45,0.025,22,STONE,ra)
	# Central axial walkway with dark granite curbs & paver bands
	box(0,0.062,-400,15.8,0.16,742,WALK)
	for s in [-1,1]:
		box(s*7.85,0.135,-400,0.42,0.18,742,STONE)
		for j in range(-150,-640,-14):
			box(s*6.2,0.146,j,0.45,0.02,13,STONE)
	for j in range(-150,-640,-18):
		box(0,0.146,j,15.0,0.015,0.35,STONE)
	# Ornamental lotus pads along the reflecting pool curve
	for j in range(28):
		var a=lerpf(-PI*.88,PI*.88,j/27.)
		if abs(sin(a))>.22:
			oval(sin(a)*82,0.105,cos(a)*48-95,2.4,0.03,2.0,"4b7a42",3)
			if j%3==0: oval(sin(a)*82+0.3,0.14,cos(a)*48-95,0.55,0.18,0.55,"f2b6c2",2)
	for s in [-1,1]:
		for j in 36:
			var a=j*TAU/36
			oval(sin(a)*99.5,0.46,cos(a)*60.5-95,0.85,0.78,0.85,STONE,3)
			if j%4==0:
				oval(sin(a)*99.5,0.92,cos(a)*60.5-95,0.42,0.18,0.42,"fff2bf",2)
		for i in range(170,636,10):
			if abs(i-410)<18 or abs(i-245)<10 or abs(i-174)<9: continue
			tree(s*14,-i,randf_range(7,11))
			if i%40==0: lamp(s*8.2,-i)
		north_faculties(s)
		lab_complex(s)
	oval(0,0.045,-665,136,0.1,112,WALK)
	oval(0,0.06,-665,138,0.06,114,STONE)
	oval(0,0.08,-665,80,0.14,71,"75a45e")
	oval(0,0.13,-665,57,0.08,50,STONE)
	oval(0,8,-764,154,16,89,GLASS)
	block(0,8,-764,130,16,70)
	for i in 64:
		var a=i*TAU/64
		if cos(a)<.78:box(sin(a)*77,8,-764+cos(a)*45,1.32,16,2,WALL,a)
	oval(0,16,-764,159,1.6,94,WALL)
	oval(0,16.9,-764,161,0.35,96,"4a535c")

# Stone infill panels project past the window plane on all four elevations.
func hongyuan_wing(x,s,c):
	for inner in [false,true]:
		var w=18. if inner else 34.5
		var d=40. if inner else 33.
		var floors=8 if inner else 7
		var h=28.3 if inner else 26.75
		var cx=x+s*(18. if inner else 44.25)
		var bays=4 if inner else 8
		var step=w/bays
		box(cx,h*.5,26,w,h,d,c,0,true)
		box(cx,h+.11,26,w+.45,.27,d+.5,"975949")
		box(cx,h+.27,26,w-.62,.14,d-.65,"4a535c")
		for dir in [-1,1]:
			var z=26+dir*d*.5
			box(cx,.56,z,w,1.12,.43,"69727c")
			for j in bays:
				var xx=cx+(j+.5-bays*.5)*step
				for f in floors:
					var y=(f+.5)*h/floors+.13
					box(xx,y,z,3.06,1.96,.16,"284051")
					box(xx,y-.99,z+.17*dir,3.19,.11,.43,"975949")
					box(xx,y+.99,z+.16*dir,3.27,.19,.44,c)
					box(xx,y,z+.11*dir,.088,1.95,.11,INK)
					box(xx,y+.46,z+.11*dir,3.09,.084,.13,INK)
			for j in range(0,bays+1,2):
				box(cx+(j-bays*.5)*step,h*.5,z,.27,h,.58,c)
		for side in [-1,1]:
			if not inner and side!=s:continue
			var edge=cx+side*w*.5
			for j in (2 if inner else 4):
				var z=16.+6.62*j
				for f in floors:
					var y=(f+.5)*h/floors+.13
					box(edge,y,z,.16,1.85,2.32,"284051")
					box(edge+.14*side,y-.96,z,.49,.11,2.46,c)

func south():
	var x=710
	var pink="ca9180"
	var hstone="c38f86"
	box(x,0.03,200,34,0.07,332,ROAD)
	box(x,0.056,195,8.6,0.04,197,WALK)
	box(x,0.04,88,172,0.08,92,WALK)
	box(x,0.068,88,166,0.04,86,STONE)
	box(x,0.082,88,154,0.03,76,WALK)
	for s in [-1,1]:
		var p=x+s*26
		box(p,10,310,6.5,20,7,"ab6e5b",0,true)
		for y in [1,13,16,19,20]:
			box(p,y,310,7.6,0.58,8,"764d45")
		for j in [11,19]:
			oval(x+s*j,7,310,2,14,2,pink)
			block(x+s*j,7,310,2,14,2)
			oval(x+s*j,13.7,310,2.6,0.64,2.6,"824f3e")
		for j in range(135,300,10):
			tree(x+s*23,j,randf_range(7,11))
			if j%30==15: lamp(x+s*18,j)
			for k in [106,118,132]:
				tree(x+s*k+randf_range(-3,3),j,randf_range(7,12))
		box(x+s*119,1,310,176,2,1,STONE,0,true)
		for j in range(36,206,9):
			box(x+s*j,1.35,310,1.4,2.7,1.4,pink)
			box(x+s*j,2.74,310,1.63,.19,1.63,STONE)
			if j>44:
				oval(x+s*j,.79,307,9.9,1.82,3.7,"476636",2)
				grove.plant(x+s*j,303,7.3+sin(j)*1.8,j%7)
		hongyuan_wing(x,s,hstone)
		for i in range(7): box(x+s*(i+1)*2,0.083,327,1.1,0.02,5,"f8f1dc")
		for j in range(5):
			oval(x+s*6,0.54,301+4*j,0.34,1.04,0.34,"343b43",3)
			oval(x+s*6,0.8,301+4*j,0.35,0.2,0.35,GOLD,3)
	# A shallow concave lintel towards the south, its outer ends resting on the piers.
	for i in range(-11,12):
		var u=i*2.
		var arc=308.55+u*u*.0046
		var angle=-atan(.0092*u)
		box(x+u,15.4,arc,2.09,3.4,4.65,"b67a64",angle)
		for y in [13.72,17.12]:
			box(x+u,y,arc,2.12,.36,5.14,"975949",angle)
		for y in [14.06,16.79]:
			box(x+u,y,arc,2.1,.16,4.92,"dfb598",angle)
		box(x+u,15.4,arc+2.34,.038,2.6,.055,"975949",angle)
	for i in 6:
		var u=(i-2.5)*5.2
		var letter=sign3("山东理工大学"[i],x+u,15.4,311.09+u*u*.0046,2.18,"ffde83")
		letter.rotation.y=-atan(.0092*u)
		letter.outline_size=5
		letter.outline_modulate=Color("663c2e")
		letter.visibility_range_end=280.
	for side in [-1,1]:
		var tx=x+side*22.67
		box(tx,7.12,310,.3,11,5.8,GLASS)
		for y in range(2,13,2):box(tx, y,310,.53,.15,6.,DARK)
		box(x+26*side,7.23,313.91,3.3,10.45,.24,"ce9a85")
		for y in range(3,13,2):box(x+26*side,y,314.04,3.31,.056,.06,"975949")
	# Upper bridge above a real opening, with the glazed gallery set well back.
	box(x,24.7,23,18.2,6.4,20,"284051",0,true)
	for z in [12.9,33.1]:
		for j in range(-8,9,2):box(x+j,24.7,z,.103,6.43,.16,INK)
		box(x,24.7,z,18.22,.17,.16,INK)
	for y in [21.2,28.2]:box(x,y,23,18.4,.61,20.8,hstone)
	box(x,34.36,26,50,12.4,39,hstone,0,true)
	for face in [-1,1]:
		var z=26+face*19.5
		for j in range(-5,6):
			var xx=x+j*4.24
			box(xx,30.5,z,3.25,1.79,.14,"284051")
			box(xx,36.,z,3.22,5.71,.15,"284051")
			box(xx,36.,z+face*.13,3.35,.16,.22,"975949")
			for k in [-1,1]:
				box(xx+k*1.62,36.,z+face*.13,.19,5.89,.41,hstone)
				box(xx+k*.55,36.,z+face*.1,.076,5.71,.12,INK)
		box(x,40.45,z,50.11,.39,.78,"975949")
	# Recessed roof terrace, open colonnade and continuous coping.
	box(x,40.62,26,49.8,.26,38.7,"4a535c")
	box(x,42.,24.,38,2.7,22.5,"284051")
	for j in range(-5,6):
		for z in [10.,41.]:
			box(x+4.2*j,42.,z,.63,3.05,.84,hstone)
	box(x,44.03,26,43.7,2.12,32.9,hstone)
	box(x,45.16,26,43.95,.21,33.2,"975949")
	box(x,45.29,26,42.75,.14,32.,"4a535c")
	for side in [-1,1]:
		box(x+side*9.65,14.25,46.26,1.9,28.5,2.1,hstone)
		for y in range(6,28,4):
			box(x+side*9.65,y,47.35,1.95,.048,.11,"975949")
	box(x,28.31,46.12,21.23,1.1,2.51,hstone)
	box(x,8.09,25.,18.2,3.8,39.,hstone,0,true)
	box(x,10.05,25.,18.38,.19,39.4,"69727c")

	oval(x,1.6,143,17,4.3,5,"54545a",2)
	block(x,1.6,143,15,3,4)
	sign3("山东理工大学",x,1.7,145.55,1.65,GOLD)
	for i in range(50):
		oval(x+randf_range(-9,9),0.32,randf_range(145,147),1.44,0.52,1.32,["455c33","5c7337"].pick_random(),2)
	hall("1 号实验楼",254,141,56,18,4)
	building(274,184,16,68,4)
	building(254,225,56,18,4)

# Approximate a 400 m track with two 84.39 m straights and a 36.5 m inner kerb.
const HALF_STRAIGHT = 42.195
const TRACK_RADIUS = 36.5
const TRACK_LANE = 1.22

func track(x,z,r,y,c):
	for s in [-1,1]: oval(x,y,z+HALF_STRAIGHT*s,r*2,.02,r*2,c)
	box(x,y,z,2*r,.02,HALF_STRAIGHT*2,c)

func track_stripe(x,z,r):
	# Banded paint instead of stacking a whole filled disc per lane.
	var step=PI/36.
	for s in [-1,1]:
		box(x+r*s,.092,z,.098,.012,HALF_STRAIGHT*2,"ffffff")
		for j in 36:
			var a=(j+.5)*step
			box(x+cos(a)*r,.092,z+s*(HALF_STRAIGHT+sin(a)*r),.098,.012,2.*r*tan(step*.5)+.015,"ffffff",-s*a)

func field(dx,dz):
	var x=dx+370
	var z=dz-260
	box(x,.02,z,152,.05,219,"559589")
	track(x,z,47.4,.056,"bf5e47")
	for i in 9: track_stripe(x,z,TRACK_RADIUS+i*TRACK_LANE)
	track(x,z,TRACK_RADIUS-.1,.104,"529454")
	# Straight sprint extension and finish.
	for s in [-1,1]:
		box(x-41.38,.072,z+s*52.4,10.32,.01,20.45,"bf5e47")
		for i in 9:
			box(x-TRACK_RADIUS-i*TRACK_LANE,.094,z+s*52.4,.098,.01,20.45,"ffffff")
		box(x-41.38,.1,z+s*50.,9.8,.009,.13,"ffffff")
	for i in 10:
		box(x,.129,z-47.25+i*10.5,68,.01,10.5,["68ab5b","5b9e56"][i%2])
	for s in [-1,1]:
		box(x+s*34,.14,z,.2,.02,105,"ffffff")
		box(x,.14,z+s*52.5,68,.02,.2,"ffffff")
		box(x,.14,z+s*36,40.32,.02,.2,"ffffff")
		box(x,.14,z+s*47,18.32,.02,.2,"ffffff")
		for q in [-1,1]:
			box(x+q*20.16,.14,z+s*44.25,.2,.02,16.5,"ffffff")
			box(x+q*9.16,.14,z+s*49.75,.2,.02,5.5,"ffffff")
			box(x+q*3.66,1.27,z+s*52.5,.16,2.44,.16,"ffffff")
			rod(Vector3(x+q*3.66,2.5,z+s*52.5),Vector3(x+q*3.66,.16,z+s*54.4),.09,"ffffff")
		box(x,2.5,z+s*52.5,7.48,.16,.16,"ffffff")
		oval(x,.144,z+s*41.5,.45,.014,.45,"ffffff")
	oval(x,.144,z,18.3,.01,18.3,"ffffff")
	oval(x,.157,z,17.55,.01,17.55,"599752")
	box(x,.171,z,68,.01,.2,"ffffff")
	if dx==0 and dz==0:
		second_stadium()
		return
	for i in 10:
		box(dx+306-i*1.4,.45*i,z,1.5,.9,104,"e3cdb7")
	block(dx+300,2,z,14,5,104)
	box(dx+300,12,z,22,.7,110,WALL)
	for i in 9: box(dx+294,6,z-48+i*12,.8,12,.8,STONE)

func second_stadium():
	# West stand, open raked seating and the twin pylons over the central rostrum.
	var red="a8353e"
	var blue="456b91"
	box(301,1.52,-260,20,3.04,132,WALL,0,true)
	box(301,3.1,-260,21,.32,133,STONE)
	for j in range(-10,11):
		var z=-260+j*6.
		box(311.1,1.43,z,.3,2.86,2.5,GLASS)
		box(311.27,1.45,z,.08,2.89,.11,WALL)
		box(291.,1.63,z,.32,1.25,4.35,GLASS)
	for s in [-1,1]:
		for i in 14:
			var x=308-i*1.18
			var top=3.55+i*.45
			box(x,(top+3.)*.5,-260+s*40.5,1.2,top-3.,51,"e3cdb7")
			for bay in 4:
				var z=-260+s*(21.4+bay*12.6)
				box(x,top+.16,z,.65,.3,10.6,red if (i+bay)%5 else CREAM)
				box(x-.27,top+.41,z,.13,.36,10.6,red)
		box(292,9.2,-260+s*40.5,.38,1.85,51,WALL)
		box(293,11,-260+s*10,4.6,22,4.9,blue)
		box(295.34,19.15,-260+s*10,.15,1.85,2.05,red)
		rod(Vector3(295,18.1,-260+s*10),Vector3(311,14.4,-260+s*10),.18,STONE)
		box(300,7.78,-260+s*13.5,7,9.7,.53,WALL)
		# Stairs connect the judge's gallery visually to the front apron.
		for k in 15:
			box(313.,.11*(15-k),-260+s*(14.+k*.42),2.8,.22*(15-k),.43,STONE)
		block(313,1.48,-260+s*16.94,2.8,2.96,6.3)
		rod(Vector3(314.28,4.2,-260+s*13.8),Vector3(314.28,1.,-260+s*20.1),.1,IRON)
	box(312,3.13,-260,5,.31,28,WALL)
	for j in range(-32,33):
		var x=314.3 if abs(j)<7 else 311.4
		box(x,3.77,-260+j*2.,.08,1.04,.08,IRON)
		box(x,4.25,-260+j*2.,.11,.11,2.03,IRON)
	box(302.3,8.26,-260,2.35,9.97,27.3,red)
	box(303.56,8.3,-260,.24,7.5,23.55,"c1bcb2")
	box(303.73,8.3,-260,.16,1.77,23.55,red)
	var title=sign3("山 东 理 工 大 学    ·    第 二 体 育 场",303.84,8.3,-260,1.04,"fff2bf")
	title.rotation.y=PI/2
	box(304,14.07,-260,21,.55,35,WALL)
	for j in range(-4,5):
		var z=-260+j*4.1
		box(304,12.85,z,20,.19,.19,IRON)
		for k in 10:
			rod(Vector3(294+2*k,12.85+(k%2)*1.,z),Vector3(296+2*k,13.85-(k%2)*1.,z),.14,IRON)
	# Paired long jump runways and sand pits to the east of the oval.
	for s in [-1,1]:
		var x=426+s*2.5
		box(x,.061,-260,1.62,.024,66,WALL)
		box(x,.082,-260,1.4,.016,65.8,"bf5e47")
		box(x,.102,-260+s*30.,1.45,.015,.28,WALL)
		box(x,.074,-260+s*37.5,3.6,.03,9.5,STONE)
		box(x,.095,-260+s*37.5,3.17,.027,9.1,"e5ca90")
		for j in 9:
			var xx=307+j*16
			if abs(xx-370)<10: continue
			grove.plant(xx,-260+s*113,10.7+cos(j),[0,5,1][j%3])
	# Break the eastern rail at the access paths between the basketball courts.
	for z in [-346,-300,-260,-220,-176]:
		var span=28. if z in [-346,-176] else 32.
		for j in 5:
			oval(445,1.12,z+span*(j/4.-.5),.19,2.24,.19,IRON,3)
		for y in [.26,1.91]: box(445,y,z,.13,.12,span,IRON)
		block(445,1,z,.18,2,span)

func sports():
	field(0,0)
	field(-985,-587)
	for i in 6:
		var z=-352+i*36
		box(462,0.046,z,23,0.07,34,"497a9a")
		box(462,0.086,z,16,0.02,28,"faf6df")
		box(462,0.1,z,15.6,0.02,27.6,"51899d")
		oval(462,0.12,z,4,0.03,4,"c4654c")
		box(462,0.14,z,16,0.02,0.17,WALL)
	for v in [[489,-550,88,60],[507,-511,33,36],[558,-531,54,67],[578,-489,38,35],
		[586,-580,41,49],[539,-594,38,23],[418,-566,53,30],
		[378,-574,42,19],[343,-582,32,13],[311,-589,32,11],[284,-596,23,7]]:
		water_zones.append(v)
		oval(v[0],0.03,v[1],v[2]*2+12,0.05,v[3]*2+12,WALK)
		oval(v[0],0.07,v[1],v[2]*2,0.04,v[3]*2,WATER)
	var bank_index=0
	for j in range(98):
		var a=TAU*j/98
		var x=493+cos(a)*171
		var z=-560+sin(a)*121
		if abs(x-506)<8 or absf(z+557)<5: continue
		# The west arm of the lake extends beyond the original oval tree belt.
		if wet(Vector3(x,0,z)):
			x=274.+bank_index*9.
			z=-609.-sin(bank_index*.7)*3.
			bank_index+=1
		tree(x,z,randf_range(6,11))
	# The old wave markers used three draws each. Retain the random sequence
	# used by buildings and trees generated later in the same scene.
	for i in 450:randf()
	box(506,0.11,-444,9,0.2,70,"ab7850")
	for i in 15:
		for s in [-1,1]: oval(506+s*4.4,0.59,-414-i*4,0.31,1.2,0.31,"795743",3)
	

func campus():
	box(315,-0.52,-240,3400,1.04,3100,"75a45e",0,true)
	for z in [-1120,365]: block(275,10,z,2050,26,1)
	for x in [-729,1280]: block(x,10,-378,1,26,1590)
	
	avenue(148,-112,726,false)
	avenue(525,-410,1480,false)
	avenue(210,96,850,false)
	avenue(187,-210,1132,true)
	avenue(-167,-221,1154,true)
	avenue(503,-31,744,true)
	avenue(1248,-68,836,true)
	
	for s in [-1,1]:
		box(s*90,0.045,24,97,0.055,10,WALK)
		box(s*129,0.044,-40,10,0.057,180,WALK)
		box(s*145,0.044,-109,48,0.058,9,WALK)
		for j in range(17):
			tree(s*137,55-9*j,randf_range(7,10))
		for j in range(11):
			tree(s*(32+9*j),48,randf_range(5,8))
	box(371,0.04,-131,337,0.05,9,WALK)
	box(370,0.041,-143,10,0.05,29,WALK)
	box(324,0.042,-392,243,0.05,10,WALK)
	box(238,0.042,-251,9,0.05,286,WALK)
	for z in [-398,-141]:
		for j in range(248,491,10):
			if abs(j-370)>10: tree(j,z,randf_range(6,10))
	for z in [188,289]:
		box(394,0.04,z,212,0.05,8,WALK)
	for x in [232]:
		box(x,0.04,-584,8,0.05,330,WALK)
	for i in 1380:
		var x=randf_range(-215,903)
		var z=randf_range(-810,350)
		if (abs(x)>84 and abs(x)<125 and z>185) or (x>221 and x<660 and z< -699 and (x<280 or x>580 or z< -897 and x>340)) or (x>220 and x<286 and z> -64 and z<65) or (x< -190 and abs(z+410)>18 and abs(z+112)>18 and abs(z-96)>18) or (x>207 and x<280 and z< -165 and z> -375 and abs(x-238)>7) or (x>535 and x<575 and z> -23 and z< -3 and abs(x-710)>18):
			tree(x,z,randf_range(6,13))
	library()
	south()
	sports()
	west()
	south_details()
	classrooms()
	grounds()
	landscape()
	rooms()
	forecourt()
	scenic_details()
	district_upgrade()
	east_blocks()
	reading_garden()
	public_spaces()
	lakeside.build(self)
	amenities()
	flush()
	belt.build(self)
	grove.bake(self)
	meadow.build(self)
	festival.index.clear()


# Ambient characters animate their nodes, never the prototype material.
var life_meshes={}
func ball(parent,pos,sz,c):
	var mi=MeshInstance3D.new()
	if not life_meshes.has(c):
		var m=SphereMesh.new()
		m.radial_segments=24
		m.rings=12
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		m.material=mat
		life_meshes[c]=m
	mi.mesh=life_meshes[c]
	parent.add_child(mi)
	mi.position=pos
	mi.scale=sz
	return mi

func mascot():
	add_child(player)
	var body=CollisionShape3D.new()
	var shape=CapsuleShape3D.new()
	shape.height=1.8
	shape.radius=0.43
	body.shape=shape
	player.add_child(body)
	body.position.y=0.91
	player.add_child(naiwa)
	player.add_child(atri)

var guardian=preload("res://guardian.gd").new()
var festival=preload("res://festival.gd").new()
var shop=preload("res://shop.gd").new()
func _exit_tree():
	deck.save()
	shop.save()

var terrace=preload("res://terrace.gd").new()
var passage=preload("res://gallery/pavilion.gd").new()

func _ready():
	get_window().title="稷下漫步    V2.1  ·  亚托莉与光影校园"
	surface=preload("res://finish.gdshader")
	seed(513)
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	add_child(solids)
	grove.owner_game=self
	campus()
	mascot()
	add_child(cam)
	cam.far=3100
	cam.fov=68
	setup_sky()
	setup_life()
	setup_audio()
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(hud)
	var args=OS.get_cmdline_user_args()
	if args.size()>0 and args[0]=="preview": test="preview"
	qa=test!=""
	if not qa and OS.has_feature("template"):
		record_path=OS.get_executable_path().get_base_dir()+"/Travel.cfg"
		load_book()
	shop.setup(self)
	festival.setup(self)
	player.add_child(guardian)
	guardian.setup(self)
	warp(9)
	naiwa.gesture(KEY_Z,yaw)
	zoom=4.46
	pitch=.054
	deck.setup(self)
	add_child(passage)
	add_child(terrace)
	terrace.quality(reduced)
	passage.quality(reduced)
	if not qa:
		select_role(deck.preferred_role)
		message("F1  角色选择     ·     ~  快速换人     ·     F6  折叠状态栏")

func select_role(next:int):
	if next==role or next<0 or next>=ROLE_NAMES.size():return
	guardian.remember_ground()
	if riding:mount(false)
	if seated:stand()
	naiwa.end_form(self)
	naiwa.cancel()
	naiwa.reset_attack()
	for limb in naiwa.view_limbs:limb.hide()
	festival.clear()
	shop.reset()
	guardian.reset_motion()
	player.velocity=Vector3.ZERO
	carried.hide()
	tray_time=0.
	role=next
	guardian.active=role==Role.HERO
	if not guardian.active and wet(player.position):
		player.position=guardian.dry_spot+Vector3.UP*.14 if guardian.dry_valid else SPAWNS[9]+Vector3.UP*.35
	naiwa.position=Vector3.ZERO
	naiwa.rotation.y=yaw
	naiwa.animator.active=role==Role.FROG and not deck.opened
	guardian.front=guardian.active and not first_person and indoor=="" and player.is_on_floor()
	guardian.facing=yaw+(PI if guardian.front else 0.)
	if role==Role.ATRI:atri.load_model()
	atri.reset(yaw,role==Role.ATRI and not first_person and indoor=="")
	var actor=[naiwa,guardian,atri][role]
	if carried.get_parent()!=actor:carried.reparent(actor,false)
	carried.position=Vector3(0,1.047,-.382) if role==Role.ATRI else Vector3(0,.96,-.72)
	carried.scale=Vector3(.4,.39,.41) if role==Role.ATRI else Vector3(.76,.78,.69)
	festival.pack.scale=Vector3.ONE*(.67 if role==Role.ATRI else 1.)
	festival.pack.position.y=.18 if role==Role.ATRI else 0.
	if rotor.size()==3:
		rotor[2].scale=Vector3(1.04,.74,.74) if role==Role.ATRI else Vector3(1.35,1.,1.)
		rotor[2].position.y=.545 if role==Role.ATRI else .679
	first_view_visible(not first_person)
	if indoor=="":
		cam.fov=66.
		zoom=[4.46,3.42,2.34][role]
		pitch=.037 if role==Role.ATRI else .08
	message(["奶蛙    ·    退格键 超级奶蛙    左键 拳脚","祖国人    ·    退格键 极限模式    X 飞行    左键 镭射","亚托莉    ·    U 挥手    I 鞠躬    X 转圈    Z 正面"][role])
	if not qa:deck.save()

func warp(i):
	reset_modes()
	zoom=7.5
	guiding=false
	notice_timer=0
	reached=false
	if test=="": Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	player.position=SPAWNS[i]+Vector3.UP*0.35
	player.velocity=Vector3.ZERO
	yaw=PI if i in [10,13] else 0.0
	naiwa.rotation.y=yaw
	guardian.facing=yaw
	if role==Role.ATRI:atri.reset(yaw)
	guardian.dry_spot=player.position
	guardian.dry_valid=true
	pitch=-0.034 if i in [1,9,12,13] else (0.069 if i==10 else 0.125)
	overview=false
	place=i

func _input(e):
	if test!="": return
	if consume_input(e): return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode>=KEY_1 and e.keycode<=KEY_9: warp(e.keycode-KEY_1)
		if e.keycode==KEY_0: warp(9)
		if e.keycode==KEY_J: warp(12)
		if e.keycode==KEY_K: warp(13)
		if e.keycode==KEY_F: warp(10)
		if e.keycode==KEY_T: switch_time()
		if e.keycode==KEY_N and not overview:
			clean=false
			begin_walk()
			if guiding: pitch=maxf(pitch,0.285)
		if e.keycode==KEY_H: clean=not clean
		if e.keycode==KEY_M:
			overview=not overview
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if overview else Input.MOUSE_MODE_CAPTURED
		if e.keycode==KEY_R: warp(place)
		if e.keycode==KEY_F11:fullscreen()
		if e.keycode==KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if overview:
				for i in targets:
					if targets[i].has_point(e.position):
						warp(i)
						break
				return
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:
			if role==Role.ATRI and festival.gear not in [2,3]:
				zoom=maxf(1.53,zoom-(.42 if zoom<=4. else 1.))
			else:zoom=max(3.0,zoom-1)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			var inc=.42 if role==Role.ATRI and zoom<3.7 and festival.gear not in [2,3] else 1.
			zoom=minf(28.0,zoom+inc)
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not overview:
		yaw-=e.relative.x*(.00084 if festival.scoped else .003)*[.65,1.,1.45][deck.sensitivity]
		pitch=clamp(pitch+e.relative.y*(.00084 if festival.scoped else .003)*[.65,1.,1.45][deck.sensitivity],-1.36 if first_person else -1.22,1.42 if first_person else 1.25)

func wet(p):
	if lakeside.dry(Vector2(p.x,p.z)):return false
	if absf(p.x-403.)<2.77 and absf(p.z+570.)<62.:return false
	if absf(p.x-710.)<2.2 and absf(p.z+80.)<24.:return false
	if abs(p.x)>7.45 and Vector2(p.x/96.5,(p.z+95)/58).length()<1 and Vector2(p.x/46,(p.z+80)/37).length()>1:
		return Vector2(p.x,p.z+146.).length()<89.
	if abs(p.x-506)<4.45 and p.z> -479: return false
	for v in water_zones:
		if Vector2((p.x-v[0])/v[2],(p.z-v[1])/v[3]).length()<1: return true
	return false

func _physics_process(dt):
	if overview or manual or seated or photomode or (qa and shot_idx==22): return
	var axis=Vector3.ZERO
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		axis=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP,yaw)
	var fast=Input.is_key_pressed(KEY_SHIFT)
	if festival.gear in [2,3]:
		festival.drive(axis,dt,fast)
		return
	if guardian.active and guardian.flying:
		guardian.physics(dt,axis,fast)
		return
	var sprint=fast and guardian.active and guardian.available() and not festival.jet and not guiding
	var speed=guardian.sprint_speed() if sprint else (14.0 if fast else 5.8)
	if riding: speed=24.0 if fast else 12.0
	if not riding and indoor=="":
		if shop.boost>0.:speed*=1.5
		if naiwa.titan:speed=54. if fast else 28.
		elif shop.factor>1.:speed*=1.2
	if indoor!="": speed=4.2 if fast else 2.75
	player.velocity.x=axis.x*speed
	player.velocity.z=axis.z*speed
	player.velocity.y-=22.*dt
	shop.drive(axis,dt)
	if shop.move<0 and not riding and Input.is_key_pressed(KEY_SPACE) and player.is_on_floor(): player.velocity.y=8
	festival.thrust(dt,axis)
	var old=player.position
	if sprint and not axis.is_zero_approx():
		guardian.clear_sprint_path(axis*speed*dt)
	player.move_and_slide()
	if indoor=="" and (wet(player.position) and player.position.y<1. or player.position.x< -727 or player.position.x>1278 or player.position.z< -1118 or player.position.z>363):
		if not wet(player.position):player.position=old
		var p=player.position
		p.x=old.x
		if wet(p): p=Vector3(player.position.x,p.y,old.z)
		if wet(p): p=Vector3(old.x,p.y,old.z)
		player.position=p
	shop.after_motion(old,dt)
	if riding:
		ride_step(axis,dt,old)
		return
	if axis.length()>0.1 and shop.move<1 and naiwa.combo<0:
		naiwa.rotation.y=lerp_angle(naiwa.rotation.y,atan2(-axis.x,-axis.z),min(1.0,dt*15))

func _process(_dt):
	if deck.opened:return
	naiwa.animator.active=not shop.opened and role==Role.FROG
	if naiwa.laugh_voice.stream_paused!=shop.opened:naiwa.laugh_voice.stream_paused=shop.opened
	if shop.opened:
		ui.queue_redraw()
		if qa:preview_step()
		return
	if role==Role.FROG:naiwa.combat_step(self,_dt)
	shop.tick(_dt)
	festival.tick(_dt)
	frame_time+=_dt
	world_step(_dt)
	if role==Role.FROG:
		naiwa.perform(self,_dt)
		naiwa.eye_attack(self)
	elif role==Role.ATRI:
		atri.step(self,_dt)
	if photomode:
		photo_step(_dt)
		ui.queue_redraw()
		return
	if not overview and not manual:
		notice_timer=max(0,notice_timer-_dt)
		if guiding: follow_route()
	var pos=player.position
	var nearest=9999.0
	for i in SPAWNS.size():
		var dist=pos.distance_to(SPAWNS[i])
		if dist<nearest:
			place=i
			nearest=dist
	book_update()
	if overview:
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=max(1830.0,2500.0*ui.size.y/ui.size.x)
		cam.position=Vector3(275,1150,-375)
		cam.rotation=Vector3(-PI/2,0,0)
		cam.environment.fog_enabled=false
	else:
		cam.environment.fog_enabled=indoor==""
		cam.projection=Camera3D.PROJECTION_PERSPECTIVE
		var pivot=pos+Vector3.UP*(1.61 if riding else (.704 if seated else (1.63 if indoor!="" else 1.85)))
		if role==Role.ATRI and not first_person and not riding and not seated and festival.gear not in [2,3]:
			pivot.y=pos.y+lerpf(.88,1.42,clampf((zoom-2.3)/3.5,0.,1.))
			if zoom<2.25:pivot.y+=.19*(2.25-zoom)
		elif naiwa.facing and role==Role.FROG and not first_person:
			pivot.y=pos.y+lerpf(1.065,1.64,clampf((zoom-3.0)/4.2,0.,1.))
		elif zoom<5. and not first_person and not riding and not seated:
			pivot.y=pos.y+lerpf(1.08,1.85,(zoom-3.)/2.)
		pivot.y=pos.y+(pivot.y-pos.y)*shop.factor
		if shop.factor>1.:pivot.y=pos.y+1.1*shop.factor
		if festival.gear==3 and not first_person:pivot.y+=2.5
		if guardian.active and guardian.available() and not first_person:
			pivot.y=pos.y+(1.16 if guardian.front else (1.56 if guardian.flying else 1.63))
			if not guardian.front:
				var shoulder=Vector3.RIGHT.rotated(Vector3.UP,yaw)*.61
				if not festival.ray(pivot,pivot+shoulder):pivot+=shoulder
		var dest=pivot+Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*zoom*shop.factor
		var q=PhysicsRayQueryParameters3D.create(pivot,dest,1,[player.get_rid()])
		dest.y=maxf(0.55,dest.y)
		q.to=dest
		var hit=get_world_3d().direct_space_state.intersect_ray(q)
		if naiwa.titan:hit={}
		if hit and shop.factor>=4. and hit.position.distance_to(pivot)<shop.factor*2.25:
			for slope in [.86,1.12,1.42]:
				q.to=pivot+Vector3(0,sin(slope),cos(slope)).rotated(Vector3.UP,yaw)*3.25*shop.factor
				var candidate=get_world_3d().direct_space_state.intersect_ray(q)
				if not candidate:
					dest=q.to
					hit={}
					break
		if hit: dest=hit.position.lerp(pivot,0.08)
		cam.position=dest
		cam.look_at(pivot)
		first_view_visible(not first_person and cam.position.distance_to(pivot)>1.03*shop.factor)
		if first_person: eye_view(pos)
		festival.view()
	guardian.tick(_dt)
	ui.queue_redraw()
	if qa: preview_step()

func panel(x,y,w,h,c):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(c)
	style.set_corner_radius_all(12)
	ui.draw_style_box(style,Rect2(x,y,w,h))

func label(t,x,y,sz,col="ffffff"):
	ui.draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(col))

func district():
	if passage.is_inside_tree() and passage.sheltered(player.position):return "风途 · 旅行设计展"
	var pos=here()
	if pos.distance_to(Vector2(710,-82))<98:return "连心湖"
	for item in campus_names:
		if pos.distance_to(item[0])<item[2]:return item[1]
	if pos.distance_to(Vector2(594,-306))<82:return "杏园宾馆"
	if absf(pos.x-1140)<84 and absf(pos.y+215)<126:return "第一体育场"
	if pos.x>1200 and absf(pos.y+410)<29:return "东门"
	if pos.x< -665 and absf(pos.y+410)<29:return "西门"
	if pos.x< -230 and pos.x> -501 and pos.y< -849 and pos.y> -1046:
		var col=0 if pos.x< -415 else (1 if pos.x< -325 else 2)
		var row=0 if pos.y< -969 else (1 if pos.y< -905 else 2)
		return str(22-row*3-col)+" 号公寓"
	if pos.distance_to(Vector2(-431,-611))<42:return "公寓花园 · 休读区"
	if pos.distance_to(lakeside.ISLAND)<18:return "稷下湖 · 湖心岛"
	if lakeside.dry(pos):return "稷下湖 · 曲桥"
	if pos.distance_to(Vector2(508,-498))<76 or pos.distance_to(Vector2(435,-432))<28:return "稷下湖 · 湖畔长廊"
	if pos.distance_to(Vector2(0,-665))<55: return "大学生艺术广场"
	if abs(pos.y+410)<16: return "青年路"
	if abs(pos.y+844)<8 and pos.x< -210 and pos.x> -505: return "诚信路"
	if pos.x>305 and pos.x<570 and abs(pos.y+813)<76: return "第三体育场"
	if abs(pos.x-306)<35 and pos.y< -1020: return "北门"
	if pos.y< -160 and pos.y> -300 and pos.x>26 and pos.x<135: return "4 号教学楼"
	return SPOTS[place] if pos.distance_to(Vector2(SPAWNS[place].x,SPAWNS[place].z))<125 else "校园漫步"

func bench(x,z):
	festival.begin(Vector3(x,0.6,z),"bench")
	festival.current.seat=seat_list.size()
	remember_seat(Vector3(x,.58,z+.23),PI)
	for i in 4:
		box(x,0.52,z+i*0.15,2.7,0.1,0.125,"a36038")
	for i in 3:
		box(x,0.78+i*0.16,z,2.7,0.12,0.08,"ad6b42")
	for s in [-1,1]:
		box(x+s,0.26,z+0.24,0.12,0.52,0.44,DARK)
		box(x+s,0.73,z,0.11,0.8,0.1,DARK)
		box(x+s,.05,z+.24,.24,.082,.6,STEEL)
		box(x+s,.663,z+.44,.073,.321,.072,STEEL)
		box(x+s,.844,z+.23,.078,.058,.52,STEEL)
		for k in 3:box(x+s,.78+.16*k,z+.059,.045,.044,.028,"aeb0ac")
	block(x,0.44,z+0.2,2.7,0.88,0.5)
	festival.current=null

func board(x,z,title,subtitle):
	box(x,1.55,z,4.4,2.9,0.34,"234857",0,true)
	box(x,2.95,z,4.5,0.12,0.42,GOLD)
	box(x,0.18,z,4.8,0.36,0.63,STONE)
	sign3(title,x,1.95,z+0.19,0.51)
	sign3(subtitle,x,0.98,z+0.19,0.28,GOLD)

func garden(x,z,n):
	box(x,0.23,z,n,0.46,2,"926652",0,true)
	box(x,0.49,z,n+0.16,0.13,2.17,STONE)
	for j in int(n*2):
		var xx=x-n*0.5+j*0.5
		oval(xx,0.7,z,0.85,0.56,1.87,"487347",2)
		for k in 3:
			oval(xx+randf_range(-0.2,0.2),0.98,z+randf_range(-0.65,0.65),0.37,randf_range(0.23,0.48),0.39,["e85d53","ffd96a","f59970","fff1dc"].pick_random(),2)

func dorm(x,z):
	box(x,10.5,z,65,21,16,"d6b598",0,true)
	box(x,21,z,66,0.65,17,STONE)
	for i in 2:
		box(x,21.5+i*0.55,z,65-i*0.6,0.55,15-i*6,"445364")
	for s in [-1,1]:
		for f in 6:
			var y=f*3.45+1.92
			box(x,y,z+8*s,63,2.25,0.22,GLASS)
			box(x,y-1.22,z+8.45*s,65,0.35,1.25,WALL)
			box(x,y-0.78,z+8.98*s,65,0.63,0.13,"9d6550")
			box(x,y-0.26,z+9*s,65,0.08,0.08,DARK)
			box(x+32.52*s,y,z,0.12,2,4,GLASS)
		for j in range(-30,31,4):
			box(x+j,10.5,z+s*8.4,0.44,21,1.23,WALL)
			box(x+j+2,10.5,z+s*8.17,0.11,21,0.13,STONE)
	box(x,10.55,z+8.8,6.4,21.2,2,"a45d48")
	box(x,12,z+9.9,3.3,15,0.28,GLASS)
	box(x,1.73,z+10,4,3.4,0.24,DARK,0,true)
	for j in range(-2,3,2): box(x+j,1.7,z+10.15,0.09,3.4,0.12,WALL)
	for j in range(5):
		box(x,5.2+j*3.3,z+10,3.3,0.32,0.15,STONE)
	for s in [-1,1]:
		for j in range(3):
			box(x+11*s,4.6+j*3.4,z+9.3,1.8,0.38,0.22,["446990","e6da92","cf5844"].pick_random())
	box(x,0.04,z+13,7,0.06,9,WALK)
	box(x,3.55,z+10.68,7,0.38,3.2,WALL)

func teaching13():
	for z in [-348,-292,-236]:
		building(-285,z,120,24,5,"ead7bd")
		for s in [-1,1]:
			box(-285+s*49,10,z+12,7,20,1.9,"a45b44")
			box(-285+s*49,10,z+13,3.6,17,0.2,GLASS)
		for i in range(-337,-228,6):
			box(i,9,z+12.29,0.18,18,0.36,WALL)
	for z in [-320,-264]:
		box(-337,7,z,12,14,34,WALL,0,true)
		box(-235,7,z,12,14,34,WALL,0,true)
	box(-285,10,-223,23,20,4,"a65542",0,true)
	box(-285,9,-220.79,15,15,0.44,"284653")
	for i in range(-7,8,2): box(-285+i,9,-220.5,0.17,15,0.26,STONE)
	box(-285,2.1,-220,10,4.2,1.2,DARK,0,true)
	for i in range(-5,6,2): box(-285+i,2.1,-219.35,0.13,4.2,0.15,WALL)
	box(-285,5,-218,26,0.68,7,WALL)
	for i in [-11,-8,8,11]:
		box(-285+i,2.5,-215.6,0.65,5,0.65,STONE,0,true)
	sign3("13 号 教 学 楼",-285,18,-220.9,1.92,GOLD)
	box(-285,0.05,-194,130,0.065,60,WALK)
	for j in range(-345,-220,5): box(j,0.084,-194,0.04,0.006,60,STONE)
	for s in [-1,1]:
		garden(-285+s*23,-212,19)
		board(-285+s*15,-199,"13 号教学楼","13   /   SDUT")
		for i in 4:
			tree(-285+s*35,-204+i*10,8)
			bench(-285+s*31,-204+i*10)
			if i%2==0: lamp(-285+s*11,-202+i*10)

func west():
	avenue(-465,-410,500,false)
	avenue(-465,-112,500,false)
	avenue(-465,96,500,false)
	avenue(-513,-380,1440,true)
	avenue(-193,-947,310,true)
	box(-178,0.021,-874,11,0.05,145,ROAD)
	avenue(-349,-676,315,false)
	avenue(-350,-1073,320,false)
	avenue(-349,-502,310,false)
	avenue(-382,-245,300,true)
	box(-285,0.04,-143,16,0.04,58,WALK)
	teaching13()
	# West playing field
	for s in [-1,1]:
		for j in range(17):
			tree(-615+s*85,-950+j*13,randf_range(7,12))
			if j%3==0: lamp(-615+s*83,-948+j*13)
	for j in range(6):
		var x=-681+j*26
		box(x,0.03,-1026,24,0.06,48,"407c94")
		box(x,0.07,-1026,17,0.03,36,WALL)
		box(x,0.09,-1026,16.6,0.03,35.5,"567fa0")
		box(x,0.11,-1026,18,0.04,0.13,WALL)
	box(-615,0.04,-695,160,0.06,64,WALK)
	box(-615,0.04,-545,11,0.06,263,WALK)
	for s in [-1,1]:
		garden(-615+s*23,-716,20)
		for j in 5: bench(-615+s*(15+10*j),-681)
		for j in range(18): tree(-615+s*9,-656+j*13,randf_range(6,9))
	board(-625,-704,"第四体育场","04   /   STADIUM")
	# Student residences, dining hall and clinic
	residences()
	canteen()
	building(-271,-599,97,22,4)
	sign3("校 医 院",-271,12,-586.9,1.6)
	west_blocks()
	for j in range(0,21):
		var xx=-488+14*j
		tree(xx,-387,randf_range(7,10))
		if j%4==0: lamp(xx,-392)
	board(-213,-397,"青 年 路","←   第四体育场     西门")
	board(-502,-394,"青 年 路","第四餐厅   ↑")
	for z in [-1088,340]:
		for j in range(-710,155,14): tree(j,z,10)
	for j in range(-1091,346,14):
		if abs(j+410)>20: tree(-710,j,10)
	for s in [-1,1]:
		box(-697,4,-410+19*s,6,8,6,BRICK,0,true)
		box(-697,8,-410+19*s,7,0.55,7,WALL)
	box(-697,7,-410,4,1.5,36,BRICK)
	sign3("西 门",-697,4,-387.9,1.4,GOLD)

func south_details():
	for s in [-1,1]:
		for j in range(162,296,11):
			box(710+s*14,0.075,j,0.18,0.02,6,"f5edcf")
		for j in range(157,289,22):
			garden(710+s*21,j,4)
			bench(710+s*19,j+4)
		for j in range(20):
			box(710+s*14,0.51,301+j*1.12,0.075,1,0.075,WALL)
		for y in [0.25,0.93]: box(710+s*14,y,312,0.11,0.09,22,WALL)
		for i in [10,15,20,25,30,35]:
			box(710+s*i,0.095,108,0.05,0.012,42,STONE)
		for j in [82,109,132]:
			garden(710+s*43,j,23)
			for i in range(8):
				oval(710+s*(36+i*2.1),.41,j,2.65,.64,1.67,["b6464d","e4aa53","f4dcb8"][(i+j)%3],2)
		box(710+s*26,7,313.55,4.4,11,0.18,"9a5748")
		for y in range(3,13,2): box(710+s*26,y,313.7,4.4,0.06,0.14,"643833")
		for j in range(5):
			box(710+s*(24+j),7,313.72,0.05,10,0.11,"643833")
		box(710+s*27.5,.034,338.5,21,.061,49.,WALK)
		box(710+s*32.,.069,338,1.1,.069,48.,STONE)
		for i in range(4):
			var z=326+i*10
			grove.plant(710+s*42,z,7.9+sin(i)*1.6,[1,5,1,2][i])
			oval(710+s*42,.35,z,6.4,.9,9.7,"557745",2)
		for j in range(10):
			box(710+s*37,1,317+j*2,0.15,2,0.15,DARK)
		box(710+s*37,1.88,326,0.18,0.16,20,DARK)
	for x in [707,713,719]:
		oval(x,8,83,0.15,16,0.15,STONE,3)
		oval(x,16,83,0.32,0.32,0.32,GOLD,2)
		box(x,0.36,83,1.25,0.72,1.25,STONE)
	box(713,0.2,83,17,0.4,3,STONE,0,true)
	box(742,1.7,310,5,3.4,5,WALL,0,true)
	box(742,2.1,310,5.1,1.65,5.1,GLASS)
	box(742,3.45,310,6.1,0.38,6.1,DARK)
	for x in [740,742,744]: box(x,2.1,312.6,0.12,1.7,0.11,WALL)
	board(721,162,"鸿 远 楼","主楼  ↑     图书馆  ←")
	for i in range(-6,7): box(710+i*2,0.07,96,1.2,0.02,15,"ebe9d7")
	for j in range(55,668,24):
		if abs(j-187)>19 and abs(j-503)>19 and abs(j-370)>12:
			tree(j,78,randf_range(8,12))
			tree(j,114,randf_range(8,12))
			bench(j,81)
	for s in [-1,1]:
		for i in range(6):
			bench(s*11,52+i*12)
			garden(s*13,49+i*12,4)
	for s in [-1,1]:
		bench(506+8*s,-423)
	for j in 140:
		var a=randf_range(0.3,2.7)
		var x=500+cos(a)*randf_range(100,115)
		var z=-556+sin(a)*randf_range(68,78)
		if abs(x-506)>6:
			oval(x,0.16,z,1.7,0.14,1.25,"629855",3)
			if j%4==0: oval(x,0.37,z,0.42,0.4,0.42,"f49496",2)




# V0.3 / West residences and teaching buildings. Metres in a local XZ plane.
const TEAL="155255"
const CREAM="f8edcf"
const TILE="a65542"
const ROOF="394c60"
const PANE="2e5162"

func rod(a,b,width,col):
	var vy=(b-a).normalized()
	var vx=vy.cross(Vector3.BACK)
	if vx.length()<0.01: vx=vy.cross(Vector3.RIGHT)
	vx=vx.normalized()
	var id=col+"0"
	if not batches.has(id): batches[id]=[]
	var tr=Transform3D(Basis(vx*width,b-a,vx.cross(vy)*width),(a+b)*0.5)
	batches[id].append(tr)
	if festival.current!=null:festival.index[tr]=festival.current

func letters(t,x,y,z,sz,c,face=1):
	var l=sign3(t,x,y,z,sz,c)
	if face<0: l.rotation.y=PI
	l.visibility_range_end=145
	l.outline_size=4

func bike(x,z,col):
	festival.begin(Vector3(x,0.55,z),"bike")
	var p=Vector3(x,0.08,z)
	for i in [-1,1]:
		var center=p+Vector3(0.58*i,0.34,0)
		part(center,Vector3(0.68,0.68,0.68),DARK,0,4)
		for j in 4:
			var v=Vector3(cos(j*PI/4),sin(j*PI/4),0)*0.32
			rod(center-v,center+v,0.011,STONE)
	var a=p+Vector3(-0.58,0.34,0)
	var b=p+Vector3(-0.15,0.85,0)
	var c=p+Vector3(0.02,0.31,0)
	var d=p+Vector3(0.39,0.83,0)
	rod(a,b,0.043,col)
	rod(a,c,0.042,col)
	rod(b,c,0.066,col)
	rod(c,d,0.073,col)
	rod(b,d,0.052,col)
	rod(p+Vector3(0.58,0.34,0),p+Vector3(0.34,1,0),0.049,col)
	box(x-0.16,0.98,z,0.34,0.092,0.16,DARK)
	box(x+0.34,1.08,z,0.07,0.06,0.55,DARK)
	box(x+0.58,0.96,z,0.29,0.19,0.35,ROOF)
	festival.current=null

func rack(x,z):
	for i in 6:
		var zz=z-2.75+i*1.1
		bike(x+randf_range(-0.12,0.12),zz,["2f858c","d7543c","da9b2b","34546a","abb28a"].pick_random())
		box(x,0.09,zz-0.46,2.45,0.018,0.05,CREAM)
	block(x,0.54,z,1.87,1.15,6.32)
	for s in [-1,1]:
		box(x-1.1,1.36,z+3.21*s,0.1,2.72,0.1,DARK)
		rod(Vector3(x-1.1,2.05,z+3.21*s),Vector3(x+0.49,2.68,z+3.21*s),0.087,DARK)
	box(x,2.68,z,2.98,0.11,7.12,"427073")
	for j in range(-3,4): box(x,2.75,z+j,3,0.06,0.05,CREAM)

func info_case(x,z,t):
	for s in [-1,1]: box(x+s*1.7,1.28,z,0.14,2.56,0.14,DARK)
	box(x,1.78,z,4,1.87,0.14,TEAL)
	box(x,2.77,z,4.4,0.14,0.79,ROOF)
	letters(t,x,2.36,z+0.08,0.27,CREAM)
	for j in 5:
		var xx=x-1.44+j*0.72
		box(xx,1.6,z+0.08,0.61,0.91,0.05,CREAM)
		box(xx,1.86,z+0.11,0.5,0.19,0.031,["69938e","e3ad50","b45137"][j%3])
		for i in 4: box(xx,1.65-i*0.11,z+0.11,0.39,0.034,0.02,STONE)
	block(x,1.32,z,3.8,2.64,0.24)

func residences():
	# West to east, north to south. Numbers read from the close satellite view.
	var xs=[-460,-371,-278]
	for row in 3:
		var z=-1008+64*row
		box(-361,0.039,z+31,295,0.064,11,WALK)
		for col in 3:
			var x=xs[col]
			var number=22-row*3-col
			dorm(x,z)
			box(x,0.045,z+18,66,0.07,15,WALK)
			box(x,0.042,z+24,10,0.07,13,WALK)
			box(x,4.19,z+12.15,9.4,1.28,0.4,TEAL)
			box(x,4.84,z+12.17,9.5,0.09,0.43,GOLD)
			letters(str(number)+" 号 学 生 公 寓",x,4.2,z+12.39,0.79,CREAM)
			box(x,16.5,z+10.13,5.4,5.37,0.52,TEAL)
			box(x,13.91,z+10.42,5.4,0.22,0.1,GOLD)
			letters(str(number),x,16.67,z+10.45,4.05,CREAM)
			for side in [-1,1]:
				box(x+side*3.15,1.85,z+11.8,0.28,3.7,0.4,STONE,0,true)
				box(x+side*1.1,1.44,z+10.25,0.07,0.82,0.1,GOLD)
				box(x+side*22,0.08,z+24,30,0.11,5.9,"87a255")
				tree(x+side*12,z+24,8.7)
				tree(x+side*26,z+23,10)
				garden(x+side*18,z+22,8)
				bench(x+side*14,z+26)
				lamp(x+side*7,z+24)
				for f in range(1,6):
					for j in [6,14,22,30]:
						var xx=x+side*j
						var y=3.45*f+1.82
						condenser(xx,y,z+9.12,1)
						if (j+f+number)%3==0:
							box(xx+1.45,y+0.01,z+8.28,1.62,2.06,0.1,["7b9ea5","64808c","94a9a0"].pick_random())
			if row==0 or col==1:
				rack(x+22,z+16)
				info_case(x-9,z+14,"公 寓 公 告 栏")
			for j in range(-29,32,4):
				box(x+j,21.6,z,0.13,0.14,15,"536379")
	for x in [-415,-325,-225]:
		box(x,0.04,-874,10,0.066,376,WALK)
	for z in [-976,-912,-848]:
		for x in [-415,-325]:
			for i in range(-4,5): box(x+i,0.082,z,0.42,0.012,5.1,CREAM)
	box(-351,0.043,-844,313,0.07,13,ROAD)
	box(-351,0.05,-835,313,0.07,5,WALK)
	for j in range(22): box(-505+j*14,0.087,-844,6,0.015,0.12,CREAM)
	for xx in [-493,-237]:
		board(xx,-849,"诚 信 路","文明路   ←        →   励志路")
	# Each residence row has two through lanes to the canteen.
	for j in range(5):
		for x in [-487,-254]: tree(x,-832+j*12,8)
	box(-375,0.05,-826,70,0.08,27,WALK)
	for i in range(-4,5): box(-375+i,0.106,-844,0.46,0.015,11,CREAM)
	for s in [-1,1]: box(-375+s*11,0.052,-832,24,0.06,7,WALK)

func canteen():
	# Chamfered perimeter around a skylight. The north and south portals connect.
	var x=-375
	var z=-777
	box(x,0.056,z,143,0.09,89,WALK)
	box(x,0.045,-712,119,0.072,72,WALK)
	for s in [-1,1]:
		box(x+s*44,6.5,z,29,13,39,TILE,0,true)
		box(x+s*37,6.5,z,17,13,65,TILE,0,true)
		box(x+s*27,7,z,6,14,64,GLASS,0,true)
		for t in [-1,1]:
			var a=PI/4*s*t
			box(x+s*51.4,6.55,z+t*25.87,18.55,13.1,2,GLASS,a,true)
			for j in range(-8,9,2):
				box(x+s*51.4+j*0.707+s,6.6,z+t*25.87-j*sin(a)+t,0.48,13.2,0.72,WALL,a)
			box(x+s*51.4,13.28,z+t*25.87,20.3,0.55,4.3,ROOF,a)
		box(x+54*s,13.31,z,13,0.62,39,ROOF)
		box(x+35*s,13.31,z,23.5,0.62,66,ROOF)
		for level in [0.6,4.8,8.8,12.9]:
			box(x+58.5*s,level,z,0.74,0.42,39,CREAM)
			box(x,level if level>2 else 13.56,z+32.88*s,92,0.37,0.86,CREAM)
		box(x,9.41,z+23.6*s,59,8.36,18,GLASS,0,true)
		box(x,13.65,z+23.6*s,59,0.6,20,ROOF)
		for j in range(-44,45,4):
			if abs(j)>7:
				box(x+j,6.56,z+33*s,0.79,13.12,1.36,WALL,0,true)
			else: box(x+j,10.9,z+33*s,0.65,4.7,1.33,WALL)
		for k in [-1,1]:
			box(x+17*k,2.49,z+32*s,20,5.02,1.1,GLASS,0,true)
			box(x+7*k,2.69,z+35*s,0.64,5.38,0.64,TILE,0,true)
			garden(x+27*k,z+39*s,19)
			bench(x+17*k,z+41*s)
			lamp(x+11*k,z+42*s)
		box(x,5.19,z+34*s,24,0.47,8.3,"87533b")
		box(x,7.5,z+34*s,31,4.03,1.2,"ddd1b8")
		box(x,9.58,z+34*s,32,0.22,1.5,GOLD)
		letters("第 四 餐 厅",x,7.45,z+34.68*s,2.8,"992519",s)
		for j in range(-11,12,2):
			box(x+j,5.02,z+34.5*s,0.13,0.15,6.4,CREAM)
		for j in range(4):
			var tz=z-11.7+j*7.8
			var xx=x+s*22
			box(xx,2.67,tz,4.3,5.34,7.75,"774f3f",0,true)
			box(xx-2.2*s,2.45,tz,0.23,2.06,6.9,DARK)
			box(xx-2.55*s,1.05,tz,1.05,1.1,7.47,STONE,0,true)
			box(xx-2.3*s,4.2,tz,0.5,1.25,7.55,[TEAL,TILE,"825d34","38667b"][j])
			var title=["麦香面馆","家常小炒","石锅拌饭","水饺馄饨","鲁味之家","砂锅米线","粥铺","豆浆油条"][j+(4 if s==1 else 0)]
			var menu=sign3(title,xx-2.6*s,4.19,tz,0.66,CREAM)
			menu.rotation.y=-s*PI/2
			for b in range(-2,3):
				box(xx-2.47*s,3.19,tz+b*1.32,0.2,0.42,1.11,CREAM)
				box(xx-2.61*s,3.2,tz+b*1.32,0.09,0.16,0.69,TILE)
				box(xx-2.88*s,1.68,tz+b,0.56,0.18,0.8,"bec6c6")
				box(xx-2.88*s,1.8,tz+b,0.47,0.11,0.73,["e49c4e","70a557","d16849"][b%3])
		for i in range(-21,22,6):
			for k in [7,13]:
				var xx=x+s*k
				box(xx,0.95,z+i,2.84,0.13,1.31,"d2a572")
				box(xx,0.52,z+i,0.26,0.97,1.15,DARK)
				for a in [-1,1]:
					for b in [-1,1]:
						remember_seat(Vector3(xx+.83*a,.67,z+i+b*1.03),0.0 if b>0 else PI)
						oval(xx+0.83*a,0.59,z+i+b*1.03,0.65,0.16,0.65,TEAL,3)
						oval(xx+0.83*a,0.32,z+i+b*1.03,0.13,0.58,0.13,DARK,3)
				block(xx,0.56,z+i,2.84,1,2.45)
		for i in [-26,-14,0,14,26]:
			box(x+s*5,4.65,z+i,3,0.09,0.4,"fff2bf")
			box(x+s*5,8.65,z+i,0.04,8.02,0.04,ROOF)
	for xx in [-14,14]:
		for zz in [-22,0,22]:
			var lamp3d=OmniLight3D.new()
			lamp3d.light_color=Color("ffda94")
			lamp3d.light_energy=0.69
			lamp3d.omni_range=15
			lamp3d.omni_attenuation=0.32
			lamp3d.distance_fade_enabled=true
			lamp3d.distance_fade_begin=46
			lamp3d.distance_fade_length=14
			add_child(lamp3d)
			lamp3d.position=Vector3(x+xx,4,z+zz)
	for i in range(-21,22,6): box(x+i,12.8,z,0.35,0.5,30,STONE)
	for i in range(-14,15,7): box(x,12.64,z+i,48,0.54,0.41,STONE)
	for s in [-1,1]:
		for j in range(7):
			tree(x+s*66,z-33+j*11,randf_range(7,10))
		rack(x+s*48,z+39)
		info_case(x+s*11,z+45,"今 日 菜 单")
		garden(x+s*31,-712,17)

func arcade(x,z,side,n):
	# The public approach has a sign, a shadowed glazed entrance and projecting canopy.
	box(x,8.3,z,18.6,16.6,3.6,"245465",0,true)
	for s in [-1,1]:
		box(x+9*s,9.18,z,1.23,18.36,5.3,WALL,0,true)
		box(x+6.6*s,2.27,z+4*side,0.67,4.56,0.7,STONE,0,true)
	for j in range(-8,9,2):
		box(x+j,8,z+1.87*side,.085,16,.19,"4a535c")
		box(x+j,2,z+2*side,0.1,4,0.38,CREAM)
	for j in range(4,17,4):
		box(x,j,z+1.86*side,18.7,.14,.31,"5c646d")
	box(x,4.65,z+3*side,21,0.5,6.5,ROOF)
	box(x,4.9,z+6.2*side,21.3,.15,.21,"69727c")
	box(x,4.32,z+5.98*side,21.,.21,.42,"5c646d")
	for i in range(-8,9,2):
		box(x+i,4.29,z+4.14*side,.088,.17,3.69,"69727c")
		if i%4==0:box(x+i,4.19,z+5.6*side,.48,.043,.19,"fff2bf")
	for i in [-1,1]:
		box(x+i*8.22,.42,z+3.34*side,1.84,.8,3.73,"5c646d")
		box(x+i*8.22,.86,z+3.34*side,1.91,.12,3.78,"aba79e")
		box(x+i*9.06,17.4,z+2.78*side,1.33,.22,.54,"69727c")
		box(x+i*9.06,.75,z+2.57*side,1.38,1.5,.47,"69727c")
	box(x,6.52,z+2.35*side,16.83,2.7,0.69,TILE if n==3 else TEAL)
	letters(str(n)+" 号 教 学 楼",x,6.6,z+2.76*side,1.67,CREAM,side)
	box(x,0.047,z+15*side,62,0.085,30,WALK)
	for s in [-1,1]:
		garden(x+s*18,z+8*side,14)
		lamp(x+s*12,z+11*side)
		bench(x+s*19,z+11*side)

func study_wing(x,z,angle):
	# Separate angled classroom wings flank the reflecting pool.
	box(x,8.95,z,45,17.9,14,GLASS,angle,true)
	for j in range(-21,22,3):
		for side in [-1,1]:
			var q=Vector3(j,8.98,side*7.15).rotated(Vector3.UP,angle)
			box(x+q.x,q.y,z+q.z,0.59,17.95,0.91,WALL,angle)
	for j in range(6):
		box(x,j*3.57+0.5,z,46,1.08,15,WALL,angle)
	box(x,19.09,z,46,0.3,15.06,STONE,angle)
	box(x,19.31,z,44,0.25,13.7,ROOF,angle)

func classrooms():
	for s in [-1,1]:
		# 5 is west, 4 is east. The lane between the angular wings remains open.
		var cx=74*s
		building(cx,-275,90,23,5,"e6decc")
		# The connector sits at the inner elbow and spans the crosswalk.
		building(38*s,-240,15,47,4,"e6decc",4.6)
		for zz in [-257,-225]:
			box(38*s,2.3,zz,14.6,4.6,10.2,STONE,0,true)
		for dx in [-6,6]:
			box(38*s+dx,2.33,-234,.78,4.66,.78,STONE,0,true)
		box(38*s,4.54,-242,15.7,.24,23,STONE)
		for k in range(-40,42,4):
			box(cx+k,9.38,-263.08,0.27,18.5,0.96,WALL)
		arcade(cx,-262,1,5 if s<0 else 4)
		var tag=5 if s<0 else 4
		box(cx-22*s,10.8,-262,9.2,20.2,3.4,"3d535c",0,true)
		box(cx-22*s,10.4,-260.22,7.6,16.8,0.18,GLASS)
		for y in [5.5,9.2,12.9,16.6]:
			box(cx-22*s,y,-260.12,8.4,0.28,0.28,"5c646d")
		box(cx-22*s,21.0,-262,9.7,0.48,3.9,"4a535c")
		box(cx-22*s,18.4,-260.18,9.2,0.34,0.24,GOLD)
		letters("0"+str(tag),cx-22*s,13,-260.02,5.35,CREAM)
		box(cx,0.046,-245,146,0.073,10,WALK)
		for j in range(5): box(s*164,0.08,-232+j,19,0.03,0.48,CREAM)
		for j in [21,56,75,97]:
			tree(s*j,-231,7)
			bench(s*j,-228)
		# Both sections follow the same chord along the pool.
		study_wing(52*s,-211,-s*.39)
		study_wing(93.6*s,-193.9,-s*.39)
		box(72.8*s,8.96,-202.45,3.7,17.92,14.4,"69727c",-s*.39,true)
		box(72.8*s,18.17,-202.45,4.2,.58,15.4,STONE,-s*.39)
		rack(132*s,-214)
		box(122*s,0.039,-230,97,0.072,7,WALK)
		box(74*s,0.04,-236,8,0.075,16,WALK)
		walk_link(74*s,-262,74*s,-244,7)
		walk_link(111*s,-245,111*s,-230,5)
		box(s*13,0.039,-174,6,0.08,12,WALK)
		box(s*95,0.044,-174,188,0.065,10,WALK)
		walk_link(119*s,-230,119*s,-174,5)
		for j in range(9): tree(s*(24+j*15),-164,7)
	# Building 3, south of stadium 2
	var x=370
	building(x,-42,105,26,6,"d2bda2")
	arcade(x,-56,-1,3)
	for a in [-1,1]:
		box(x+19*a,11.65,-56.4,7.5,23.3,3.95,TILE,0,true)
		for j in range(6):
			box(x+19*a,j*3.6+2.1,-58.5,4.25,2.15,0.53,GLASS)
			box(x+19*a,j*3.6+2.1,-58.79,0.19,2.15,0.14,CREAM)
		for j in [13,24,28,32,36]:
			box(x+a*j,11.2,-55.91,0.84,22.4,1.3,STONE)
		for j in [11,14,24]:
			box(x+a*j,2.37,-60.58,0.52,4.74,0.67,STONE,0,true)
		box(x+a*17.5,4.72,-58.61,17.4,0.46,6,STONE)
	box(x,20.25,-57.2,18,4.5,2.3,ROOF)
	letters("S D U T    /    0 3",x,20.25,-58.43,1.63,GOLD,-1)
	box(x,23.57,-56,50,0.86,9,CREAM)
	for j in range(-13,14,2): box(x+j,23.94,-56,0.45,0.28,9.1,ROOF)
	for s in [-1,1]:
		var a=x+s*44
		building(a,7,17,72,6,"d6b598")
		building(a,-60.6,17,11,6,"d6b598")
		box(a,11.75,-56,13.4,23.5,5.4,"98513d",0,true)
		for j in range(-5,6,2):
			box(a+j,10.7,-58.79,1.3,18.6,0.29,GLASS)
		for j in range(6):
			box(x,3.7*j+0.83,-55.23,99,0.47,0.75,STONE)
		for j in range(8):
			tree(x+s*62,-49+j*14,randf_range(8,12))
		for j in range(3):
			garden(x+s*19,-15+j*16,14)
			bench(x+s*16,-12+j*16)
			tree(x+s*29,-15+j*16,8)
		box(x+s*18,0.049,2,8,0.074,61,WALK)
		box(x+s*48,0.046,-80,45,0.075,13,WALK)
		rack(x+s*36,-76)
		box(x+s*60,0.049,-80,9,0.075,65,WALK)
		lamp(x+s*10,-87)
	# Enclose the southern end, retaining a walk-through arch to the garden.
	for side in [-1,1]:
		building(x+side*21.2,34.5,28.6,17.,5,"d6b598")
		box(x+side*7.3,2.54,34.5,1.1,5.08,17.34,STONE,0,true)
	box(x,11.65,34.5,14.,13.7,16.7,GLASS,0,true)
	for j in range(-6,7,2):box(x+j,11.65,34.5,.24,13.8,17.1,STONE)
	for y in [4.8,8.2,11.65,15.1,18.5]:box(x,y,34.5,14.15,.36,17.4,STONE)
	box(x,19.1,34.5,14.8,.62,17.9,ROOF)
	box(x,8,43.29,18.6,3.51,.45,TEAL)
	sign3("3 号 教 学 楼",x,8,43.59,2.02,GOLD)
	box(x,0.045,-92,16,0.08,42,WALK)
	box(x,0.046,32,13,0.073,131,WALK)
	box(x,0.04,-20,40,0.07,10,WALK)
	for j in range(-6,7):
		box(x+j,0.093,-112,0.52,0.023,17,"cfc9b8")
	box(274,0.049,-82,160,0.067,10,WALK)
	for j in range(6):
		tree(233+12*j,-73,8)
		lamp(233+12*j,-88)
		tree(233+12*j,24,9)
	info_case(384,-87,"校 园 讯 息")
	board(353,-90,"第三教学楼","图书馆  ←      第二体育场  ↑")

func goal(x,z,s):
	var tz=z+s*14.8
	box(x,1.77,tz,0.23,3.54,0.24,TEAL,0,true)
	box(x,3.54,tz-s*0.87,0.22,0.18,1.84,TEAL)
	box(x,3.68,tz-s*1.82,1.84,1.16,0.11,CREAM)
	box(x,3.48,tz-s*1.9,0.74,0.62,0.055,TILE)
	box(x,3.48,tz-s*1.95,0.62,0.49,0.055,CREAM)
	part(Vector3(x,3.22,tz-s*2.2),Vector3(0.57,0.57,0.57),"e5522d",0,5)
	for j in 8:
		var v=Vector3(cos(j*PI/4),0,sin(j*PI/4))
		var p=Vector3(x,3.2,tz-s*2.2)
		rod(p+v*0.25,p+Vector3.DOWN*0.41+v*0.15,0.02,CREAM)

func grounds():
	# Third sports ground and the north approach
	box(433,0.039,-814,239,0.077,105,"bb795c")
	for j in 7:
		var xx=335+32*j
		for k in [-1,1]:
			var tz=-814+k*22
			box(xx,0.092,tz,22.7,0.04,35,"f9edd7")
			box(xx,0.122,tz,22.2,0.035,34.5,"639389")
			box(xx,0.15,tz,22.1,0.055,0.15,CREAM)
			for f in [-1,1]: goal(xx,tz,f)
	box(456,0.042,-750,297,0.069,11,WALK)
	box(306,0.05,-906,12,0.066,386,ROAD)
	box(248,0.045,-736,137,0.06,10,ROAD)
	for z in [-1110,-1098]:
		for s in [-1,1]: box(306+s*13,4.9,z,3.1,9.8,3.3,TILE,0,true)
	box(306,9.74,-1104,33,1.9,18,STONE)
	sign3("山东理工大学",306,9.77,-1094.9,1.5,TEAL)
	for s in [-1,1]:
		for i in range(16): tree(306+11*s,-1082+i*12,9)
	for j in 6:
		for s in [-1,1]: goal(462,-352+j*36,s)
	# Light poles at the corners of both tracks
	for origin in [Vector2(370,-260),Vector2(-615,-847),Vector2(1140,-215)]:
		for s in [-1,1]:
			for t in [-1,1]:
				var x=origin.x+59*s
				var z=origin.y+96*t
				oval(x,11,z,0.4,22,0.4,"525d67",3)
				box(x,21,z,5.5,2.85,0.48,DARK)
				for a in 4:
					for b in 2: box(x-1.95+a*1.3,20.32+b*1.35,z-t*0.3,1.1,1.1,0.15,"fff2bf")
	# Graceful weeping willows along Jixia Lake shoreline
	for i in range(12):
		var x=396+20*i
		var z=-470+sin(i*0.36)*26
		if abs(x-506)<15 or wet(Vector3(x,0,z)): continue
		festival.begin(Vector3(x,lakeside.bank_height(x,z)+3.,z),"tree")
		var willow_h=grove.plant(x,z,randf_range(8.5,12.5),[1,5,0,2].pick_random())
		var willow=festival.current
		festival.current=null
		oval(x,0.38,z,1.1,0.75,1.1,STONE,3)
		# Delicate drooping willow curtain fronds around natural lower canopy
		festival.current=willow
		for j in range(14):
			var wa=j*TAU/14.+i*.3
			var rad=randf_range(.58,.96)*willow.crown
			var wx=x+cos(wa)*rad
			var wz=z+sin(wa)*rad
			var top_y=randf_range(.47,.62)*willow_h
			var bot_y=randf_range(1.1,2.2)
			rod(Vector3(wx,top_y,wz),Vector3(wx+cos(wa)*.35,bot_y,wz+sin(wa)*.35),0.12,["5f7d3a","6e8c42","4d6d36"].pick_random())
		festival.current=null
	box(465,0.07,-432,70,0.084,6,WALK)
	box(435,0.07,-422,7,0.08,26,WALK)
	for i in range(1,7):
		for s in [-1,1]:
			box(435+7*i,2.33,-432+s*3,0.33,4.66,0.33,"90593e",0,true)
			box(459,4.5,-432+s*3,38,0.36,0.42,"724635")
		bench(435+7*i,-434)
	for j in range(39): box(440+j,4.86,-432,0.24,0.27,7.6,"946041")
	var pavilion=load("res://art/Huxin.glb").instantiate()
	add_child(pavilion)
	pavilion.position=Vector3(435,0,-432)
	pavilion.rotation.y=PI/8
	for i in 8:
		var a=PI/8+i*PI/4
		block(435+4.08*cos(a),2,-432+4.08*sin(a),0.46,4,0.46)
	lamp_points.append(Vector3(435,3.3,-432))
	for i in range(14):
		var a=TAU*i/14
		var x=cos(a)*46
		var z=-665+sin(a)*41
		if abs(x)>10: lamp(x,z)
	oval(0,0.22,-665,26,0.2,26,STONE)
	oval(0,0.34,-665,22,0.19,22,WATER)
	for i in range(12):
		var a=TAU*i/12
		oval(9*cos(a),0.74,-665+9*sin(a),0.27,1.1,0.27,"97dae1",3)
	for i in range(3): oval(0,1.2+i*1.68,-665,7-i*2,0.68,7-i*2,STONE)
	oval(0,2.6,-665,1.7,5.2,1.7,STONE)
	block(0,2.5,-665,5.6,5,5.6)

# An optional walking itinerary; map transport and free walking stay independent.
const WALK_POINTS=[
	Vector2(-371,-977),Vector2(-415,-977),Vector2(-415,-844),Vector2(-375,-844),Vector2(-375,-831),
	Vector2(-375,-676),Vector2(-167,-676),Vector2(-167,-410),Vector2(-167,-230),Vector2(-74,-230),Vector2(-74,-245),
	Vector2(0,-245),Vector2(0,-174),Vector2(187,-174),Vector2(187,-112),Vector2(370,-112),Vector2(370,-89)]
const ANCHORS=[0,4,10,16]
const NAMES=["21 号公寓","第四餐厅","5 号教学楼","3 号教学楼"]
var guiding=false
var stage=1
var waypoint=1
var reached=false
var guide_length=0
var off_path=false
var feedback=""
var notice_timer=0.0
var glow=Color("ffdb85")

func here():
	return Vector2(player.position.x,player.position.z)

func begin_walk():
	if guiding:
		guiding=false
		return
	var near=99999.0
	var ix=0
	var q=here()
	for i in range(WALK_POINTS.size()-1):
		var p=Geometry2D.get_closest_point_to_segment(q,WALK_POINTS[i],WALK_POINTS[i+1])
		if q.distance_to(p)<near:
			near=q.distance_to(p)
			ix=i
	if near>38 or q.distance_to(WALK_POINTS[-1])<6:
		feedback="按 0 回到 21 号公寓，再按 N 开始步行"
		notice_timer=4.5
		return
	guiding=true
	shop.route=q.distance_to(WALK_POINTS[0])<12.
	notice_timer=0.0
	reached=false
	waypoint=ix+1
	stage=1
	while waypoint>ANCHORS[stage]: stage+=1
	follow_route()

func follow_route():
	var q=here()
	if q.distance_to(WALK_POINTS[waypoint])<4.2:
		if waypoint==ANCHORS[stage]:
			feedback="已到达  "+NAMES[stage]
			notice_timer=2.7
			if stage==3:
				guiding=false
				reached=true
				if shop.route:shop.reward(5)
				feedback="已走完   21 号公寓  /  第四餐厅  /  5 号楼  /  3 号楼"
				notice_timer=6
				return
			stage+=1
		waypoint+=1
	var p=Geometry2D.get_closest_point_to_segment(q,WALK_POINTS[waypoint-1],WALK_POINTS[waypoint])
	off_path=q.distance_to(p)>18
	var d=q.distance_to(WALK_POINTS[waypoint])
	for i in range(waypoint,ANCHORS[stage]): d+=WALK_POINTS[i].distance_to(WALK_POINTS[i+1])
	guide_length=roundi(d)

func guide_ui(w,h):
	if guiding:
		var delta=WALK_POINTS[waypoint]-here()
		var dist=delta.length()
		var direction=delta.normalized().rotated(yaw)
		var point=Vector2(w/2-138,74)
		panel(w/2-183,28,366,95,"0c2637ef")
		ui.draw_circle(point,27,Color("285563"))
		var wing=direction.orthogonal()*11.5
		ui.draw_colored_polygon(PackedVector2Array([point+direction*18,point+wing-direction*12,point-direction*6,point-wing-direction*12]),glow)
		label("0"+str(stage)+"    "+NAMES[stage]+"   ·   "+str(guide_length)+" m",w/2-94,64,21,"ffdb85")
		var info="下个路口  "+str(roundi(dist))+" m" if not off_path else "偏离路线，按 M 看地图"
		if waypoint==ANCHORS[stage] and not off_path: info="沿箭头前往入口"
		label(info,w/2-94,96,16)
		label("N 结束",w/2+110,96,15,"b4d6d4")
		if not off_path:
			for d in [4,8,13,19,26,35]:
				if d>dist: continue
				var v=here()+delta.normalized()*d+delta.normalized().orthogonal()*1.12
				var wp=Vector3(v.x,0.35,v.y)
				if cam.is_position_behind(wp): continue
				var uv=cam.unproject_position(wp)
				if abs(uv.x-w/2)<0.069*h and uv.y>h*0.455 and uv.y<h*0.76: continue
				if uv.y>h-77 or uv.y<128 or abs(uv.x-w/2)>w/2-30: continue
				var size=clamp(96.0/(d+5),2.6,9.0)
				ui.draw_circle(uv,size+1.7,Color("0f454fc0"))
				ui.draw_circle(uv,size,glow)
	if notice_timer>0:
		var width=font.get_string_size(feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+54
		panel((w-width)/2,142,width,48,"103846e9")
		label(feedback,(w-width)/2+27,174,20,"fff0cd")

func map_position(v):
	return cam.unproject_position(Vector3(v.x,0,v.y))

func map_ui(w,h,ink):
	targets.clear()
	var points=PackedVector2Array()
	for v in WALK_POINTS: points.append(map_position(v))
	ui.draw_polyline(points,Color("174856"),7,true)
	ui.draw_polyline(points,glow,3.5,true)
	# Leader lines separate nearby pin captions without covering the waypoints.
	var offsets=[Vector2(0,38),Vector2(114,1),Vector2(95,0),Vector2(115,-50),Vector2(56,-48),Vector2(0,-65),Vector2(89,-15),Vector2(-116,22),Vector2(-172,-13),Vector2(-136,-4),Vector2(-160,-5),Vector2(14,0),Vector2(-115,-24),Vector2(122,12),Vector2(131,4),Vector2(64,-46)]
	var pins=[]
	for i in SPOTS.size():
		var v=SPAWNS[i]
		var anchor=map_position(Vector2(v.x,v.z))
		pins.append(anchor)
		var p=anchor+offsets[i]
		var wid=SPOTS[i].length()*18+58
		var rect=Rect2(p.x-wid/2,p.y-18,wid,36)
		for step in range(20):
			var overlap=false
			for other in targets.values():
				if rect.grow(5).intersects(other):
					overlap=true
					break
			if not overlap: break
			rect.position.y+=41
		targets[i]=rect
		ui.draw_line(anchor,rect.get_center(),Color("183b48"),2.3,true)
		ui.draw_circle(anchor,5,Color("183b48"))
		ui.draw_circle(anchor,3,glow)
	for i in targets:
		var r=targets[i]
		var mp=r.position
		var live=r.has_point(ui.get_local_mouse_position())
		panel(mp.x,mp.y,r.size.x,r.size.y,"cf7742" if live else ("145256f7" if i in [9,10,12,13] else ink))
		var key=str((i+1)%10) if i<10 else ["F","·","J","K","·","·"][i-10]
		label(key,mp.x+12,mp.y+24,17,"ffdf93")
		label(SPOTS[i],mp.x+35,mp.y+24,18)
	var dot=map_position(here())
	ui.draw_circle(dot,10,Color.WHITE)
	ui.draw_circle(dot,7,Color("e64e2f"))
	panel(w/2-321,h-67,642,49,ink)
	label("点击地标传送      黄线  日常步行路线      红点  当前位置      M  返回",w/2-296,h-34,18)

var daylight
var window_mats=[]
var light_mats=[]

# Small features are batched separately from the building shells.
const OAK="ac7248"
const INK="213b49"
const MILK="f3eedc"
const IRON="45494d"
func leaf_strip(x,z,w,d,n):
	# Retain the original random sequence used by the map generator.
	var cols=["f5b541","b7802b","dc792e","c85526","b6ad43"]
	for i in n:
		var a=randf_range(-PI,PI)
		var r=randf_range(.063,.153)
		var p=Vector3(x+randf_range(-w,w),.133+randf_range(0.,.025),z+randf_range(-d,d))
		part(p,Vector3(r,.012,r*1.46),cols.pick_random(),a,6)

func bin_pair(x,z):
	festival.begin(Vector3(x,0.6,z),"bin_pair")
	for k in [-1,1]:
		box(x+.31*k,.53,z,.56,.93,.55,TEAL if k<0 else INK)
		box(x+.31*k,.92,z+.285,.42,.19,.03,"0c252b")
		box(x+.31*k,.61,z+.285,.18,.17,.025,CREAM)
		for j in 3: box(x+.31*k,.25+j*.061,z+.29,.36,.025,.02,STONE)
	box(x,1.14,z,1.38,.1,.78,IRON)
	block(x,.6,z,1.31,1.21,.59)
	festival.current=null

# Street furniture. Face the walk (+Z), with the kiosk to the left of each seat.
const STEEL="29444a"
const BRASS="d19b58"
const ENAMEL="197975"
const REST_STOPS=[[-395,-992],[34,26],[-91,-244],[649,73],[399,-132],[972,-84],[-637,-225],[88,-896]]
const DRINK_STOPS=[[-352,-734],[-230,-566],[347,-78],[486,-435],[920,134],[-37,24]]
const RECYCLING=[[-355,-993],[-403,-858],[-405,-732],[-612,-226],[-248,-567],[-65,-892],[-122,-229],[321,-132],[783,72],[1012,-84],[977,136]]
const WALK_LIGHTS=[[-402,-991],[-344,-992],[-408,-732],[-346,-732],[-644,-225],[-605,-225],[-259,-563],[-222,-563],[-128,-229],[-44,25],[41,26],[342,-78],[315,-133],[407,-133],[642,73],[776,78],[965,-84],[1019,-84],[913,135],[984,135],[95,-896],[-72,-892]]
var machines=[]
var furnishing=false

func amenities():
	for site in REST_STOPS:
		var x=site[0]
		var z=site[1]
		furnishing=true
		box(x,.039,z+.43,6.48,.078,2.84,WALK)
		box(x,2.75,z+.34,6.34,.17,2.34,STEEL,0,true)
		box(x,2.66,z+.34,6.17,.055,2.18,"ad6b42")
		box(x,2.62,z+1.22,5.84,.04,.09,"fff2bf")
		box(x,2.782,z+1.52,6.34,.055,.035,BRASS)
		for side in [-1,1]:
			box(x+side*2.85,1.36,z-.53,.135,2.6,.16,STEEL,0,true)
			box(x+side*2.85,2.54,z+.26,.135,.15,2.02,STEEL)
		for j in 22:
			box(x-2.65+j*.252,1.32,z-.57,.161,2.5,.085,"ad6b42" if j%3 else "a36038")
		block(x,1.32,z-.57,5.55,2.5,.09)
		box(x+.55,1.92,z-.47,2.68,.56,.09,STEEL)
		letters("稷 下  ·  休 息 处",x+.55,1.92,z-.412,.224,CREAM)
		bench(x+.54,z+.03)
		box(x+2.45,.39,z+.22,.79,.66,.92,STONE,0,true)
		box(x+2.45,.72,z+.22,.83,.096,.96,STEEL)
		for j in 7:
			oval(x+2.45+.21*cos(j*2.4),.87+.035*j,z+.22+.28*sin(j*2.4),.48,.48,.48,["548041","87a64b","61863e"][j%3],2)
		vending(x-1.89,z+.04)
	for site in DRINK_STOPS:vending(site[0],site[1])
	for site in RECYCLING:waste_station(site[0],site[1])
	for site in WALK_LIGHTS:lamp(site[0],site[1])

func waste_station(x,z):
	furnishing=true
	box(x,.035,z+.24,5.65,.07,2.39,WALK)
	box(x,1.21,z-.57,4.94,2.32,.14,"e6decc",0,true)
	box(x,2.47,z+.08,5.48,.16,1.97,STEEL,0,true)
	box(x,2.39,z+.08,5.31,.06,1.84,"ad6b42")
	box(x,2.34,z+.83,4.78,.05,.07,"fff2bf")
	for side in [-1,1]:
		box(x+side*2.46,1.21,z-.05,.12,2.37,1.12,STEEL,0,true)
		for j in 5:
			box(x+side*2.54,1.19,z-.49+j*.205,.06,2.2,.115,"ad6b42")
	box(x,2.033,z-.442,4.84,.51,.11,ENAMEL)
	letters("生 活 垃 圾 分 类 投 放 点",x,2.03,z-.37,.236,CREAM)
	for j in 4:
		var xx=x+(j-1.5)*1.16
		var col=["256ba1","32845d","c4473c","535d67"][j]
		box(xx,.73,z,.99,1.16,.89,col,0,true)
		box(xx,1.36,z,1.055,.116,.97,col)
		box(xx,1.105,z+.451,.76,.29,.037,STEEL)
		box(xx,1.26,z+.481,.79,.036,.11,MILK)
		box(xx,.862,z+.457,.82,.022,.025,MILK)
		letters(["可回收物","厨余垃圾","有害垃圾","其他垃圾"][j],xx,.643,z+.465,.156,"ffffff")
		box(xx,.185,z+.467,.44,.064,.16,IRON)
		for side in [-1,1]:
			box(xx+side*.33,.136,z,.135,.14,.71,STEEL)
			box(xx+side*.4,1.535,z-.47,.065,.168,.07,col)
		box(xx,1.536,z-.465,.81,.07,.08,col)
	furnishing=false

func vending(x,z):
	furnishing=true
	var body=ENAMEL if x<0 else "c4473c"
	box(x,1.216,z,1.57,2.3,.94,body,0,true)
	machines.append([Vector2(x,z),solids.get_child(-1)])
	box(x,.079,z,1.47,.132,.87,STEEL)
	box(x,2.377,z,1.59,.066,.97,STEEL)
	box(x,2.198,z+.49,1.46,.259,.055,"f7e7bd")
	letters("稷 下  ·  冰 饮",x,2.198,z+.522,.154,STEEL)
	box(x-.18,1.406,z+.483,1.097,1.234,.058,STEEL)
	box(x-.18,1.406,z+.52,1.01,1.167,.027,"b0dce0")
	box(x+.548,1.52,z+.493,.31,.985,.062,STEEL)
	box(x+.548,1.781,z+.533,.242,.285,.031,"f7e7bd")
	for i in 9:box(x+.473+(i%3)*.074,1.341+floori(i/3.)*.079,z+.53,.049,.048,.028,MILK)
	box(x+.548,1.162,z+.536,.197,.041,.045,IRON)
	box(x-.18,.492,z+.49,1.086,.387,.097,STEEL)
	box(x-.18,.539,z+.545,.938,.187,.035,IRON)
	box(x-.18,.326,z+.567,1.09,.048,.175,MILK)
	for i in 6:box(x+.55,.309+i*.06,z+.476,.28,.023,.026,STEEL)
	for i in 4:
		for j in 6:
			var xx=x-.592+j*.164
			var yy=.987+i*.279
			oval(xx,yy,z+.589,.11,.207,.104,["e15345","f5ab32","427496","269f81","efc055","e25b35"][(j+i*2)%6],3)
			oval(xx,yy+.107,z+.589,.096,.02,.09,STONE,3)
			oval(xx,yy+.008,z+.59,.114,.06,.11,MILK,3)
		box(x-.18,.862+i*.279,z+.593,1.04,.04,.15,IRON)
	furnishing=false



func dorm_trim(x,z,n):
	for side in [-1,1]:
		box(x+side*3.86,2.32,z+10.56,1.23,4.64,2.83,"844531",0,true)
		box(x+side*3.86,2.57,z+12,.32,.63,.16,"fff2bf")
		box(x+side*4.76,10.67,z+9.25,.18,21.32,.23,STONE)
		for j in range(6):
			box(x+side*4.76,j*3.45+2.4,z+9.25,.32,.12,.3,IRON)
		for j in [-28,-12,12,28]:
			box(x+j,10.45,z+8.95,.37,21.1,.51,"985644")
		for j in range(5):
			box(x+side*2.42,6.38+j*3.43,z+9.9,.34,3,.18,"e5ad74")
	for f in range(6):
		var yy=f*3.45+1.79
		for j in range(-28,30,4):
			if abs(j)<3:continue
			var xx=x+j
			box(xx,yy,z+8.18,3.41,2.51,.17,GLASS)
			box(xx,yy+.75,z+8.28,3.47,.088,.112,MILK)
			for a in [-1.52,-.5,.5,1.52]:
				box(xx+a,yy,z+8.27,.056,2.29,.108,CREAM)
			for k in 11:box(xx-1.65+k*.32,yy-.26,z+9,.031,.48,.052,IRON)
			if abs(n-21)<=1:
				for k in [-2,-1,0,1,2]:
					box(xx+2,yy+.1*k,z+9.418,.52,.033,.025,STONE)
				if (j+f+n)%4==0:
					box(xx,yy-.33,z+9.03,1.46,.68,.13,"9e5c42")
					for k in 6:
						oval(xx-.6+k*.24,yy+.06,z+9.05,.36,.43,.37,"5a904e",2)
						oval(xx-.6+k*.24,yy+.26,z+9.05,.12,.12,.11,"e77143",2)
	box(x,1.82,z+10.19,3.95,3.23,.09,GLASS)
	for i in [-2,-1,0,1,2]:box(x+i,1.72,z+10.27,.058,3.31,.1,INK)
	box(x,2.74,z+10.29,4,.1,.1,INK)
	for j in 3:box(x,3.31,z+10.83+j*.58,6.15,.09,.056,"fff2bf")
	box(x,.087,z+12.03,5.92,.063,1.96,"624038")
	box(x,5.18,z+9.86,2.76,.72,.17,INK)
	letters("·  S D U T  ·",x,5.2,z+9.97,.31,CREAM)
	for j in range(-28,29,8):
		box(x+j,22.16,z,6.8,.3,4.8,ROOF)
		for k in range(-3,4): box(x+j+k,22.34,z,.054,.03,4.72,STONE)
	for j in [-30,25]:
		box(x+j,22.7,z-2,3,2.1,3.5,STONE)
		box(x+j,23.83,z-2,3.44,.23,3.97,ROOF)
	if n in [21,15,18]:
		vending(x+5.75,z+10)
		bin_pair(x-6.14,z+11)
	for k in [-1,1]:
		var xx=x+k*19.5
		leaf_strip(xx,z+27,13,3.31,96)
		box(xx,.081,z+21.18,24,.115,.23,STONE)
		box(xx,.081,z+26,24,.115,.23,STONE)
		for j in range(13):
			var t=x+k*(7.75+j*1.75)
			oval(t,.41,z+25.2,1.84,.87,1.18,["548041","61863e","87a64b"].pick_random(),2)
		for j in range(5):
			var t=x+k*(9+4.7*j)
			grove.plant(t,z-13,randf_range(5.5,9.2),[6,1,0,3].pick_random())
			for i in range(4):
				oval(t+randf_range(-2,2),.49,z-12+randf_range(-1,1),2.1,1.27,1.87,"598644",2)

# A small shadow gap, brackets, louvred condenser and frame.
func condenser(x,y,z,side):
	box(x,y,z,1.03,.67,.52,"d9dbd4")
	box(x-.092,y,z+side*.274,.67,.51,.038,"475255")
	for j in range(-2,3):
		box(x-.092,y+j*.094,z+side*.302,.68,.035,.037,"9da4a2")
	box(x+.365,y+.17,z+side*.277,.16,.064,.034,"356077")
	for dx in [-.37,.37]:box(x+dx,y-.376,z-.1*side,.08,.071,.81,"69727c")

func wing_trim(x,z,f,side):
	for y in range(1,f+1):
		for i in range(-39,40,4):
			if abs(i)<10:continue
			var xx=x+i
			var h=y*3.7-1.7
			box(xx,h,z,3.56,2.43,.38,GLASS)
			box(xx,h+.51,z+.22*side,3.62,.085,.12,STONE)
			box(xx,h-1.27,z+.21*side,3.77,.17,.82,CREAM)
			for m in [-1.28,0,1.28]:box(xx+m,h,z+.22*side,.083,2.34,.097,CREAM)
			box(xx,h+1.22,z+.14*side,3.85,.17,.57,"c7bba4")
			if y>1 and (i+y)%3!=0:condenser(xx+.71,h-1.76,z+.39*side,side)
	for i in [-38,-18,18,38]:
		box(x+i,f*1.86,z+.26*side,.123,f*3.72,.13,"aeb0ac")
		for y in f:box(x+i,.53+y*3.7,z+.26*side,.185,.1,.18,"69727c")
	for i in range(-40,42,4):box(x+i,3.7*f*.5,z-side*.43,.49,f*3.72,1.08,WALL)

func academic_detail():
	for s in [-1,1]:
		wing_trim(74*s,-263.32,5,1)
		wing_trim(85*s,-310.98,5,1)
		for i in range(1,5):
			for j in range(6):
				var xx=45.66*s
				var zz=-259+j*6.7
				box(xx,i*3.7+2,zz,.18,2.38,3.76,GLASS)
				box(xx+.12*s,i*3.7+2,zz,.17,2.38,.14,CREAM)
				box(xx+.12*s,i*3.7+2.55,zz,.17,.1,3.76,CREAM)
				box(xx+.12*s,i*3.7+.75,zz,.52,.17,4.2,STONE)
		for xx in ([74*s,370] if s==1 else [74*s]):
			var zz=-261 if xx!=370 else -57
			var side=1 if xx!=370 else -1
			for j in [-4,-2,0,2,4]:
				box(xx+j,1.94,zz+side*1.31,1.92,3.68,.1,GLASS)
				box(xx+j-.87,1.85,zz+side*1.45,.069,3.67,.19,STONE)
				box(xx+j-.61,1.19,zz+side*1.48,.058,.76,.13,GOLD)
			box(xx,3.84,zz+side*1.39,10.6,.17,.27,STONE)
			for q in range(5): box(xx,4.344,zz+side*(1.4+q*.74),17.6,.078,.081,INK)
		bin_pair(88*s,-250)
		leaf_strip(s*76,-245,49,6.7,287)
		leaf_strip(370+s*22,-74,23,9,180)
		for j in range(6):
			tree(370+s*(17+j*5),-93,randf_range(7,10))
			oval(370+s*(17+j*5),.39,-92,5.1,1.12,1.21,"619046",2)
	# The central ribbon of blue glass spans between two white colonnades.
	for i in range(-26,27):
		var a=i*.055
		var normal=atan2(46*sin(a),78*cos(a))
		var pitch=Vector2(78*cos(a),46*sin(a)).length()*.055
		var x=sin(a)*78
		var z=-764+cos(a)*46
		box(x,9.,z,pitch+.14,6.9,1.2,"245465",normal)
		for y in [5.68,12.42,16.25]:
			box(x,y,z,pitch+.18,.44,2.3,CREAM,normal)
		if abs(i)>12 or i%3==0:
			var h=16 if abs(i)>12 else 3.55
			box(x,16.-h*.5,z,.76,h,2.4,WALL,normal)
		else:
			box(x,9.,z,.1,6.38,1.5,"345467",normal)
	for i in 24:
		var a=i*TAU/24.
		box(sin(a)*63,17.2,-764+cos(a)*38,.55,0.9,22,"5c646d",a)
	oval(0,17.2,-764,108,3.6,70,GLASS)
	oval(0,17.3,-764,112,0.55,73,STONE)
	oval(0,19.1,-764,110,0.8,71,"4a535c")
	oval(0,19.8,-764,90,0.9,57,"5c646d")
	oval(0,20.5,-764,66,0.75,42,"4a535c")
	for i in 16:
		var a=i*TAU/16.
		box(sin(a)*54,17.2,-764+cos(a)*35,0.45,3.8,0.65,STONE,a)
	box(0,5.7,-717,36,.61,10,CREAM)
	box(0,6.08,-717,36.6,.18,10.4,"4a535c")
	for x in [-16,-12,12,16]: oval(x,2.74,-713,.56,5.48,.56,STONE)
	box(0,9.8,-717.22,32,4.3,.55,"245465")
	letters("大学生艺术中心",0,9.83,-716.84,2.39,"ffebad")
	for i in range(-4,5): box(i*2,2.79,-716,.25,5.56,2,CREAM)
	block(0,8,-721,61,16,8)
	# Shading fins and a projecting screen at the library
	for s in [-1,1]:
		for j in range(6):box(s*(14+j*1.8),12,-2.65-j*.19,.45,23.9,3.64,CREAM)
		for j in range(7):box(s*(2+j*1.55),5.35,-1.2,.18,.25,6.1,INK)
		for j in range(5):
			box(s*(9+j*2.28),1.08,4,.21,2.14,.22,STONE)
	box(0,2.04,-2.11,15,4.08,1.48,GLASS)
	for j in range(-7,8,2):box(j,2.06,-1.32,.137,4.12,.1,CREAM)
	for j in [1,2,3]:box(0,6.71+1.4*j,-3.01,22,.087,.58,INK)
	leaf_strip(0,66,8,33,565)
	# Main gate with recessed panels and security facilities
	for side in [-1,1]:
		var x=710+26*side
		for j in [-2.17,2.17]:
			box(x+j,7.5,313.83,.21,10,.29,"865342")
		for j in range(4):
			box(x,14.37+j*.38,313.67,5.11,.155,.22,STONE)
		for j in range(2):
			var xx=710+(11+j*8)*side
			for y in [1,1.34,12.96,13.43]: oval(xx,y,310,2.42,.19,2.42,"714d3d")
		box(710+side*5.84,.7,307,.61,1.4,.59,"dc8448")
		box(710+side*5.84,1.51,307,.58,.23,.57,INK)
		box(710+side*5.84,3.6,307,.2,4.1,.16,CREAM)
		for j in range(6):box(710+side*5.84,1.92+j*.62,307,.21,.23,.17,"bd452c")
		for y in [7,11,15,19,23,27,31]:
			box(710+side*9.6,y,41.2,.42,.19,9.85,STONE)
		for i in range(18):
			oval(710+side*21,.38,151+i*8,2.06,.9,4.44,"507441",2)

func enhance_dining():
	for s in [-1,1]:
		for j in range(-11,12,2):
			box(-375+j,4.96,-777+s*35,.16,.14,4.77,CREAM)
		for i in [-16,-10,-4,4,10,16]:
			var p=-777+i
			var x=-375+s*17
			oval(x,4.29,p,.047,3.87,.047,INK,3)
			oval(x,2.56,p,.59,.28,.59,"dd583c")
			oval(x,2.39,p,.46,.11,.46,"fff2bf")
		for z in range(-798,-752,6):
			for x in [-375+s*7,-375+s*13]:
				box(x,1.152,z,.22,.28,.29,TEAL)
				box(x,1.34,z,.148,.123,.22,CREAM)
				oval(x+.27,1.19,z,.15,.36,.15,"d3984c",3)
				if (x+z)%3==0:
					box(x-.72,1.04,z,.85,.074,.59,"497478")
					oval(x-.73,1.13,z,.43,.14,.43,CREAM)
					oval(x-.73,1.21,z,.35,.07,.35,"e8b354")
		for j in range(10):
			box(-375+s*16,8,-800+j*5,.26,9.52,.32,ROOF)
		for j in range(-11,13,4):
			box(-375+s*19.22,1.99,-777+j,.092,2.3,.1,CREAM)
		leaf_strip(-375,-777+42*s,42,4,194)
	for j in range(5):
		var x=-375+11*j-22
		box(x,5.18,-755,.33,.17,12,STONE)
		box(x,5.18,-799,.33,.17,12,STONE)
	for z in [-735,-818]:bin_pair(-398,z)
	vending(-390,-738)

func pocket_park(x,z):
	oval(x,.044,z,67,.072,64,WALK)
	oval(x,.096,z,47,.044,47,"729748")
	for k in range(25):
		var a=k*TAU/25
		tree(x+36*cos(a),z+35*sin(a),randf_range(7,13))
		oval(x+22*cos(a),.53,z+22*sin(a),3.5,1.27,3.43,"70934a",2)
	for i in [-1,1]:
		lamp(x+27*i,z)
		lamp(x,z+27*i)
		bench(x+i*11,z+25)
		bench(x+i*11,z-25)
	oval(x,.54,z,9,1,9,STONE)
	for i in 3:
		var tr=Transform3D(Basis(Vector3.UP,i*PI/3).rotated(Vector3.RIGHT,.36),Vector3(x,5.4,z))
		if not batches.has("b069334"):batches["b069334"]=[]
		batches["b069334"].append(tr.scaled_local(Vector3(6,8,1.5)))
	block(x,4,z,6,8,6)

func landscape():
	seed(38017)
	for i in 3:
		for j in 3: dorm_trim([-460,-371,-278][j],-1008+64*i,22-i*3-j)
	academic_detail()
	enhance_dining()
	# Continuous sidewalks and curbs along the daily walk
	box(-371,.062,-976,272,.027,11,WALK)
	for x in [-415,-325]:
		for s in [-1,1]:
			box(x+s*5.3,.069,-933,.31,.17,159,STONE)
			for j in range(12):
				var z=-1000+j*13
				if abs(z+977)<7 or abs(z+913)<7 or abs(z+849)<7: continue
				tree(x+s*7.73,z,randf_range(7,12))
		leaf_strip(x,-920,5,70,305)
	for j in range(3):
		for i in range(3):
			var x=-475+90*i
			var z=-977+64*j
			for s in [-1,1]: box(x+16,.079,z+s*5.66,65,.15,.21,STONE)
			oval(x,.115,z,1.04,.027,1.04,IRON)
			oval(x,.132,z,.86,.02,.86,"727267")
			for k in range(-3,4):box(x+k*.075,.152,z,.032,.025,.57,IRON)
	for j in range(700):
		var x=randf_range(-500,880)
		var z=randf_range(-1102,327)
		if (x> -137 and x<256 and z< -1086) or (x>562 and x<665 and z< -730) or (x> -713 and x< -540 and z> -382 and z< -175) or (abs(x)>84 and abs(x)<134 and z>188):
			grove.plant(x,z,randf_range(6,15),randi_range(0,6))
	for i in range(65):
		var x=-441+i*16
		var z=-410
		if i%7==0:continue
		for s in [-1,1]:
			if abs(x+167)>14 and abs(x)>15 and abs(x-187)>15 and abs(x-503)>16:
				oval(x,.36,z+s*15,7.7,1.01,2.11,"537447",2)
	for x in [-167,187,-513]:
		for s in [-1,1]:
			for j in range(29):
				var z=-640+16*j
				if abs(z+410)<24 or abs(z+245)<12 or abs(z+230)<12 or abs(z+174)<10:continue
				box(x+s*8.04,.071,z,.21,.18,14,STONE)
				if j%3==0:leaf_strip(x+s*9,z,3,7,43)
	# Leisure gardens and the south side of the campus
	pocket_park(-281,175)
	pocket_park(444,196)
	for x in [-296]:
		pocket_park(x,312)
	for j in range(10): tree(284,-1090+j*16,11)
	# Centre-north residential courts; leave the north gate approach clear.
	north_blocks()
	box(163,.021,-978,12,.045,214,ROAD)
	box(60,.02,-876,480,.048,13,ROAD)
	for j in range(9):tree(-135+31*j,-868,10)
	for i in range(2):
		for j in range(3):
			var x=-345+j*122
			var z=206+55*i
			if j==2 and i==0: info_case(x,z,"校 园 导 览")
	for s in [-1,1]:
		tree(506+s*13,-429,11)
		lamp(506+s*6,-432)
	for j in range(16):
		var x=294+j*13
		if abs(x-306)>9: tree(x,-892,9)
	# One true three-dimensional cycle displayed near the entrance.
	var parked=load("res://art/Qinghe.glb").instantiate()
	add_child(parked)
	parked.position=Vector3(-364.4,.08,-993)
	parked.rotation.y=1.76
	parked.rotation.z=.09


const TIMES=[6.5,10.,17.3,20.6]
const TIME_NAMES=["晨光","晴昼","落日","夜色"]
var time_id=1
var last_tick=-1.0
var scenery_time=0.0
var last_lamp=Vector3.INF
var reduced=false
var rain_mat
func setup_sky():
	var env=Environment.new()
	cam.environment=env
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	clouds=ShaderMaterial.new()
	clouds.shader=preload("res://skydome.gdshader")
	env.sky.sky_material=clouds
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=true
	env.fog_sky_affect=.055
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast=1.25
	env.tonemap_exposure=1.04
	env.tonemap_white=3.2
	env.ssao_enabled=true
	env.ssr_enabled=true
	env.ssr_max_steps=48
	env.ssr_depth_tolerance=.48
	env.ssil_enabled=true
	env.ssil_intensity=.56
	env.ssil_radius=3.4
	env.ssao_detail=.77
	env.ssao_radius=1.46
	env.ssao_intensity=2.77
	env.ssao_power=1.43
	env.ssao_light_affect=.32
	env.glow_enabled=true
	env.glow_bloom=.012
	env.glow_intensity=.36
	env.glow_strength=1.05
	env.adjustment_enabled=true
	env.adjustment_saturation=1.08
	env.adjustment_contrast=1.04
	daylight=DirectionalLight3D.new()
	add_child(daylight)
	daylight.shadow_enabled=true
	daylight.directional_shadow_max_distance=FINE_SHADOW_RANGE
	daylight.directional_shadow_split_1=0.08
	daylight.directional_shadow_split_2=0.22
	daylight.directional_shadow_split_3=0.52
	daylight.shadow_bias=.026
	daylight.shadow_normal_bias=.77
	daylight.light_angular_distance=.57
	daylight.shadow_blur=1.12
	daylight.directional_shadow_blend_splits=true
	for j in 14:
		var lamp4=OmniLight3D.new()
		lamp4.omni_range=13
		lamp4.omni_attenuation=.98
		lamp4.light_color=Color("ffd492")
		add_child(lamp4)
		lamp_nodes.append(lamp4)
	weather=GPUParticles3D.new()
	add_child(weather)
	weather.amount=5600
	weather.lifetime=1.5
	weather.local_coords=false
	weather.visibility_aabb=AABB(Vector3(-35,-40,-35),Vector3(70,70,70))
	weather.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_mat=ParticleProcessMaterial.new()
	rain_mat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_mat.emission_box_extents=Vector3(16,6,16)
	rain_mat.direction=Vector3(-.15,-1,0)
	rain_mat.spread=9
	weather.process_material=rain_mat
	change_weather(0)

# Season is independent of the rain and snow controls, and never rebuilds
# the tree MultiMeshes, so switching scenery preserves every interaction.
var season=1
func set_season(value):
	season=clampi(value,0,3)
	meadow.update(season,winter,1. if climate==1 else 0.)
	passage.borders.season(season,climate==2)
	terrace.update(season,climate==2)
	grove.shader_mat.set_shader_parameter("season",season)
	for shrub in garden_mats:shrub.set_shader_parameter("season",season)
	for m in finishes:
		if m.get_shader_parameter("mode")==2:m.set_shader_parameter("season",season)
	set_light()

func wet_finish():
	road_surface.next_pass=wet_glaze if climate==1 and not reduced else null

func change_weather(n):
	climate=n
	wet_finish()
	winter=1.0 if n==2 else 0.0
	meadow.update(season,winter,1. if climate==1 else 0.)
	passage.borders.season(season,climate==2)
	terrace.update(season,climate==2)
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color("aebbc4") if n!=2 else Color.WHITE
	if n==2:
		var fl=SphereMesh.new()
		fl.radial_segments=5
		fl.rings=2
		fl.radius=.034
		fl.height=.068
		fl.material=m
		weather.draw_pass_1=fl
	else:
		var drop=BoxMesh.new()
		drop.size=Vector3(.006,.17,.006)
		drop.material=m
		weather.draw_pass_1=drop
	weather.lifetime=3.8 if n==2 else 1.28
	rain_mat.initial_velocity_min=2.9 if n==2 else 15.
	rain_mat.initial_velocity_max=4.2 if n==2 else 18.
	rain_mat.gravity=Vector3(.54,-.73,0) if n==2 else Vector3(-.46,-7,0)
	rain_mat.scale_min=.53
	rain_mat.scale_max=1.32
	grove.shader_mat.set_shader_parameter("winter",winter)
	for shrub in garden_mats:
		shrub.set_shader_parameter("winter",winter)
		shrub.set_shader_parameter("rain",1. if climate==1 else 0.)
	set_light()
	weather.visible=n!=0 and indoor==""
	if weather.visible:weather.restart()
	weather.emitting=weather.visible

func switch_time():
	realtime=false
	time_id=(time_id+1)%4
	light_hour=TIMES[time_id]
	set_light()
	message(TIME_NAMES[time_id]+"    "+clock_text())

func clock_text():
	var minutes=floori(light_hour*60.+.0001)%1440
	return "%02d:%02d"%[floori(minutes/60.),minutes%60]

func set_light():
	var env=cam.environment
	var angle=(light_hour-6)*PI/12.
	var altitude_sin=sin(angle)
	var strength=smoothstep(-.13,.33,altitude_sin)
	var warmth=1.-smoothstep(.12,.68,altitude_sin)
	night=1.-smoothstep(-.06,.26,altitude_sin)
	var grey=(.93 if climate==1 else .73) if climate!=0 else 0.
	var sun_color=Color("fff2db").lerp(Color("ff9b52"),warmth).lerp(Color("8eaee6"),1.-strength)
	if season==2:sun_color=sun_color.lerp(Color("ffdfb5"),.40*strength)
	if season==3:sun_color=sun_color.lerp(Color("e6eef7"),.34*strength)
	daylight.light_color=sun_color.lerp(Color("d7e5f2"),grey*.75)
	daylight.light_energy=(.185+strength*(2.24-.68*warmth))*(1.-grey*.83)
	# Sun traverses east (+X), south (+Z), west (-X), then a dim moon.
	var azimuth=(12.-light_hour)*15.
	var sun_height=maxf(3.5,altitude_sin*[52.,60.,44.,31.][season])
	daylight.rotation_degrees=Vector3(-lerpf(sun_height,32.,night),azimuth,0)
	daylight.light_angular_distance=.56+grey*1.45+warmth*.25
	var hi=Color("142446").lerp(Color("245d9f").lerp(Color("43577c"),warmth),strength)
	var lo=Color("334c70").lerp(Color("b7d1eb").lerp(Color("f5a774"),warmth),strength)
	hi=hi.lerp(Color("636f7c"),grey*strength)
	lo=lo.lerp(Color("a9c0cc"),grey*strength)
	clouds.set_shader_parameter("zenith",hi)
	clouds.set_shader_parameter("haze",lo)
	clouds.set_shader_parameter("cloud",Color("3f5575").lerp(Color("fcfdff").lerp(Color("ffd1ad"),warmth),strength).lerp(Color("878f9d"),grey*.84))
	clouds.set_shader_parameter("sunvec",daylight.global_transform.basis.z)
	clouds.set_shader_parameter("stars",night)
	clouds.set_shader_parameter("cloudy",grey)
	env.ambient_light_color=Color("748fbd").lerp(Color("c1daf5").lerp(Color("f2f6f9"),grey),strength)
	env.ambient_light_energy=.125+strength*(.34+grey*.13-.17*warmth)
	env.fog_light_color=lo
	env.fog_density=.00052+.0006*warmth+.00215*grey
	env.fog_sun_scatter=.23*(1.-night)*(1.-grey)
	env.glow_intensity=.24+night*.5
	env.tonemap_exposure=1.09+.26*night+.12*grey
	wet_glaze.set_shader_parameter("haze",lo)
	for m in finishes+[water_mirror]:
		m.set_shader_parameter("afterglow",night*.85)
		m.set_shader_parameter("skycolor",lo)
		m.set_shader_parameter("high_sky",hi)
		m.set_shader_parameter("sunshine",daylight.global_transform.basis.z)
		m.set_shader_parameter("winter",winter)
		m.set_shader_parameter("rain",1.0 if climate==1 else 0.)
	for m in light_mats:
		m.emission_enabled=true
		m.emission=Color("ffd684")
		m.emission_energy_multiplier=.12+night*(.52 if m.albedo_color.to_html(false)=="f7e7bd" else 3.8)
	for l in lamp_nodes: l.light_energy=night*5.2
	last_lamp=Vector3.INF

func step_sky(dt):
	scenery_time+=dt
	if realtime:
		light_hour=fmod(light_hour+dt/25.,24.)
		if abs(light_hour-last_tick)>.029:
			last_tick=light_hour
			set_light()
	if int(scenery_time*4)!=int((scenery_time-dt)*4):
		clouds.set_shader_parameter("sky_time",scenery_time)
	var p=cam.position if photomode else player.position
	var in_hall=abs(p.x+375)<59 and abs(p.z+777)<34
	weather.position=p+Vector3(0,10,0)
	weather.visible=climate!=0 and not overview and indoor=="" and not in_hall and not passage.sheltered(p)
	weather.emitting=weather.visible
	if last_lamp.distance_to(p)>9:
		last_lamp=p
		var close=[]
		if night>0.01 and indoor=="":
			for v in lamp_points:
				if p.distance_squared_to(v)<5500: close.append(v)
			close.sort_custom(func(a,b):return p.distance_squared_to(a)<p.distance_squared_to(b))
		for j in lamp_nodes.size():
			lamp_nodes[j].visible= j<close.size() and (j<6 or not reduced)
			if j<close.size(): lamp_nodes[j].position=close[j]



# Interior sets occupy separate coordinates, with their own lighting and camera bounds.
const BLUE="2d607b"
const BIRCH="d7ac74"
const CHALK="184f50"
const ROOM_KEYS=["21 号公寓 · 样板寝室","5 号楼 · 多媒体教室","3 号楼 · 研讨教室","逸夫图书馆 · 阅览室"]
const ROOM_X=[3200,3450,3700,3950]
const DOORS=[Vector3(-371,0,-996.6), Vector3(-74,0,-259),Vector3(370,0,-59),Vector3(0,0,-2.2)]
const DOOR_SIDE=[1,1,-1,1]
const ROOM_Z=[6.2,9.2,8.8,10.58]
const ROOM_W=[4.3,8.35,7.85,10.22]
var seat_list=[]
var fans=[]
var room_lamps=[]
var saved_entry={}
var first_person=false
var room_no=-1
var sit_position
var sit_rotation

func trim_light(x,y,z,power,reach,col):
	var light=OmniLight3D.new()
	light.light_color=Color(col)
	light.light_energy=power
	light.omni_range=reach
	light.omni_attenuation=.65
	light.distance_fade_enabled=true
	light.distance_fade_begin=28
	light.distance_fade_length=15
	add_child(light)
	light.position=Vector3(x,y,z)
	room_lamps.append(light)

func pot(x,y,z,big=1.):
	oval(x,y+.19*big,z,.47*big,.38*big,.47*big,"ae6551",3)
	oval(x,y+.38*big,z,.54*big,.08*big,.54*big,BIRCH)
	oval(x,y+.43*big,z,.43*big,.03*big,.43*big,"533527")
	for i in 6:
		var v=Vector3(cos(i*1.05),.4,sin(i*1.05))
		var base=Vector3(x,y+.42*big,z)
		var a=base+v*.24*big+Vector3.UP*randf_range(.19,.66)*big
		rod(base,a,.025*big,"537146")
		oval(a.x,a.y,a.z,.27*big,.53*big,.27*big,["507c46","6c9a55","87ab48"].pick_random(),2)

func boombox(x,y,z):
	box(x,y,z,.55,.96,.41,IRON)
	for i in [-.23,.21]:
		part(Vector3(x,y+i,z+.23),Vector3(.32,.32,.32),"171e22",0,2)
		oval(x,y+i,z+.38,.086,.086,.079,STONE,2)

func stationery(x,y,z):
	var colors=["d68251","2a7177","2c4754","c66843","e4c780","839d83"]
	for i in range(7):
		var h=randf_range(.26,.44)
		var xx=x+i*.063
		box(xx,y+h*.5,z,.057,h,.24,colors.pick_random())
		box(xx,y+h*.79,z+.121,.053,.031,.01,MILK)

func bottle(x,y,z):
	oval(x,y+.151,z,.14,.3,.14,"467580",3)
	oval(x,y+.29,z,.11,.07,.11,"2d4855",3)
	oval(x,y+.14,z,.15,.095,.15,CREAM,3)

func chair(x,z,facing,col):
	var tz=1 if facing==0 else -1
	for a in [-1,1]:
		for k in [-1,1]:
			box(x+a*.31,.32,z+k*.28,.054,.63,.063,IRON)
		box(x+a*.31,.91,z+.28*tz,.053,.8,.057,IRON)
	box(x,.64,z,.74,.12,.68,col)
	box(x,1.05,z+.31*tz,.74,.4,.085,col)
	block(x,.56,z,.74,1.1,.68)
	seat_list.append([Vector3(x,.61,z),facing])

func room_shell(id):
	var x=ROOM_X[id]
	var w=ROOM_W[id]
	var z=ROOM_Z[id]
	var h=4.18 if id==0 else 5.15
	box(x,-.15,0,2*w+.6,.30,2*z+.6,WALK,0,true)
	box(x,h+.17,0,2*w+.5,.34,2*z+.6,"e8e3d9",0,true)
	var accent=["7eaba4","467f81","54749a","50817d"][id]
	for s in [-1,1]:
		box(x+s*(w+.14),h/2.,0,.28,h,2*z,"efe4c9",0,true)
		box(x+s*(w-.02),.61,0,.048,1.22,2*z,accent)
		box(x+s*(w-.047),1.24,0,.084,.07,2*z,STONE)
		box(x+s*(w-.051),.11,0,.1,.22,2*z,IRON)
		box(x,h/2.,z*s,2*w+.5,h,.25,"efe8d7",0,true)
		box(x,.64,z*s-.142*s,2*w,1.28,.1,accent)
		box(x,1.3,z*s-.152*s,2*w,.089,.14,BRICK)
		for k in range(3 if id==0 else 6):
			var step=2*z/(3.0 if id==0 else 6.0)
			var zz=-z+(k+.5)*step
			var xx=x+(w-.11)*s
			if s<0 or id==0:
				box(xx,h*.56,zz,.127,h*.51,step-.31,GLASS)
				for j in [-1,0,1]:
					box(xx-s*.11,h*.56,zz+j*(step*.5-.15),.17,h*.55,.074,MILK)
				box(xx-s*.11,h*.69,zz,.17,.082,step-.24,MILK)
				box(xx-s*.12,h*.29,zz,.34,.09,step-.1,CREAM)
				for q in 4:
					box(xx-s*(.22+.048*(q%2)),h*.56,zz-step/2+.09+q*.083,.071,h*.61,.116,["599590","728d9f","608e97","8daaa5"][q])
			if s>0 and id!=0 and k%2==0:
				box(xx,2.28,zz,.091,1.63,2.31,BIRCH)
				box(xx-.055,2.28,zz,.033,1.52,2.19,CHALK)
				for j in 4:
					box(xx-.08,2.25,zz-.72+j*.48,.02,.74,.38,CREAM)
					box(xx-.11,2.37,zz-.72+j*.48,.022,.18,.33,[BLUE,BRICK,TEAL,STONE][j])
	# Rear door and illuminated exit sign
	box(x,1.48,z-.2,2.22,2.96,.18,INK)
	for k in [-1,1]:
		box(x+k*.518,1.42,z-.32,.96,2.8,.13,OAK)
		box(x+k*.518,1.97,z-.41,.65,1.24,.08,GLASS)
		box(x+k*.15,1.26,z-.46,.063,.48,.13,GOLD)
	box(x,3.18,z-.22,1.29,.36,.13,TEAL)
	letters("出 口  EXIT",x,3.18,z-.31,.165,CREAM,-1)
	for j in range(5):
		var tz=lerpf(-z+.87,z-.87,j/4.)
		box(x,h-.087,tz,2*w,.19,.23,"d8d6c9")
		for s in [-1,1]:
			box(x+w*.53*s,h-.24,tz,1.99,.13,.54,"ced0c4")
			box(x+w*.53*s,h-.318,tz,1.88,.06,.49,"fff2bf")
	for s in [-1,1]:
		for tz in [-z*.52,z*.52]:trim_light(x+s*w*.48,h-.68,tz,2.1 if id==0 else 2.65,8.4,"ffe8c0")

func dorm_room():
	var cx=ROOM_X[0]
	for s in [-1,1]:
		for floor_z in [-2.94,1.58]:
			var x=cx+s*3.05
			var z=floor_z
			# Loft bed with guard rails, ladder, bedding and a study desk below
			for a in [-1,1]:
				for b in [-1,1]:
					box(x+a*.78,1.61,z+b*1.72,.095,3.22,.096,INK)
				box(x+a*.76,2.51,z,.18,.34,3.58,BIRCH)
				for j in range(3): box(x+a*.78,2.98+j*.153,z-.39,.062,.056,2.63,INK)
				box(x,2.55,z+a*1.73,1.62,.43,.12,OAK)
			box(x,2.5,z,1.52,.19,3.43,BIRCH)
			box(x,2.72,z,1.38,.22,3.31,MILK)
			box(x,2.9,z+.24,1.34,.19,2.18,["406987","bd8164","638c80","455881"].pick_random())
			box(x,3.01,z-.68,1.35,.058,.26,"b2cabb")
			oval(x,2.892,z-1.26,1.12,.24,.61,CREAM,2)
			for i in 6: box(x-.88*s,.28+i*.385,z+1.36,.12,.061,.71,STONE)
			for j in [1.01,1.71]:box(x-.88*s,1.31,z+j,.08,2.6,.084,INK)
			for j in [-1,1]:
				box(x+.41*s,.53,z+j*1.24,.81,1.05,.12,BIRCH)
			box(x+.32*s,1.05,z,1.17,.11,2.98,OAK)
			box(x+.48*s,1.86,z,.69,.08,2.89,BIRCH)
			box(x+.29*s,1.54,z,0.11,.69,1.16,DARK)
			box(x+.215*s,1.54,z,.058,.6,1.05,BLUE)
			box(x-.055*s,1.131,z,.28,.05,.77,IRON)
			bottle(x,1.11,z-.91)
			stationery(x-.08,1.89,z-.87)
			box(x,.63,z,.71,.137,.73,BIRCH)
			box(x,.32,z,.53,.63,.46,INK)
			block(x,1.6,z,1.91,3.2,3.62)
		var tx=cx+2.86*s
		box(tx,1.64,4.72,2.02,3.25,1.1,"b48a60",0,true)
		for k in range(3):
			box(tx-.64+k*.638,1.63,4.14,.595,3.14,.08,"e5c78c")
			box(tx-.43+.638*k,1.46,4.08,.054,.29,.085,IRON)
			for j in range(3):box(tx-.65+k*.638,2.59+j*.089,4.09,.32,.042,.04,ROOF)
		stationery(tx-.75,3.28,4.48)
	for j in range(6):
		box(cx-2.86+1.15*j,2.25,-5.98,1.14,3.29,.13,GLASS)
		box(cx-2.86+1.15*j,2.25,-5.89,.093,3.3,.11,MILK)
	box(cx,2.94,-5.87,7.1,.097,.13,CREAM)
	box(cx,.63,-5.74,6,1.26,.39,OAK)
	box(cx,1.28,-5.65,6.45,.115,.61,BIRCH)
	pot(cx-1.32,1.33,-5.59,1.14)
	pot(cx+1.81,1.33,-5.57,.86)
	stationery(cx+.43,1.34,-5.64)
	box(cx,.01,3.65,2.91,.025,1.55,BLUE)
	for i in range(7):box(cx,.029,3.12+.172*i,2.71,.01,.032,"89aab1")
	box(cx,3.62,-5.72,2.24,.57,.36,CREAM)
	box(cx,3.47,-5.52,1.91,.08,.11,IRON)
	trim_light(cx,3.22,-4.7,1.6,6.3,"aedaf6")
	ceiling_fan(cx,3.79,-.3)

func ceiling_fan(x,y,z):
	var hub=Node3D.new()
	add_child(hub)
	hub.position=Vector3(x,y,z)
	oval(x,y+.24,z,.077,.53,.077,STONE,3)
	oval(x,y,z,.46,.22,.46,IRON,3)
	for a in range(3):
		var blade=MeshInstance3D.new()
		var mesh=BoxMesh.new()
		mesh.size=Vector3(1.2,.053,.21)
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(OAK)
		mesh.material=m
		blade.mesh=mesh
		hub.add_child(blade)
		blade.rotation.y=a*TAU/3
		blade.position=Vector3(.69,0,0).rotated(Vector3.UP,blade.rotation.y)
	fans.append(hub)

func chalkboard(x,z,y):
	box(x,y,z,12.6,2.55,.19,OAK)
	box(x,y,z+.13,12.33,2.35,.085,CHALK)
	box(x,y-1.19,z+.22,12.4,.094,.32,STONE)
	for i in range(8): box(x-2.67+i*.18,y-1.11,z+.28,.139,.071,.072,[MILK,GOLD,BRICK][i%3])
	letters("学 而 不 厌     ·     诲 人 不 倦",x,4.57,z+.12,.51,"ac4538")
	letters("周 三    /    08:00",x-4.56,y+.68,z+.207,.236,CREAM)
	letters("01    观察   ·   构思",x-4.64,y+.09,z+.207,.22,CREAM)
	letters("02    草图   ·   建模",x-4.64,y-.36,z+.207,.22,CREAM)
	for i in range(2):box(x+4.33,y-.6+i*.78,z+.21,1.46,.025,.016,CREAM)
	for j in [-1,1]:
		box(x+4.33+j*.73,y-.21,z+.21,.026,.82,.016,CREAM)
		rod(Vector3(x+4.33+j*.73,y+.18,z+.21),Vector3(x+4.33+j*.73+.47,y+.56,z+.21),.025,CREAM)
	box(x+4.8,y+.56,z+.215,1.46,.025,.02,CREAM)
	var circ=Transform3D(Basis(Vector3.RIGHT,0),Vector3(x+4.3,y-.19,z+.205))
	if not batches.has(CREAM+"4"):batches[CREAM+"4"]=[]
	batches[CREAM+"4"].append(circ.scaled_local(Vector3(.49,.49,.04)))

func lecture_room(id):
	var x=ROOM_X[id]
	var z=-ROOM_Z[id]+.35
	chalkboard(x,z,2.64)
	for s in [-1,1]:
		boombox(x+s*6.8,3.58,z+.41)
		pot(x+6.43*s,.05,z+.94,2.02)
		ceiling_fan(x+s*3.35,4.5,-.34)
	var lectern=x-2.8
	box(lectern,.73,z+2.13,2.61,1.39,1.16,OAK,0,true)
	box(lectern,1.46,z+2.13,2.83,.124,1.33,BIRCH)
	box(lectern,1.81,z+2.13,1.17,.63,.092,DARK)
	box(lectern,1.85,z+2.21,.24,.094,.14,STONE)
	bottle(lectern+.96,1.53,z+2.44)
	if id==1:
		box(x,2.62,z+.33,5.87,3.05,.12,INK)
		box(x,2.62,z+.41,5.64,2.88,.078,"e4ecea")
		box(x,3.63,z+.46,5.63,.72,.064,TEAL)
		letters("三 维 场 景 设 计",x,3.64,z+.512,.38,MILK)
		letters("校园空间   /   光与结构",x,2.82,z+.516,.27,TEAL)
		for i in range(19):
			var h=.56+cos(i*.37)*.21
			box(x+(i-9)*.228,1.73,z+.465,.15,h,.044,TEAL)
		box(x,4.53,-1,.96,.36,.57,CREAM)
		box(x,4.87,-1,.17,.46,.13,INK)
		for row in range(6):
			for c in [-5.89,-3.81,-1.73,1.73,3.81,5.89]:
				desk(x+c,-4.42+row*1.96,0,BLUE)
	else:
		letters("设计研讨   ·   03",x,2.62,z+.221,.5,CREAM)
		for row in range(3):
			for s in [-1,1]:
				for c in range(2):
					var xx=x+(2.23+2*c)*s
					desk(xx,-3.58+row*4,0,TEAL)
					desk(xx,-4.41+row*4,PI,"c36b42")

func desk(x,z,rot,tint):
	var t=1 if rot==0 else -1
	box(x,1.08,z,1.97,.093,.74,BIRCH)
	box(x,.83,z-.3*t,1.85,.44,.054,OAK)
	for s in [-1,1]:box(x+.88*s,.52,z,.076,1.04,.58,IRON)
	block(x,.56,z,1.92,1.1,.735)
	for j in [-1,1]:chair(x+j*.49,z+t*.81,rot,tint)
	if randf()<.58:
		box(x+.37,1.15,z,.44,.07,.48,MILK)
		box(x+.37,1.193,z,.44,.017,.48,["94482f",TEAL,BLUE].pick_random())
		box(x+.37,1.211,z-.1,.28,.02,.055,CREAM)
	if randf()<.38:bottle(x-.62,1.13,z-.17)

func rooms():
	for i in ROOM_KEYS.size():room_shell(i)
	dorm_room()
	lecture_room(1)
	lecture_room(2)
	reading_room()
	shore()


var cat_time=0.
var cats_met={}
var tea=false
var carried
var served
var hiding=false
var pet_happy=0.
var pet_target
var action_id=-1
var saved_mode=false
var kiosk_items=["麦香面馆","家常小炒","石锅拌饭","水饺馄饨","鲁味之家","砂锅米线","粥铺","豆浆油条"]

func pivot3(parent,p):
	var obj=Node3D.new()
	parent.add_child(obj)
	obj.position=p
	return obj

func part_mesh(root,p,s,c,k=0):
	var mi=MeshInstance3D.new()
	var key=str(k)+":"+c
	if not life_meshes.has(key):
		var m
		if k==0:m=BoxMesh.new()
		else:
			m=CylinderMesh.new()
			m.radial_segments=10
			m.rings=0
			m.height=1
			m.top_radius=.035 if k==1 else .5
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		m.material=mat
		life_meshes[key]=m
	mi.mesh=life_meshes[key]
	root.add_child(mi)
	mi.position=p
	mi.scale=s
	return mi

func remember_seat(where,facing):
	seat_list.append([where,facing])

func setup_life():
	ride=load("res://art/Qinghe.glb").instantiate()
	player.add_child(ride)
	ride.visible=false
	for key in ["FrontWheel","RearWheel","Crank"]:
		var joint=ride.find_child(key,true,false)
		if joint!=null:rotor.append(joint)
	print("Cycle pivots ",rotor.size())
	ride.scale=Vector3.ONE*.82
	if rotor.size()==3:
		rotor[2].position.y=.679
		rotor[2].scale.x=1.35
	carried=pivot3(naiwa,Vector3(0,.96,-.72))
	part_mesh(carried,Vector3.ZERO,Vector3(1.31,.07,.78),TEAL)
	ball(carried,Vector3(0,.11,0),Vector3(.77,.34,.63),CREAM)
	ball(carried,Vector3(0,.2,0),Vector3(.68,.23,.55),"dc813d")
	for j in 8:
		ball(carried,Vector3(cos(j)*.21,.303,sin(j)*.16),Vector3(.1,.055,.094),[MILK,"649541","e2b343"][j%3])
	carried.scale=Vector3(.76,.78,.69)
	carried.visible=false
	served=carried.duplicate()
	served.scale=Vector3(.77,.82,.77)
	for side in [-1,1]:
		part_mesh(served,Vector3(.48+.043*side,.074,0),Vector3(.62,.024,.028),OAK).rotation.y=PI*.5
	add_child(served)
	served.visible=false
	for a in [[-364,-989,0],[-387,-828,1],[-65,-240,2],[357,-82,0],[6,48,1],[494,-422,2],[700,123,0]]: kitten(a[0],a[1],a[2])
	seed(904)
	for row in [[-491,-979,-334,-979],[-411,-981,-411,-838],[-374,-824,-374,-706],[-361,-823,-361,-815],[-448,-846,-229,-846],[-163,-651,-163,-435],[-381,-403,-24,-403],[-190,-416,212,-416],[-90,-246,-4,-246],[4,-302,4,-123],[-5,-94,-5,-51],[-5,65,-5,141],[4,52,4,145],[214,-115,479,-115],[221,-108,478,-108],[370,-104,370,-68],[376,-92,376,-66],[504,-424,504,-470],[706,295,706,165],[720,282,720,176],[427,-431,478,-431],[396,-754,467,-754],[-624,-726,-605,-726]]:
		for i in range(2 if abs(row[0]-row[2])+abs(row[1]-row[3])>45 else 1):walker(row,i)
	for i in DOORS.size():
		var p=DOORS[i]
		lamp_points.append(p+Vector3(0,3.8,2.52*DOOR_SIDE[i]))
	for x in [-375,-371,0,710]:
		for k in [-1,1]:
			lamp_points.append(Vector3(x+7*k,3.7,{-375:-815,-371:-994,0:7,710:311}[x]))
	for x in [-69,70,370]:
		for s in [-1,1]:lamp_points.append(Vector3(x+s*12,4,-70 if x==370 else -250))
func kitten(x,z,k):
	var cat=pivot3(self,Vector3(x,.095,z))
	var fur=["d6883e","3b424b","d5c5aa"][k]
	var stripe=["ab5829","252938","887258"][k]
	var paws=[]
	var head=pivot3(cat,Vector3(0,.55,.34))
	ball(cat,Vector3(0,.365,0),Vector3(.46,.49,.91),fur)
	ball(cat,Vector3(0,.41,.259),Vector3(.384,.42,.306),CREAM)
	ball(head,Vector3.ZERO,Vector3(.59,.54,.48),fur)
	ball(head,Vector3(0,-.09,.182),Vector3(.361,.237,.16),CREAM)
	ball(head,Vector3(0,-.027,.27),Vector3(.085,.057,.046),"c87b73")
	for s in [-1,1]:
		var ear=part_mesh(head,Vector3(.181*s,.208,0),Vector3(.209,.265,.207),fur,1)
		ear.rotation.z=-.28*s
		part_mesh(head,Vector3(.176*s,.22,.063),Vector3(.124,.164,.094),"ce896d",1)
		ball(head,Vector3(.121*s,.025,.209),Vector3(.066,.099,.057),"1e2933")
		ball(head,Vector3(.12*s,.041,.235),Vector3(.027,.025,.022),MILK)
		for t in [-1,1]:
			var leg=pivot3(cat,Vector3(s*.133,.3,t*.26))
			paws.append([leg,s*t])
			ball(leg,Vector3(0,-.15,0),Vector3(.17,.36,.206),fur)
			ball(leg,Vector3(0,-.24,.019),Vector3(.182,.129,.224),CREAM)
			part_mesh(head,Vector3(.227*s,-.056*t-.067,.209),Vector3(.23,.009,.008),INK).rotation.z=s*.11*t
	for j in range(3):ball(head,Vector3(.082*(j-1),.176,.153),Vector3(.041,.119,.053),stripe)
	var tail=pivot3(cat,Vector3(0,.32,-.33))
	for j in 8:ball(tail,Vector3(.083*sin(j*.744),.083*j,-.116-.106*sin(j*.38)),Vector3(.127,.164,.136),stripe if j%3==0 else fur)
	cat.scale=Vector3.ONE*1.18
	var floor_y=[.071,.008,.061,.038,.095,.067,.08][companions.size()]
	companions.append([cat,head,tail,Vector3(x,floor_y,z),paws])

func walker(path,j):
	var root=pivot3(self,Vector3.ZERO)
	var col=["23435a","e6ac3a","d1684c","609480","9578ac","c9d7d7","7e4435","557ab3"].pick_random()
	var skin=["f5c59c","eeb794","ffd5b2","cf8c66"].pick_random()
	var hair=["382b32","262630","704334"].pick_random()
	var navy=["263345","374f6b","50414a"].pick_random()
	ball(root,Vector3(0,1.575,0),Vector3(.55,.581,.545),skin)
	ball(root,Vector3(0,1.716,.032),Vector3(.592,.404,.573),hair)
	ball(root,Vector3(0,1.586,.176),Vector3(.473,.426,.301),hair)
	ball(root,Vector3(0,1.01,0),Vector3(.596,.792,.396),col)
	ball(root,Vector3(0,1,.23),Vector3(.462,.586,.234),INK)
	ball(root,Vector3(0,.935,.303),Vector3(.38,.31,.16),col)
	if j==1: ball(root,Vector3(0,1.798,.262),Vector3(.263,.38,.33),hair)
	var limbs=[]
	for s in [-1,1]:
		ball(root,Vector3(s*.102,1.58,-.255),Vector3(.042,.068,.043),INK)
		var a=pivot3(root,Vector3(.275*s,1.218,0))
		ball(a,Vector3(0,-.219,0),Vector3(.18,.557,.191),col)
		ball(a,Vector3(0,-.48,0),Vector3(.139,.159,.16),skin)
		var leg=pivot3(root,Vector3(.134*s,.768,0))
		ball(leg,Vector3(0,-.316,0),Vector3(.223,.742,.238),navy)
		ball(leg,Vector3(0,-.658,-.063),Vector3(.227,.171,.362),MILK)
		limbs.append([a,leg])
	var offset=Vector3(.85*j,0,.75*j)
	var a=Vector3(path[0],.084,path[1])+offset
	var b=Vector3(path[2],.084,path[3])+offset
	root.scale=Vector3.ONE*randf_range(.94,1.11)
	var phase=randf_range(0.,1.)+j
	var speed=randf_range(1.27,1.81)
	# Skip routes whose entire bounds lie outside the viewer radius.
	var bounds=Rect2(Vector2(a.x,a.z),Vector2(b.x-a.x,b.z-a.z)).abs()
	actors.append([root,limbs,a,b,phase,speed,speed/a.distance_to(b),atan2(a.x-b.x,a.z-b.z),bounds.grow(135.),bounds.grow(73.)])

func step_life(dt):
	cat_time+=dt
	pet_happy=maxf(0,pet_happy-dt)
	var viewer=cam.position if photomode else player.position
	for pair in fans:
		if pair.global_position.distance_to(viewer)<25:pair.rotation.y+=dt*2.8
	for i in companions.size():
		var q=companions[i]
		var root=q[0]
		root.visible=viewer.distance_to(q[3])<80
		if not root.visible:continue
		var phase4=cat_time*.62+i*1.42
		var dist=root.position.distance_to(player.position)
		if dist<4.5:
			if dist>.15:root.rotation.y=atan2(player.position.x-root.position.x,player.position.z-root.position.z)
		else:
			root.position=q[3]+Vector3(1.28*sin(phase4),0,.65*cos(phase4))
			root.rotation.y=atan2(1.28*cos(phase4),-.65*sin(phase4))
		q[1].rotation.z=sin(phase4*2)*.13
		q[1].rotation.x=.42 if dist<4. else -.045
		q[2].rotation.z=sin(cat_time*3+i)*.5
		for joint in q[4]:
			joint[0].rotation.x=.425*joint[1]*sin(cat_time*7.2) if dist>=4.5 else 0.
		root.position.y=q[3].y
		if i==pet_target and pet_happy>.0:root.position.y+=abs(sin(pet_happy*7))*.18
	var eye=Vector2(viewer.x,viewer.z)
	var range_index=9 if reduced else 8
	var range_squared=5300 if reduced else 18200
	for q in actors:
		if not q[range_index].has_point(eye):
			if q[0].visible:q[0].hide()
			continue
		var a=q[2]
		var b=q[3]
		var t=fposmod(q[4]+cat_time*q[6],2.)
		var p=a.lerp(b,1.-abs(1.-t))
		q[0].visible=viewer.distance_squared_to(p)<range_squared
		if not q[0].visible: continue
		var f=sin(cat_time*5.4*q[5]+q[4])
		q[0].position=p+Vector3.UP*(.018-.053*abs(f))
		q[0].rotation.y=q[7]+(PI if t>1. else 0.)
		for j in 2:
			q[1][j][0].rotation.x=.365*f*(j*2-1)
			q[1][j][1].rotation.x=-.417*f*(j*2-1)

func mount(state):
	riding=state
	ride.visible=state
	naiwa.cancel()
	naiwa.position=Vector3.ZERO
	naiwa.rotation.z=0
	if state:
		naiwa.rotation.y=yaw
		pitch=max(.19,pitch)
	ride.rotation=Vector3(0,naiwa.rotation.y,0)

func ride_step(axis,dt,old):
	var diff=player.position-old
	var advance=Vector2(diff.x,diff.z).length()
	if axis.length()>.15:
		ride.rotation.y=lerp_angle(ride.rotation.y,atan2(-axis.x,-axis.z),min(1.,dt*9.3))
	for i in 2: rotor[i].rotation.x-=advance/.3444
	naiwa.cycle_angle=fposmod(naiwa.cycle_angle+advance/1.39,TAU)
	rotor[2].rotation.x=-naiwa.cycle_angle
	naiwa.rotation.y=ride.rotation.y

var freerot=Vector2.ZERO
var stash_photo
var action_text=""
var prompt=""
var food=""
var tray_time=0.
var picture_saved=false
func message(t):
	feedback=t
	notice_timer=2.85

func reset_modes():
	guardian.reset_motion()
	festival.clear()
	naiwa.end_form(self)
	naiwa.reset_attack()
	shop.reset()
	carried.visible=false
	tray_time=0.
	pet_happy=0.
	manual=false
	if photomode:leave_photo()
	if seated:stand()
	if room_no!=-1:
		first_person=false
		room_no=-1
		indoor=""
	mount(false)
	player.velocity=Vector3.ZERO
	first_view_visible(not first_person)
	cam.fov=66
	cam.near=.075
	cam.far=2600

func door_enter(i):
	if i in [1,2]:shop.reward(3)
	naiwa.cancel()
	if riding:mount(false)
	saved_entry=[player.position,yaw,pitch,zoom,first_person,guiding]
	indoor=ROOM_KEYS[i]
	room_no=i
	guiding=false
	first_person=true
	zoom=3.5
	pitch=.062
	yaw=0
	cam.fov=72
	cam.near=.043
	cam.far=76
	naiwa.rotation.y=0
	player.velocity=Vector3.ZERO
	player.position=Vector3(ROOM_X[i],.071,ROOM_Z[i]-1.76)
	message("进入"+indoor+"   ·   Q 返回室外")

func door_leave():
	if seated:stand()
	if room_no<0:return
	room_no=-1
	indoor=""
	player.position=saved_entry[0]
	player.velocity=Vector3.ZERO
	yaw=saved_entry[1]+PI
	pitch=.16
	zoom=saved_entry[3]
	first_person=saved_entry[4]
	guiding=saved_entry[5]
	cam.fov=66
	cam.near=.074
	cam.far=2600
	naiwa.rotation.y=yaw
	first_view_visible(not first_person)
	message("已返回室外")

func stand():
	served.visible=false
	seated=false
	player.position=sit_position
	yaw=sit_rotation
	first_person=saved_mode
	naiwa.position=Vector3.ZERO
	naiwa.rotation.y=yaw
	naiwa.rotation.z=0
	first_view_visible(not first_person)
	pitch=.1

func sit():
	if seated:
		stand()
		return
	var seat=seat_list[action_id]
	sit_position=player.position
	sit_rotation=yaw
	saved_mode=first_person
	first_person=true
	player.position=seat[0]
	player.velocity=Vector3.ZERO
	naiwa.position=Vector3.ZERO
	yaw=seat[1]
	naiwa.rotation.y=yaw
	pitch=.085
	seated=true
	if room_no==3:shop.reward(4)
	if carried.visible and abs(player.position.x+375)<15 and abs(player.position.z+777)<24:
		pitch=.365
		served.visible=true
		served.rotation.y=yaw
		served.position=player.position+Vector3.FORWARD.rotated(Vector3.UP,yaw)*1.03
		served.position.y=1.068
		carried.visible=false
		shop.reward(2)
		message("开饭了   ·   "+food)
		tray_time=5.
	else: message("休息一下   ·   E 起身")

func near_action():
	action_id=-1
	action_text=""
	prompt=""
	if overview or photomode or manual:return
	if seated:
		action_text="stand"
		prompt="起身"
		return
	var p=player.position
	if riding or guardian.flying:return
	if room_no==-1:
		for j in DOORS.size():
			if abs(p.x-DOORS[j].x)<4.75 and p.distance_to(DOORS[j])<6.6 and (p.z-DOORS[j].z)*DOOR_SIDE[j]>-.58:
				action_text="door"
				prompt="进入"+ROOM_KEYS[j]
				action_id=j
				return
		for i in companions.size():
			if companions[i][0].position.distance_to(p)<3.55:
				action_text="cat"
				action_id=i
				prompt="摸摸小猫"
				return
		if abs(abs(p.x+375)-18.8)<3.8 and abs(p.z+777)<15.78:
			action_id=clampi(int((p.z+792.6)/7.8),0,3)+(4 if p.x> -375 else 0)
			action_text="meal"
			prompt="取餐  ·  "+kiosk_items[action_id]
			return
		for machine in machines:
			if not machine[1].disabled and abs(p.y)<2.5 and Vector2(p.x,p.z).distance_to(machine[0])<2.25:
				action_text="tea"
				prompt="拿一瓶橘子汽水" if shop.boost<=0. else "汽水加速中"
				return
	elif p.z>ROOM_Z[room_no]-1.25:
		action_text="exit";prompt="返回室外";return
	var limit=2.08 if room_no<0 else 1.65
	for j in seat_list.size():
		var d=seat_list[j][0].distance_to(p)
		if d<limit:
			limit=d
			action_id=j
			action_text="sit"
			prompt="坐下用餐" if carried.visible and abs(p.x+375)<16 and abs(p.z+777)<25 else "坐下"

func interact():
	near_action()
	match action_text:
		"door":door_enter(action_id)
		"exit":door_leave()
		"cat":
			shop.reward(1)
			cats_met[action_id]=true
			write_book()
			pet_target=action_id
			pet_happy=1.46
			message(CAT_NAMES[action_id]+"   ·   喵！    已认识 "+str(cats_met.size())+" / "+str(companions.size())+" 只校园猫")
			chirp(2)
		"sit":sit()
		"stand":stand()
		"meal":
			food=kiosk_items[action_id]
			carried.visible=true
			tray_time=58.
			message("已取餐   ·   "+food+"     可以去座位旁按 E 坐下")
			chirp(1)
		"tea":
			if shop.boost<=0.:
				shop.boost=60.
				message("冰凉的橘子汽水！  ·  步行速度提升 50%  /  60 秒")
				chirp(1)
			else:message("汽水还在生效，稍后再来吧")
		_:message("靠近楼门、座位、档口或小猫时按 E")

func enter_photo():
	stash_photo=[cam.position,yaw,pitch,cam.fov,clean]
	freerot=Vector2(yaw,pitch)
	photomode=true
	clean=false
	hiding=first_person
	first_view_visible(not hiding)
	notice_timer=0.

func first_view_visible(on):
	guardian.visible=on and guardian.active
	naiwa.visible=on and role==Role.FROG
	atri.visible=on and role==Role.ATRI
	ride.visible=riding and on

func leave_photo():
	photomode=false
	cam.position=stash_photo[0]
	yaw=stash_photo[1]
	pitch=stash_photo[2]
	cam.fov=stash_photo[3]
	clean=stash_photo[4]
	first_view_visible(not first_person)

func photo_step(dt):
	cam.rotation=Vector3(-freerot.y,freerot.x,0)
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return
	var delta=Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var s=28.0 if Input.is_key_pressed(KEY_SHIFT) else 7.4
	if room_no!=-1:s=2.8
	var motion=cam.basis*delta.normalized()*dt*s
	cam.position+=motion
	if room_no!=-1:
		var x=ROOM_X[room_no]
		var w=ROOM_W[room_no]-.39
		var z=ROOM_Z[room_no]-.55
		cam.position=cam.position.clamp(Vector3(x-w,.33,-z),Vector3(x+w,3.76,z))
	else:
		cam.position=cam.position.clamp(Vector3(-727,.35,-1118),Vector3(1277,315,363))
		

func save_photo():
	if picture_saved:return
	picture_saved=true
	ui.visible=false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic=get_viewport().get_texture().get_image()
	var root=OS.get_executable_path().get_base_dir()+"/Photos" if OS.has_feature("template") else "user://Photos"
	DirAccess.make_dir_recursive_absolute(root)
	var name="SDUT_"+Time.get_datetime_string_from_system().replace(":","-")+"_"+str(Time.get_ticks_msec())+".png"
	var result=pic.save_png(root+"/"+name)
	ui.visible=true
	picture_saved=false
	message("已保存到 Photos 文件夹" if result==OK else "照片未能保存")

func consume_input(e):
	if deck.handle(e):return true
	if not (manual or photomode or overview or shop.opened) and e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==96 or e.physical_keycode==96 or (e.keycode==KEY_TAB and e.ctrl_pressed):
			select_role((role+1)%ROLE_NAMES.size())
			return true
		if role==Role.ATRI and e.keycode in [KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_BACKSPACE]:
			message("亚托莉    ·    U 挥手    I 鞠躬    X 转圈    Z 正面")
			return true
	if guardian.handle(e):return true
	if role==Role.FROG and naiwa.combat_input(self,e):return true
	if festival.handle(e):return true
	if shop.handle(e):return true
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.keycode
		if k==KEY_ESCAPE and manual:
			manual=false
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if overview else Input.MOUSE_MODE_CAPTURED
			return true
		if k==KEY_L and not photomode:
			manual=not manual or (journal_open!=(k==KEY_L))
			journal_open=k==KEY_L
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if manual or overview else Input.MOUSE_MODE_CAPTURED
			return true
		if manual:return true
		if k==KEY_O:
			muted=not muted
			sound_update()
			message("静音" if muted else "环境声音已开启")
			return true
		if k==KEY_C:
			low_detail()
			return true
		if k==KEY_Y:
			realtime=not realtime
			message("自动昼夜已开启   ·   一天约 10 分钟" if realtime else "已暂停时间")
			return true
		if k==KEY_G:
			change_weather((climate+1)%3)
			message(["晴天","小雨","飘雪"][climate])
			return true
		if k==KEY_F12 or (photomode and k==KEY_ENTER):
			save_photo()
			return true
		if k==KEY_P and not overview:
			if photomode:leave_photo()
			else:enter_photo()
			return true
		if photomode:
			if k==KEY_ESCAPE:leave_photo();return true
			if k==KEY_X:
				hiding=not hiding
				first_view_visible(not hiding)
				return true
			return k not in [KEY_H,KEY_T,KEY_F11]
		if role==Role.ATRI and k in atri.GESTURES and not overview:
			atri.gesture(k,self)
			return true
		if k in [KEY_U,KEY_I,KEY_Z,KEY_X] and not overview:
			if riding or seated or carried.visible or (k==KEY_X and Vector2(player.velocity.x,player.velocity.z).length()>.12):
				message("空手站稳后就可以摆动作了")
			else:
				first_person=false
				naiwa.gesture(k,yaw)
				if k in [KEY_Z,KEY_X] or zoom>4.6:
					zoom=3.24
					pitch=.05
			return true
		if k==KEY_M:
			if seated:stand()
			if room_no!=-1:door_leave()
			if riding:mount(false)
		if not overview:
			if k==KEY_Q and (seated or room_no!=-1):
				if room_no!=-1:door_leave()
				else:stand()
				return true
			if k==KEY_E:interact();return true
			if k==KEY_V:
				first_person=not first_person
				pitch=.06
				first_view_visible(not first_person)
				return true
			if k==KEY_N and (seated or room_no!=-1):return true
			if k==KEY_B:
				if seated or room_no!=-1: message("到室外空地再骑车")
				elif not riding and abs(player.position.x+375)<61 and abs(player.position.z+777)<36:message("请在餐厅外骑车")
				else:
					mount(not riding)
					first_person=false
					carried.visible=false
					if riding: chirp(1)
				return true
	if manual:return true
	if photomode:
		if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			freerot.x-=e.relative.x*.0027
			freerot.y=clamp(freerot.y+e.relative.y*.0027,-1.54,1.55)
		if e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_WHEEL_UP:cam.fov=maxf(cam.fov-3,22)
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:cam.fov=minf(cam.fov+3,105)
			if e.button_index==MOUSE_BUTTON_LEFT:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		return true
	return false

func eye_view(p):
	cam.position=p+Vector3.UP*(2.18 if riding else (.94 if seated else [1.61,1.79,1.35][role]))
	cam.rotation=Vector3(-pitch,yaw,0)
	naiwa.visible=false

func low_detail():
	reduced=not reduced
	grove.reduce_detail(reduced)
	meadow.quality(reduced)
	terrace.quality(reduced)
	passage.quality(reduced)
	for shrub in garden_mats:shrub.set_shader_parameter("economy",reduced)
	for entry in rounded_scenery:
		entry[0].mesh=entry[1][1 if reduced else 0]
	for finish in finishes:
		finish.set_shader_parameter("economy",reduced)
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if reduced else Viewport.MSAA_2X
	water_mesh.material=water_simple if reduced else water_mirror
	wet_finish()
	cam.environment.ssr_enabled=not reduced
	cam.environment.ssil_enabled=not reduced
	cam.environment.ssao_enabled=not reduced
	cam.environment.glow_enabled=not reduced
	daylight.directional_shadow_max_distance=68. if reduced else FINE_SHADOW_RANGE
	daylight.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if reduced else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	daylight.directional_shadow_split_1=0.28 if reduced else 0.08
	for item in small_scenery:
		item.visibility_range_end=255. if reduced else SCENERY_RANGE
	last_lamp=Vector3.INF
	message("流畅模式" if reduced else "精细模式")

func world_step(dt):
	if photomode:notice_timer=maxf(0.,notice_timer-dt)
	step_sky(dt)
	step_life(dt)
	near_action()
	if riding and abs(player.position.x+375)<60 and abs(player.position.z+777)<35:
		mount(false)
		message("进入餐厅，已自动下车")
	if tray_time>0.:
		tray_time-=dt
		if tray_time<=0:
			carried.visible=false
			served.visible=false
	sound_step(dt)


func pill_text(x,y,key,desc):
	var length=font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var width=maxf(length+12.,34.)
	panel(x,y,width,30,"2f535c")
	label(key,x+(width-length)/2,y+21,16,"fbd483")
	label(desc,x+width+11,y+22,17,"e2eff0")

func fullscreen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func hud():
	var w=ui.size.x
	var h=ui.size.y
	var ink="102a35e8"
	if manual:
		if shop.opened:shop.draw(w,h)
		elif journal_open:journal(w,h)
		elif deck.opened:deck.menu()
		return
	if clean and not overview:return
	if photomode:
		panel(w*.5-438,h-74,876,46,ink)
		label("拍照    WASD 移动    Q / E 升降    滚轮 调焦    X 角色    T 光线    Enter 保存    P 退出",w*.5-411,h-44,18)
		if notice_timer>0:
			panel(w*.5-150,42,300,45,ink)
			label(feedback,w*.5-130,72,18,"ffda8c")
		return
	if overview:
		panel(24,24,245,62,ink)
		label("稷下漫步   /   西校区",45,64,21,"ffda8c")
		map_ui(w,h,ink)
		return
	guardian.wake.draw(self,Vector2(w,h)*.5,w,h)
	deck.status(w,h)
	guide_ui(w,h)
	if naiwa.titan:
		naiwa.titan_hud(self,w,h)
		return
	shop.bar(w,h)
	festival.draw(w,h)
	if action_text!="" or riding:
		var desc=prompt if not riding else "下车"
		var pw=font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+77
		panel(w/2-pw/2,h-137,pw,45,ink)
		pill_text(w/2-pw/2+13,h-130,"B" if riding else "E",desc)
	guardian.draw(w,h)
	if pet_happy>.0 and pet_target!=null:
		var pos=companions[pet_target][0].position+Vector3.UP*1.56
		if not cam.is_position_behind(pos) and cam.position.distance_to(pos)<30:
			var uv=cam.unproject_position(pos)
			label("♥",uv.x-15,uv.y,34,"ff7658")
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not qa:
		panel(w/2-217,h/2-28,434,51,ink)
		label("点击空白处继续探索    ·    F1  打开设置",w/2-181,h/2+6,19)


func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(guardian) and guardian.active:
		guardian.reset_fx()

var muted=false
var fx=[]
var air
var rainloop
var music_clock=5.8
var bounce=0.
var soundseed=RandomNumberGenerator.new()
func clip(kind,len_sec,loop=false):
	var rate=22050
	var total=int(len_sec*rate)
	var bytes=PackedByteArray()
	bytes.resize(total*2)
	var lp=0.
	var hp=0.
	var f=0.
	for i in total:
		var t=float(i)/rate
		var u=t/len_sec
		var noise=soundseed.randf_range(-1.,1.)
		lp=lerpf(lp,noise,.038)
		hp=lerpf(hp,noise,.29)
		var v=0.
		match kind:
			0:v=(lp*.68+hp*.15)*(.72+.18*cos(TAU*u*2)+.093*cos(TAU*u*5))
			1:v=(hp*.49+noise*.1)*(.86+.13*cos(TAU*u*4))+(noise*.64 if soundseed.randf()<.014 else 0.)
			2:v=(lp*1.1+hp*.26+sin(TAU*(117-60*t)*t)*.25)*exp(-23*t)
			3:v=(sin(TAU*1155*t)+sin(TAU*1860*t)*.57+sin(TAU*2238*t)*.22)*exp(-6.4*t)*.51
			4:
				f+=TAU*(550+137*sin(u*PI*1.42)+22*cos(t*28))/rate
				v=(sin(f)+.2*sin(f*2)+.1*sin(f*3))*sin(PI*u)*.5
			5:
				f+=TAU*(2220+685*sin(t*26.5)+125*cos(t*66))/rate
				v=sin(f)*pow(maxf(0.,sin(28*t)),1.3)*sin(u*PI)*.55
		v*=minf(1.,i/50.)*minf(1.,(total-i)/70.)
		bytes.encode_s16(i*2,clampi(int(30000*v),-32767,32767))
	var s=AudioStreamWAV.new()
	s.mix_rate=rate
	s.format=AudioStreamWAV.FORMAT_16_BITS
	s.data=bytes
	if loop:
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_end=total
	var node=AudioStreamPlayer.new()
	add_child(node)
	node.stream=s
	return node
func setup_audio():
	soundseed.seed=712
	air=clip(0,3.,true)
	rainloop=clip(1,2.,true)
	fx=[clip(2,.16),clip(3,.85),clip(4,.5),clip(5,.69)]
	for node in fx:node.volume_db=-22
	sound_update()
func sound_update():
	naiwa.laugh_voice.volume_db=-80. if muted or qa else -4.
	if muted or qa or DisplayServer.get_name()=="headless":
		air.stop()
		rainloop.stop()
		for node in fx:node.stop()
	else:
		air.volume_db=-21.
		rainloop.volume_db=-80.
		air.play()
		rainloop.play()
func chirp(i):
	if not muted and not qa and DisplayServer.get_name()!="headless":fx[i].play()
func sound_step(dt):
	if muted or qa:return
	var quiet=indoor!="" or manual
	air.volume_db=-42 if quiet else -20
	rainloop.volume_db=(-27 if quiet else -16) if climate==1 else -80
	if quiet or overview or photomode:return
	music_clock-=dt
	if music_clock<0 and night<.3 and climate==0:
		music_clock=soundseed.randf_range(8.,16.)
		chirp(3)
	bounce-=dt
	if not seated and not riding and player.is_on_floor() and Vector2(player.velocity.x,player.velocity.z).length()>1. and bounce<=0:
		fx[0].pitch_scale=soundseed.randf_range(.9,1.17)
		bounce=.33 if player.velocity.length()<7 else .217
		chirp(0)


var shot_idx=0
func preview_step():
	frames+=1
	if frames not in [32,55,81,109,140]:return
	shot_idx+=1
	var file="user://QA/view%02d.png"%shot_idx
	print(file," ",get_viewport().get_texture().get_image().save_png(file)," factor ",shop.factor)
	match shot_idx:
		1:
			shop.coins=1000
			for i in 4:
				for j in i+1:shop.buy(i)
			shop.toggle()
		2:
			shop.buy(3)
			shop.toggle()
			shop.activate(3)
			naiwa.gesture(KEY_Z,yaw)
			zoom=3.45
		3:zoom=3.25;yaw=1.12;pitch=.085
		4:shop.toggle()
		5:get_tree().quit()

func shelves(x,z,w,style):
	var timber=["925735","865537","a16641","815237"][style]
	var jackets=["357169","d98f59","37607b","e3cb95","a54e43","48616c","739489","974632","eee7cf"]
	var bays=roundi(w/1.25)
	var step=w/bays
	box(x,1.48,z,w,2.96,.57,timber,0,true)
	box(x,1.47,z+.295,w-.09,2.86,.06,"553b2c")
	box(x,3.03,z,w+.18,.14,.88,BIRCH)
	for f in range(6):
		var y=.2+f*.46
		box(x,y,z+.14,w,.06,.87,OAK)
		for k in range(bays):
			var start=x-w*.5+step*k
			if f==0:box(start,1.51,z+.136,.072,2.9,.88,BIRCH)
			for b in range(12):
				var xx=start+(.088+.073*b)*step
				var h=randf_range(.261,.412)
				if b>8 and (k+f)%4==2:break
				var zz=z+randf_range(.437,.468)
				box(xx,y+.033+h*.5,zz,.067*step,h,.24,jackets.pick_random())
				if b%2==1:box(xx,y+.033+h*.72,zz+.127,.06*step,.034,.017,CREAM)
	box(x+w*.5,1.51,z+.136,.08,2.9,.88,BIRCH)
	box(x,3.32,z,w-.14,.475,.12,TEAL)
	letters(["文 学   I","艺 术   J","自 然   N","工 程   T"][style],x,3.33,z+.078,.21,CREAM)

func reading_room():
	var x=ROOM_X[3]
	var z=ROOM_Z[3]
	# Oak baffles and acoustic slats
	for i in range(-13,14):
		var xx=x+i*.72
		box(xx,4.66,0,.096,.32,2*z-.12,BIRCH)
	for s in [-1,1]:
		for i in range(10):
			box(x+s*(3.8+i*.68),2.58,-z+.23,.31,5.04,.2,OAK)
	box(x,2.51,-z+.28,7.31,4.96,.23,CHALK)
	letters("逸 夫 图 书 馆",x,3.06,-z+.419,.67,GOLD)
	letters("Y I F U    L I B R A R Y",x,2.32,-z+.42,.24,CREAM)
	for s in [-1,1]:
		box(x+2.55*s,2.33,-z+.43,1.29,.04,.05,GOLD)
		pot(x+s*3.51,.04,-z+1.09,2.43)
		shelves(x+6.94*s,-z+.68,5.4,0 if s<0 else 1)
		shelves(x+7.18*s,.84,5.25,2 if s<0 else 3)
	box(x,.676,-z+3.4,5.3,1.35,1.33,TEAL,0,true)
	box(x,1.39,-z+3.4,5.52,.14,1.48,BIRCH)
	letters("借 还 处",x,.78,-z+4.097,.35,CREAM)
	stationery(x-1.95,1.46,-z+3.512)
	pot(x+2.04,1.46,-z+3.56,.84)
	box(x,1.66,-z+3.38,.57,.363,.15,IRON)
	box(x,1.93,-z+3.38,1.1,.65,.13,DARK)
	box(x,1.93,-z+3.46,.99,.545,.03,"699e9d")
	for i in 4:box(x,2.09-i*.106,-z+3.481,.75,.032,.017,CREAM)
	for q in [-1,1]:
		for zz in [-3.97,5.21]:
			var xx=x+q*5.97
			box(xx,.99,zz,6.83,.14,1.62,BIRCH)
			box(xx,1.21,zz,6.62,.35,.096,"75a795")
			block(xx,.54,zz,6.78,1.07,1.57)
			for s in [-1,1]:
				box(xx+s*3.21,.5,zz,.16,.99,1.51,TEAL)
				for j in [-2.28,0.,2.28]:
					chair(xx+j,zz+s*1.32,0. if s>0 else PI,"37685b")
					if randf()<.6:bottle(xx+j+.65,1.068,zz+s*.52)
					for a in [-1,1]:
						box(xx+j+.23*a,1.08,zz+s*.51,.45,.052,.52,"d3a56e")
						box(xx+j+.225*a,1.11,zz+s*.51,.417,.034,.49,"fff6d8")
						for r in range(4):box(xx+j+.225*a,1.13,zz+s*.51+.064*r,.33,.008,.013,"99805f")
			for j in [-2.28,0.,2.28]:
				oval(xx+j,1.59,zz,.053,1.04,.053,GOLD,3)
				box(xx+j,2.03,zz,1.21,.19,.57,TEAL)
				box(xx+j,1.92,zz,1.11,.037,.51,"fff2bf")
			trim_light(xx,2.65,zz,1.21,6.1,"ffd49a")
		pot(x+q*8.85,.08,8.51,2.55)
	# Pendant luminaires, aligned with the central aisle
	for i in range(-2,3):
		var tz=i*3.98
		oval(x,4.35,tz,.042,1.6,.042,DARK,3)
		oval(x,3.87,tz,1.13,.36,1.13,TEAL)
		oval(x,3.69,tz,1.17,.097,1.17,GOLD)
		oval(x,3.6,tz,.98,.155,.98,"fff2bf",2)
	trim_light(x,3.52,-8.3,1.36,7.4,"ffdfac")
	trim_light(x,3.52,3.5,1.18,7.6,"ffe4c7")

func shore():
	seed(212133)
	# Clear decking, a timber balustrade and two bays of seating along the pier
	for j in range(114):
		var z=-478.8+j*.608
		box(506,.221,z,8.94,.035,.576,["ac7248","ab7850","ab7850"].pick_random())
		for s in [-1,1]:
			oval(506+s*3.75,.244,z,.057,.011,.057,IRON,3)
	for s in [-1,1]:
		for i in range(9):
			var z=-446-i*4
			var x=506+s*4.4
			if i>=7:oval(x,.59,z,.31,1.2,.31,"795743",3)
			box(x,1.31,z,.41,.18,.41,OAK)
			box(x,1.47,z,.34,.15,.34,"fff2bf")
			box(x,1.59,z,.46,.11,.46,TEAL)
			if i<8:
				for y in [.52,1.12]:box(x,y,z-2,.17,.13,4,OAK)
				for j in range(1,8):box(x,.79,z-.5*j,.066,.56,.07,"86563d")
		block(506+s*4.4,.67,-462,.21,1.33,32)
		bench(506+s*2,-477.93)
		for q in range(14):
			var tz=-477+q*2.46
			var xx=506+s*randf_range(5.8,14.5)
			if not wet(Vector3(xx,0,tz)):continue
			for j in 12:
				var a=randf()*TAU
				var r=randf()*2.76
				var tx=xx+cos(a)*r
				var zz=tz+sin(a)*r
				if not wet(Vector3(tx,0,zz)):continue
				var w=randf_range(.36,.91)
				oval(tx,.144+randf()*.024,zz,w,.033,w*.8,["688e46","56874f","7aa459"].pick_random(),3)
				if j%5!=1:continue
				oval(tx,.26,zz,.049,.32,.049,"528439",3)
				for k in 7:
					oval(tx+.125*cos(k*.898),.394,zz+.125*sin(k*.898),.18,.223,.19,"ffd0cc" if j%2 else "fa989b",2)
				oval(tx,.451,zz,.19,.17,.19,"ffc852",2)
		for j in range(26):
			var x=506+s*randf_range(6,49)
			for i in range(27):
				var z=-445-i*1.31
				if wet(Vector3(x,0,z)):
					oval(x,.31,z,randf_range(1,3.1),.91,1.73,["a3967e","8d8271","797970"].pick_random(),2)
					for m in range(8):
						var base=Vector3(x+randf_range(-.8,.8),.07,z-.6)
						var tip=base+Vector3(randf_range(-.38,.38),randf_range(.5,1.8),0)
						rod(base,tip,.063,"759040")
						if m%3==1:oval(tip.x,tip.y,tip.z,.087,.384,.088,"955231",3)
					break
	for j in range(2):
		box(506,.52+j*.6,-478.71,8.92,.12,.16,OAK)
	for i in range(-8,9):box(506+i*.5,.79,-478.71,.064,.59,.085,OAK)
	block(506,.7,-478.71,8.9,1.4,.23)
	for i in range(6):
		for k in range(9):
			oval(410+i*4,.51,-447.2+k*.94,1.7,.98,1.45,"708742",2)
	# Terrace and approach to the pavilion
	box(429,.086,-432,11,.082,7,WALK)
	box(425,.071,-421,5,.058,24,WALK)
	for j in 7:
		for s in [-1,1]:
			oval(425+s*3.7,.63,-412-j*2,1.65,1.21,2.14,"638048",2)
	for z in [-436,-428]:
		lamp(423,z)
		for j in range(6):
			var xx=439.5+j*7
			oval(xx,4.13,z+.98*(-1 if z>-432 else 1),.03,1.06,.03,IRON,3)
			oval(xx,3.68,z+.98*(-1 if z>-432 else 1),.57,.69,.57,"ffd59a",2)

# Offline travel book. Preview screenshots and editor test runs do not touch a player's file.
var stamps={}
var journal_open=false
var record_path=""
var record_ok=true
const CAT_AREAS=["21 号公寓","第四餐厅","5 号楼","3 号楼","图书馆","稷下湖","鸿远楼"]
const CAT_NAMES=["橘宝","芝麻","团子","麦芽","小墨","云朵","年糕"]
func load_book():
	if record_path=="" or not FileAccess.file_exists(record_path):return
	var cfg=ConfigFile.new()
	if cfg.load(record_path)!=OK:
		record_ok=false
		return
	for i in SPOTS.size():
		if cfg.get_value("places",str(i),false)==true:stamps[i]=true
	for i in CAT_NAMES.size():
		if cfg.get_value("cats",str(i),false)==true:cats_met[i]=true

func write_book():
	if record_path=="" or not record_ok:return
	var cfg=ConfigFile.new()
	for i in stamps:cfg.set_value("places",str(i),true)
	for i in cats_met:cfg.set_value("cats",str(i),true)
	record_ok=cfg.save(record_path)==OK

func book_update():
	if overview or manual or photomode or room_no!=-1 or stamps.size()==SPOTS.size():return
	if not stamps.has(place) and player.position.distance_to(SPAWNS[place])<32:
		stamps[place]=true
		write_book()
		if notice_timer<=0. and stamps.size()>1 and not guiding and not qa:
			message("打卡   "+SPOTS[place]+"     ·     "+str(stamps.size())+" / 16      L  查看手帐")

func journal(w,h):
	var x=(w-928)/2
	var y=(h-612)/2
	ui.draw_rect(Rect2(0,0,w,h),Color("081b27aa"))
	panel(x,y,928,612,"102e38fc")
	label("校园手帐",x+40,y+62,33,"fff2ce")
	label("西校区    /    漫步足迹",x+227,y+57,18,"b7dcd5")
	label("L    收起",x+803,y+56,18,"ffdc9a")
	ui.draw_line(Vector2(x+39,y+89),Vector2(x+883,y+89),Color("446670"))
	label("地标打卡      "+str(stamps.size())+" / 16",x+40,y+131,20,"ffdc99")
	label("校园猫      "+str(cats_met.size())+" / 7",x+615,y+131,20,"ffdc99")
	for i in SPOTS.size():
		var px=x+40+(i/8)*271
		var py=y+151+(i%8)*46
		var lit=stamps.has(i)
		panel(px,py,255,44,"245552" if lit else "1c3942")
		ui.draw_circle(Vector2(px+26,py+22),15,Color("efd094" if lit else "34505b"))
		label("%02d"%(i+1),px+17,py+28,15,"20353c" if lit else "aac2bf")
		label(SPOTS[i],px+57,py+29,18,"f7eed7" if lit else "91adac")
	for i in CAT_NAMES.size():
		var px=x+612
		var py=y+151+i*53
		var met=cats_met.has(i)
		panel(px,py,267,44,"553f37" if met else "1c3942")
		var tint=Color(["e29656","d5d9ce","ccc0ab"][i%3] if met else "5a777e")
		var pt=Vector2(px+25,py+23)
		ui.draw_circle(pt,11,tint)
		for d in [-1,1]:
			ui.draw_colored_polygon(PackedVector2Array([pt+Vector2(d*11,-2),pt+Vector2(d*10,-14),pt+Vector2(d,-6)]),tint)
			ui.draw_circle(pt+Vector2(d*5,0),1.7,Color("0c2834"))
		label(CAT_NAMES[i] if met else "？",px+51,py+29,18,"ffdb96" if met else "98acad")
		label(CAT_AREAS[i],px+134,py+29,17,"d3e1d9" if met else "89a9a9")
	ui.draw_line(Vector2(x+39,y+535),Vector2(x+883,y+535),Color("446670"))
	var tip="到达地标自动盖章。靠近小猫按 E 认识它。"
	if cats_met.size()==7 and stamps.size()==16:tip="16 处足迹，7 位猫朋友。今天的校园漫步圆满完成！"
	label(tip,x+41,y+577,17,"d0dfd6")
	label("本机自动保存" if record_path!="" and record_ok else "本次游玩记录",x+742,y+577,16,"aacfcb")


# Library plaza and the approach through the teaching district.
func forecourt():
	seed(23356)
	for s in [-1,1]:
		for k in [0,1]:
			var x=(24+15*k)*s
			# Stone planters with slatted seats, trees and flowering borders
			var z=14.3
			box(x,.27,z,10.4,.52,6.2,"cdbfb1",0,true)
			box(x,.57,z,10.72,.134,6.52,"e7ddcd")
			# Recessed granite footing and cap. Keep all the paving unobstructed.
			box(x,.15,z,10.46,.126,6.26,"5c646d")
			box(x,.462,z,10.47,.064,6.27,"847d70")
			for side in [-1,1]:
				for joint in range(-4,5):
					box(x+joint*1.14,.636,z+side*3.11,.025,.009,.305,"847d70")
				for j in range(-2,3):
					box(x+side*5.2,.636,z+j*1.14,.31,.009,.025,"847d70")
			box(x,.664,z,9.92,.065,5.87,"79543a")
			for j in range(3):
				grove.plant(x-3.48+3.48*j,z,randf_range(7.1,10.7),[1,5,0][j])
			for j in range(39):
				var xx=x+randf_range(-4.61,4.61)
				var tz=z+randf_range(-2.59,2.59)
				oval(xx,.91,tz,1.27,.8,1.34,["4f7a43","447349","6d9347"].pick_random(),2)
				for n in 3:
					oval(xx+randf_range(-.37,.37),1.31,tz+.28*(n-1),.26,.235,.26,["e98c52","ffeabe","cf5956"].pick_random(),2)
			bench(x,z+3.66)
			lamp(x+s*5.98,z+3.51)
			for q in [-1,1]:
				var bx=x+q*3.16
				for support in [-1,1]:
					box(bx+support*1.21,.26,z+3.71,.128,.35,.64,DARK)
					box(bx+support*1.21,.121,z+3.71,.22,.063,.71,"69727c")
				box(bx,.385,z+3.71,3.08,.072,.572,"5c646d")
				for j in range(6):
					var bz=z+3.71+(j-2.5)*.127
					box(bx,.466,bz,3.12,.092,.112,["a36038","ac7248","ab7850"][j%3])
					for end in [-1,1]:
						box(bx+end*1.21,.515,bz,.032,.009,.032,"69727c")
		for i in range(3):
			var x=s*(57+i*19)
			for j in range(2):
				var z=6+29*j
				for k in range(-1,2):
					tree(x+k*5,z+randf_range(-2.2,2.2),randf_range(8,13))
				oval(x,.26,z,15,.53,7,"578442",2)
			for j in range(6):
				var zz=14+j*1.2
				oval(x+7,.47,zz,1.96,.92,1.98,"639049",2)
		# Open metal sunshades, vertical fins and rooftop vents
		for i in range(3,21):
			var a=s*(.107+i*.042)
			for h in [5.25,14.45,23.65]:
				box(sin(a)*146.76,h,cos(a)*146.76-146,5.96,.13,1.84,"d7c49f",a)
			if i%3==2:
				var r=135
				var px=sin(a)*r
				var pz=cos(a)*r-146
				box(px,27.91,pz,5.16,1.48,3.21,STONE,a)
				for k in [-1,1]:
					var tx=px+k*1.21*cos(a)
					var tz=pz-k*1.21*sin(a)
					oval(tx,28.68,tz,1.87,.15,1.87,IRON)
					oval(tx,28.79,tz,1.48,.123,1.48,"758384",3)
		for j in range(6):
			var p=Vector3(s*11.18,3.94-j*.48,1.3)
			rod(p,p+Vector3(0,.68,-2.04),.087,IRON)
		for j in range(5):
			var x=s*(1+j*2)
			box(x,1.48,-1.235,.055,2.78,.12,TEAL)
			box(x-s*.25,1.36,-1.108,.056,.87,.121,GOLD)
		box(4*s,3.02,-1.21,8.12,.13,.15,MILK)
		box(4*s,4.57,.4,6.73,.12,.58,"fff2bf")
		for j in range(10):
			var x=s*(2+j*1.12)
			oval(x,5.99,-1.43,.095,1.73,.095,IRON,3)
		for j in range(18):
			var zz=63+j*6.65
			if abs(zz-96)<9:continue
			for k in [1,2]:
				if j%3==k:tree(s*(28+13*k),zz+randf_range(-2.4,2.4),randf_range(7.,15.))
			oval(s*21,.58,zz,2.65,1.29,6.75,"507842",2)
		info_case(s*19.4,32,"图 书 馆   /   阅 览 室")
		for j in range(8):
			var z=-176-j*21.8
			if abs(z+245)<10:continue
			for k in range(13):
				oval(s*(8.9+randf_range(-.6,.6)),.36,z+randf_range(-4.,4.),1.81,.82,1.32,"5b8146",2)
			bench(s*10,z+6.1)
	for j in range(-14,15):
		for z in [7,25]:
			box(j*1.01,.101,z,.918,.016,.24,"8e806e")
	# A narrow central guide strip set flush with the paving.
	for j in range(12):
		for i in range(-2,3):
			box(i*.086,.106,2.7+j*2.7,.043,.025,2.55,"c89955")
# Match the visible deck or paving without adding hundreds of physical step edges.
var paving={}
func paving_piece(x,z,w,d,top,angle,is_oval,lane=false):
	if top<=.008 or top>.249 or w*d<1.8 or w<.31 or d<.31:return
	var extent=Vector2(w,d)*.5
	var half=(extent if angle==0 else Vector2.ONE*extent.length())+Vector2.ONE*2.2
	var item=[Vector2(x,z),extent,top,angle,is_oval,lane]
	for i in range(floori((x-half.x)/24.),floori((x+half.x)/24.)+1):
		for j in range(floori((z-half.y)/24.),floori((z+half.y)/24.)+1):
			var key=Vector2i(i,j)
			if not paving.has(key):paving[key]=[]
			paving[key].append(item)
func surface_lift(p):
	var v=Vector2(p.x,p.z)
	var top=0.
	for plane in paving.get(Vector2i(floori(v.x/24.),floori(v.y/24.)),[]):
		if plane[2]<=top:continue
		var offset=(v-plane[0]).rotated(plane[3]).abs()/plane[1]
		if (offset.length_squared()<=1. if plane[4] else maxf(offset.x,offset.y)<=1.):top=plane[2]
	return top+.012




func scenic_details():
	# South gate, sandstone piers, guard rails and traffic islands.
	var ivory="ede7d8"
	for k in [-1,1]:
		for i in range(-4,5):
			var width=4.1-abs(i)*.75
			box(710+2.34*i,.096,335,.085,.012,width*2.8,"dfaa35",k*PI*.25)
		box(710,.096,335+k*4.14,22.,.012,.112,"dfaa35")
		box(710+k*11.,.096,335,.12,.012,8.4,"dfaa35")
		for lane in [4.,12.]:
			var x=710+lane*k
			box(x,.095,350,.28,.019,6.8,ivory)
			for wing in [-1,1]:
				box(x+wing*.7,.095,350+k*2.1,.31,.019,3.,ivory,k*wing*-.51)
		for i in range(4):
			box(710+8*k,.086,342+6*i,.15,.017,3.75,ivory)
		box(710+16.68*k,.082,345,.18,.018,39.,ivory)
	for side in [-1,1]:
		var x=710+side*26
		for y in [1.6,12.35,17.94,20.58]:
			box(x,y,310,7.95,.19,8.27,"8b5644")
		for k in [-1,1]:
			box(x+k*2.71,7,313.6,.26,10.64,.21,"e0a889")
			box(x+k*3.24,8.1,310,.26,14.1,6.6,"985842")
		box(x,7.02,313.57,4.83,10.46,.18,"b67a64")
		for j in range(2,13):box(x,j,313.68,4.86,.031,.037,"86523f")
		for j in [-1.42,0.,1.42]:box(x+j,7.,313.69,.027,10.42,.04,"895541")
		box(710+side*14.9,.16,310,4.7,.28,23,STONE)
		for k in [-1,1]:
			var tx=710+side*14.9+k*2.26
			for j in 27:
				box(tx,.78,299.6+j*.8,.067,1.07,.069,ivory)
			for y in [.39,1.19]:box(tx,y,310,.09,.091,21.2,ivory)
		var booth=710+side*14.9
		box(booth,1.,316,2.85,1.5,3.1,ivory,0,true)
		box(booth,2.21,316,2.78,1.24,3.,GLASS)
		box(booth,2.97,316,3.37,.26,3.48,DARK)
		for k in [-1,1]:
			for j in [-1,1]:box(booth+k*1.36,2.21,316+j*1.48,.12,1.3,.12,ivory)
		for j in 13:
			box(710+side*4.09,.126,300+j*2,.24,.19,1.95,"e7bb45" if j%2 else DARK)
		for j in 11:
			box(710+side*(28.+j*2.98),.31,46.,1.87,.51,1.84,"a6795b")
			oval(710+side*(28.+j*2.98),.86,46.,2.4,1.24,2.23,"506638",2)
		box(710+side*30,.091,94,39,.027,59,"75a45e")
		for j in range(48,137,6):
			oval(710+side*9,.45,j,1.54,.93,5.8,"517040",2)
		for j in range(30):
			var xx=710+side*(.34+j*.353)
			oval(xx,.29,147.92,.92,.42,1.4,"466539",2)
			for k in 8:
				var a=j*13.72+k*2.47
				var fx=xx+.19*sin(a)
				var fz=148.4-k*.37+.21*cos(a)
				var fy=.53+.085*cos(3.*a)+k*.014
				oval(fx,fy,fz,.254,.174,.247,["ac1935","ea4756","c82948","f8b168"][int(absf(a*13))%4],2)
				oval(fx,fy+.069,fz,.081,.035,.085,"ffc74c",3)
	box(710,3.,35.,17.9,6.,1.8,GLASS,0,true)
	box(710,8.,45.55,18.,3.5,2.1,"c38f86")
	sign3("鸿   远   楼",710,8.4,46.78,1.35,GOLD)
	sign3("Hongyuan Building",710,7.32,46.78,.51,GOLD)
	box(710,6.1,42.3,18.,.35,11.,STONE)
	for j in range(-4,5):
		box(710+j*1.95,3.,36.,.13,6.,.33,ivory)
	for j in 5:box(710,.065+j*.068,49.-j*.48,16.,.13+j*.136,.5,STONE)
	# Library grid, canopy and entrance doors.
	sign3("Y I F U    L I B R A R Y",0,11.14,-3.11,.7,GOLD)
	for j in range(-9,10,2):
		box(j,2.24,-2.48,1.85,4.34,.11,GLASS)
		box(j,2.2,-2.39,.052,4.24,.092,ivory)
		box(j+.16,1.34,-2.27,.056,.76,.084,GOLD)
	for k in [-1,1]:
		for j in range(5):box(k*(12.86+j*.43),13.,-.36,.15,26.,.35,STONE)
		for z in range(6,36,6):
			box(k*12.7,.27,z,3.15,.48,3.7,STONE)
			oval(k*12.7,.86,z,3.34,1.38,3.83,"4d6e41",2)
	box(403,.099,-521,6.,.069,19.,WALK)
	box(403,.099,-614,6.,.069,9.,WALK)
	# White stone arch across the western arm of the lake.
	for side in [-1,1]:
		for i in 2:
			var high=4.35 if i==0 else 1.87
			var low=1.87 if i==0 else -.08
			var run=20.25
			var slope=atan((high-low)/run)*side
			var slab=CollisionShape3D.new()
			slab.shape=BoxShape3D.new()
			slab.shape.size=Vector3(6.,.36,run/cos(slope)+.08)
			solids.add_child(slab)
			slab.rotation.x=slope
			slab.position=Vector3(403.,(high+low)*.5-.18,-570.+side*run*(i+.5))
			var tr=Transform3D(slab.basis.scaled_local(slab.shape.size),slab.position)
			batches[STONE+"0"].append(tr)
		block(403+side*2.84,2.,-570,.2,7.,80.)
	for j in range(-17,18):
		var z=-570+j*2.25
		var h=1.59+2.48*maxf(0.,1.-absf(j)/9.)-.21667*maxf(0.,absf(j)-9.)
		box(403,h-.18,z,6.,.54,2.33,ivory)
		if abs(j)>=5 and h>.05:box(403,h*.5,z,5.8,h,2.28,STONE)
		if abs(j)<5:
			for k in 6:
				var dz=j*2.25+(k-2.5)*.375
				var base=2.95*sqrt(maxf(.0,1.-dz*dz/105.))
				var top=4.07-.123*absf(dz)
				box(403,(top+base)*.5,-570.+dz,5.88,top-base,.382,ivory)
		for side in [-1,1]:
			var x=403+side*2.85
			box(x,h+.91,z,.33,1.47,.33,ivory)
			oval(x,h+1.69,z,.47,.49,.47,ivory,2)
			for y in [.64,1.24]:
				box(x,h+y,z,.22,.21,2.32,ivory)
	# Black swans near the boardwalk.
	for b in 2:
		var x=503.4+4.2*b
		var z=-485.-b*1.8
		var side=1.-2.*b
		oval(x,.4,z,1.91,.69,.92,"22212a",2)
		oval(x-.21*side,.64,z,1.46,.45,.85,"33313b",2)
		for j in 28:
			var a=j/27.
			oval(x+side*(.59+.43*a+.13*sin(a*TAU)),.59+a*1.14,z,.19,.34,.19,"21202a",2)
		oval(x+side*1.08,1.76,z,.42,.28,.26,"202027",2)
		oval(x+side*1.37,1.71,z,.35,.112,.128,"e74c36",2)
		for k in [-1,1]:oval(x+side*1.16,1.8,z+.122*k,.045,.045,.045,ivory,2)



func parking_bay(x,z,idx):
	for side in [-1,1]:box(x+side*1.36,.116,z,.068,.014,5.35,"e4e1d8")
	box(x,.116,z-2.66,2.72,.01,.085,"e4e1d8")
	if idx%4==0:return
	var paint=["e5e3da","415364","8b302d","343841","dededb","819196"][idx%6]
	box(x,.62,z,1.87,.62,4.32,paint,0,true)
	box(x,1.04,z-.19,1.72,.39,2.75,paint)
	box(x,1.28,z-.2,1.66,.5,2.37,"223440")
	box(x,1.55,z-.2,1.68,.09,2.34,paint)
	for side in [-1,1]:
		for k in [-1,1]:
			oval(x+side*.87,.37,z+k*1.39,.279,.725,.744,"24242a",2)
			oval(x+side*1.002,.37,z+k*1.39,.04,.39,.39,"97958f",2)
			box(x+side*.63,.75,z+k*2.17,.46,.19,.056,"fff2bf" if k>0 else "ad2a28")
		box(x+side*.85,1.26,z,.09,.49,.11,paint)
	box(x,.55,z+2.18,.41,.135,.035,"265697")

func curved_lane(cx,cz,rx,rz,a0,a1,steps,width):
	for i in steps:
		var a=lerpf(a0,a1,(i+.5)/steps)
		var x=cx+rx*cos(a)
		var z=cz+rz*sin(a)
		var dx=-rx*sin(a)
		var dz=rz*cos(a)
		var angle=atan2(dx,dz)
		var span=Vector2(dx,dz).length()*absf(a1-a0)/steps
		box(x,.053+(i%2)*.002,z,width,.041,span+1.18,ROAD,angle)
		box(x,.084,z,.135,.013,span*.51,"f2e3b4",angle)
		for s in [-1,1]:
			var xx=x+s*cos(angle)*(width*.5+.92)
			var zz=z-s*sin(angle)*(width*.5+.92)
			box(xx,.068,zz,1.84,.055,span+.85,WALK,angle)
			box(xx,.107,zz,.14,.08,span+.64,STONE,angle)

func district_upgrade():
	seed(51837)
	for j in 110:
		var a=j*TAU/110.
		var x=500+cos(a)*126.
		var z=-556+sin(a)*89.
		if (x>608 and absf(z+557)<7) or wet(Vector3(x,0,z)) or absf(x-403.)<7 or absf(x-506.)<8 or z> -464:continue
		grove.plant(x,z,randf_range(7.,14.),[1,2,5,6].pick_random())
		for q in 3:
			oval(x+randf_range(-3.,3.),.72,z+randf_range(-3.,3.),3.4,randf_range(1.4,3.3),3.1,["335e42","57713a","55633e"].pick_random(),2)
	for side in [-1,1]:
		for j in range(9):
			var x=710+side*(12.+j*4.8)
			box(x,1.05,47.8,3.8,1.98,1.4,"526935")
		for j in range(6):
			var x=710+side*84.
			tree(x,12+j*9.,randf_range(7.5,11.3))
	for j in range(25):
		var a=j*PI/24.
		oval(cos(a)*43,.75,-80+sin(a)*32.,4.6,1.5,2.8,"43633c",2)
	field(770,45)
	board(1133,-86,"第一体育场","01   /   STADIUM")
	for side in [-1,1]:
		for i in range(19):
			var z=-322+12*i
			tree(1140+side*79,z,randf_range(6.,10.))
		box(1260,3.4,-410+side*15,4.8,6.8,4.8,STONE,0,true)
		box(1260,6.88,-410+side*15,5.4,.44,5.4,BRICK)
	box(1260,7.35,-410,4.,1.73,35,BRICK)
	var east=sign3("东   门",1257.88,7.4,-410,1.06,GOLD)
	east.rotation.y=-PI/2
	# Hotel court on the east side of the second field.
	box(598,.041,-307,158,.097,133,WALK)
	for z in [-344,-267]:
		box(597,.072,z,150,.063,26,ROAD)
		for j in 18:
			parking_bay(535+j*3.04,z+8,j)
			parking_bay(607+j*3.04,z+8,j+2)
		for j in 13:
			tree(525+11*j,z-14,randf_range(5.,9.))
	building(594,-309,88,22,5,"dbc4a6")
	for side in [-1,1]:
		building(594+side*45,-301,16,38,4,"d6b598")
		for z in [-335,-253]:lamp(594+side*12,z)
		for j in 5:
			var x=594+side*(11+j*6)
			box(x,.39,-289,4.8,.73,3.,STONE)
			oval(x,1.13,-289,4.9,1.64,3.34,"46653a",2)
	box(594,9.8,-297,13.6,19.6,3.1,GLASS,0,true)
	box(594,5.1,-292,18.,.62,10.,"684132")
	for x in [586,602]:oval(x,2.54,-288,.62,5.08,.62,WALL)
	box(594,6.86,-295.26,16,2.85,.57,"613f35")
	sign3("杏  园  宾  馆",594,6.94,-294.88,1.54,GOLD)
	box(679,.037,-322,12,.05,176,ROAD)
	box(598,.069,-381,171,.033,12,ROAD)
	box(596,.069,-389,14,.033,38,ROAD)
	# Teaching precinct, wrap around the north/south axis.
	curved_lane(10,6,177,131,0.,PI,68,11.)
	curved_lane(10,-672,177,170,PI,TAU,76,11.)
	for s in [-1,1]:
		box(10+177*s,.064,-724,12,.034,109,ROAD)
		for i in 16:
			var a=(i+.5)*PI/16.
			tree(10+s*161*cos(a),6+116*sin(a),randf_range(6.,10.))
			tree(10+s*191*cos(a),-672-184*sin(a),randf_range(7.,11.))
	# Link north gate to Qingnian Road, skirt the lake inlet.
	box(247,.059,-577,12.,.046,321.,ROAD)
	box(275,.067,-734,73.,.046,11.,ROAD)
	for i in range(27):
		var z=-723+i*11
		if abs(z+588)<21:continue
		tree(257,z,randf_range(7.,10.))
		if i%3==0:lamp(239,z)
	# Monumental approach, flanking walks, gardens and distant residential towers.
	for s in [-1,1]:
		box(710+43*s,.099,97,67.,.034,74.,"75a45e")
		box(710+76*s,.09,98,5.,.041,76.,WALK)
		for i in 15:
			var x=710+s*(13+i*4.1)
			oval(x,.48,132,4.38,.94,1.92,"476636",2)
			if i%4==0:lamp(x,135)
		for i in 9:
			tree(710+s*82,65+i*9,randf_range(8.,12.))
	for i in range(16):
		var x=265+i*56
		var z=-1255-randf_range(0.,155.)
		var h=randf_range(48.,104.)
		var w=31.+((i*7)%10)
		var d=23.+((i*5)%7)
		var tone=["b5ac9d","a89f92","c4b9a8","9d988f"][i%4]
		box(x,h*.5,z,w,h,d,tone)
		box(x,h+1.4,z,w*.65,2.8,d*.72,"5c646d")
		box(x,h+3.0,z,w*.45,1.0,d*.5,"4a535c")
		for j in range(4,int(h),4):
			for s in [-1,1]:
				box(x,j,z+s*(d*.5+.08),w-2,2.0,.14,GLASS)
				box(x+s*(w*.5+.08),j,z,.14,2.0,d-2,GLASS)
	# Lush perimeter tree belt lining the north boundary road
	for i in range(72):
		var tx=-690+i*27
		var tz=-1114+randf_range(-6,6)
		var ht=randf_range(9,15)
		if absf(tx-306)>22 and absf(tx-12)>14:grove.plant(tx,tz,ht,[0,2,5,6][i%4])
	# Library side returns and sheltered colonnade.
	for s in [-1,1]:
		for j in 21:
			var a=s*(.116+j*.042)
			for k in range(4,26,4):box(sin(a)*146.18,k,cos(a)*146.18-146,6.29,.39,.79,"c5b9a3",a)
			box(sin(a)*146.45,14.,cos(a)*146.45-146,.23,25.9,.57,"ddd6c5",a)
		for j in 9:
			var x=s*(23+9*j)
			oval(x,.56,8.,8.9,1.28,3.25,"435f37",2)
	# Recessed window bays on the dining court.
	for s in [-1,1]:
		var z=-777+s*34.65
		for t in [-1,1]:
			for j in 4:
				var x=-375+t*(19+j*6.1)
				box(x,7.5,z,1.04,12.44,.58,"ebe2cb")
				for k in [6.7,10.65]:
					box(x+t*1.04,k,z+s*.3,1.15,.78,.69,"d0ccc0")
					oval(x+t*1.04,k,z+s*.67,.62,.62,.08,"505353",2)
					rod(Vector3(x+t*1.66,k,z),Vector3(x+t*1.66,k-1.4,z),.055,"b4a58f")
			for k in [5.32,9.23,13.24]:box(-375+t*28,k,z,26.,.28,1.2,"f2e7d2")


var campus_names=[]

func hall(title,x,z,w,d,f,c="d8cab6"):
	building(x,z,w,d,f,c)
	var width=minf(w-2.,maxf(12.,title.length()*1.87+4.))
	box(x,5.75,z+d*.5+.51,width,2.43,.37,"365157")
	sign3(title,x,5.75,z+d*.5+.75,1.46,GOLD)
	box(x,.042,z+d*.5+5,w+3,.063,10,WALK)
	campus_names.append([Vector2(x,z+d*.5),title,minf(47.,w*.45)])
	for side in [-1,1]:
		box(x+side*(w*.5-2),f*1.85,z+d*.5+.43,2.8,f*3.7,1.1,"a56850")
		for i in range(1,f):
			box(x+side*(w*.5-2),i*3.7+1.86,z+d*.5+1.02,1.56,2.32,.1,GLASS)

func walk_link(x,z,u,v,w=6.,c=WALK):
	var delta=Vector2(u-x,v-z)
	box((x+u)*.5,.057,(z+v)*.5,w,.036,delta.length()+.8,c,atan2(delta.x,delta.y))

func west_blocks():
	for side in [-1,1]:
		var x=-359+side*73
		residence_court(x,side<0)
		hall(("26" if side<0 else "25")+" 号学生公寓",x,-466,111,28,7,"e7ddcd")
		building(x+side*47,-486,16,12,5)
		for j in 8:tree(x-49+j*14,-436,8)
	walk_link(-359,-676,-359,-410,10,ROAD)
	hall("15 号教学楼",-610,-637,126,20,5)
	hall("物理与光电信息技术实验室",-610,-587,126,21,4)
	building(-665,-612,16,30,4)
	walk_link(-697,-562,-514,-562)
	for item in [["5 号实验楼",-346],["4 号实验楼",-239],["先进制造研究院",-154]]:
		hall(item[0],-447,item[1],91,26,4)
	hall("先进复合材料重点实验室",-447,-292,88,18,3,"c4b298")
	hall("西门快递总站",-611,-248,108,33,2,"b4b9b5")
	hall("菜鸟驿站",-639,-191,65,23,1,"aebcc2")
	building(-632,-325,72,21,3)
	walk_link(-571,-410,-571,-274,9)
	walk_link(-693,-218,-513,-218,8)
	walk_link(-690,-168,-513,-168,8)
	for z in [-75,-19,38]:
		building(-285,z,108,22,5,"d5c7b3")
		building(-447,z,100,27,4,"bba78d")
		walk_link(-513,z+21,-167,z+21)
		if z<38:building(-239,z+28,16,34,4)
	sign3("12 号教学楼",-285,9,50,1.9,TEAL)
	campus_names.append([Vector2(-285,50),"12 号教学楼",56.])
	hall("机械交通实验楼",-439,146,111,27,4)
	building(-484,196,21,73,3)
	building(-439,245,111,25,4)
	hall("齐创大厦 B 栋",-622,152,85,33,11,"ccbaa8")
	hall("齐创大厦 A 栋",-622,241,85,36,14,"c2b8ac")
	building(-655,196,19,55,6)
	hall("二号公寓",-622,-27,105,105,6,"ece3d8")
	walk_link(-708,285,-209,285,11,ROAD)
	walk_link(-382,-112,-382,285,10,ROAD)
	walk_link(-548,96,-548,285)
	for j in 22:
		tree(-694+j*22,299,10)
		tree(-694+j*22,327,12)

func north_blocks():
	for i in 3:
		var z=-1035+i*59
		for j in 3:
			var x=[-47,69,229][j]
			var num=[[12,11,0],[10,9,0],[8,7,5]][i][j]
			hall(str(num)+" 号学生公寓" if num else ("北楼" if i==0 else "南楼"),x,z,86,21,6,"d6b598")
			for k in 6:tree(x-37+15*k,z+16,8)
		walk_link(-178,z+26,306,z+26,8)
	hall("13 号学生公寓",-137,-971,57,23,6)
	building(-137,-1019,56,18,6)
	building(-157,-994,16,30,5)
	hall("6 号学生公寓",-65,-854,78,17,6)
	hall("服务楼",-269,-725,64,30,3,"b4c5bf")
	walk_link(-269,-705,-269,-676)
	hall("第二浴室",218,-811,87,45,3,"c7bba4")
	walk_link(277,-876,277,-742,8)
	walk_link(-178,-1068,306,-1068,10,ROAD)
	walk_link(12,-1118,12,-876,9,ROAD)
	for side in [-1,1]:box(12+side*9,3.6,-1104,4,7.2,5,STONE,0,true)
	box(12,7.8,-1104,23,1.8,5,BRICK)
	sign3("西北门",12,7.8,-1101.3,1.3,GOLD)

func east_blocks():
	seed(16725)
	# East residential courts and the central circular garden.
	for x in [693,976,1225]:walk_link(x,-1103,x,-410,12,ROAD)
	for z in [-1095,-468]:walk_link(693,z,1225,z,11,ROAD)
	for i in 8:
		var z=-1050+i*74
		for j in 3:
			var x=[758,897,1101][j]
			if j==1 and i in [3,4]:continue
			building(x,z,104 if j<2 else 167,18,6,"be9980" if j<2 else "d5ad90")
			for k in 7:tree(x-44+k*15,z+16,9)
		walk_link(693,z+27,1225,z+27)
	walk_link(825,-1095,825,-468)
	curved_lane(897,-791,55,55,0,TAU,48,6)
	oval(897,.057,-791,64,.085,64,WALK)
	oval(897,.18,-791,37,.21,37,"749656")
	for i in 16:
		var a=TAU*i/16
		tree(897+42*cos(a),-791+42*sin(a),9.)
	# East gate, dining and the apartment courts.
	for x in [840,1050]:walk_link(x,-410,x,310,13,ROAD)
	for z in [-370,-58,69,305]:walk_link(840,z,1248,z,10,ROAD)
	for row in [["第一餐厅",-119],["第二餐厅",-199],["第一浴室",-269]]:
		hall(row[0],999,row[1],72,45,3,"d2bea2")
	hall("大红炉",1135,-350,102,34,2,"b6a692")
	for a in [[905,-316,2],[904,-161,1],[774,-224,3],[627,-224,4]]:
		hall(str(a[2])+" 号公寓",a[0],a[1],87,21,6,"ceae93")
		building(a[0],a[1]+45,87,19,6,"ceae93")
		building(a[0]+(32 if a[2]==3 else -32),a[1]+23,13,26,5)
	walk_link(956,-370,956,-58,8)
	walk_link(840,-226,956,-226)
	walk_link(503,-245,840,-245,8)
	for xx in [627,774]:
		walk_link(xx,-163,xx,-151,5)
		walk_link(xx-31,-163,xx+31,-163,5)
		walk_link(xx-31,-163,xx-31,-151,5)
		walk_link(xx-31,-151,705,-151,5)
		walk_link(xx,-202,705,-202,5)
	walk_link(705,-409,705,-145,10,ROAD)
	information_hall()
	walk_link(503,-82,593,-82,10,ROAD)
	# Organic multi-lobed Lianxin Lake with boulder embankments, wooden deck, arched stone bridge & dense park canopy
	for v in [[672,-85,31,30],[743,-81,32,24],[710,-80,24,14],[688,-74,23,19],[755,-69,19,15]]:
		water_zones.append(v)
		oval(v[0],.042,v[1],v[2]*2+10,.055,v[3]*2+10,STONE)
		oval(v[0],.052,v[1],v[2]*2+6,.055,v[3]*2+6,WALK)
	for v in water_zones.slice(-5):
		oval(v[0],.091,v[1],v[2]*2,.042,v[3]*2,WATER)
	# Natural granite shoreline boulders & reeds softening the curved bank
	for i in range(52):
		var a=i*TAU/52.
		var bx=710+cos(a)*(72+sin(a*2.)*6)
		var bz=-80+sin(a)*(32+cos(a*3.)*5)
		if wet(Vector3(bx,0,bz)):continue
		oval(bx,.34,bz,randf_range(1.6,3.6),randf_range(0.7,1.4),randf_range(1.4,2.8),["9c927d","847d70","6f7068"].pick_random(),2)
		if i%2==0:
			oval(bx+randf_range(-1,1),.62,bz+randf_range(-1,1),2.6,1.2,2.4,["3f6336","517440","617f42"].pick_random(),2)
	# Small arched stone footbridge across the narrow waist of Lianxin Lake (walkable with rail collisions)
	for side in [-1,1]:
		for end in [-1,1]:
			box(710+side*2.15,1.05,-80+end*20.5,0.48,1.5,0.48,"ded6c6")
			box(710+side*2.15,1.92,-80+end*20.5,0.34,0.32,0.34,"fff2bf")
			box(710+side*2.15,2.14,-80+end*20.5,0.52,0.14,0.52,"4a535c")
	for side in [-1,1]:
		for i in 2:
			var high=1.80 if i==0 else 0.90
			var low=0.90 if i==0 else 0.05
			var run=10.5
			var slope=atan((high-low)/run)*side
			var slab=CollisionShape3D.new()
			slab.shape=BoxShape3D.new()
			slab.shape.size=Vector3(4.4,0.28,run/cos(slope)+0.1)
			solids.add_child(slab)
			slab.rotation.x=slope
			slab.position=Vector3(710.,(high+low)*.5-0.14,-80.+side*run*(i+0.5))
		block(710+side*2.05,1.2,-80,0.24,1.8,42)
	for j in range(-12,13):
		var lz=-80+j*1.65
		var lh=0.32+1.45*maxf(0.,1.-absf(j)/12.)
		box(710,lh,lz,4.4,0.34,1.8,STONE)
		for side in [-1,1]:
			box(710+side*2.05,lh+0.55,lz,0.22,0.82,0.22,"ded6c6")
			box(710+side*2.05,lh+0.98,lz,0.24,0.12,1.85,"ded6c6")
	# South wooden lakeside viewing deck (low flush step so players walk straight on)
	box(710,0.14,-42,16,0.14,9,"ac7248")
	for i in range(-7,8,2):
		box(710+i,0.62,-38,0.18,0.9,0.18,"795743")
	box(710,1.08,-38,15.4,0.14,0.22,"86563d")
	# Lotus pads and calm aquatic reeds
	for i in range(44):
		var x=randf_range(650.,768.)
		var z=randf_range(-104.,-58.)
		if wet(Vector3(x,0,z)):
			oval(x,.125,z,randf_range(1.2,2.6),0.025,randf_range(1.1,2.2),"487a40",3)
			if i%4==0: oval(x+.2,.16,z,.45,.16,.45,["f3b7c4","fff0eb"].pick_random(),2)
	curved_lane(710,-25,119,121,PI,TAU,60,8)
	for i in 36:
		var a=i*TAU/36
		var b=(i+1)*TAU/36
		walk_link(710+91*cos(a),-80+49*sin(a),710+91*cos(b),-80+49*sin(b),5)
	walk_link(710,-146,710,-129)
	walk_link(710,-31,710,7)
	walk_link(593,-82,619,-80)
	walk_link(801,-80,840,-58)
	walk_link(591,0,503,0)
	walk_link(829,0,924,0)
	pocket_park(947,9)
	walk_link(947,9,1050,9)
	walk_link(947,-58,947,69)
	for side in [-1,1]:
		walk_link(710+119*side,-25,710+119*side,96,10,ROAD)
		walk_link(710+91*side,-80,710+119*side,-25)
		walk_link(710+119*side,96,710+78*side,96)
		for i in range(1,16):
			var a=i*PI/17
			if abs(cos(a))>.14:
				tree(710+side*95*cos(a),-81-55*sin(a),randf_range(8,12))
			if i%3==0:bench(710+side*78*cos(a),-81+41*sin(a))
			if i%5==0:lamp(710+side*84*cos(a),-81-49*sin(a))
		for i in range(10):
			var a=lerpf(0.18,PI-0.18,i/9.)
			tree(710+side*106*cos(a),-81+54*sin(a),randf_range(7,12))
	board(710,-33,"连 心 湖","LIANXIN   /   LAKE")
	east_teaching_pair()
	for z in [169,272]:
		walk_link(840,z,1050,z)
		for i in range(-4,5):
			if i==0 and z==169:continue
			for side in [-1,1]:
				var x=944+i*17
				box(x,.22,z+side*9,15,.36,8,"557745")
				for j in 6:oval(x-6+j*2.3,.55,z+side*9,1.7,.85,2.2,["e9b8b5","bd5a71","faf2da"].pick_random(),2)
		board(952 if z==169 else 944,z+5,"花冠牡丹园" if z==169 else "木兰园","SDUT   /   GARDEN")
	hall("羽毛球俱乐部",1140,-12,101,55,3,"a0b7ca")
	hall("淄博律师学院",1140,42,101,20,4)
	hall("江南濠景生态美食园",1140,251,132,77,2,"b5c2c7")
	box(1140,.04,139,158,.067,116,WALK)
	for side in [-1,1]:
		for i in 12:tree(1140+side*65,88+i*9,8)
		for i in 10:parking_bay(1140+side*(12+i*4),110,i)
	for i in 19:
		tree(853+21*i,326,11)
		tree(853+21*i,342,9)
	# South lawn framed by two avenues, with paths to the west garden.
	box(0,.038,228,134,.056,150,"7b9e54")
	walk_link(-167,307,187,307,8)
	for side in [-1,1]:
		walk_link(74*side,123,74*side,307,8)
		walk_link(74*side,225,167*side,186)
		for i in 15:
			tree(83*side,145+i*11,10)
			if i%4==0:bench(68*side,151+i*11)
		for j in 12:
			tree(710+side*14,-361+j*9,8)
	walk_link(-513,-197,-173,-197,6)
	walk_link(-513,-371,-167,-371,7)
	walk_link(-513,-320,-382,-320,6)
	walk_link(-513,-264,-382,-264,6)
	walk_link(-281,96,-281,285,6)
	walk_link(-382,175,-167,175,6)
	walk_link(-710,96,-710,285,6)
	walk_link(-167,96,-167,307,11,ROAD)
	walk_link(-167,307,-382,285,7)
	walk_link(693,-468,659,-468,8)
	walk_link(659,-468,659,-1095,8)
	walk_link(659,-1095,693,-1095,8)
	walk_link(659,-750,603,-750,8)
	walk_link(659,-1095,306,-1095,8)
	for i in 32:
		tree(674,-1079+i*18,11)
	for i in 18:
		tree(314+i*18,-1076,12)
		tree(314+i*18,-922,10)




# Keep the road surface continuous across the strips that form the pavements.
func crossing(x,z,arms):
	box(x,.071,z,24,.022,24,ROAD)
	for d in arms:
		var turn=Vector2(-d.y,d.x)
		var a=atan2(d.x,d.y)
		var center=Vector2(x,z)+13.9*d
		for j in range(-7,8):
			var p=center+turn*j
			box(p.x,.064,p.y,.55,.014,3.6,"cfc9b8",a)
		var stop=center+d*3.3+turn*4.
		box(stop.x,.064,stop.y,7.4,.014,.36,"cfc9b8",a)
		for side in [-1,1]:
			var ramp=center+turn*9.23*side
			box(ramp.x,.082,ramp.y,2.23,.025,3.67,WALK,a)
			box(ramp.x,.1,ramp.y,.42,.022,3.47,"c89955",a)

func public_spaces():
	var all=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]
	for z in [-410,-112,96]:
		for x in [-513,-167,187]:
			crossing(x,z,all)
	crossing(503,96,all)
	crossing(503,-112,[Vector2.LEFT,Vector2.UP,Vector2.DOWN])
	crossing(503,-410,[Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN])
	# Tie both ends of the teaching ring to the axial walk at grade.
	for z in [96.,136.,-410.]:
		box(0,.153,z,19,.011,15.,ROAD)
		for i in range(-6,7):
			box(i,.165,z,.57,.013,14.,"cfc9b8")
	walk_link(10,-842,12,-876,9,ROAD)
	walk_link(187,-777,163,-785,11,ROAD)
	walk_link(163,-785,163,-876,11,ROAD)
	walk_link(-167,-798,-193,-810,10,ROAD)
	walk_link(-73,154,73,154,5)
	# Turning paths from the two landings of the old white bridge.
	walk_link(403,-610,403,-630)
	walk_link(403,-630,413,-656)
	walk_link(413,-656,413,-750)
	walk_link(403,-514,422,-483)
	walk_link(422,-483,435,-437)
	walk_link(435,-437,435,-432)
	# Paired parterres flank Hongyuan's broad forecourt. Leave the sightline open.
	for s in [-1,1]:
		for dx in [12.,73.]:
			box(710+s*dx,.28,96,1.5,.46,69,"476636")
			for j in 23:
				oval(710+s*dx,.54,63.+3.*j,1.59,.33,3.83,["517040","507842","638048"][j%3],2)
		for z in [63.,129.]:
			box(710+42*s,.31,z,60,.5,1.22,"476636")
			for i in 20:
				var x=710+s*(13.5+i*3.)
				oval(x,.49,z+sign(z-96)*1.2,3.4,.63,1.35,["b6464d","e4aa53","c95776","f4dcb8"][i/3%4],2)
		for z in [155.,211.,267.]:
			for dx in [31.,48.]:
				box(710+s*dx,.12,z,1.35,.32,48.,"557745")
			box(710+s*39.5,.049,z,14.6,.055,47.5,"7b9e54")
			box(710+s*27,.052,z,4.7,.056,56.,WALK)
		for i in 9:
			var z=161+i*15
			oval(710+31*s,.66,z,2.8,1.4,4.2,"476636",2)
			oval(710+31*s,1.21,z,2.2,.6,3.6,"b74b61" if i%2 else "efe0c0",2)
		# Flower beds to either side of the flag poles.
		for k in range(7):
			oval(713+s*(3.5+k*1.1),.4,85.1,1.36,.64,1.42,"b6464d" if k%2 else "f4dcb8",2)
		# Granite-framed curved hedges at the art centre, broken for four paths.
		for row in range(5):
			var rx=17.5+row*8.7
			var rz=16.+row*7.2
			for quadrant in [-1,1]:
				for j in range(14):
					var a=lerpf(asin(4.5/rx),PI*.5-asin(4.5/rz),(j+.5)/14.)
					var x=s*rx*sin(a)
					var z=-665.+quadrant*rz*cos(a)
					var angle=atan2(s*quadrant*rx*cos(a),-rz*sin(a))
					var span=Vector2(rx*cos(a),rz*sin(a)).length()*(PI*.5-asin(4.5/rx)-asin(4.5/rz))/14.
					box(x,.26,z,3.4,.26,span+.32,STONE,angle)
					box(x,.56,z,2.78,.57,span+.29,["638048","7f3947","729342","486839","577c40"][row],angle)
	for side in [-1,1]:
		for i in 16:
			var a=PI*(i+.5)/16.
			var x=side*68.*sin(a)
			var z=-665.+56.*cos(a)
			if absf(x)>11. and absf(z+665.)>6. and z> -711:
				grove.plant(x,z,7.1+sin(i*4.),i%3)
	# Paths between the art centre, fountain and either side of the promenade.
	for side in [-1,1]:
		box(side*41,.168,-665,56,.035,8.,WALK)
		box(0,.169,-665+side*33.,8,.035,40.,WALK)
		for i in 14:
			var a=lerpf(.35,1.35,i/13.)
			var x=side*93*cos(a)
			var z=-665+80*sin(a)
			if absf(x)>16. and absf(z+630)>8:
				grove.plant(x,z,8.4+1.3*cos(7*a),[2,5,0,1][i%4])
		# Low flowering edge along the library reflecting pool, away from the path.
		for i in range(28):
			var a=lerpf(.22,2.94,i/27.)
			var x=side*106*sin(a)
			var z=-95+67*cos(a)
			if z> -64. or absf(z+112.)<12.:continue
			oval(x,.46,z,5.4,1.12,5.2,"476636",2)
			oval(x,.94,z,2.5,.43,2.2,["b6464d","f4dcb8","e4aa53"][i%3],2)


# Published massing of the paired 6/7 laboratories. Keep the ground between
# the north and south teaching bars open beneath the glazed links.
func lab_complex(s):
	var north=77*s
	var south_x=85*s
	var number="6" if s>0 else "7"
	var title=number+" 号实验教学综合楼"
	building(north,-360,92,16,11,"d9dbd4")
	building(south_x,-320,83,17,5,"d9dbd4")
	var accent="dfad42"
	var frame="69727c"
	# Lift core, recessed vertical glass, and a small sixth floor on the south.
	box(35*s,22.2,-360,13,44.4,18,frame,0,true)
	box(35*s,44.6,-360,14,.55,19,WALL)
	box(35*s,22.1,-350.84,8.2,42.1,.5,GLASS)
	for j in range(-3,4,2):
		box(35*s+j,22.1,-350.52,.2,42.25,.22,"4a535c")
	for y in range(4,44,4):
		box(35*s,y,-350.5,8.7,.26,.4,STONE)
	box(35*s,22.1,-369.18,9,42.2,.47,GLASS)
	box(30*s,22.2,-350.7,.42,44.5,.86,accent)
	box(65*s,20.3,-320,20,3.7,16,"d9dbd4")
	box(65*s,20.4,-311.91,18,2.1,.2,GLASS)
	box(65*s,22.21,-320,21,.43,17,frame)
	# Deep grey reveals and yellow lines on the upper floors.
	for side in [-1,1]:
		for row in [[north,-360,8,40.7,92],[south_x,-320,8.5,18.5,83]]:
			var front=row[1]+side*(row[2]+.73)
			for y in [4.06,row[3]-.34]:
				box(row[0],y,front,row[4]+.15,.68,1.27,frame)
				box(row[0],y+.4,front+side*.63,row[4]+.16,.17,.21,accent)
			for end in [-1,1]:
				box(row[0]+end*(row[4]*.5-.64),row[3]*.5,front,1.42,row[3],1.35,frame)
		for j in range(3):
			var z=-351.+j*8.5
			grove.plant(80*s+side*9,z+3,6.8+j*.7,1+j)
	# Links span the courtyard at the second and fourth floors.
	for x in [50*s,115*s]:
		for y in [5.7,13.1]:
			box(x,y,-340,5.8,3.21,23.65,GLASS,0,true)
			for dy in [-1.58,1.58]:
				box(x,y+dy,-340,6.32,.31,23.88,WALL)
			for side in [-1,1]:
				for k in range(-10,11,2):
					box(x+side*2.93,y,-340+k,.18,3.21,.13,frame)
	box(85*s,7.1,-310.33,18.8,14.,1.8,GLASS)
	box(85*s,5.12,-308.7,20.,.46,5.4,frame)
	box(85*s,5.41,-306.05,20.,.19,.18,accent)
	for dx in [-9.,9.]:box(85*s+dx,7.3,-309.4,1.2,14.6,1.5,WALL,0,true)
	box(85*s,9.32,-309.31,16.,2.59,.36,frame)
	sign3(title,85*s,9.32,-309.05,1.19,GOLD)
	sign3(number,35*s,35.6,-350.15,4.55,CREAM)
	campus_names.append([Vector2(85*s,-309),title,39.])
	box(78*s,.06,-301,144,.06,12,WALK)
	box(82*s,.053,-340,125,.074,6.,WALK)
	box(82*s,.052,-383,125,.072,6.,WALK)
	for dx in [25.,137.]:
		box(s*dx,.051,-343,5,.069,86.,WALK)
	for j in range(12):
		var x=s*(37+j*8.)
		if absf(x-south_x)<13.:continue
		oval(x,.52,-308.7,7.7,1.12,2.7,"476636",2)

# 23/24: 11 storeys of light rendered walls with red brick bays. A narrow
# double-loaded slab and a perimeter block with covered atrium respectively.
func residence_court(x,atrium):
	var title="24 号学生公寓" if atrium else "23 号学生公寓"
	var width=87. if atrium else 100.
	var depth=32. if atrium else 20.
	var floor_h=3.3
	var h=11*floor_h
	var wall="e7ddcd"
	var brick="a65542"
	var front=-550.+depth*.5
	if atrium:
		for side in [-1,1]:
			box(x,h*.5,-550+side*11.5,width,h,9,wall,0,true)
			box(x+side*37,h*.5,-550,13,h,14,wall,0,true)
			for i in 11:
				box(x,floor_h*i+1.55,-550+side*6.99,61,2.07,.16,GLASS)
				box(x,1.+floor_h*i,-550+side*6.55,61,.23,.87,WALL)
			box(x,h+.1,-550+side*11.5,width+.4,.27,9.3,"5c646d")
			box(x+side*37,h+.1,-550,13.35,.28,14.18,"5c646d")
		box(x,h+.56,-550,61.7,.88,14.21,GLASS)
		for j in range(-30,31,3):
			box(x+j,h+1.06,-550,.24,.24,14.46,wall)
		for j in [-7,0,7]:box(x,h+1.08,-550+j,61.7,.24,.26,wall)
	else:
		box(x,h*.5,-550,width,h,depth,wall,0,true)
		box(x,h+.14,-550,width+.22,.34,depth+.18,"5c646d")
	for side in [-1,1]:
		var z=-550+side*depth*.5
		var end=x+side*width*.5
		box(x,h+.59,z,width+.4,.85,.55,wall)
		box(end,h+.59,-550,.55,.85,depth+.35,wall)
		box(x,h+.98,z,width+.6,.24,.7,STONE)
		box(x,h*.5,z+side*.12,width-2.,h-.55,.29,GLASS)
		box(end+side*.125,h*.5,-550, .31,h,depth*.66,brick)
		for j in 11:
			var y=floor_h*j
			box(x,y+.48,z+side*.26,width,.98,.58,wall)
			box(x,y+1.02,z+side*.38,width,.15,.81,STONE)
			for dz in [-3.,3.]:
				box(end+side*.32,y+2.,-550+dz,.27,1.96,2.5,GLASS)
		var bays=22 if atrium else 25
		for j in bays+1:
			var xx=x+width*(float(j)/bays-.5)
			box(xx,h*.5,z+side*.29,.81,h,.81,wall)
			if j%4==1 and absf(xx-x)>7:
				box(xx,h*.5,z+side*.59,1.83,h,.62,brick)
		for dx in [-1.,1.]:
			var xx=x+dx*(width*.5-7.)
			box(xx,18.6,z+side*.68,6.92,37.2,1.6,brick)
			box(xx,18.8,z+side*1.52,3.4,34.4,.21,GLASS)
			for j in range(1,11):box(xx,j*floor_h,z+side*1.68,3.7,.36,.43,wall)
			box(xx,37.33,-550+side*(depth*.5-2.1),7.67,.33,7.96,STONE)
		box(x+side*(width*.5-7),37.,-550+side*(depth*.5-2.6),6.92,1.75,6.55,brick)
		box(x+side*6,3.63,front+1.,1.75,7.26,2.4,brick,0,true)
		box(x+side*28,.48,front+4.,34,.92,2.67,"557745")
		for j in 7:
			grove.plant(x+side*(10+j*5.8),front+9.3,8.3+sin(j),[0,2,5][j%3])
		walk_link(x+side*(width*.5+5),-575,x+side*(width*.5+5),-502,5)
	box(x,4.34,front+1.88,16.6,.52,5,WALL)
	box(x,5.98,front+1.35,11.03,2.53,.28,TEAL)
	sign3(title,x,5.98,front+1.6,1.3,GOLD)
	box(x,.065,front+6.,width+10,.078,12.,WALK)
	walk_link(x,front+6.,x,-502,7)
	campus_names.append([Vector2(x,front),title,46.])

# Conceptual reading garden between the west residences and the hospital.
func reading_garden():
	var x=-431.
	var z=-612.
	# Give the long north/south student route a connection at both ends.
	for side in [-1,1]:
		walk_link(-359+side*7,-668,-359+side*7,-416,3.5)
		for row in [-502,-410,-676]:
			for i in range(-4,5):
				box(-359+i,.109,row-side*13.8,.52,.024,3.4,"cfc9b8")
		for j in range(8):
			var tz=-656+j*30.
			if absf(tz+502.)<15 or absf(tz+611.)<14:continue
			lamp(-359+side*10,tz)
			grove.plant(-359+side*12,tz+5.,8.3+cos(j),[0,2,1][j%3])
	walk_link(-513,-612,-359,-612,6)
	walk_link(-359,-578,-193,-578,5)
	walk_link(-271,-586,-271,-578,6)
	walk_link(-432,-568,-432,-612,5)
	walk_link(-432,-612,-405,-666,5)
	walk_link(-492,-568,-480,-611,5)
	walk_link(-484,-611,-437,-660,5)
	walk_link(-359,-640,-193,-640,5)
	for i in range(20):
		var a=i*TAU/20
		var b=(i+1)*TAU/20
		walk_link(x+52*cos(a),z+31*sin(a),x+52*cos(b),z+31*sin(b),4)
		if i%5:
			grove.plant(x+58*cos(a),z+36*sin(a),8.+sin(i)*2.,[1,2,5,0,3][i%5])
			oval(x+57*cos(a),.61,z+36*sin(a),6.,1.44,5.1,"557745",2)
	oval(x,.078,z,46,.05,34,STONE)
	oval(x,.1,z,42,.058,30,WALK)
	# A fan of book leaves on a granite seat wall along the north rim.
	for j in range(-5,6):
		var a=j*.118
		var px=x+sin(a)*12
		var pz=z-2.-cos(a)*11
		var h=2.3+1.94*absf(sin(j*.37))
		box(px,h*.5,pz,1.26,h,.4,"a36038",-a,true)
		box(px,h-.13,pz,1.33,.22,.49,"d6b598",-a)
		for k in 3:
			box(px,h-.68-k*.35,pz+.22,.76,.058,.09,"e4aa53",-a)
	for side in [-1,1]:
		# Open timber pergolas, low flowering borders and usable seats.
		var cx=x+side*32
		for end in [-1,1]:
			var cz=z+18*end
			for m in [-1,1]:
				box(cx,3.37,cz+2*m,17.6,.31,.26,OAK)
				for k in [-8,0,8]:
					box(cx+k,1.68,cz+2*m,.28,3.36,.28,OAK,0,true)
			for k in range(-8,9):
				box(cx+k,3.55,cz,.21,.26,5.12,"86563d")
				if k%2==0:
					oval(cx+k,3.77,cz,2.67,.74,4.65,"557745",2)
					oval(cx+k,3.53,cz+2.3,1.48,.56,.81,"c95776",2)
			bench(cx-4,cz-1.32)
			bench(cx+4,cz-1.32)
			box(cx,.07,cz,18.,.08,5.4,WALK)
			walk_link(cx,cz,cx,z,3.4)
		for k in range(6):
			var px=-348+k*24
			grove.plant(px,-640+side*7,8.+cos(k),[1,2,5][k%3])
			oval(px,.63,-640+side*7,7.8,1.24,4.16,"557745",2)
