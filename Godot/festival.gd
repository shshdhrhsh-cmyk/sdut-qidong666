extends RefCounted
const ITEMS=[
	["蜜桃泡泡枪","按住左键连发，击破气球赚金币","1",45],
	["彩虹糖炮","一次喷出五颗彩糖，适合近距离","2",75],
	["橘子汽水车","WASD 驾驶，Shift 加速","3",100],
	["薄荷飞行艇","空格上升，Ctrl 下降，自动悬停","4",150],
	["星环重力枪","左键吸取，再按抛出","5",85],
	["双子喷气背包","按住空格升空","6",110],
	["像素消除枪","F7 还原场景","7",95],
	["汽水冲锋枪","高速连射","8",80],
	["星光狙击枪","右键开镜","9",120],
	["爆米花火箭筒","左键发射 · F7 修复校园","F9",0],
	["雷霆转轮炮","左键连发 · 右键五连齐射","F10",0]]
const COLORS=["ff718b","a694ff","ff963d","30d7bd","ffdd67","69edff","ff86bc","ffa478","9caaff","ff632f","34ecfc"]
var secondary=0.
var side=1
var barrels
var safe=false
var effects=preload("res://effects.gd").new()
var breach=preload("res://breach.gd").new()
var timber=preload("res://timber.gd").new()
var small_props=[]
var g
var rng=RandomNumberGenerator.new()
var gear=-1
var rig
var prop
var crate
var canopy
var targets=[]
var shots=[]
var wait=0.
var fire=0.
var age=0.
var landing=false
var first=true
var speed=Vector3.ZERO
var old_zoom=6.
var mats={}
func setup(game):
	g=game
	timber.setup(objects)
	for item in objects:
		if item.kind!="tree":small_props.append(item)
	rng.randomize()
	rig=group(g.player)
	ball_mesh.radial_segments=16
	ball_mesh.rings=8
	build_pack()
	effects.setup(g)
