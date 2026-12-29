extends RefCounted
# Single UI space for hit testing and drawing, including ultrawide windows.
const PORTRAITS=[preload("res://art/frog.webp"),preload("res://art/hero.webp"),preload("res://art/atri.webp")]
const TIMES=[preload("res://art/time0.webp"),preload("res://art/time1.webp"),preload("res://art/time2.webp"),preload("res://art/time3.webp")]
const TABS=["角色选择","环境与时间","画面与操作","按键指南"]
const FG="f4f9f7"
const SOFT="aac1c6"
const MINT="85ecd0"
const GOLD="ffda8b"
const INK="0c242e"
const GLASS="0c222eee"
const LINE="38535d"
const SIZE=Vector2(1136,704)
var g
var ui
var opened=false
var page=0
var folded=false
var speed_fx=2
var sensitivity=1
var hits={}
var path=""
var disk_ok=true
var preferred_role=2

func setup(game):
	g=game
	ui=g.ui
	if g.record_path=="":return
	path=g.record_path.get_base_dir()+"/Interface.cfg"
	if not FileAccess.file_exists(path):return
	var cfg=ConfigFile.new()
	disk_ok=cfg.load(path)==OK
	if not disk_ok:return
	preferred_role=clampi(int(cfg.get_value("view","role",2)),0,g.ROLE_NAMES.size()-1)
	folded=cfg.get_value("view","compact",false)==true
	speed_fx=clampi(int(cfg.get_value("view","speed",2)),0,2)
	sensitivity=clampi(int(cfg.get_value("view","mouse",1)),0,2)
	if cfg.get_value("view","low",false)==true and not g.reduced:g.low_detail()
	if cfg.get_value("view","mute",false)==true:
		g.muted=true
		g.sound_update()

func save():
	if path=="" or not disk_ok:return
	var cfg=ConfigFile.new()
	var settings={"compact":folded,"speed":speed_fx,"mouse":sensitivity,"low":g.reduced,"mute":g.muted,"role":g.role}
	for key in settings:cfg.set_value("view",key,settings[key])
	disk_ok=cfg.save(path)==OK

func toggle():
	opened=not opened
	g.manual=opened
	g.journal_open=false
	g.guardian.reset_fx()
	g.guardian.strike=-1.
	g.festival.safe=true
	g.naiwa.animator.active=not opened and g.role==g.Role.FROG
	g.naiwa.laugh_voice.stream_paused=opened
	g.naiwa.roar.stream_paused=opened or g.overview
	g.naiwa.strike.stream_paused=opened or g.overview
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if opened or g.overview else Input.MOUSE_MODE_CAPTURED
	hits.clear()
	ui.queue_redraw()
	if not opened:save()

func fold():
	folded=not folded
	save()
	ui.queue_redraw()

func handle(e):
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	if opened:
		if key in [KEY_ESCAPE,KEY_F1]:toggle()
		elif key>=KEY_1 and key<=KEY_4:page=key-KEY_1
		elif key in [KEY_UP,KEY_DOWN,KEY_TAB]:page=posmod(page+(-1 if key==KEY_UP or e.shift_pressed else 1),4)
		elif key==KEY_F6:fold()
		elif key==KEY_F11:g.fullscreen()
		elif click:
			for id in hits:
				if hits[id].has_point(e.position):
					apply(id)
					break
		if key!=0 or click:hits.clear()
		ui.queue_redraw()
		return true
	if g.photomode or g.shop.opened:return false
	if key==KEY_F1:
		toggle()
		return true
	if g.manual or g.overview:return false
	if key==KEY_F6:
		fold()
		return true
	if click and not g.clean and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		if fold_box().has_point(e.position):
			fold()
			return true
		if Rect2(24,24,236,70 if not folded else 50).has_point(e.position):
			page=0
			toggle()
			return true
		if not folded and not g.naiwa.titan and Rect2(24,101,296,48).has_point(e.position):
			g.shop.toggle()
			return true
		if Rect2(ui.size.x-248,24,222,70).has_point(e.position):
			page=1
			toggle()
			return true
		if not g.naiwa.titan and Rect2(24,ui.size.y-74,114,49).has_point(e.position):
			toggle()
			return true
	return false

