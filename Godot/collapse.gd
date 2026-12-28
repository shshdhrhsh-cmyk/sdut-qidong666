extends RefCounted
# Arcade failure is driven by cumulative hits on an original collider.
# Neither the cosmetic fragments nor the dropping floors block the player.
const Tile=preload("res://sandbox/tile.gd")
const MAX_CHUNKS=56
const MAX_PILES=96
var damage={}
var queue=[]
var active=[]
var time=0.

var floor_mesh
var fragments=[]
var chunks=[]
var heaps=[]
var rims=[]
var rng=RandomNumberGenerator.new()
var bed
var rumble
var last_sound=-1.
var dropped=0

func setup(g):
	rng.seed=15295
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.9
	floor_mesh=BoxMesh.new()
	floor_mesh.material=mat
	for k in 3:
		for side in [-1,1]:
			fragments.append(Tile.mesh_for(side,k,Color(["b7aca0","9d674b","88837a"][k]),mat))
	# A separate collision layer for rubble, including its own ground plane.
	bed=StaticBody3D.new()
	bed.collision_layer=128
	bed.collision_mask=128
	var plane=CollisionShape3D.new()
	plane.shape=WorldBoundaryShape3D.new()
	bed.add_child(plane)
	g.add_child(bed)
	rumble=AudioStreamPlayer3D.new()
	rumble.unit_size=55.
	rumble.max_distance=225.
	rumble.max_polyphony=2
	rumble.volume_db=-7.
	var pcm=PackedByteArray()
	pcm.resize(72000)
	var low=0.
	var grit=0.
	for i in 36000:
		var t=i/24000.
		var n=rng.randf_range(-1.,1.)
		low=lerpf(low,n,.029)
		grit=lerpf(grit,n,.27)
		var envelope=minf(1.,t*22.)*pow(1.-t/1.5,1.4)
		var crack=pow(maxf(0.,sin(47.*t+3.*sin(t*12.))),14)
		var sample=low*2.6+grit*(.23+crack*.96)+sin(t*(320.-62.*t))*.17
		pcm.encode_s16(i*2,int(clampf(sample*envelope,-1.,1.)*27000))
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=24000
	stream.data=pcm
	rumble.stream=stream
	g.add_child(rumble)

func impact(g,row,point,kind,normal=Vector3.UP,power=1.):
	var tr=row[0]
	var s=tr.basis.get_scale().abs()
	if s.y<5.8 or minf(s.x,s.z)<4. or row[4].position.y>5. or row[4].end.y>85.:return
	var key=row[5]
	var frame=Transform3D(tr.basis.orthonormalized(),tr.origin)
	var local=frame.inverse()*point
	var nx=clampi(roundi(s.x/10.8),1,14)
	var nz=clampi(roundi(s.z/10.8),1,14)
	# A normal wing is cut across the facade. Deep halls get multiple rows.
	if s.x>=s.z and s.z<=24.:nz=1
	elif s.x<s.z and s.x<=24.:nx=1
	var w=s.x/nx
	var d=s.z/nz
	var x=clampi(floori((local.x+s.x*.5)/w),0,nx-1)
	var z=clampi(floori((local.z+s.z*.5)/d),0,nz-1)
	# Each height band has its own hit counter. A column remembers its
	# lowest removed storey. A later hit can still bring down the remainder.
	var levels=maxi(1,roundi(s.y/3.65))
	var pitch=s.y/levels
	var tier=clampi(floori((local.y+s.y*.5-1.2)/pitch),0,levels-1) if kind>=0 else 0
	var state=damage.get(key,{"hits":{},"slots":{},"edges":[]})
	damage[key]=state
	for edge in state.edges:edge.queue_free()
	state.edges.clear()
	var points=8 if kind<0 else (1 if kind==13 else (3 if kind==15 else 2))
	var band=floori(tier/2.)
	var total=state.hits.get(band,0)+points
	state.hits[band]=total
	if total<4 and absf(normal.y)<.4 and point.distance_squared_to(g.cam.position)<230.*230.:
		chipped_edge(g,point,normal,power,frame,s)
	if total<4:return
	var chain=total>=8
	for i in nx:
		for j in nz:
			var distance=absi(x-i)+absi(z-j)
			if not chain and distance>0:continue
			var slot=Vector2i(i,j)
			var previous=state.slots.get(slot,levels)
			if previous<=tier:continue
			state.slots[slot]=tier
			var bottom=-s.y*.5+tier*pitch
			var height=(previous-tier)*pitch
			var low=Vector3(-s.x*.5+w*i,bottom,-s.z*.5+d*j)
			var high=low+Vector3(w,height+(5.6 if previous==levels else .01),d)
			var pivot=frame*Vector3(low.x+w*.5,bottom+height*.5,low.z+d*.5)
			if tier==0:low.y-=.2
			# Include cornices, balconies and the roof plant on the outside edges.
			low.x-=4.7 if i==0 else .015
			high.x+=4.7 if i==nx-1 else .015
			low.z-=4.7 if j==0 else .015
			high.z+=4.7 if j==nz-1 else .015
			var zone=AABB(low,high-low)
			queue.append({"start":time+.07+distance*(.065 if kind<0 else .17),"frame":frame,"zone":zone,"bounds":frame*zone,
				"pivot":pivot,"size":Vector3(w,height,d),"parts":{},"key":key,
				"base":maxf(0.,tr.origin.y+bottom),"slot":slot,"tier":tier,"chain":chain})
	if chain and total==8:
		g.message("楼体连锁塌落   ·   F7 恢复校园")