func group(parent,at=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n
var ball_mesh=SphereMesh.new()
var cube_mesh=BoxMesh.new()
func part(parent,at,size,color,roundish=false):
	var m=MeshInstance3D.new()
	m.mesh=ball_mesh if roundish else cube_mesh
	if not mats.has(color):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.38
		mat.emission_enabled=true
		mat.emission=Color(color)*.25
		mats[color]=mat
	m.material_override=mats[color]
	parent.add_child(m)
	m.position=at
	m.scale=size
	return m
func clear():
	barrels=null
	secondary=0.
	fire=0.
	release_item(false)
	if scoped:g.cam.fov=66.;scoped=false
	if pack:pack.visible=false;jet=false
	if gear in [2,3]:
		g.zoom=old_zoom
		g.player.velocity=Vector3.ZERO
	gear=-1
	speed=Vector3.ZERO
	prop=null
	if rig:
		for n in rig.get_children():
			n.visible=false
			n.queue_free()
func equip(i):
	if i<9 and g.shop.level(i+6)==0:
		g.message("Tab → B 购买装备，也可以寻找空投")
		return
	if gear==3 and not g.player.is_on_floor():
		g.message("按住 Ctrl 降落后再换装备")
		return
	if i==5:
		if gear in [2,3]:clear()
		jet=not jet
		g.guiding=false
		g.message("背包启动   空格喷射 · 松开滑翔" if jet else "已关闭喷气背包")
		return
	if gear==i:
		var retain=jet
		clear()
		jet=retain
		return
	var keep=jet and not i in [2,3]
	clear()
	jet=keep
	gear=i
	g.naiwa.cancel()
	rig.rotation.y=g.yaw
	g.guiding=false
	var c=COLORS[i]
	var white="fff3d9"
	var dark="173451"
	if not i in [2,3]:
		var gun=group(rig,Vector3(.59,1.06,-.54))
		part(gun,Vector3.ZERO,Vector3(.46,.49,.92),c,true)
		if i<2 or i==4:part(gun,Vector3(0,.23,.05),Vector3(.35,.38,.42),"62f5ff",true)
		part(gun,Vector3(0,-.23,.08),Vector3(.19,.43,.22),dark)
		if i>=4:detail(gun,i,c)
		for j in (2 if i==1 else 1):
			var x=(j-.5)*.29 if i==1 else 0.
			part(gun,Vector3(x,0,-.46),Vector3(.28,.28,.35),white)
			part(gun,Vector3(x,0,-.65),Vector3(.32,.32,.16),COLORS[4],true)
	else:
		old_zoom=g.zoom
		g.zoom=9.
		g.pitch=.085 if g.first_person else .24
		part(rig,Vector3(0,.64,0),Vector3(2.3,1.08,4.1),c,true)
		part(rig,Vector3(0,.79,0),Vector3(2.32,.18,3.6),white,true)
		if i==2:
			part(rig,Vector3(0,.51,0),Vector3(1.92,.49,3.32),c)
			for x in [-1,1]:
				for z in [-1,1]:
					part(rig,Vector3(x,.42,z*1.06),Vector3(.53,.87,.87),dark,true)
					part(rig,Vector3(x*1.24,.42,z*1.06),Vector3(.1,.43,.43),white,true)
					part(rig,Vector3(x*.65,.68,z*1.64),Vector3(.45,.27,.17),"ff5362" if z>0 else "fff899",true)
			part(rig,Vector3(0,1.13,1.35),Vector3(2.24,.15,.42),dark)
		else:
			part(rig,Vector3(0,.65,-.26),Vector3(6.4,.29,1.58),white,true)
			for x in [-1,1]:part(rig,Vector3(x*2.92,.75,-.26),Vector3(.65,.46,.87),c,true)
			part(rig,Vector3(0,.8,1.98),Vector3(.72,.65,2.9),c,true)
			part(rig,Vector3(0,1.25,2.94),Vector3(.25,1.41,.91),COLORS[4],true)
			part(rig,Vector3(0,.9,2.87),Vector3(2.46,.16,.82),white,true)
			for x in [-1,1]:
				var pod=group(rig,Vector3(1.96*x,.52,-.65))
				part(pod,Vector3.ZERO,Vector3(.64,.55,1.56),"19314b",true)
				part(pod,Vector3(0,0,-.55),Vector3(.43,.4,.38),"ffba37")
				part(pod,Vector3(0,0,-.85),Vector3(.27,.26,.52),"15283c")
				part(pod,Vector3(0,0,-1.1),Vector3(.24,.23,.1),"39eaff")
			prop=group(rig,Vector3(0,.79,-2.1))
			part(prop,Vector3.ZERO,Vector3(.19,1.55,.13),dark,true)
			part(prop,Vector3.ZERO,Vector3(.4,.4,.4),COLORS[4],true)
	g.message(ITEMS[i][0]+"   "+ITEMS[i][1])
func usable():
	return not g.guardian.flying and g.indoor=="" and not g.riding and not g.seated and not g.carried.visible and g.shop.factor==1. and g.shop.move<0
func handle(e):
	if g.manual or g.overview or g.photomode:return false
	if not (e is InputEventKey and e.pressed and not e.echo):return false
	var k=e.keycode
	if e.ctrl_pressed and k>=KEY_1 and k<=KEY_6 and g.indoor=="":
		if mode>=0:finish_event()
		start_event(k-KEY_1)
		return true
	if k in [KEY_F9,KEY_F10]:
		if usable():equip(10 if k==KEY_F10 else 9)
		else:g.message("请在室外恢复普通体型并空出双手")
		return true
	if k==KEY_F7:restore_all();return true
	if k==KEY_F6 and g.indoor=="":
		if mode<0:start_event(rng.randi_range(0,5))
		else:g.message("当前挑战结束后可再开启")
		return true
	if k==KEY_Q and gear<0 and jet:jet=false;return true
	if jet and k in [KEY_B,KEY_X,KEY_N,KEY_F2,KEY_F3,KEY_F4,KEY_F5]:jet=false
	if k==KEY_E and crate and not landing and crate.position.distance_to(g.player.position)<4.5 and usable():
		loot()
		return true
	if k in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9] and e.alt_pressed:
		if usable():equip(k-KEY_1)
		return true
	if gear in [2,3] and k==KEY_E:return true
	if k==KEY_E:jet=false
	if gear>=0 and k in [KEY_B,KEY_E,KEY_N,KEY_X,KEY_Z,KEY_U,KEY_I,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_Q]:
		if gear==3 and not g.player.is_on_floor():
			g.message("按住 Ctrl 降落，或按 R 返回地面")
			return true
		clear()
		return k==KEY_Q
	return false
func drive(axis,dt,fast):
	var plane=gear==3
	var p=g.player
	speed=speed.move_toward(axis*((65. if fast else 36.) if plane else (42. if fast else 22.)),dt*50.)
	p.velocity.x=speed.x
	p.velocity.z=speed.z
	if plane:
		var up=int(Input.is_key_pressed(KEY_SPACE))-int(Input.is_key_pressed(KEY_CTRL))
		p.velocity.y=clampf(up*19.,-19.,maxf(0.,(130.-p.position.y)/dt))
		if up==0 and (p.is_on_floor() or p.position.y<.25):p.velocity.y=-1.
		prop.rotation.z+=dt*31.
	if speed.length()>1.:rig.rotation.y=lerp_angle(rig.rotation.y,atan2(-speed.x,-speed.z),minf(1.,dt*9.))
	g.naiwa.rotation.y=rig.rotation.y
	var old=p.position
	p.move_and_slide()
	if (g.wet(p.position) and (not plane or p.position.y<1.)) or p.position.x< -727 or p.position.x>1278 or p.position.z< -1118 or p.position.z>363:
		p.position=old
		speed=Vector3.ZERO
	if p.position.y< -4:g.warp(g.place)