func apply(id):
	if id=="close":toggle()
	elif id.begins_with("tab"):page=int(id.right(1))
	elif id.begins_with("role"):
		g.select_role(int(id.right(1)))
		toggle()
	elif id.begins_with("hour"):
		g.realtime=false
		g.time_id=int(id.right(1))
		g.light_hour=g.TIMES[g.time_id]
		g.set_light()
	elif id.begins_with("weather"):g.change_weather(int(id.right(1)))
	elif id.begins_with("season"):g.set_season(int(id.right(1)))
	elif id=="auto":g.realtime=not g.realtime
	elif id in ["prev","next"]:
		g.realtime=false
		g.light_hour=posmod(roundi(g.light_hour*60.)+(30 if id=="next" else -30),1440)/60.
		g.set_light()
	elif id=="quality":g.low_detail()
	elif id=="screen":g.fullscreen()
	elif id=="sound":
		g.muted=not g.muted
		g.sound_update()
	elif id=="fold":fold()
	elif id.begins_with("fx"):speed_fx=int(id.right(1))
	elif id.begins_with("mouse"):sensitivity=int(id.right(1))

func origin():return ((ui.size-SIZE)*.5).floor()
func box(x,y,w,h,col,r=12,border="",thick=1):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(col)
	style.set_corner_radius_all(r)
	if border!="":
		style.border_color=Color(border)
		style.set_border_width_all(thick)
	ui.draw_style_box(style,Rect2(x,y,w,h))

func hit(id,x,y,w,h):
	var area=Rect2(origin()+Vector2(x,y),Vector2(w,h))
	hits[id]=area
	return area.has_point(ui.get_local_mouse_position())

func text(s,x,y,sz=18,col=FG):
	g.label(s,x,y,sz,col)
func mid(s,x,y,sz=18,col=FG):
	text(s,roundf(x-g.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5),y,sz,col)
func line(a,b,col=LINE,t=1.):
	ui.draw_line(a,b,Color(col),t,true)
func arc(p,r,a,b,col,t=2.):
	ui.draw_arc(p,r,a,b,32,Color(col),t,true)
func tick(p,col):
	line(p+Vector2(-6,0),p+Vector2(-1,5),col,2.5)
	line(p+Vector2(-1,5),p+Vector2(7,-5),col,2.5)
func icon(i,x,y,col):
	var p=Vector2(x,y)
	match i:
		0:
			arc(p+Vector2.UP*5,5,0,TAU,col)
			arc(p+Vector2.DOWN*11,9,PI,TAU,col)
		1:
			arc(p,5.5,0,TAU,col)
			for j in 8:
				var dir=Vector2.from_angle(j*PI/4)
				line(p+dir*8.5,p+dir*12.5,col,1.8)
		2:
			for j in 3:
				var q=p+Vector2(0,8*j-8)
				var pad=Vector2.RIGHT*(4 if j!=1 else -4)
				line(q-Vector2(11,0),q+pad-Vector2(3,0),col,1.8)
				line(q+pad+Vector2(3,0),q+Vector2(11,0),col,1.8)
				arc(q+pad,3,0,TAU,col,1.6)
		3:
			box(x-13,y-9,26,18,"00000000",4,col,2)
			for j in 3:line(p+Vector2(j*6-7,-3),p+Vector2(j*6-5,-3),col,2)
			line(p+Vector2(-7,3),p+Vector2(7,3),col,2)
		4:
			arc(p+Vector2(0,5),10,PI,TAU,col)
			line(p+Vector2(-10,5),p+Vector2(10,5),col,2)
			line(p+Vector2(0,5),p+Vector2(0,12),col,2)
			for j in 3:line(p+Vector2(j*7-6,-11),p+Vector2(j*7-7,-8),col,1.5)
		5:
			for j in 6:
				var dir=Vector2.from_angle(j*PI/3.)
				line(p,p+dir*12,col,1.8)
				for side in [-1,1]:line(p+dir*7,p+dir*9+dir.orthogonal()*side*3,col,1.6)