func begin(b,job):
	job.rows=[]
	job.index=0
	job.staged=[]
	job.buffer=[]
	var area=job.bounds
	for i in range(heaps.size()-1,-1,-1):
		var heap=heaps[i]
		if heap.position.y>.5 and area.grow(.1).has_point(heap.position):
			heap.queue_free()
			heaps.remove_at(i)
	for i in range(rims.size()-1,-1,-1):
		if area.grow(4.).has_point(rims[i].position):
			rims[i].queue_free()
			rims.remove_at(i)
	var seen={}
	for x in range(floori(area.position.x/12.),floori(area.end.x/12.)+1):
		for z in range(floori(area.position.z/12.),floori(area.end.z/12.)+1):
			var k=Vector2i(x,z)
			for grid in [b.cols,b.cells]:
				for row in grid.get(k,[]):
					if seen.has(row[5]) or not area.intersects(row[4]):continue
					seen[row[5]]=true
					if row[4].end.y<.58:continue
					job.rows.append(row)
	for l in b.signs:
		if l.visible and job.zone.has_point(job.frame.inverse()*l.position):
			l.visible=false
			b.hidden.append(l)

func section(b,g,job,row):
	var tr=row[0]
	var s=tr.basis.get_scale().abs()
	var same=row[5]==job.key
	var rel=job.frame.inverse()*Transform3D(tr.basis.orthonormalized(),tr.origin)
	var aligned=maxf(absf(rel.basis.x.x),absf(rel.basis.x.z))>.9998
	# Don't take a neighbouring structural shell with its projecting trim.
	if not same and minf(s.x,s.z)>3.8 and s.y>5.6 and not tr.origin.is_equal_approx(job.frame.origin):return
	if not aligned and not job.zone.has_point(rel.origin):return
	var hole=rel.inverse()*job.zone
	if not aligned and s.length()>7.:return
	b.cut(g,row,job.pivot,0.,job,hole)

# Keep the original wall colours, windows and roof lines as the storeys drop.
func capture(job,row,frame,box):
	var material=row[1].mesh.material
	var color=Color("aa9d8c")
	if material is ShaderMaterial:color=material.get_shader_parameter("tone")
	elif material is StandardMaterial3D:color=material.albedo_color
	var p=frame*box.get_center()
	var base=p.y-box.size.y*.5
	var top=base+box.size.y
	var step=maxf(3.65,job.size.y/7.)
	var floor_id=floori((base-job.base)/step)
	while base<top-.005:
		var stop=minf(top,job.base+(floor_id+1)*step)
		var size=box.size
		size.y=stop-base
		p.y=(stop+base)*.5
		if not job.parts.has(floor_id):job.parts[floor_id]=[]
		var item=[Transform3D(frame.basis.scaled_local(size),p-job.pivot),color]
		job.parts[floor_id].append(item)
		job.buffer.append(item)
		base=stop
		floor_id+=1

func batch(g,origin,items,mesh):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=items.size()
	for i in items.size():
		mm.set_instance_transform(i,items[i][0])
		mm.set_instance_color(i,items[i][1].srgb_to_linear())
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.position=origin
	g.add_child(node)
	return node