func ray(a,b):
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,[g.player.get_rid()]))
func spawn():
	var base=g.player.position
	base.y=0
	for j in 60:
		var angle=g.yaw+rng.randf_range(-.43,.43) if first and j<10 else rng.randf_range(-PI,PI)
		var loc=base+Vector3.FORWARD.rotated(Vector3.UP,angle)*rng.randf_range(9.,17. if first else 48.)
		if loc.x< -726 or loc.x>1277 or loc.z< -1117 or loc.z>362:continue
		if g.wet(loc) or not ray(loc+Vector3.UP*30.,loc+Vector3.UP*.45).is_empty():continue
		if j<24 and not ray(base+Vector3.UP,loc+Vector3.UP).is_empty():continue
		var floorhit=ray(loc+Vector3.UP*.48,loc-Vector3.UP)
		if floorhit.is_empty():continue
		crate=group(g,floorhit.position+Vector3.UP*22.)
		landing=true
		part(crate,Vector3(0,.75,0),Vector3(1.68,1.5,1.68),"ff672f")
		for x in [-.5,.5]:
			part(crate,Vector3(x,.76,0),Vector3(.17,1.56,1.73),"fff3bf")
			part(crate,Vector3(0,.76,x),Vector3(1.73,1.56,.17),"fff3bf")
		canopy=group(crate)
		for x in range(-2,3):
			part(canopy,Vector3(x*.88,5.-x*x*.13,0),Vector3(1.56,1.63,4.1),"fff3db" if x%2 else "ff5375",true)
		for x in [-1,1]:
			for z in [-1,1]:
				var cord=part(canopy,Vector3(x*1.24,2.91,z*.94),Vector3(.046,3.54,.046),"fff3db")
				cord.rotation.z=-x*.28
				cord.rotation.x=z*.14
		return
	wait=2.
func loot():
	var pos=crate.position
	crate.queue_free()
	crate=null
	wait=rng.randf_range(32.,55.)
	var s=g.shop
	var choices=[]
	for i in 9:
		if s.level(i+6)==0:choices.append(i)
	var bonus=rng.randi_range(15,35)
	var msg="空投"
	if choices.size() and (first or rng.randf()<.68):
		var i=choices[rng.randi_range(0,1)] if first and choices.has(0) and choices.has(1) else (choices[0] if first and choices[0]<2 else choices[rng.randi_range(0,choices.size()-1)])
		s.owned[i+6]=1
		msg=ITEMS[i][0]
		if gear<0 and i<2 and not g.guardian.active:equip(i)
	else:
		bonus+=25
		s.cd.fill(0.)
		msg="技能已冷却"
	first=false
	s.coins+=bonus
	s.save()
	g.message(msg+"   +%d 金币   ·   击破气球再得奖励"%bonus)
	g.chirp(1)
	for t in targets:t.queue_free()
	targets.clear()
	for j in 5:
		var at=pos+Vector3((j-2)*3.,3.5+j%2*2.,-9.).rotated(Vector3.UP,g.yaw)
		if not ray(pos+Vector3.UP*1.6,at).is_empty():at=pos+Vector3((j-2)*1.85,4.+j%2*2.,0).rotated(Vector3.UP,g.yaw)
		var t=group(g,at)
		part(t,Vector3.ZERO,Vector3(1.55,1.85,1.55),COLORS[j],true)
		part(t,Vector3(0,-1.39,0),Vector3(.035,1.,.035),"fffadc")
		targets.append(t)
func tick(dt):
	if g.manual or g.overview or g.photomode:return
	g.belt.flush_shade(dt)
	effects.step(dt)
	breach.pump(g)
	age+=dt
	update(dt)
	fire-=dt
	secondary-=dt
	var left=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var right=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not left and not right:safe=false
	if gear in [3,10] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		trigger(left,right,dt)
	if g.indoor=="":
		wait-=dt
		if crate and crate.position.distance_to(g.player.position)>180.:
			crate.queue_free()
			crate=null
			wait=3.
		if not crate and wait<=0. and g.player.position.y<12.:spawn()
		if crate and landing:
			crate.position.y=maxf(.17,crate.position.y-dt*4.8)
			if crate.position.y<=.18:
				landing=false
				canopy.queue_free()
				part(crate,Vector3(0,4.,0),Vector3(.09,5.,.09),"ffdf58")
	if gear in [0,1,4,6,7,8,9,10]:
		rig.rotation.y=g.yaw
		if gear==4 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):fire=0.
		if gear!=10 and not safe and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and left and fire<=0.:shoot()
	for t in targets:t.position.y+=dt*.32*cos(age*2.+t.position.x)
	for n in range(shots.size()-1,-1,-1):
		var b=shots[n]
		var a=b[0].position
		var end=a+b[1]*dt
		var hit=ray(a,end)
		if hit:end=hit.position
		var wood=timber.trace(a,end,.15 if b[3]>=9 else .04)
		if wood:
			end=wood.position
			hit={}
		if b[3]>=9 and a.distance_to(g.cam.position)<145. and (b[3]==9 or rng.randf()<.24):effects.smoke(a,.66 if b[3]!=9 else 1.08,.34)
		b[0].position=end
		b[2]-=dt
		if impact(a,end,b[3]):b[2]=0.
		for t in targets:
			if b[2]<=0.:break
			if Geometry3D.get_closest_point_to_segment(t.position,a,end).distance_to(t.position)<1.:
				targets.erase(t)
				var reward=15 if targets.is_empty() else 5
				g.shop.coins+=reward
				g.shop.save()
				g.chirp(1)
				g.message(("全中！" if targets.is_empty() else "气球命中")+"  +%d 金币"%reward)
				for m in 8:
					var dot=part(g,t.position,Vector3.ONE*.19,COLORS[m%5],true)
					var tw=g.create_tween()
					tw.tween_property(dot,"position",dot.position+Vector3(cos(m*TAU/8),sin(m*TAU/8),0).rotated(Vector3.UP,g.yaw)*1.6,.26)
					tw.tween_callback(dot.queue_free)
				t.queue_free()
				b[2]=0.
				break
		if wood and b[2]>0.:
			timber.fell(self,wood.obj,end)
			b[2]=0.
		if hit or b[2]<=0.:
			if b[3]>=9:breach.blast(self,end,b[3],hit.normal if hit else -b[1].normalized())
			b[0].queue_free()
			shots.remove_at(n)
