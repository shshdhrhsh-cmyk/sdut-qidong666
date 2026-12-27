extends RefCounted
# Persistent progress lives beside the exported game. The editor and QA use memory only.
const GOODS=[
	["超级蛙跳","一跃约 7 米，可在空中转向","F2",40,3.],
	["奶蛙翻滚","沿镜头方向向前翻滚两圈","F3",45,2.],
	["肚皮弹射","扑地连弹三次，碰墙反弹","F4",65,5.],
	["巨型奶蛙","变大 2.5 倍，再按一次还原","F5",80,12.],
	["橘子汽水","购买即饮，户外步行提速 60 秒","即用",15,0.],
	["薄荷糖","立即清空所有技能冷却","即用",10,0.]]
const TASKS=[
	["笑一个","站好后按 X，完整捧腹大笑一次",40],
	["猫咪朋友","靠近任意一只校园猫，按 E 摸摸它",35],
	["四餐开饭","F 到第四餐厅，取餐后找座位用餐",45],
	["今天有课","J 或 K 到教学楼，按 E 进入教室",40],
	["自习时间","1 到逸夫图书馆，进馆后坐下",50],
	["早八之旅","0 回公寓，按 N 沿路线抵达 3 号楼",70],
	["逛逛校园","每走或骑满 200 米",25]]
const KEYS=[KEY_F2,KEY_F3,KEY_F4,KEY_F5]
const TINT=["68ead5","ffc563","ff997a","b5afff","ffc563","68ead5"]
var g
var gear_page=false
var opened=false
var coins=0
var unlimited=true
const CAP=5
const COST=[0,25,40,60,85]
const JUMP=[0,7,10,13,16,19]
const ROLL=[0,14,17,20,23,26]
const HEIGHT=[0,5,8,12,16,22]
var owned={}
var rank_now=1

func level(i):
	return int(owned.get(i,0))

func price(i):
	if i>=4 or level(i)==0:return GOODS[i][3]
	return COST[level(i)] if level(i)<CAP else 0

func detail(i):
	if i>=4:return GOODS[i][1]
	var lv=level(i)
	var stat=[JUMP,ROLL,[0,3,4,5,6,7],HEIGHT][i]
	var unit=" 次" if i==2 else " 米"
	var name2=["跳跃高度","翻滚距离","连续弹射","变身高度"][i]
	var left=str(stat[lv])+unit if lv>0 else ""
	if lv==CAP:return name2+"   "+left+"   ·   已达上限"
	return name2+"   "+(left+"  →  " if lv>0 else "")+str(stat[lv+1])+unit

func roll_time():
	return .72+.09*(rank_now-1)

var done={}
var meters=0.
var saved_meters=0.
var path=""
var disk_ok=true
var status=""
var boost=0.
var cd=[0.,0.,0.,0.]
var giant=0.
var factor=1.
var move=-1
var elapsed=0.
var heading=Vector3.ZERO
var hops=0
var bounce_scale=0.
var route=false
var rings=[]
var toast=""
var toast_time=0.

func setup(game):
	g=game
	if g.record_path!="":
		path=g.record_path.get_base_dir()+"/Shop.cfg"
		restore()

func restore():
	if path=="" or not FileAccess.file_exists(path):return
	var c=ConfigFile.new()
	if c.load(path)!=OK:
		disk_ok=false
		return
	unlimited=c.get_value("wallet","unlimited",true)
	coins=maxi(0,int(c.get_value("wallet","coins",0)))
	meters=clampf(float(c.get_value("wallet","meters",0.)),0.,199.999)
	saved_meters=meters
	boost=clampf(float(c.get_value("wallet","soda",0.)),0.,60.)
	for i in 4:
		var n=clampi(int(c.get_value("skills",str(i),0)),0,CAP)
		if n>0:owned[i]=n
	for i in range(6,15):
		if c.get_value("skills",str(i),0)==1:owned[i]=1
	for i in 6:
		if c.get_value("missions",str(i),false)==true:done[i]=true

func save():
	if path=="" or not disk_ok:return
	var c=ConfigFile.new()
	c.set_value("wallet","unlimited",unlimited)
	c.set_value("wallet","coins",coins)
	c.set_value("wallet","meters",meters)
	c.set_value("wallet","soda",boost)
	for i in owned:c.set_value("skills",str(i),level(i))
	for i in done:c.set_value("missions",str(i),true)
	disk_ok=c.save(path)==OK
	saved_meters=meters