# Exposed masonry around the lip of a fresh opening. Restrict to the original
# facade plane, so an interior or roof hit never leaves a suspended rim.
func chipped_edge(g,p,n,power,frame,size):
	var face=frame.basis.inverse()*n
	var axis=0 if absf(face.x)>absf(face.z) else 2
	var at=frame.inverse()*p
	var plane=signf(face[axis])*size[axis]*.5
	if absf(at[axis]-plane)>1.8:return
	at[axis]=plane
	var center=frame*at
	var tangent=Vector3.UP.cross(n).normalized()
	var items=[]
	var uneven=sin(p.x*.76+p.z*.43+p.y*.86)
	for i in 74:
		var sign_side=1. if i%2==0 else -1.
		var dx=rng.randf_range(-3.5,3.5)
		var dy=sign_side*4.32
		if i<34:
			dx=sign_side*5.11
			dy=rng.randf_range(-2.7,2.7)
		else:
			dx+=uneven*sign_side*(1.09*tangent.x-.88*tangent.z)
		var offset=(tangent*dx+Vector3.UP*dy)*power-n*rng.randf_range(.16,1.74)
		if not AABB(-size*.5,size).has_point(frame.inverse()*(center+offset)):continue
		var length=rng.randf_range(.35,1.1)*power
		var basis=Basis(tangent,Vector3.UP,n)*Basis.from_euler(Vector3(rng.randf_range(-.35,.35),0.,rng.randf_range(-.83,.83)))
		items.append([Transform3D(basis.scaled_local(Vector3(length,.56*length,1.35)),offset),Color(["796251","b0a398","745146","595252"][i%4])])
	if not items.is_empty():
		var rim=batch(g,center,items,fragments[0])
		rim.visibility_range_end=155.
		rims.append(rim)
		if rims.size()>36:rims.pop_front().queue_free()

func enter(g,job):
	for node in job.staged:node.queue_free()
	job.erase("staged")
	job.erase("buffer")
	if job.parts.is_empty():return
	dropped+=1
	# A partial job may finish after later impacts have removed both its neighbours.
	var current=damage[job.key]
	if not job.chain and job.tier==0 and current.slots.size()==1:expose(g,job)
	job.reduced=g.reduced
	var p=job.pivot
	var fx=g.festival.effects
	var close=p.distance_squared_to(g.cam.position)<280.*280.
	var bands=[]
	var step=maxf(3.65,job.size.y/7.)
	for level in job.parts:
		var items=job.parts[level]
		var y=maxf(0.,(level+.5)*step)
		if y<.1:continue
		var node=batch(g,p,items,floor_mesh)
		var tilt=Vector3(rng.randf_range(-.13,.13),rng.randf_range(-.055,.055),rng.randf_range(-.13,.13))
		bands.append([node,y,tilt,false])
	active.append([time,job,bands,false])
	job.erase("rows")
	job.erase("parts")
	if close:
		dust(fx,job,false)
		for i in (5 if g.reduced else 10):
			var offset=Vector3(rng.randf_range(-.46,.46)*job.size.x,rng.randf_range(-.2,.49)*job.size.y,rng.randf_range(-.46,.46)*job.size.z)
			chunk(g,p+job.frame.basis*offset,job.frame.basis*Vector3(offset.x*1.48,5.6,offset.z*1.53),rng.randf_range(1.,2.6))
		if not g.muted and time-last_sound>.31:
			rumble.position=p
			rumble.pitch_scale=rng.randf_range(.81,1.05)
			rumble.play()
			last_sound=time

# Exposed slab ends at the two sides of a partial collapse. These are purely
# visual, owned by the original wing and removed before the chain propagates.
func expose(g,job):
	var frame=job.frame.basis
	var p=job.pivot
	var layers=maxi(2,roundi(job.size.y/3.6))
	var pitch=job.size.y/layers
	var items=[]
	for axis in [0,2]:
		var width=job.size[2-axis]
		var rot=frame*Basis(Vector3.UP,0. if axis==0 else PI*.5)
		for side in [-1,1]:
			var edge=job.zone.end[axis] if side>0 else job.zone.position[axis]
			var offset=(job.frame.inverse()*p)[axis]
			if absf(edge-offset)>job.size[axis]*.5+.1:continue
			var start=frame[axis]*(edge-offset)
			for level in layers:
				var y=(level+1)*pitch-job.size.y*.5
				var n=ceili(width/2.)
				for i in n:
					var pos=start+Vector3.UP*(y-.18)+rot.z*((float(i)+.5)/n-.5)*width
					var jag=rot*Basis(Vector3.FORWARD,rng.randf_range(-.24,.24))
					var size=Vector3(rng.randf_range(.5,2.45),rng.randf_range(.22,.48),width/n)
					items.append([Transform3D(jag.scaled_local(size),pos),Color("978977")])
					if i%2==0:
						items.append([Transform3D(rot.scaled_local(Vector3(.18,pitch-.3,width/n)),pos-Vector3.UP*(pitch*.5)),Color("544f4c")])
					if i%3==0:
						items.append([Transform3D(jag.scaled_local(Vector3(2.96,.07,.09)),pos),Color("413936")])
	if items.size()>0:
		var node=batch(g,p,items,floor_mesh)
		node.visibility_range_end=220.
		damage[job.key].edges.append(node)