func tree_aim(origin,aim):
	var forward=-g.cam.global_basis.z
	var eye=g.cam.position
	var start=eye+forward*maxf(0.,(origin-eye).dot(forward))
	if (aim-start).dot(forward)<=0.:return aim
	var wood=timber.trace(start,aim)
	return wood.position if wood else aim
func trigger(left,right,dt):
	if safe:return
	if barrels and left:barrels.rotation.z+=dt*24.
	if not ((left and fire<=0.) or (right and secondary<=0.)):return
	var dir=-g.cam.global_basis.z
	var target=g.cam.position+dir*400.
	var wall=ray(g.cam.position,target)
	if wall and (wall.position-g.player.position).dot(dir)>.5:target=wall.position
	var origin=g.player.position+Vector3(.59,1.14,-.7).rotated(Vector3.UP,g.yaw)
	if g.first_person:origin=g.cam.position+g.cam.global_basis*Vector3(.17,-.13,-.63)
	if gear==3:
		if right and secondary<=0.:
			if g.player.position.y<2.:
				g.message("先按空格升空再投弹")
			else:
				var bay=g.player.position+Vector3.UP*.21
				shell(bay,Vector3.DOWN*72.,12)
			secondary=.54
		if left and fire<=0.:
			side=-side
			origin=g.player.position+Vector3(1.96*side,.52,-1.79).rotated(Vector3.UP,rig.rotation.y)
			shell(origin,(tree_aim(origin,target)-origin).normalized()*202.,11)
			fire=.12
	else:
		var forward=(tree_aim(origin,target)-origin).normalized()
		if right and secondary<=0.:
			for i in range(-2,3):shell(origin,forward.rotated(g.cam.global_basis.y,i*.094)*146.,10)
			secondary=1.12
		if left and fire<=0.:
			shell(origin,forward*154.,10)
			fire=.155
func shell(origin,velocity,id):
	effects.flash(origin+velocity.normalized()*.5,1.25 if g.first_person else 2.4)
	var color="ffb42f" if id==12 else ("58f6ff" if id==10 else "fff083")
	var ball=part(g,origin,Vector3(.38,.38,1.16) if id!=12 else Vector3(.8,.8,1.32),color,true)
	ball.look_at(origin+velocity,Vector3.RIGHT if id==12 else Vector3.UP)
	part(ball,Vector3(0,0,.76),Vector3(.52,.52,1.16),"ff7139",true)
	shots.append([ball,velocity,2.4,id])
func shoot():
	fire=[.15,.55,0.,0.,999.,0.,.28,.065,.76,.91][gear]
	if gear==4:grab();return
	var dir=-g.cam.global_basis.z
	var origin=g.player.position+Vector3(.58,1.13,-.73).rotated(Vector3.UP,g.yaw)
	if g.first_person:origin=g.cam.position+dir*.54+g.cam.global_basis*Vector3(.13,-.11,0)
	var aim=g.cam.position+dir*320.
	var wall=ray(g.cam.position,aim)
	if wall:aim=wall.position
	var pick=aimed(gear==6,320.) if gear!=9 else null
	if pick!=null:aim=pick.pos
	var center=g.cam.position
	var closest=aim.distance_to(center)
	for t in targets:
		if gear==9:break
		var off=t.position-center
		if off.dot(dir)>0. and off.cross(dir).length()<1.1 and off.length()<closest:
			closest=off.length()
			aim=t.position
	aim=tree_aim(origin,aim)
	for j in range(-2,3) if gear==1 else [0]:
		var ball=part(g,origin,Vector3.ONE*.32,COLORS[j+2] if gear==1 else COLORS[gear],true)
		if gear==9:
			effects.flash(origin+dir,2.6)
			ball.scale=Vector3(.44,.44,.94)
			ball.look_at(aim)
			part(ball,Vector3(0,0,.62),Vector3(.7,.7,.8),"ffd43c",true)
		shots.append([ball,(aim-origin).normalized().rotated(Vector3.UP,j*.087)*([52,52,0,0,0,0,105,108,370,88][gear]),2.1,gear])
