extends RefCounted
# Elevations and clearances use the game's metre grid. The survey guides planting
# density only. Walkways, open lawns, water and modelled buildings take priority.
const COVER=preload("res://canopy.gd").ROWS
const SHADE_TONES=[0,2,5,0,5,2,0,1,6]
const ROW_TONES=[0,5,0,5,1,0,2]
var g
var rng=RandomNumberGenerator.new()
var thinning=RandomNumberGenerator.new()
var obstacles={}
var spacing={}
var entry_clearance={}
const EMPTY_CELL=[]
var planted=[]
var borders=[]
var counts={}
var zone=""
var shade=Image.create(1024,768,false,Image.FORMAT_R8)
var coverage=PackedInt32Array()
# Stage the initial R8 image in rows and upload once, before generating mipmaps.
var initial_pixels:=PackedByteArray()
var shade_map:ImageTexture
var pending_shade=false
var shade_delay=0.

func on_lane(p):
	for tile in g.paving.get(Vector2i((p/24.).floor()),[]):
		if not tile[5]:continue
		var d=(p-tile[0]).rotated(tile[3]).abs()
		if d.x<tile[1].x+.35 and d.y<tile[1].y+.35:return true
	return false

func clear_old_conflicts():
	# Some early rows were generated before later streets and ponds existed.
	var removed=0
	for group in g.grove.flora.values():
		for i in range(group.size()-1,-1,-1):
			var tr=group[i][0]
			var p=Vector2(tr.origin.x,tr.origin.z)
			if not (g.wet(tr.origin) or on_lane(p) or (p.y< -1070. and absf(p.x-12)<8.)):continue
			var obj=g.festival.index.get(tr)
			if obj:
				for col in obj.cols:col.free()
				for part in obj.parts:
					part[0].set_instance_transform(part[1],Transform3D(Basis.IDENTITY,Vector3.DOWN*400.))
				obj.pruned=true
				g.festival.index.erase(tr)
			group.remove_at(i)
			removed+=1
	g.festival.objects=g.festival.objects.filter(func(o):return not o.has("pruned"))
	g.grove.tree_count-=removed
	print("Old tree conflicts removed ",removed)

func bind(world):
	g=world
	clear_old_conflicts()
	rng.seed=195608
	thinning.seed=14176
	coverage.resize(1024*768)
	initial_pixels.resize(1024*768)
	# Index all cells intersecting each six-unit exclusion circle once.
	for v in g.SPAWNS+g.DOORS:
		var pt=Vector2(v.x,v.z)
		for x in range(floori((pt.x-6.)/24.),floori((pt.x+6.)/24.)+1):
			for z in range(floori((pt.y-6.)/24.),floori((pt.y+6.)/24.)+1):
				var cell=Vector2i(x,z)
				if not entry_clearance.has(cell):entry_clearance[cell]=[]
				entry_clearance[cell].append(pt)
	for co in g.solids.get_children():
		if not co.shape is BoxShape3D:continue
		var h=co.shape.size*.5
		if co.position.y+h.y<.26 or co.position.y-h.y>13. or h.x+h.z>680.:continue
		var p=Vector2(co.position.x,co.position.z)
		var size=Vector2(h.x,h.z)
		var reach=Vector2(absf(cos(co.rotation.y)),absf(sin(co.rotation.y)))
		var d=Vector2(reach.dot(size),reach.dot(Vector2(size.y,size.x)))+Vector2.ONE*3.5
		var obj=[p,size,co.rotation.y]
		for x in range(floori((p.x-d.x)/24.),floori((p.x+d.x)/24.)+1):
			for z in range(floori((p.y-d.y)/24.),floori((p.y+d.y)/24.)+1):
				var key=Vector2i(x,z)
				if not obstacles.has(key):obstacles[key]=[]
				obstacles[key].append(obj)
	for group in g.grove.flora.values():
		for row in group:
			var tr=row[0]
			var p=Vector2(tr.origin.x,tr.origin.z)
			reserve(p)
			shadow(p,tr.basis.y.length())