func dust(fx,job,landing):
	var p=job.pivot
	var scale=job.size
	var blast=Vector3(p.x,job.base+(.9 if landing else scale.y*.7),p.z)
	fx.spray(blast,Vector3.UP,1.35 if landing else 1.,job.reduced,job)
	for j in (19 if landing else 9):
		var angle=j*2.4
		var outward=job.frame.basis*Vector3(cos(angle),0.,sin(angle))
		var edge=job.frame.basis*Vector3(cos(angle)*scale.x*.48,0.,sin(angle)*scale.z*.48)
		var start=Vector3(p.x,job.base+(1.2 if landing else rng.randf_range(1.,scale.y*.75)),p.z)+edge
		var drift=outward*rng.randf_range(1.1,3.7)+Vector3.UP*rng.randf_range(.6,2.)
		fx.push(0,start,drift,Vector3.ONE*rng.randf_range(5.,10.)*(1. if landing else .62),rng.randf_range(1.35,2.6),3.)
		for i in 2:
			fx.push(1,start,drift*1.7+Vector3.UP*rng.randf_range(.4,5.),Vector3(.58,.15,.32)*rng.randf_range(.6,2.),2.2,1.)

func chunk(g,p,v,s):
	if chunks.size()>=(30 if g.reduced else MAX_CHUNKS):return
	var body=RigidBody3D.new()
	body.collision_layer=128
	body.collision_mask=128
	body.gravity_scale=2.1
	body.linear_damp=.19
	body.angular_damp=.6
	body.position=p
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	var size=Vector3(s,s*rng.randf_range(.24,.68),s*.87)
	shape.shape.size=size*Vector3(.95,.78,.82)
	body.add_child(shape)
	var skin=MeshInstance3D.new()
	skin.mesh=fragments[rng.randi_range(0,5)]
	skin.scale=size
	body.add_child(skin)
	g.add_child(body)
	body.linear_velocity=v
	body.angular_velocity=Vector3(rng.randf_range(-3.,3.),rng.randf_range(-4.,4.),rng.randf_range(-3.,3.))
	chunks.append([body,time,false])

func scar(g,p,n):
	if p.distance_squared_to(g.cam.position)>155.*155.:return
	var fx=g.festival.effects
	for j in (3 if g.reduced else 6):
		var dir=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.25,1.),rng.randf_range(-1.,1.))
		chunk(g,p+dir*2.4+n,dir*10.+n*7.,rng.randf_range(.55,1.45))
	for i in 15:
		var dir=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))
		fx.push(1,p+dir*3.,dir*7.+n*5.,Vector3(.14,.44,.045)*rng.randf_range(.52,1.6),1.75,1.)