func draw(w,h):
	if g.indoor!="":return
	event_hud(w,h)
	var txt="下一箱  %d 秒"%maxi(0,ceili(wait))
	if crate:
		var diff=crate.position-g.player.position
		var local=diff.rotated(Vector3.UP,-g.yaw)
		var side="前方" if absf(local.x)<-local.z*.32 else ("向左" if local.x<0 else "向右")
		txt=("降落中" if landing else "补给箱")+"   %s  %d m"%[side,diff.length()]
		if not g.guardian.flying and not landing and diff.length()<4.5:txt="E   拆开补给箱"
		var at=crate.position+Vector3.UP*2.3
		if not g.cam.is_position_behind(at):
			var pt=g.cam.unproject_position(at)
			g.label("▼",pt.x-10,pt.y,24,"ffe075")
	g.panel(25,228,279,98,"102a35e8")
	g.label(txt,43,256,18,"ffda82")
	g.label("Tab → B  装备商店" if gear<0 else ITEMS[gear][0]+"   Q 收起",43,285,17,"87efdc")
	g.label(["左键连发  ·  气球 +5","左键散射  ·  气球 +5","Shift 加速","空格升 / Ctrl 降","左键吸取 / 再按抛出","","左键消除 · F7 还原","按住左键高速连发","右键开镜 · 左键射击","左键轰击   ·   F7 修复","左键连发   ·   右键齐射"][gear] if gear>=0 else ("V 切换视角 · Q 收起装备" if g.guardian.active else "F9 火箭筒 · F10 连发炮"),43,311,15)
	if gear in [3,10]:
		g.panel(w*.5-192,h-207,384,42,"102a35e8")
		g.label("左键  双翼连发     右键  向下投弹" if gear==3 else "左键  连发     右键  五弹齐射",w*.5-146,h-180,18,"ffefb8")
		g.ui.draw_rect(Rect2(w*.5-179,h-170,358*clampf(1.-secondary/(.54 if gear==3 else 1.12),0.,1.),3),Color("54eadd"))
	if gear in [0,1,3,4,6,7,8,9,10]:
		var p=Vector2(w,h)*.5
		g.ui.draw_arc(p,9,0,TAU,32,Color("143142"),4.)
		g.ui.draw_arc(p,9,0,TAU,32,Color.WHITE,2.)
		g.ui.draw_circle(p,2.,Color.WHITE)


var current=null
var index={}
var objects=[]
var changed=[]
var held=null
var flying=[]
var scoped=false
var jet=false
var pack
var jets=[]
var fuel=100.
var mode=-1
var timer=14.
var visitors=[]
var score=0
var last_mode=-1
const TITLES=["飞碟围城","奶蛙大游行","金币阵雨","月球引力","流星拦截","天空寻宝"]
const RULES=["击落飞碟","追上或击中分身","碰触或射中金币","跳起收集月亮","击碎陨石","飞入或射中星环"]
const GOAL=[10,14,16,6,12,7]
func begin(p,k):
	current={"pos":p,"base":p,"kind":k,"cols":[],"parts":[],"gone":false,"vel":Vector3.ZERO,"radius":{"tree":2.3,"lamp":.72,"bike":.9,"bench":1.25,"bin_pair":.78}[k]}
	objects.append(current)
func register(mm,i,tr):
	if index.has(tr):index[tr].parts.append([mm,i,tr])
func shift(o,p,hide=false):
	if o.has("node"):
		o.node.position=p
		o.pos=p
		return
	if not o.has("dirty"):
		o.dirty=true
		changed.append(o)
	if o.kind=="tree":timber.relocate(g,o,p,hide)
	o.pos=p
	o.gone=hide
	var delta=p-o.base
	var parked=Vector3(0,-400,0) if hide else p
	if o.has("seat"):g.seat_list[o.seat][0]=parked+Vector3(0,-.02,.23)
	if o.has("light"):
		g.lamp_points[o.light]=parked+Vector3.UP*2.14
		g.last_lamp=Vector3.INF
	for row in o.parts:
		var tr=row[2]
		tr.origin+=delta
		if hide and o.kind=="tree":
			# Keep the shared MultiMesh bounds local so adjacent trees retain their near LOD and shadows.
			tr=Transform3D(Basis.from_scale(Vector3.ONE*.001),Vector3(o.base.x,-1.,o.base.z))
		elif hide:tr.origin.y=-400.
		row[0].set_instance_transform(row[1],tr)
	for col in o.cols:
		if not col.has_meta("initial"):col.set_meta("initial",col.position)
		col.disabled=hide or o==held or flying.has(o)
		col.position=col.get_meta("initial")+delta
func restore_all():
	safe=true
	# A round in flight can now fell a just-restored tree.
	for shot in shots:shot[0].queue_free()
	shots.clear()
	effects.step(5.)
	breach.reset(g)
	held=null
	flying.clear()
	for o in changed:
		shift(o,o.base)
		o.erase("dirty")
	changed.clear()
	g.belt.flush_shade(0.,true)
	g.message("树木、建筑与校园物件已恢复")
func build_pack():
	pack=group(g.player)
	pack.visible=false
	for x in [-.4,.4]:
		part(pack,Vector3(x,1.12,.53),Vector3(.38,1.14,.46),"23678d",true)
		part(pack,Vector3(x,.95,.53),Vector3(.39,.28,.46),"ffcb47")
		jets.append(part(pack,Vector3(x,.31,.53),Vector3(.23,.84,.3),"43f8ff",true))