func shadow(p:Vector2,h:float,signum:int=1):
	# Ground occlusion, including for distant stands outside cascade shadow range.
	var at:=(p+Vector2(750,1140))*.5
	var r:=clampf(h*.29,1.75,5.2)
	var r2:=r*r
	var left:=maxi(0,floori(at.x-r))
	var right:=mini(1024,ceili(at.x+r))
	var building:=not initial_pixels.is_empty()
	for j in range(maxi(0,floori(at.y-r)),mini(768,ceili(at.y+r))):
		for i in range(left,right):
			var w:=1.-at.distance_squared_to(Vector2(i+.5,j+.5))/r2
			if w>0.:
				var idx:=j*1024+i
				var value:int=coverage[idx]+signum*roundi(w*240.)
				coverage[idx]=value
				if building:
					initial_pixels[idx]=clampi(value,0,255)
				else:
					shade.set_pixel(i,j,Color(clampf(value/255.,0.,1.),0.,0.))
	pending_shade=true

func flush_shade(dt,force=false):
	shade_delay-=dt
	if not pending_shade or (not force and shade_delay>0.):return
	shade.generate_mipmaps()
	shade_map.update(shade)
	pending_shade=false
	shade_delay=.12

func reserve(p):
	var key=Vector2i((p/8.).floor())
	if not spacing.has(key):spacing[key]=[]
	spacing[key].append(p)

