extends RefCounted
# The visual trees have two levels of detail, and most have no physics body.
# Keep one logical target per tree, independent of visibility and LOD.
const CELL=18.
const PAD=7.5
var grid={}
var standing=0

func cell(p):
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func insert(o):
	var key=cell(o.pos)
	if not grid.has(key):grid[key]=[]
	grid[key].append(o)

func setup(objects):
	for o in objects:
		if o.kind=="tree":
			insert(o)
			standing+=1

func relocate(g,o,p,hide):
	if o.gone==hide and p==o.pos:return
	if not o.gone:
		grid[cell(o.pos)].erase(o)
		if o.pos.y<=o.base.y+.3:g.belt.shadow(Vector2(o.pos.x,o.pos.z),o.height,-1)
		standing-=1
	if not hide:
		var key=cell(p)
		if not grid.has(key):grid[key]=[]
		grid[key].append(o)
		if p.y<=o.base.y+.3:g.belt.shadow(Vector2(p.x,p.z),o.height)
		standing+=1

# Closest trunk or crown intersection along the actual shot, clipped at solid cover.
func trace(a,b,extra=0.):
	var delta=b-a
	var len2=delta.length_squared()
	if len2<.000001:return {}
	var lo=cell(a.min(b)-Vector3.ONE*(PAD+extra))
	var hi=cell(a.max(b)+Vector3.ONE*(PAD+extra))
	var fraction=1.001
	var target=null
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var key=Vector2i(x,z)
			if not grid.has(key):continue
			if len2>1600.:
				var mid=Vector2(x+.5,z+.5)*CELL
				var v=Vector2(delta.x,delta.z)
				if absf((mid-Vector2(a.x,a.z)).cross(v))>(CELL*.71+PAD+extra)*v.length():continue
			for o in grid[key]:
				var root=o.pos-Vector3.UP*3.
				var h=o.height
				if minf(a.y,b.y)>root.y+h*1.12+extra or maxf(a.y,b.y)<root.y-extra:continue
				var r=o.stem+extra
				var trunk=AABB(root-Vector3(r,extra,r),Vector3(2*r,h*.64+2*extra,2*r))
				var contact=trunk.intersects_segment(a,b)
				if contact!=null:
					var t=(contact-a).dot(delta)/len2
					if t<fraction:
						fraction=maxf(0.,t)
						target=o
				if maxf(a.y,b.y)<root.y+h*.30-extra:continue
				# Scale the ellipsoidal crown to a unit sphere.
				var axes=Vector3(o.crown,h*.38,o.crown)+Vector3.ONE*extra
				var d=delta/axes
				var s=(a-root-Vector3.UP*(h*.68))/axes
				var offset=s.length_squared()-1.
				var t=0.
				if offset>0.:
					var u=s.dot(d)
					if u>=0.:continue
					var disc=u*u-d.length_squared()*offset
					if disc<0.:continue
					t=(-u-sqrt(disc))/d.length_squared()
				if t<=1. and t<fraction:
					fraction=t
					target=o
	if target==null:return {}
	return {"obj":target,"position":a+delta*fraction}

func fell(f,o,at):
	if o.gone:return
	if o==f.held:f.held=null
	f.flying.erase(o)
	f.shift(o,o.pos,true)
	f.effects.leaves(at,o.pos,o.height)

func area(f,at,radius):
	var lo=cell(at-Vector3.ONE*radius)
	var hi=cell(at+Vector3.ONE*radius)
	var n=0
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var key=Vector2i(x,z)
			if not grid.has(key):continue
			# The current element leaves its bucket when felled.
			var trees=grid[key]
			for i in range(trees.size()-1,-1,-1):
				var o=trees[i]
				var near=o.pos
				near.y=clampf(at.y,o.pos.y-3.,o.pos.y-3.+o.height)
				if at.distance_squared_to(near)<=radius*radius:
					fell(f,o,near+Vector3.UP)
					n+=1
	return n

func swipe(f,a,b,width):
	var wall=f.ray(a,b)
	var hit=trace(a,wall.position if wall else b,width)
	if hit:fell(f,hit.obj,hit.position)
	return not hit.is_empty()