func detail(n,i,c):
	var dark="1c2943"
	if i==10:
		barrels=group(n,Vector3(0,0,-.61))
		for j in 6:
			var a=j*TAU/6
			var v=Vector3(.21*cos(a),.21*sin(a),0)
			part(barrels,v,Vector3(.14,.14,1.32),dark)
			part(barrels,v+Vector3.FORWARD*.62,Vector3(.155,.155,.13),"ffb743")
			part(barrels,v+Vector3.FORWARD*.71,Vector3(.12,.12,.06),c)
		part(n,Vector3(0,0,-.28),Vector3(.72,.72,.54),"245477",true)
		part(n,Vector3(.29,0,-.13),Vector3(.4,.57,.52),"ffbe40",true)
		return
	if i==9:
		for j in 7:
			var tube=part(n,Vector3(0,0,.25-j*.27),Vector3(.61,.61,.29) if j in [0,6] else Vector3(.51,.51,.29),[dark,c,"ffdb59",c,c,"ffdb59",dark][j])
			tube.mesh=CylinderMesh.new()
			tube.mesh.height=1.
			tube.mesh.top_radius=.5
			tube.mesh.bottom_radius=.5
			tube.rotation.x=PI/2
			tube.scale=Vector3(tube.scale.x,.29,tube.scale.x)
		part(n,Vector3(0,.32,-.68),Vector3(.08,.14,.08),"72ffff")
		return
	if i in [7,8]:
		part(n,Vector3(0,.07,.22),Vector3(.41,.32,.44),dark)
		for j in 3:part(n,Vector3(0,.24,.1+j*.1),Vector3(.31,.04,.055),c)
	if i==6:
		for x in [-.2,.2]:part(n,Vector3(x,.15,.2),Vector3(.13,.36,.31),"ff91cd")
	part(n,Vector3(0,0,-.74),Vector3(.19,.19,1.26 if i==8 else .74),dark)
	if i==8:
		part(n,Vector3(0,.33,-.26),Vector3(.23,.24,.83),dark)
		part(n,Vector3(0,.33,.16),Vector3(.19,.19,.05),"72f4ff",true)
	elif i==7:
		part(n,Vector3(0,-.31,-.29),Vector3(.18,.48,.26),c)
	elif i==4:
		for x in [-.26,.26]:part(n,Vector3(x,.04,-.78),Vector3(.11,.16,.75),c)
		part(n,Vector3(0,0,-1.16),Vector3.ONE*.34,"55fbff",true)
	else:
		for j in 4:part(n,Vector3(0,0,-.65-j*.13),Vector3(.32,.32,.06),c)
func view():
	if gear in [2,3] and g.first_person:
		rig.rotation.y=g.yaw
		g.cam.position=g.player.position+Vector3.UP*1.99+Vector3.BACK.rotated(Vector3.UP,g.yaw)*.33
	if gear in [0,1,4,6,7,8,9,10] and rig.get_child_count():
		var gun=rig.get_child(-1)
		gun.visible=not scoped
		if g.first_person:
			gun.global_transform=g.cam.global_transform*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.33),Vector3(.235,-.21,-.53))
		else:
			gun.transform=Transform3D(Basis(Vector3.RIGHT,-g.pitch),Vector3(.59,1.06,-.54))
		if not g.naiwa.facing:g.naiwa.rotation.y=g.yaw
	pack.visible=jet and not g.first_person
	pack.rotation.y=g.yaw
func thrust(dt,axis):
	if not jet:return
	var p=g.player
	var on=Input.is_key_pressed(KEY_SPACE) and fuel>0. and p.position.y<115.
	for n in jets:n.visible=on
	if on:
		fuel=maxf(0.,fuel-dt*11.)
		p.velocity.y=minf(18.,p.velocity.y+dt*72.)
	else:
		p.velocity.y=maxf(p.velocity.y,-7.)
		if not Input.is_key_pressed(KEY_SPACE):fuel=minf(100.,fuel+dt*17.)
	if not p.is_on_floor():
		p.velocity.x=axis.x*24.
		p.velocity.z=axis.z*24.
func aimed(props,limit):
	var start=g.cam.position
	var dir=-g.cam.global_basis.z
	var best=null
	if props:
		var stop=start+dir*limit
		var wall=ray(start,stop)
		var wood=timber.trace(start,wall.position if wall else stop,.16)
		if wood:
			best=wood.obj
			limit=start.distance_to(wood.position)
	for pool in [visitors,small_props] if props else [visitors]:
		for o in pool:
			if o.gone or o==held:continue
			if o.pos.distance_squared_to(start)>limit*limit+20.:continue
			var v=o.pos-start
			var d=v.dot(dir)
			if d<.3 or d>limit:continue
			var near=start+dir*d
			var span=2.7 if o.kind=="lamp" else (2.65 if o.kind=="tree" else 0.)
			var gap=o.pos-near
			gap.y=signf(gap.y)*maxf(0.,absf(gap.y)-span)
			if gap.length()>o.radius:continue
			var wall=ray(start,o.pos)
			if wall and wall.position.distance_to(o.pos)>o.radius+1.:continue
			best=o
			limit=d
	return best