func clear_of_trees(p:Vector2,dist:float)->bool:
	var key=Vector2i((p/8.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			for pt in spacing.get(key+Vector2i(i,j),EMPTY_CELL):
				if pt.distance_squared_to(p)<dist*dist:return false
	return true

func protected_area(x:float,z:float)->bool:
	# Passage gallery, forecourt and pedestrian approach.
	if absf(z-65)<15 and absf(x-66)<13:return true
	if absf(z-65)<7 and x>18 and x<54:return true
	if z>295. and absf(x-710.)<39.:return true
	if z< -1062. and (absf(x-306.)<23. or absf(x-12.)<16.):return true
	if absf(z+410.)<24. and (x< -663. or x>1194.):return true
	if absf(x-710.)<111. and z>49. and z<294.:return true
	if absf(x)<70 and z>134 and z<308:return true
	if absf(x)<110 and z> -142. and z<63.:return true
	if absf(x)<18. and z> -780. and z<145.:return true
	if absf(x-710.)<18. and z> -155. and z<47.:return true
	if absf(x-506)<15. and z> -491. and z< -410.:return true
	if absf(x-403.)<8. and z> -640. and z< -494.:return true
	if absf(x-370)<80. and absf(z+260)<113.:return true
	if absf(x-1140)<80. and absf(z+215)<113.:return true
	if absf(x+615)<80. and absf(z+847)<113.:return true
	if absf(x-435)<125. and absf(z+814)<56.:return true
	if absf(x-897)<49 and absf(z+791)<49:return true
	# The bare training ground south of the fourth stadium and the north clearing.
	if x< -544 and x> -686 and z> -552 and z< -438:return true
	if x>375 and x<596 and z< -930 and z> -1060:return true
	return false

func clear_site(p:Vector2,pad:float)->bool:
	if protected_area(p.x,p.y) or g.wet(Vector3(p.x,0,p.y)):return false
	var key=Vector2i((p/24.).floor())
	for pt in entry_clearance.get(key,EMPTY_CELL):
		if p.distance_squared_to(pt)<36.:return false
	for item in g.paving.get(key,EMPTY_CELL):
		var d=(p-item[0]).rotated(item[3]).abs()
		var r=item[1]+Vector2.ONE*pad
		if d.x<r.x and d.y<r.y and (not item[4] or (d/r).length_squared()<1.):return false
	for o in obstacles.get(key,EMPTY_CELL):
		var d=(p-o[0]).rotated(o[2]).abs()-o[1]
		if maxf(d.x,d.y)<pad+1.:return false
	return true

func put(p,h,k,dist,thin=false):
	if not clear_of_trees(p,dist) or not clear_site(p,1.65):return
	reserve(p)
	# Preserve row spacing and leave the thinned spots open for low vegetation.
	if thin and thinning.randf()<(.08 if zone=="boundary" else .22):return
	var height=g.grove.plant(p.x,p.y,h,k)
	shadow(p,height)
	planted.append(p)
	counts[zone]=counts.get(zone,0)+1

func border(p,angle,length,width,h,tone):
	if not clear_site(p,width*.57):return
	var edge=Vector2(cos(angle),-sin(angle))*length*.46
	if not clear_site(p+edge,width*.52) or not clear_site(p-edge,width*.52):return
	var y=g.lakeside.bank_height(p.x,p.y)
	if y>.2:return
	g.grove.hedge(p,angle,length,width,h,tone)
	borders.append(p)

func row(a,b,step,spread,height,slim=false):
	var along=(b-a).normalized()
	var across=Vector2(-along.y,along.x)
	for i in floori(a.distance_to(b)/step)+1:
		var p=a+along*(i*step+rng.randf_range(-.46,.46))+across*rng.randf_range(-spread,spread)
		var k=6 if slim else ROW_TONES[rng.randi()%ROW_TONES.size()]
		put(p,height*rng.randf_range(.91,1.12),k,4.55 if slim else 5.3)

func boulevard(a,b,width,hedges):
	var along=(b-a).normalized()
	var across=Vector2(-along.y,along.x)
	for side in [-1,1]:
		var offset=across*side*width
		row(a+offset,b+offset,7.8,.48,11.9)
		if not hedges:continue
		for i in floori(a.distance_to(b)/3.):
			# Interrupt the border for crossings and access every 24 m.
			if i%8==7:continue
			var p=a+along*(i*3.+1.5)+across*(width+2.25)*side
			border(p,-along.angle(),3.45,1.75,1.05+.12*sin(i*.47),i/8%3)

func perimeter():
	zone="boundary"
	for j in 5:
		row(Vector2(-719,318+9*j),Vector2(1270,318+9*j),7.5,2.35,11.+j*.65,j==3)
	for j in 3:
		row(Vector2(-720,-1114+j*8),Vector2(1270,-1114+j*8),7.6,1.65,12.+j,j==1)
		for x in [-721+j*8,1273-j*7]:
			row(Vector2(x,-1096),Vector2(x,326),7.6,1.9,12.7,j==1)
	zone="avenues"
	for z in [-410,-112,96]:
		var end=1230 if z==-410 else (503 if z==-112 else 590)
		boulevard(Vector2(-692,z),Vector2(end,z),16.1,true)
	for line in [[-513,-1086,315],[-167,-783,317],[187,-770,330],[503,-386,308],[1248,-372,307],[-382,-385,-127]]:
		boulevard(Vector2(line[0],line[1]),Vector2(line[0],line[2]),16.1,true)
	for line in [[306,-1070,-749],[247,-715,-421],[693,-1082,-429],[840,-390,280],[1050,-390,290],[705,-390,-155],[-359,-666,-421]]:
		boulevard(Vector2(line[0],line[1]),Vector2(line[0],line[2]),10.6,false)
	# Strong double rows frame the open lawns, with gaps on the diagonal paths.
	for s in [-1,1]:
		row(Vector2(s*92,134),Vector2(s*92,301),7.4,.9,13.5,true)
		row(Vector2(s*83,134),Vector2(s*83,301),6.,.4,11.6)
		row(Vector2(710+s*118,132),Vector2(710+s*118,305),7.,1.,13.1)
		for i in 45:
			if i%9!=0:
				border(Vector2(80*s,159+i*3.),PI*.5,3.42,1.34,.76,i/9%2)
				border(Vector2(710+s*111,150+i*3.),PI*.5,3.36,1.74,.94,i/9%2)
		for i in 49:
			var t=(i+.5)*PI/49.
			var x=10.+cos(t)*s*189.
			var z=6.+sin(t)*144.
			put(Vector2(x,z),rng.randf_range(10.,14.),0,5.9)
			put(Vector2(x,-672.-sin(t)*182.),rng.randf_range(10.,14.),5,5.9)
	# Green buffer between the residential courts, lake and Qingnian Road.
	for z in [-456,-448,-441,-434]:
		row(Vector2(669,z),Vector2(1221,z),7.75,1.65,12.4,z==-448)

func infill():
	var noise=FastNoiseLite.new()
	noise.seed=721
	noise.frequency=.026
	for j in 209:
		for i in 282:
			var p=Vector2(-721.+i*7.07+rng.randf_range(-2.35,2.35),-1112.+j*7.05+rng.randf_range(-2.35,2.35))
			var x=p.x
			var z=p.y
			var cover=(COVER[clampi(roundi((z+1116.)/12.),0,123)].unicode_at(clampi(roundi((x+726.)/12.),0,167))-48)/9.
			var patch=noise.get_noise_2d(x,z)
			var chance=.04+.54*cover*cover+.23*patch
			zone="courts"
			if x< -689 or x>1227 or z>305 or z< -1080:
				zone="boundary"
				chance=.85
			elif (x>252 and x<659 and z> -746 and z< -425) or (x>506 and x<844 and z> -162 and z< -10):
				zone="lakes"
				chance=.57+.5*cover+.44*patch
			elif z>114 and x> -383 and x<615 or x> -216 and x<282 and z> -741 or z< -416 and z> -461 and x>655:
				zone="gardens"
				chance=.43+.62*cover+.42*patch
			elif z< -878 and x>314 and x<655 or x>518 and x<1006 and z> -400 and z< -152:
				chance=.28+.65*cover+.4*patch
			if rng.randf()>chance:continue
			var k=SHADE_TONES[rng.randi()%SHADE_TONES.size()]
			if patch>.42:k=5
			if patch<-.36:k=2
			if rng.randf()<.038:k=3
			var h=rng.randf_range(8.6,14.1)+patch*2.
			if zone=="courts":h*=.87
			put(p,h,k,5.6,true)
			if zone in ["gardens","lakes"] and rng.randf()<.14:
				var a=rng.randf()*PI
				var q=p+Vector2.from_angle(-a)*3.4
				var bh=rng.randf_range(.84,1.46)
				var bt=rng.randi()%3
				if absf(q.x)>27. and absf(q.y+410.)>22.:border(q,a,4.3,3.4,bh,bt)

func build(world):
	bind(world)
	perimeter()
	infill()
	# Keep the existing planting budget. Replace trees displaced by the corrected
	# sidewalks in free sites beside the boundary, using the same clearance tests.
	zone="boundary"
	for i in 1800:
		if g.grove.tree_count>=12574:break
		var x=rng.randf_range(-699.,1239.)
		var z=rng.randf_range(314.,352.) if i%2 else rng.randf_range(-1102.,-1078.)
		put(Vector2(x,z),rng.randf_range(10.,14.),SHADE_TONES[i%SHADE_TONES.size()],5.6)
	shade.set_data(1024,768,false,Image.FORMAT_R8,initial_pixels)
	initial_pixels.clear()
	shade.generate_mipmaps()
	shade_map=ImageTexture.create_from_image(shade)
	for m in g.finishes:
		if m.get_shader_parameter("mode")==2:m.set_shader_parameter("woodland",shade_map)
	print("Greenbelt ",counts," trees ",planted.size()," shrub groups ",borders.size()," all trees ",g.grove.tree_count)
	obstacles.clear()
	spacing.clear()
	entry_clearance.clear()
	pending_shade=false

