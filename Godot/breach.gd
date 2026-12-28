extends RefCounted
var cells={}
var pending=[]
var cursor=0
var serial=0
var cols={}
var fall=preload("res://collapse.gd").new()
var swept=[]
func pump(g,dt=1./60.):
	fall.step(g,self,dt)
	# Preserve the visible floors until they are transferred to the falling mesh.
	if not swept.is_empty() and fall.queue.is_empty():
		pending.append_array(swept)
		swept.clear()
	var until=Time.get_ticks_usec()+1800
	while cursor<pending.size():
		var job=pending[cursor]
		var rows=job[0]
		while job[1]<rows.size():
			var row=rows[job[1]]
			job[1]+=1
			if job[2].intersects(row[4]) and row[6]!=job[5]:
				row[6]=job[5]
				cut(g,row,job[3],job[4])
			if job[1]%8==0 and Time.get_ticks_usec()>=until:return
		cursor+=1
	pending.clear()
	cursor=0
var signs=[]
var hidden=[]
var repairs={}
var count=0
func add(tr,mm,id,col=null):
	var s=tr.basis.get_scale().abs()
	if tr.origin.y<.24 or absf(tr.origin.x)>1280 or s.length()>300 or s.x*s.y*s.z<.00001:return
	var region=tr*AABB(Vector3.ONE*-.5,Vector3.ONE)
	var row=[tr,mm,id,col,region,Vector2i(mm.get_instance_id() if mm else col.get_instance_id(),id),0]
	var grid=cols if col else cells
	for x in range(floori(region.position.x/12.),floori(region.end.x/12.)+1):
		for z in range(floori(region.position.z/12.),floori(region.end.z/12.)+1):
			var k=Vector2i(x,z)
			if not grid.has(k):grid[k]=[]
			grid[k].append(row)
# Supercover grid traversal. The attack ray is clipped to the first physics
# contact and also sees cut render-only boxes, never a removed portion.
func trace(a:Vector3,b:Vector3):
	var delta=b-a
	var best=delta.length_squared()
	if best<.000001:return {}
	var cell=Vector2i(floori(a.x/12.),floori(a.z/12.))
	var step=Vector2i(int(signf(delta.x)),int(signf(delta.z)))
	var dx=12./absf(delta.x) if step.x else INF
	var dz=12./absf(delta.z) if step.y else INF
	var tx=((cell.x+(1 if step.x>0 else 0))*12.-a.x)/delta.x if step.x else INF
	var tz=((cell.y+(1 if step.y>0 else 0))*12.-a.z)/delta.z if step.y else INF
	var seen={}
	var hit={}
	var end=b
	while true:
		for row in cells.get(cell,[]):
			var region:AABB=row[4]
			if region.end.y<.65 or region.intersects_segment(a,end)==null:continue
			if seen.has(row[5]) or not row[1].mesh is BoxMesh:continue
			seen[row[5]]=true
			var tr:Transform3D=row[0]
			var size=tr.basis.get_scale().abs()
			var frame=Transform3D(tr.basis.orthonormalized(),tr.origin)
			var inv=frame.inverse()
			var pieces=repairs[row[5]][1] if repairs.has(row[5]) else [AABB(-size*.5,size)]
			for part in pieces:
				var q=part.intersects_segment(inv*a,inv*end)
				if q==null:continue
				var p=frame*q
				var dist=a.distance_squared_to(p)
				if dist>=best-.00001:continue
				best=dist
				end=p
				var gap=(part.size*.5-(q-part.get_center()).abs()).abs()
				var axis=gap.min_axis_index()
				var normal=frame.basis[axis]
				if normal.dot(delta)>0.:normal=-normal
				hit={"position":p,"normal":normal,"panel":row}
		var t=minf(tx,tz)
		if t>1. or t*t*delta.length_squared()>best:break
		if tx<tz:
			cell.x+=step.x
			tx+=dx
		else:
			cell.y+=step.y
			tz+=dz
	return hit
func subtract(box,hole,out):
	if not box.intersects(hole):
		out.append(box)
		return
	var a=box.position
	var b=box.end
	for i in [0,1,2]:
		if hole.position[i]>a[i]:
			var t=b
			t[i]=hole.position[i]
			if t[i]-a[i]>.012:out.append(AABB(a,t-a))
			a[i]=hole.position[i]
		if hole.end[i]<b[i]:
			var t=a
			t[i]=hole.end[i]
			if b[i]-t[i]>.012:out.append(AABB(t,b-t))
			b[i]=hole.end[i]