func rubble(g,job):
	var pile=[]
	var frame=job.frame.basis
	if damage[job.key].slots[job.slot]<job.tier:return
	var origin=Vector3(job.pivot.x,job.base+.08,job.pivot.z)
	for i in (43 if job.base>.5 else 89):
		var x=rng.randf_range(-.57,.57)
		var z=rng.randf_range(-.57,.57)
		var h=maxf(0.,1.-Vector2(x,z).length()*1.65)
		var pos=frame*Vector3(x*job.size.x,h*h*minf(3.1,job.size.y*.14),z*job.size.z)
		var size=Vector3(rng.randf_range(1.1,4.8),rng.randf_range(.32,1.24),rng.randf_range(1.1,3.8))
		var rot=Basis.from_euler(Vector3(rng.randf_range(-.51,.51),rng.randf_range(-3.,3.),rng.randf_range(-.54,.54)))
		var col=Color(["807369","a29484","934f37","475357","766658","978678"][i%6])
		if i%7==0:
			size=Vector3(5.3,.28,2.3)
			col=Color("ada799")
		elif i%9==0:
			size=Vector3(5.7,.32,.31)
			col=Color("423a32")
		pile.append([Transform3D(rot.scaled_local(size),pos),col])
	var mi=batch(g,origin,pile,floor_mesh)
	if job.base>.5:mi.scale=Vector3(.79,.68,.79)
	var rocks=[]
	for i in (28 if job.base>.5 else 75):
		var v=Vector3(rng.randf_range(-.53,.53),0.,rng.randf_range(-.56,.56))
		if job.base<.5 and i>=49:
			# Extra small stones form a loose skirt outside the main debris pile.
			var angle=i*2.4+rng.randf_range(-.26,.26)
			v=Vector3(cos(angle),0.,sin(angle))*rng.randf_range(.59,.94)
		var h=maxf(0.,1.-v.length()*1.65)
		var center=frame*(v*job.size)+Vector3.UP*(.29+h*minf(2.7,job.size.y*.13))
		var rotation=Basis.from_euler(Vector3(rng.randf_range(-.65,.65),rng.randf_range(-PI,PI),rng.randf_range(-.75,.75)))
		rocks.append([Transform3D(rotation.scaled_local(Vector3(2.8,1.1,1.8)*(rng.randf_range(.19,.62) if i>=49 else rng.randf_range(.4,1.32))),center),Color("c4af9a")])
	var rocks_node=batch(mi,Vector3.ZERO,rocks,fragments[4])
	rocks_node.visibility_range_end=190.
	mi.visibility_range_end=340.
	heaps.append(mi)
	if heaps.size()>MAX_PILES:heaps.pop_front().queue_free()

func step(g,b,dt):
	time+=minf(dt,.08)
	var fx=g.festival.effects
	for i in range(chunks.size()-1,-1,-1):
		var a=chunks[i]
		var body=a[0]
		var age=time-a[1]
		if age>5.:
			body.queue_free()
			chunks.remove_at(i)
		elif age>4.3:
			body.get_child(1).scale*=exp(-dt*6.)
		elif not a[2] and body.position.y<.96 and body.linear_velocity.y< -3.:
			a[2]=true
			fx.push(0,body.position,Vector3.UP*.65,Vector3.ONE*2.7,.78,3.)
	for i in range(active.size()-1,-1,-1):
		var a=active[i]
		var elapsed=time-a[0]
		var job=a[1]
		var done=true
		for band in a[2]:
			if band[3]:continue
			var node=band[0]
			var y=band[1]
			var t=maxf(0.,elapsed-y*.009)
			var fall=13.2*t*t
			if fall>=y:
				band[3]=true
				node.queue_free()
				if not a[3]:
					a[3]=true
					rubble(g,job)
					dust(fx,job,false)
				if y>job.size.y*.6 and not job.has("dust"):
					job.dust=true
					dust(fx,job,true)
				continue
			done=false
			var u=fall/y
			node.rotation=band[2]*u*1.42
			node.position=job.pivot+Vector3(band[2].z*4.*u,-fall,band[2].x*4.*u)
		if done:active.remove_at(i)
	var until=Time.get_ticks_usec()+1700
	for i in queue.size():
		var job=queue[i]
		if job.start>time:continue
		if not job.has("rows"):begin(b,job)
		while job.index<job.rows.size():
			section(b,g,job,job.rows[job.index])
			job.index+=1
			if job.index%6==0 and Time.get_ticks_usec()>=until:
				# Draw already transferred geometry while the rest is cut next frame.
				if not job.buffer.is_empty():
					job.staged.append(batch(g,job.pivot,job.buffer,floor_mesh))
					job.buffer.clear()
				return
		enter(g,job)
		queue.remove_at(i)
		return

func reset():
	for job in queue:
		for node in job.get("staged",[]):node.queue_free()
	queue.clear()
	for state in damage.values():
		for edge in state.edges:edge.queue_free()
	damage.clear()
	for a in active:
		for band in a[2]:
			if not band[3]:band[0].queue_free()
	for a in chunks:a[0].queue_free()
	for n in heaps:n.queue_free()
	for n in rims:n.queue_free()
	rims.clear()
	heaps.clear()
	chunks.clear()
	active.clear()
	rumble.stop()
	dropped=0