func reward(i):
	if done.has(i):return
	if i<6:done[i]=true
	coins+=TASKS[i][2]
	toast=TASKS[i][0]+"    +%d 金币"%TASKS[i][2]
	toast_time=3.2
	g.chirp(1)
	save()

func buy(i):
	if gear_page:
		if i>=9:return
		var item=g.festival.ITEMS[i]
		if level(i+6)>0:status="已拥有，关闭商店按 Alt + %d 使用"%(i+1);return
		if not unlimited and coins<item[3]:status="还差 %d 金币，也可以免费开空投"%(item[3]-coins);return
		if not unlimited:coins-=item[3]
		owned[i+6]=1
		status="已解锁 "+item[0]+"   ·   关闭商店按 Alt + %d 使用"%(i+1)
		g.chirp(1)
		save()
		return
	var row=GOODS[i]
	if level(i)>=CAP:status="已满级，无法继续升级";return
	var cost=price(i)
	if i==4 and boost>0.:status="汽水还在生效，不用重复购买";return
	if i==5 and cd.max()<=0.:status="技能都已就绪，暂时用不到薄荷糖";return
	if not unlimited and coins<cost:status="还差 %d 金币，完成左侧任务就能赚取"%[cost-coins];return
	if not unlimited:coins-=cost
	if i<4:
		owned[i]=level(i)+1
		status="%s  已升至 %d 级    ·    %s 下次施放生效"%[row[0],level(i),row[2]]
	elif i==4:
		boost=60.
		status="已喝下橘子汽水，户外步行提速 60 秒"
	else:
		cd.fill(0.)
		status="薄荷糖好清凉，技能冷却已清空"
	g.chirp(1)
	save()

func toggle():
	gear_page=false
	opened=not opened
	g.manual=opened
	g.journal_open=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if opened else Input.MOUSE_MODE_CAPTURED
	status="点击或按数字键解锁、升级    ·    每项最高 5 级，升级下次施放生效"

func card(i):
	if gear_page:return Rect2(g.ui.size.x*.5-114+(i%3)*211,g.ui.size.y*.5-230+floori(i/3.)*166,202,154)
	return Rect2(g.ui.size.x*.5-104+(i%2)*308,g.ui.size.y*.5-230+floori(i/2.)*166,296,154)
func close_box():
	return Rect2(g.ui.size.x*.5+377,g.ui.size.y*.5-313,123,44)
func page_button():
	return Rect2(g.ui.size.x*.5-90,g.ui.size.y*.5-312,219,44)
func flip():
	gear_page=not gear_page
	status="装备永久保留   ·   Alt + 数字键召唤，Q 收起" if gear_page else "选择技能或道具"