func cut(g,row,point,power,job=null,slice=null):
	var tr=row[0]
	var mm=row[1]
	var col=row[3]
	var key=row[5]
	if repairs.has(key) and repairs[key][1].is_empty():return false
	var size=tr.basis.get_scale().abs()
	var frame=Transform3D(tr.basis.orthonormalized(),tr.origin)
	var local=frame.inverse()*point
	var radius=Vector3(5.2,4.35,5.2)*power
	if power<0:radius=Vector3(-power,33.,-power)
	var hole=slice if job!=null else AABB(local-radius,radius*2.)
	var data=repairs.get(key,[row,[AABB(size*-.5,size)],[]])
	var pieces=[]
	var touched=false
	for box in data[1]:
		if box.intersects(hole):
			touched=true
			if job!=null:
				if not col:fall.capture(job,row,frame,box.intersection(hole))
				subtract(box,hole,pieces)
				continue
			if col or mm.mesh is BoxMesh:
				if hole.encloses(box):continue
				if power<0:
					subtract(box,hole,pieces)
					continue
				var half=radius*Vector3(1.,.63,1.)
				var core=AABB(local-half,2.*half)
				# Stagger the lips of the crater, keeping collision and mesh cuts identical.
				var uneven=sin(point.x*.76+point.z*.43+point.y*.86)
				var rim=radius*Vector3(.67,1.,.67)
				var offset=radius*Vector3(.21*uneven,0.,-.17*uneven)
				var top=AABB(local+offset-rim,2.*rim)
				var split=[]
				subtract(box,core,split)
				for sub in split:
					if sub.get_center().y<local.y:
						var bottom=top
						bottom.position-=offset*1.8
						subtract(sub,bottom,pieces)
					else:subtract(sub,top,pieces)
		else:pieces.append(box)
	if not touched:return false
	if col and not repairs.has(key):col.disabled=true
	elif not col and not repairs.has(key):
		var off=tr
		off=Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3(tr.origin.x,-1.,tr.origin.z))
		mm.set_instance_transform(row[2],off)
	while data[2].size()>pieces.size():
		var old=data[2].pop_back()
		if col:old.disabled=true
		else:old.visible=false
		old.queue_free()
	var prior=data[1]
	data[1]=pieces
	repairs[key]=data
	for i in pieces.size():
		var box=pieces[i]
		var node
		if i<data[2].size():
			if prior[i]==box:continue
			node=data[2][i]
		else:
			if col:
				node=CollisionShape3D.new()
				node.shape=BoxShape3D.new()
				if data.size()==3:
					var body=StaticBody3D.new()
					g.add_child(body)
					data.append(body)
				data[3].add_child(node)
			else:
				node=MeshInstance3D.new()
				node.mesh=mm.mesh
				g.add_child(node)
			data[2].append(node)
		if col:
			node.shape.size=box.size
			node.transform=frame*Transform3D(Basis.IDENTITY,box.get_center())
		else:node.transform=frame*Transform3D(Basis.IDENTITY.scaled(box.size),box.get_center())
	return true
func blast(f,at,kind=9,normal=Vector3.UP,show_fx=true,panel=null):
	var power=1.
	match kind:
		12:power=1.48
		13:power=.84
		15:power=1.22
		14:power=1.12
	var g=f.g
	var r=7.5*power
	f.timber.area(f,at,5.8*power)
	var near=AABB(at-Vector3.ONE*r,Vector3.ONE*2.*r)
	serial+=1
	var broken=false
	for x in range(floori(near.position.x/12.),floori(near.end.x/12.)+1):
		for z in range(floori(near.position.z/12.),floori(near.end.z/12.)+1):
			var k=Vector2i(x,z)
			if cells.has(k):pending.append([cells[k],0,near,at,power,serial])
			for row in cols.get(k,[]):
				if row[6]==serial or not near.intersects(row[4]):continue
				row[6]=serial
				if cut(g,row,at,power):
					fall.impact(g,row,at,kind,normal,power)
					broken=true
	if panel!=null and cut(g,panel,at,power):
		panel[6]=serial
		if not broken:fall.impact(g,panel,at,kind,normal,power)
		broken=true
	for l in signs:
		if l.visible and l.position.distance_to(at)<6.*power:
			hidden.append(l)
			l.visible=false

	if broken:count+=1
	if show_fx and (kind!=14 or broken):f.effects.hit(g,at,power,normal)
	if broken and show_fx:fall.scar(g,at,normal)
	if broken and kind==9:g.message("墙体破损   ·   持续命中可引发塌落   ·   F7 修复")
	return broken
func reset(g):
	fall.reset()
	swept.clear()
	pending.clear()
	cursor=0
	var inside=false
	for data in repairs.values():
		var row=data[0]
		if row[3]:
			if row[4].grow(.55).has_point(g.player.position+Vector3.UP):inside=true
			row[3].disabled=false
		else:row[1].set_instance_transform(row[2],row[0])
		if data.size()>3:data[3].queue_free()
		for n in data[2]:
			if row[3]:n.disabled=true
			else:n.visible=false
			n.queue_free()
	for l in hidden:l.visible=true
	hidden.clear()
	repairs.clear()
	count=0
	if inside:g.warp(g.place)



# Reuse the repair ledger and budgeted mesh queue. Only collision cuts run immediately.
func crush(f,ground,r):
	f.timber.area(f,ground,r)
	var center=ground+Vector3.UP*28.
	var half=Vector3(r,33.,r)
	var near=AABB(center-half,half*2.)
	serial+=1
	var broken=false
	var impact=ground
	for x in range(floori(near.position.x/12.),floori(near.end.x/12.)+1):
		for z in range(floori(near.position.z/12.),floori(near.end.z/12.)+1):
			var k=Vector2i(x,z)
			if cells.has(k):swept.append([cells[k],0,near,center,-r,serial])
			for row in cols.get(k,[]):
				if row[6]==serial or not near.intersects(row[4]):continue
				row[6]=serial
				if cut(f.g,row,center,-r):
					fall.impact(f.g,row,center,-1)
					impact=near.intersection(row[4]).get_center()
					broken=true
	for l in signs:
		if l.visible and near.has_point(l.position):
			hidden.append(l)
			l.visible=false
	if broken:
		count+=1
		f.effects.hit(f.g,impact,1.48,Vector3.UP)