func grab():
	if held!=null:release_item(true);return
	held=aimed(true,75.)
	if held==null:
		g.message("瞄准树木、路灯、长椅、单车、垃圾桶或事件目标")
		return
	flying.erase(held)
	g.message("已吸住   ·   再按左键抛出")
func release_item(launch):
	if held==null:return
	var o=held
	held=null
	if launch:
		o.vel=-g.cam.global_basis.z*46.+Vector3.UP*8.
		flying.append(o)
	elif not o.has("node"):shift(o,o.base)
func impact(a,b,kind):
	var selected=null
	var nearest=INF
	for o in visitors:
		var pt=Geometry3D.get_closest_point_to_segment(o.pos,a,b)
		if pt.distance_to(o.pos)<o.radius and a.distance_to(pt)<nearest:
			nearest=a.distance_to(pt)
			selected=o
	if kind==6:
		for o in small_props:
			if o.gone or o==held or o.pos.distance_squared_to(a)>pow(a.distance_to(b)+7.,2):continue
			var pt=Geometry3D.get_closest_point_to_segment(o.pos,a,b)
			var gap=pt-o.pos
			if o.kind in ["tree","lamp"]:gap.y=signf(gap.y)*maxf(0.,absf(gap.y)-2.7)
			if gap.length()<=o.radius and a.distance_to(pt)<nearest:
				nearest=a.distance_to(pt)
				selected=o
	if selected==null:return false
	if selected.has("node"):collect(selected)
	else:
		flying.erase(selected)
		shift(selected,selected.pos,true)
		burst(selected.pos,"ff91cd")
		g.message("已消除   ·   F7 恢复校园物件")
	return true
func burst(pos,col):
	for i in 7:
		var n=part(g,pos,Vector3.ONE*.24,col)
		var tw=g.create_tween().set_parallel()
		tw.tween_property(n,"position",pos+Vector3(cos(i*2.4),rng.randf_range(-1.,1.),sin(i*2.4))*2.,.32)
		tw.tween_property(n,"scale",Vector3.ONE*.01,.34)
		tw.chain().tween_callback(n.queue_free)
func start_event(k):
	mode=k
	last_mode=k
	score=0
	timer=85.
	var center=g.player.position
	for j in [23,32,36,16,25,14][k]:
		var n=group(g)
		var col=COLORS[j%9]
		var a=j*2.4
		var dist=rng.randf_range(7.,36.)
		var pos=center+Vector3(cos(a),0,sin(a))*dist
		for attempt in 12:
			if not g.wet(pos) and ray(Vector3(pos.x,40.,pos.z),Vector3(pos.x,.45,pos.z)).is_empty():break
			pos=center+Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(6.,31.)
		pos.y=[rng.randf_range(8.,21.),1.,rng.randf_range(6.,20.),4.4,rng.randf_range(12.,32.),rng.randf_range(8.,26.)][k]
		n.position=pos
		match k:
			0:
				part(n,Vector3.ZERO,Vector3(4.4,.82,4.4),"435299",true)
				part(n,Vector3.UP*.41,Vector3(2.35,1.68,2.35),"50efc4",true)
				for m in 8:part(n,Vector3(cos(m*PI/4),0,sin(m*PI/4))*1.96,Vector3.ONE*.39,col,true)
			1:
				var frog=preload("res://art/NaiWa.glb").instantiate()
				n.add_child(frog)
				frog.position.y=-1.
				var anim=frog.find_child("AnimationPlayer",true,false)
				anim.play("Run" if j%3 else "Wave")
				anim.speed_scale=rng.randf_range(.8,1.4)
				part(n,Vector3.UP*1.27,Vector3(.68,.25,.68),col,true)
			2,3:
				part(n,Vector3.ZERO,Vector3(1.45,1.45,.38) if k==2 else Vector3.ONE*1.62,"ffbd26" if k==2 else "a9ecff",true)
				part(n,Vector3.ZERO,Vector3(.32,.82,.46),"fff6be")
			4:
				part(n,Vector3.ZERO,Vector3.ONE*2.38,"d25048",true)
				part(n,Vector3.UP*1.2,Vector3(1.54,3.26,1.54),"ffac34",true)
			5:
				for m in 18:part(n,Vector3(cos(m*TAU/18),sin(m*TAU/18),0)*2.,Vector3.ONE*.75,col,true)
		visitors.append({"node":n,"pos":pos,"base":pos,"kind":"event","gone":false,"radius":[2.1,1.06,.9,1.,1.41,2.4][k],"vel":Vector3.ZERO,"phase":a})
	g.message(TITLES[k]+"   ·   "+RULES[k])
func finish_event():
	var won=score>=GOAL[mode]
	if won:
		g.shop.coins+=60
		g.shop.save()
	for o in visitors:
		if o==held:held=null
		flying.erase(o)
		o.node.queue_free()
	visitors.clear()
	g.message(TITLES[mode]+("   挑战完成！额外 +60 金币" if won else "   时间到，已得金币保留"))
	mode=-1
	timer=rng.randf_range(40.,75.)