func menu():
	hits.clear()
	ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("03131ec0"))
	ui.draw_set_transform(origin())
	box(0,9,1136,704,"03121c66",24)
	box(0,0,1136,704,"102833",24,LINE)
	box(1,1,242,702,"0b202b",23)
	ui.draw_rect(Rect2(220,1,23,702),Color("0b202b"))
	line(Vector2(243,1),Vector2(243,703),"28404b")
	# Sunrise above the lake
	arc(Vector2(52,58),15,PI,TAU,GOLD,3)
	for i in 3:line(Vector2(32+i*5,59+i*6),Vector2(72-i*5,59+i*6),MINT,2.5)
	text("稷下漫步",87,65,28)
	text("西校区    /    游戏设置",32,106,16,SOFT)
	for i in 4:
		var y=148+70*i
		var over=hit("tab"+str(i),18,y,206,56)
		if i==page or over:box(18,y,206,56,"1e524f" if i==page else "1a3540")
		var color=MINT if i==page else FG if over else SOFT
		icon(i,48,y+28,color)
		text(TABS[i],74,y+35,19,color)
		mid(str(i+1),200,y+34,14,color)
	# Fine line campus silhouette
	for wing in [-1,1]:
		for j in 7:
			var x=121+wing*(17+14*j)
			var rise=13.*pow(j/6.,2.)
			line(Vector2(x,568-rise),Vector2(x,613-rise),"2a545c",1.5)
			if j==6:continue
			for r in 5:line(Vector2(x,568+11*r-rise),Vector2(x+14*wing,568+11*r-13.*pow((j+1)/6.,2.)),"28525b",1.4)
	arc(Vector2(121,557),32,PI,TAU,"907e52",1.6)
	for j in 4:line(Vector2(103+j*12,555),Vector2(103+j*12,613),"437373",2)
	line(Vector2(96,555),Vector2(146,555),"71aca0",2)
	text("SDUT   /   V2.1",32,666,16,SOFT)
	text(TABS[page],281,65,32)
	var close=hit("close",970,30,128,48)
	box(970,30,128,48,"315663" if close else "213e49")
	mid("Esc   返回",1034,61,17)
	match page:
		0:roles()
		1:environment()
		2:display_options()
		3:guide()
	line(Vector2(281,628),Vector2(1098,628))
	text("按 1 – 4 切换页面     ·     F1 继续游戏",281,671,16,SOFT)
	if not disk_ok:text("偏好仅本次有效",943,671,16,GOLD)
	else:
		icon([1,4,5][g.climate],990,664,MINT)
		text(g.clock_text(),1017,671,19,FG)
	ui.draw_set_transform(Vector2.ZERO)

func roles():
	text("按 ~ 或 Ctrl + Tab 快速换人。切换时会收起装备并结束当前技能。",282,105,17,SOFT)
	for i in PORTRAITS.size():
		var x=281+i*278
		var chosen=g.role==i
		var over=hit("role"+str(i),x,135,261,464)
		var accent=[GOLD,"a9cfff","ffc8b6"][i]
		box(x,135,261,464,"23434d" if over else "193641",17,MINT if chosen else accent if over else LINE,2 if chosen or over else 1)
		var tex=PORTRAITS[i]
		var ww=tex.get_height()*244./285.
		var crop=Rect2((tex.get_width()-ww)*.5,0,ww,tex.get_height())
		ui.draw_texture_rect_region(tex,Rect2(x+9,145,244,285),crop)
		box(x+18,155,39,25,"0a202bcd",8)
		mid("0"+str(i+1),x+37,173,14,FG)
		if chosen:
			ui.draw_circle(Vector2(x+225,171),15,Color(MINT),true,-1,true)
			tick(Vector2(x+225,171),INK)
		text(g.ROLE_NAMES[i],x+18,473,25)
		text(["超级变身  ·  拳脚连击","高速飞行  ·  镭射眼","挥手  ·  鞠躬  ·  转圈"][i],x+18,508,16,accent)
		box(x+16,534,229,46,MINT if chosen else accent if over else "30515d",10)
		mid("正在使用" if chosen else "切换为"+g.ROLE_NAMES[i],x+130,564,18,INK if chosen or over else FG)