func handle(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.keycode
		if k==KEY_F8:
			unlimited=not unlimited
			save()
			status="无限金币已开启" if unlimited else "正常消费已恢复，余额 %d 金币"%coins
			if not opened:g.message(status)
			return true
		if opened:
			if k in [KEY_ESCAPE,KEY_TAB]:toggle()
			elif k==KEY_B:flip()
			elif k>=KEY_1 and k<=(KEY_9 if gear_page else KEY_6):buy(k-KEY_1)
			return true
		if g.manual or g.photomode or g.overview:return false
		if k==KEY_TAB:toggle();return true
		if k in KEYS:activate(KEYS.find(k));return true
		if move>=0 and k in [KEY_B,KEY_E,KEY_X,KEY_U,KEY_I,KEY_Z,KEY_V]:
			g.message("落地站稳后再试");return true
		if factor>1. and k in [KEY_E,KEY_B,KEY_V]:
			g.message("先按 F5 变回普通大小");return true
	if opened and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if page_button().has_point(e.position):flip()
		elif close_box().has_point(e.position):toggle()
		else:
			for i in (9 if gear_page else 6):
				if card(i).has_point(e.position):buy(i);break
	return opened

func size_change(f):
	var col=g.player.get_child(0)
	factor=f
	var body_scale=f if f<48. else 1.
	if body_scale>1.:col.shape.height=2.*body_scale
	col.shape.radius=.43*body_scale
	col.shape.height=(2. if body_scale>1. else 1.8)*body_scale
	col.position.y=col.shape.height*.5+.01
	g.naiwa.scale=Vector3.ONE*f
	giant=15. if f>1. else 0.

func room_to_grow():
	var q=PhysicsShapeQueryParameters3D.new()
	var cap=CapsuleShape3D.new()
	cap.height=HEIGHT[level(3)]
	cap.radius=cap.height*.215
	q.shape=cap
	q.transform=Transform3D(Basis.IDENTITY,g.player.position+Vector3.UP*(cap.height*.5+.05))
	q.exclude=[g.player.get_rid()]
	return g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func reset():
	route=false
	if factor>1.:size_change(1.)
	move=-1
	elapsed=0.
	bounce_scale=0.
	for r in rings:r[0].queue_free()
	rings.clear()

func pulse(i):
	var ring=MeshInstance3D.new()
	var mesh=TorusMesh.new()
	mesh.inner_radius=.87
	mesh.outer_radius=1.
	mesh.rings=48
	mesh.ring_segments=6
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(TINT[i])
	mesh.material=mat
	ring.mesh=mesh
	g.add_child(ring)
	ring.position=g.player.position+Vector3.UP*(.14+g.surface_lift(g.player.position))
	rings.append([ring,0.,factor])
	g.chirp(0)

func activate(i):
	if not owned.has(i):g.message("Tab 商店   ·   解锁"+GOODS[i][0]);return
	if i==3 and factor>1.:
		size_change(1.)
		pulse(3)
		return
	if cd[i]>0.:g.message("%s   ·   还需 %.1f 秒"%[GOODS[i][0],cd[i]]);return
	var p=g.player
	if g.indoor!="" or g.riding or g.seated or g.carried.visible or (abs(p.position.x+375)<61 and abs(p.position.z+777)<36):
		g.message("到室外空地，空手站立时使用技能");return
	if move>=0 or not p.is_on_floor():g.message("先站稳再发动技能");return
	if i==3 and not room_to_grow():g.message("空间不足，换到开阔处变大");return
	g.first_person=false
	g.naiwa.cancel()
	g.naiwa.rotation.y=g.yaw
	g.pitch=maxf(g.pitch,.19)
	g.zoom=maxf(g.zoom,5.4)
	cd[i]=GOODS[i][4]
	if i==3:
		size_change(HEIGHT[level(3)]*.5)
	else:
		move=i
		rank_now=level(i)
		elapsed=0.
		heading=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
		hops=0
		if i==0:p.velocity.y=sqrt(44.*JUMP[rank_now])+.18
		if i==2:p.velocity.y=10.5
	pulse(i)

func tick(dt):
	if g.manual or g.overview or g.photomode:return
	toast_time=maxf(0.,toast_time-dt)
	for i in 4:cd[i]=maxf(0.,cd[i]-dt)
	if boost>0. and g.indoor=="" and not g.riding and not g.seated:
		boost=maxf(0.,boost-dt)
		if boost==0.:save()
	if giant>0.:
		giant-=dt
		if giant<=.0001:
			if g.naiwa.titan:g.naiwa.end_form(g)
			else:size_change(1.)
	bounce_scale=maxf(0.,bounce_scale-dt)
	for r in rings.duplicate():
		r[1]+=dt*2.45
		var t=r[1]
		if t>=1.:
			r[0].queue_free()
			rings.erase(r)
		else:
			r[0].scale=Vector3.ONE*(.28+2.15*sqrt(t))*r[2]
			r[0].mesh.material.albedo_color.a=1.-t

func drive(axis,dt):
	if move<0:return
	elapsed+=dt
	var v=axis*(11.+rank_now) if move==0 else heading*(ROLL[rank_now]/roll_time() if move==1 else 14.+(rank_now-1)*1.5-hops*1.7)
	g.player.velocity.x=v.x
	g.player.velocity.z=v.z
	if move>0:g.naiwa.rotation.y=atan2(-heading.x,-heading.z)

func after_motion(old,dt):
	var p=g.player
	if g.indoor!="":return
	var delta=p.position-old
	var d=Vector2(delta.x,delta.z).length()
	if d>0.001 and d<=30.*dt and move<0 and p.is_on_floor():
		meters+=d
		if meters>=200.:
			meters-=200.
			reward(6)
		elif meters-saved_meters>=20.:save()
	if move<0:return
	if move==2:
		var reflected=false
		for j in p.get_slide_collision_count():
			var n=p.get_slide_collision(j).get_normal()
			if abs(n.y)<.3 and heading.dot(n)<-.08:
				n.y=0.
				heading=heading.bounce(n.normalized())
				reflected=true
				break
		if not reflected and d<.001:heading=-heading
		if p.is_on_floor() and p.velocity.y<=0.:
			hops+=1
			bounce_scale=.21
			pulse(2)
			if hops>=rank_now+2:move=-1
			else:p.velocity.y=lerpf(8.4,6.3,float(hops-1)/rank_now)
	elif move==1:
		if elapsed>=roll_time()-.00001:move=-1
	elif p.is_on_floor() and p.velocity.y<=0.:
		pulse(0)
		move=-1
	if elapsed>8.:move=-1

func coin(x,y,r):
	g.ui.draw_circle(Vector2(x,y+2),r,Color("b27527"))
	g.ui.draw_circle(Vector2(x,y),r,Color("ffce55"))
	g.ui.draw_circle(Vector2(x,y),r*.69,Color("ffd978"),false,1.6,true)
	g.ui.draw_line(Vector2(x,y-r*.42),Vector2(x,y+r*.42),Color("b77727"),r*.28,true)

func symbol(i,c):
	var tint=Color(TINT[i])
	g.ui.draw_circle(c,21,Color("102e38"))
	var paths=[
		[[-10,9],[0,-9],[10,9]],
		[[7,6],[0,11],[-9,6],[-10,-4],[-4,-10],[6,-10],[11,-3],[8,3],[1,5],[-3,1],[0,-3]],
		[[-13,-6],[-5,9],[3,-10],[9,5],[13,-3]],
		[[-9,9],[10,-10],[10,1],[10,-10],[-1,-10]],
		[[-8,-5],[8,-5],[6,11],[-6,11],[-8,-5],[1,-5],[4,-12],[9,-12]],
		[[-10,0],[-3,-7],[9,-7],[10,0],[4,7],[-9,7],[-10,0]]]
	var pts=PackedVector2Array()
	for p in paths[i]:pts.append(c+Vector2(p[0],p[1]))
	g.ui.draw_polyline(pts,tint,2.7,true)
	if i==0:g.ui.draw_line(c+Vector2(-5,10),c+Vector2(5,10),tint,2.4,true)
	if i==3:g.ui.draw_polyline(PackedVector2Array([c+Vector2(-9,-2),c+Vector2(-9,9),c+Vector2(2,9)]),tint,2.7,true)
	if i==5:g.ui.draw_line(c+Vector2(-3,7),c+Vector2(3,-7),tint,2.5,true)

func draw(w,h):
	var x=w*.5-544
	var y=h*.5-340
	var gold="ffcf70"
	var mint="91eed8"
	var dim="b4cecd"
	var mouse=g.ui.get_local_mouse_position()
	g.ui.draw_rect(Rect2(0,0,w,h),Color("061923ad"))
	g.panel(x,y+6,1088,680,"061b2177")
	g.panel(x,y,1088,680,"102d37fc")
	g.label("奶蛙小卖部",x+40,y+62,32,"fff3d2")
	g.label("稷下漫步   /   校园商店",x+242,y+58,16,dim)
	coin(x+743,y+50,13)
	g.label("无限金币" if unlimited else "%d 金币"%coins,x+766,y+58,22,gold)
	var close=close_box()
	g.panel(close.position.x,close.position.y,123,44,"365c65" if close.has_point(mouse) else "21464e")
	g.label("Tab   关闭",close.position.x+20,close.position.y+29,18)
	g.panel(x+28,y+94,386,519,"193d45")
	g.label("校园任务",x+49,y+134,23,"fff3d2")
	g.label("自动结算   %d / 6"%done.size(),x+263,y+131,16,mint)
	for i in 7:
		var yy=y+176+65*i
		var ok=done.has(i)
		g.ui.draw_line(Vector2(x+49,yy-28),Vector2(x+390,yy-28),Color("32545b"))
		g.label(TASKS[i][0]+("    ·    可重复" if i==6 else ""),x+49,yy,18,mint if ok else "fff4da")
		g.label("已完成" if ok else "+%d 金币"%TASKS[i][2],x+319,yy,16,mint if ok else gold)
		g.label(TASKS[i][1]+("    %d / 200 m"%floori(meters) if i==6 else ""),x+49,yy+24,15,dim)
		if i==6:
			g.ui.draw_rect(Rect2(x+49,yy+33,340,4),Color("33555d"))
			g.ui.draw_rect(Rect2(x+49,yy+33,340*meters/200.,4),Color(mint))
	var btn=page_button()
	g.panel(btn.position.x,btn.position.y,219,44,"ffcf70")
	g.label("B    返回技能" if gear_page else "B    武器与载具",btn.position.x+40,btn.position.y+29,19,"123843")
	if gear_page:
		for i in 9:
			var a=card(i)
			var pt=a.position
			var item=g.festival.ITEMS[i]
			var col=g.festival.COLORS[i]
			g.panel(pt.x,pt.y,202,154,"34606d" if a.has_point(mouse) else "1d414a")
			g.label("ALT  /  0"+str(i+1),pt.x+15,pt.y+27,15,col)
			g.label(item[0],pt.x+15,pt.y+60,22,"fff8ea")
			g.label(["快速连发","五色散射","Shift 加速","空格升 · Ctrl 降","吸取并抛出物件","空格喷射 · 可配枪","命中消除 · F7 恢复","糖果高速连射","按住右键开镜"][i],pt.x+15,pt.y+91,15,dim)
			g.label("已拥有" if level(i+6) else "%d    购买    %d 金币"%[i+1,item[3]],pt.x+15,pt.y+132,17,gold)
		g.label(status if disk_ok else "存档不可用",x+44,y+650,17,gold)
		return
	for i in 6:
		var a=card(i)
		var xx=a.position.x
		var yy=a.position.y
		var over=a.has_point(mouse)
		var row=GOODS[i]
		var ok=level(i)==CAP
		var cost=price(i)
		if over:g.panel(xx-2,yy-2,300,158,TINT[i])
		g.panel(xx,yy,296,154,"2b5259" if over else "1d414a")
		symbol(i,Vector2(xx+39,yy+37))
		g.label(row[0],xx+68,yy+44,20,"fffaeb")
		g.label(row[2],xx+239,yy+43,17,TINT[i])
		if i<4:
			g.label("%d/5"%level(i),xx+168,yy+43,16,TINT[i])
			for p in CAP:g.ui.draw_rect(Rect2(xx+167+10*p,yy+50,8,3),Color(TINT[i] if p<level(i) else "547079"))
		g.label(detail(i),xx+19,yy+82,16,dim)
		if not ok:
			coin(xx+31,yy+121,10)
			g.label(str(cost),xx+50,yy+128,19,gold)
		else:g.label("MAX",xx+20,yy+128,18,gold)
		var caption="已满级" if ok else ("生效中" if i==4 and boost>0 else "%d    %s"%[i+1,("升级" if level(i)>0 else "解锁") if i<4 else "购买"])
		g.panel(xx+159,yy+102,119,38,"295961" if ok or (not unlimited and coins<cost) else TINT[i])
		g.label(caption,xx+187,yy+128,17,mint if ok or (not unlimited and coins<cost) else "103038")
	g.label(status if disk_ok else "存档不可用，本次进度仅在当前游戏中有效",x+44,y+650,17,gold)
	g.label("室外使用技能    /    X   捧腹大笑",x+805,y+650,16,dim)

func bar(w,h):
	g.panel(25,120,279,47,"102a35e8")
	coin(52,143,10)
	g.label("无限" if unlimited else str(coins),71,151,20,"ffda82")
	g.label("Tab   任务与商店",151,150,17,"d2eee5")
	if toast_time>0. or not disk_ok:
		g.panel(25,176,279,44,"165450ef")
		g.label(toast if disk_ok else "存档不可用，请检查写入权限",43,205,17,"ffdd8c")
	elif g.guardian.active and g.indoor=="":
		g.panel(25,176,279,44,"392933ed")
		g.label("Z   正面展示     F7   修复校园",43,205,16,"ffddba")
	elif not done.has(0) and g.indoor=="":
		g.panel(25,176,279,44,"102a35cf")
		g.label("X   捧腹大笑一次    +40 金币",43,205,17,"ffdd8c")
	if boost>0.:
		g.panel(w-248,103,222,42,"102a35e8")
		g.label("橘子汽水    %d 秒"%ceili(boost),w-223,131,17,"ffda82")
	if g.guardian.active or owned.is_empty() or g.indoor!="":return
	var x=w-25-154*(level_count())
	for i in 4:
		if not owned.has(i):continue
		var active=i==3 and factor>1.
		var line="还原 %d s"%ceili(giant) if active else ("%.1f 秒"%cd[i] if cd[i]>0. else ["蛙跳","翻滚","弹射","变大"][i]+" "+str(level(i))+"级")
		g.panel(x,h-74,145,49,"102a35ec")
		g.label(GOODS[i][2],x+15,h-43,18,TINT[i])
		g.label(line,x+54,h-43,17,"ffffff")
		if cd[i]>0. and not active:g.ui.draw_rect(Rect2(x+12,h-31,121*(1.-cd[i]/GOODS[i][4]),3),Color(TINT[i]))
		x+=154

func level_count():
	var n=0
	for i in 4:
		if owned.has(i):n+=1
	return n