func collect(o):
	if not visitors.has(o):return
	if o==held:held=null
	flying.erase(o)
	visitors.erase(o)
	burst(o.pos,COLORS[mode])
	o.node.queue_free()
	score+=1
	g.shop.coins+=4
	g.shop.save()
	g.chirp(1)
	if score>=GOAL[mode]:finish_event()
func update(dt):
	if g.indoor!="":return
	if mode>=0 and visitors.size() and visitors[0].base.distance_to(g.player.position)>190.:finish_event()
	var scope=gear==8 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if scope!=scoped:
		scoped=scope
		g.cam.fov=16. if scoped else 66.
	if held!=null:
		var goal=g.player.position+Vector3.UP*2.-g.cam.global_basis.z*6.
		shift(held,held.pos.lerp(goal,minf(1.,dt*10.)))
	for o in flying.duplicate():
		o.vel.y-=dt*22.
		var p=o.pos+o.vel*dt
		var hit=ray(o.pos,p)
		if not o.has("node"):
			for target in visitors:
				if target.pos.distance_to(p)<target.radius+o.radius:
					collect(target)
					break
		if hit or p.y<=o.base.y and o.vel.y<0. or p.y<0.:
			flying.erase(o)
			if o.has("node"):collect(o)
			else:
				if hit:p=hit.position+hit.normal*1.4
				p.y=o.base.y
				shift(o,p)
				burst(p,"ffce76")
		else:shift(o,p)
	timer-=dt
	if mode<0:
		if timer<=0.:start_event((last_mode+rng.randi_range(1,5))%6 if last_mode>=0 else rng.randi_range(0,5))
		return
	if timer<=0.:finish_event();return
	for o in visitors.duplicate():
		if o==held or flying.has(o):continue
		var p=o.pos
		var t=age+o.phase
		o.node.rotation.y+=dt*1.6
		match mode:
			0:p=o.base+Vector3(cos(t*.6)*4.,sin(t),sin(t*.6)*4.)
			1:
				var goal=g.player.position+Vector3(cos(t*.6),0,sin(t*.6))*2.
				goal.y=1.
				p=p.move_toward(goal,dt*2.3)
				p.y=1.+absf(sin(t*5.))*.32
				o.node.rotation.y=atan2(p.x-goal.x,p.z-goal.z)
			2:p.y=maxf(1.,p.y-dt*5.)
			3,5:p.y=o.base.y+sin(t)*.48
			4:
				p.y-=dt*4.
				if p.y<1.:p.y=32.
		shift(o,p)
		if (g.player.position+Vector3.UP).distance_to(p)<o.radius+.86:
			collect(o)
			if mode<0:break
func event_hud(w,h):
	if mode>=0:
		var closest=INF
		var to=Vector3.ZERO
		for o in visitors:
			var v=o.pos-g.player.position
			if v.length()<closest:
				closest=v.length()
				to=v.rotated(Vector3.UP,-g.yaw)
		var hint="前" if absf(to.x)<-to.z*.5 else ("左" if to.x<0 else "右")
		g.panel(25,334,279,91,"252347ee")
		g.label(TITLES[mode]+"   %d / %d"%[score,GOAL[mode]],42,364,20,"ffdc82")
		g.label(RULES[mode]+"  %d秒  %s %dm"%[ceili(timer),hint,closest],42,391,16,"c5faff")
		g.ui.draw_rect(Rect2(43,406,240*timer/85.,4),Color("9e8aff"))
	else:
		g.panel(25,334,279,40,"102a35df")
		g.label("F6   随机事件    %d 秒"%ceili(timer),42,361,16,"ffdc82")
	if jet:
		g.panel(25,434,279,55,"102a35eb")
		g.label("喷气背包   空格    %d%%"%fuel,42,461,17,"94fffd")
		g.ui.draw_rect(Rect2(43,474,2.35*fuel,5),Color("5cddea"))
	if scoped:
		var c=Vector2(w,h)*.5
		g.ui.draw_arc(c,h*.35,0,TAU,96,Color("18324b"),7.)
		for d in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:g.ui.draw_line(c+d*14,c+d*h*.35,Color("192337"),2.)
	if gear in [2,3] and g.first_person:
		g.panel(w*.5-195,h-156,390,70,"122638f5")
		g.label("%03d km/h    ·    高度 %d m    ·    V"%[speed.length()*3.6,maxf(0.,g.player.position.y)],w*.5-158,h-112,22,"85fadc")
		if gear==2:
			g.ui.draw_arc(Vector2(w/2,h+46),116,PI,TAU,64,Color("344e59"),19.)
			g.ui.draw_line(Vector2(w*.5,h-69),Vector2(w*.5,h-52),Color("ffda82"),10.)
			for i in [-1,1]:g.ui.draw_line(Vector2(w*.5+i*86,h-32),Vector2(w*.5,h),Color("344e59"),16.)
		else:
			g.ui.draw_line(Vector2(w/2-80,h/2),Vector2(w/2-20,h/2),Color("5affc2"),3.)
			g.ui.draw_line(Vector2(w/2+20,h/2),Vector2(w/2+80,h/2),Color("5affc2"),3.)