func toggle_button(id,x,y,on,yes="开启",no="关闭"):
	var over=hit(id,x,y,124,42)
	box(x,y,124,42,"20514e" if on else "294550",10,MINT if over else "")
	text(yes if on else no,x+14,y+28,17,MINT if on else SOFT)
	box(x+70,y+10,41,22,MINT if on else "5d7883",11)
	ui.draw_circle(Vector2(x+(100 if on else 81),y+21),8,Color(INK if on else FG),true,-1,true)

func environment():
	text("逸夫图书馆  ·  晴天光线预览",282,106,17,SOFT)
	for i in 4:
		var x=281+207*i
		var on=absf(g.light_hour-g.TIMES[i])<.0084
		var over=hit("hour"+str(i),x,127,196,181)
		box(x,127,196,181,"20514f" if on else "274853" if over else "193641",13,MINT if on or over else LINE,2 if on else 1)
		ui.draw_texture_rect(TIMES[i],Rect2(x+7,134,182,124),false)
		text(["晨光","白天","落日","夜色"][i],x+16,289,18,MINT if on else FG)
		text(["06:30","10:00","17:18","20:36"][i],x+113,289,17,MINT if on else SOFT)
	box(281,327,817,74,"193641")
	text("当前时间",302,371,18)
	for i in 2:
		var x=410+i*158
		var over=hit(["prev","next"][i],x,343,44,42)
		box(x,343,44,42,"3a5c66" if over else "284954",9)
		mid(["−","+"][i],x+22,372,24,MINT)
	mid(g.clock_text(),511,373,24)
	text("每次 30 分钟",636,370,15,SOFT)
	text("自动昼夜",852,371,18)
	toggle_button("auto",954,343,g.realtime)
	text("天气",300,455,19)
	for i in 3:
		var x=387+i*241
		var over=hit("weather"+str(i),x,417,229,60)
		var on=g.climate==i
		box(x,417,229,60,"20514f" if on else "274853" if over else "193641",12,MINT if on or over else LINE)
		icon([1,4,5][i],x+33,447,[GOLD,"9ed1ff","d5ecff"][i])
		text(["晴天","小雨","飘雪"][i],x+62,455,19)
		if on:tick(Vector2(x+199,447),MINT)
	text("季节",300,539,19)
	for i in 4:
		var x=387+i*181
		var over=hit("season"+str(i),x,492,168,78)
		var on=g.season==i
		box(x,492,168,78,"20514f" if on else "274853" if over else "193641",12,MINT if on or over else LINE)
		var tint=["ffb9c7","9aca77","f2b254","b9d6ed"][i]
		var p=Vector2(x+31,531)
		if i==0:
			for j in 5:ui.draw_circle(p+Vector2.from_angle(j*TAU/5.)*7.,5.5,Color(tint),true,-1,true)
			ui.draw_circle(p,3.,Color(GOLD),true,-1,true)
		elif i==3:icon(5,p.x,p.y,tint)
		else:
			ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-9,9),p+Vector2(-10,-1),p+Vector2(-5,-8),p+Vector2(11,-12),p+Vector2(9,1),p+Vector2(2,8)]),Color(tint))
			line(p+Vector2(-13,13),p+Vector2(5,-5),tint,1.7)
			line(p+Vector2(-7,7),p+Vector2(5,-5),"20514f",1.5)
		text(["春花","夏荫","金秋","冬林"][i],x+58,538,19,MINT if on else FG)
		if on:tick(Vector2(x+141,531),MINT)
	text("天气和季节可自由搭配。开启自动昼夜后，校园里的一天约为 10 分钟。",282,606,16,SOFT)

func display_options():
	text("画质、声音、状态栏、光效和灵敏度保存在本机。",282,105,17,SOFT)
	for i in 6:
		var y=131+81*i
		box(281,y,817,70,"193641")
		text(["画面质量","全屏显示","游戏声音","收起状态栏","冲刺光效","视角灵敏度"][i],303,y+42,19)
		text(["流畅模式可降低渲染负担","也可按 F11 切换","环境与角色音效","保留地点、准星和关键计时","极限模式的屏幕边缘光线","控制环顾与瞄准速度"][i],456,y+41,16,SOFT)
		match i:
			0:toggle_button("quality",954,y+14,not g.reduced,"精细","流畅")
			1:toggle_button("screen",954,y+14,DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN)
			2:toggle_button("sound",954,y+14,not g.muted)
			3:toggle_button("fold",954,y+14,folded)
			_:
				for j in 3:
					var x=804+j*93
					var over=hit(("fx" if i==4 else "mouse")+str(j),x,y+14,87,42)
					var on=(speed_fx if i==4 else sensitivity)==j
					box(x,y+14,87,42,MINT if on else "355864" if over else "284550",9)
					mid([["关闭","柔和","增强"],["低","标准","高"]][i-4][j],x+43,y+41,17,INK if on else FG)

func guide():
	text("按 Esc 释放鼠标，点击左上角切换角色，点击右上角调整环境。",282,105,17,SOFT)
	var groups=[
		[["WASD","移动"],["Shift","加速"],["空格","跳跃 / 上升"],["Ctrl","飞行下降"],["V","切换视角"],["滚轮","缩放镜头"],["B","骑车 / 下车"],["E","互动 / 开箱"],["Q","离开 / 收起"],["R","回到附近地标"]],
		[["~","快速换人"],["退格","终极技能 / 取消"],["左键","拳脚 / 镭射"],["右键","重拳 / 瞄准"],["X","大笑 / 飞行"],["Q","飞行俯冲"],["Z","正面展示"],["F2–5","奶蛙技能"],["F9 / 10","装备炮类"],["F7","恢复校园"]],
		[["Tab","商店 · B 翻页"],["M","地图与传送"],["N","步行路线"],["L","旅行手帐"],["G","切换天气"],["T / Y","时段 / 昼夜"],["F6","折叠状态栏"],["H","隐藏界面"],["P","拍照模式"],["F12","保存截图"]]]
	if g.role==g.Role.ATRI:
		groups[1]=[["~","快速换人"],["U","挥手"],["I","鞠躬"],["X","转圈"],["Z","正面展示"],["P","定格动作拍照"],["X","拍照时隐藏人物"],["Alt+1–9","已购装备"],["F9 / 10","装备炮类"],["F7","恢复校园"]]
	for j in 3:
		var x=281+276*j
		box(x,135,265,467,"193641")
		text(["移动与互动","角色与技能","校园与界面"][j],x+18,177,20,MINT)
		for i in 10:
			var y=198+i*39
			box(x+16,y,73,30,"2b4a55",7)
			mid(groups[j][i][0],x+52,y+21,15,GOLD)
			text(groups[j][i][1],x+100,y+21,16)

func fold_box():return Rect2(265,31,48,folded_height())
func folded_height():return 36 if folded else 54
func status(w,h):
	var u=g.guardian
	var f=g.festival
	var s=g.shop
	var title=g.indoor if g.indoor!="" else g.district()
	var short=folded or g.naiwa.titan
	var tall=50 if folded else 70
	var pointer=ui.get_local_mouse_position() if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED else Vector2(-1,-1)
	var name_color=[MINT,"ffc9a1","ffcec2"][g.role]
	box(24,24,296,tall,"214751" if Rect2(24,24,236,tall).has_point(pointer) else GLASS,14)
	if not folded:
		ui.draw_circle(Vector2(46,45),4,Color(name_color),true,-1,true)
		text(g.ROLE_NAMES[g.role]+"    /    SDUT",58,50,14,name_color)
	text(title,41,57 if folded else 80,mini(22,int(212./maxi(1,title.length()))))
	var y=31+folded_height()*.5
	box(265,31,48,folded_height(),"365760" if fold_box().has_point(pointer) else "233f49",10)
	mid("F6",289,y+13,13,SOFT)
	var dir=1 if folded else -1
	for dx in [-7,7]:line(Vector2(289+dx,y-7-dir*3),Vector2(289,y-7+dir*3),MINT,2.)
	if not short:
		box(24,101,296,48,"214751" if Rect2(24,101,296,48).has_point(pointer) else GLASS)
		s.coin(48,125,9)
		text("无限" if s.unlimited else str(s.coins),66,132,18,GOLD)
		text("Tab   任务与商店",170,131,16)
		if g.indoor=="":
			box(24,156,296,77 if f.gear>=0 else 44,GLASS)
			text(f.supply_text(),42,185,17,GOLD)
			if f.gear>=0:text(f.ITEMS[f.gear][0]+"    Q 收起",42,219,17,MINT)
		if s.toast_time>0. or not s.disk_ok:
			var ty=245 if f.gear>=0 else 210
			box(24,ty,296,42,"17514eec")
			text(s.toast if s.disk_ok else "存档写入失败",40,ty+27,15,GOLD)
	box(w-248,24,222,70,"214751" if Rect2(w-248,24,222,70).has_point(pointer) else GLASS,14)
	var c=Vector2(w-209,59)
	arc(c,23,0,TAU,"476472",1.5)
	var n=Vector2(sin(g.yaw),-cos(g.yaw))
	var side=n.orthogonal()*6
	ui.draw_colored_polygon(PackedVector2Array([c+n*14,c+side-n*6,c-n*3,c-side-n*6]),Color(MINT))
	mid("N",c.x+n.x*19,c.y+n.y*19+4,11)
	text(g.clock_text(),w-169,67,23)
	icon([1,4,5][g.climate],w-58,59,GOLD)
	if g.naiwa.titan:return
	box(24,h-74,114 if folded else 597,49,"214751" if Rect2(24,h-74,114,49).has_point(pointer) else GLASS,12)
	g.pill_text(35,h-65,"F1","设置")
	if folded:return
	var actions=[["M","地图"],["N","路线"],["B","骑行"],["P","拍照"],["L","手帐"]]
	if u.flying:actions=[["空格","升"],["Ctrl","降"],["Shift","加速"],["Q","俯冲"],["V","视角"]]
	elif g.indoor!="":actions=[["V","视角"],["E","互动"],["Q","离开"],["P","拍照"],["L","手帐"]]
	for i in actions.size():g.pill_text(138+i*97,h-65,actions[i][0],actions[i][1])
	if g.indoor!="" or g.action_text!="" or g.riding or g.seated:return
	if f.gear>=0 and f.gear!=10:
		var hint=["左键连发  ·  击破气球","左键散射  ·  击破气球","Shift  加速","空格上升  ·  Ctrl 下降","左键吸取  ·  再按抛出","","左键消除  ·  F7 还原","按住左键高速连发","右键开镜  ·  左键射击","左键发射  ·  F7 修复","左键连发  ·  右键齐射"][f.gear]
		box(24,h-122,296,41,GLASS)
		text(hint,40,h-95,16,MINT)
	elif g.role==g.Role.ATRI and f.gear<0:
		box(24,h-122,296,41,GLASS)
		text("U 挥手    I 鞠躬    X 转圈    Z 正面",40,h-95,16,"ffcec2")
	elif g.role==g.Role.FROG and f.gear<0:
		box(24,h-122,296,41,GLASS)
		text("退格键  超级奶蛙      左键  "+("踢腿" if g.naiwa.kick_next else "挥拳"),40,h-95,16,GOLD)
