extends Node3D
# Runtime pose controller for the user's Blender sculpt. The parent stays upright,
# even while the visible body banks or pitches around the hips.
var g
var active=false
var flying=false
var diving=false
var boost=false
var front=false
var firing=false
var strike=-1.
var strike_cd=0.
var blast_cd=0.
var wave_cd=0.
const BOOST_SPEED=110.
const SPRINT_SPEED=15.5
const OVERDRIVE_TIME=60.
const OVERDRIVE_FLIGHT=275.
const OVERDRIVE_GROUND=46.5
var overdrive=0.
const HEAT_RANGE=450.
const HEAT_PERIOD=.08
var sweep=KinematicCollision3D.new()
var lift=0.
var time=0.
var step=0.
var gait=0.
var lean=0.
var bank=0.
var facing=0.
var glove=MeshInstance3D.new()
var model
var rig
var joint={}
var eyes=[]
var lines=[]
var flare
var glow
var rings=[]
var sounds=[]
var dot=Vector3.ZERO
var blocked=false
var ring_index=0
var travel=0.
var dry_spot=Vector3.ZERO
var dry_valid=false
var wake=preload("res://wake.gd").new()
var ground_cd=0.
const SCENE=preload("res://art/Guardian.glb")

func setup(game):
	g=game
	glove.mesh=preload("res://art/Glove.res")
	glove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glove.visible=false
	g.cam.add_child(glove)
	model=SCENE.instantiate()
	add_child(model)
	# Tint only the supplied model's skin surface. Keep baked shading and eyes.
	for part in model.find_children("*","MeshInstance3D"):
		for i in part.mesh.get_surface_count():
			var source=part.mesh.surface_get_material(i)
			if source and source.resource_name=="Skin":
				var skin=source.duplicate()
				skin.albedo_color=Color("ffdfd1")
				skin.metallic=0.
				skin.roughness=.71
				skin.metallic_specular=.28
				skin.emission_enabled=true
				skin.emission=Color("36180f")
				skin.emission_energy_multiplier=.65
				part.set_surface_override_material(i,skin)
	rig=model.find_children("*","Skeleton3D")[0]
	for i in rig.get_bone_count():joint[rig.get_bone_name(i)]=i
	visible=false
	for i in 2:
		eyes.append(light_mesh(SphereMesh.new(),Color(12.,.08,.018)))
		lines.append(light_mesh(BoxMesh.new(),Color(15.,1.25,.5)))
		lines.append(light_mesh(BoxMesh.new(),Color(3.4,.01,.006,.31)))
	flare=light_mesh(SphereMesh.new(),Color(10.,1.25,.14))
	glow=OmniLight3D.new()
	glow.light_color=Color("ff2811")
	glow.omni_range=4.8
	glow.visible=false
	g.add_child(glow)
	for i in 5:
		var torus=TorusMesh.new()
		torus.outer_radius=1.
		torus.inner_radius=.957
		torus.ring_segments=6
		torus.rings=56
		rings.append([light_mesh(torus,Color(.9,1.6,2.,.5)),1.,0.])
	for i in 3:sounds.append(make_audio(i))

func light_mesh(mesh,col):
	var m=MeshInstance3D.new()
	m.mesh=mesh
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=col
	if col.a<1.:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible=false
	g.add_child(m)
	return m

func make_audio(id):
	var player=AudioStreamPlayer.new()
	var s=AudioStreamWAV.new()
	var data=PackedByteArray()
	var rng=RandomNumberGenerator.new()
	rng.seed=591+id
	data.resize(44100)
	var low=0.
	for i in 22050:
		var t=i/22050.
		var noise=rng.randf_range(-1.,1.)
		low=lerpf(low,noise,.067)
		var sample_value=low*1.3+noise*.05
		if id==0:sample_value=.23*sin(TAU*92*t)+.1*sin(TAU*184*t)+.14*sin(TAU*362*t+2*sin(TAU*24*t))+.05*noise
		if id==2:sample_value=(low*1.65+.52*sin(TAU*(41*t+2.1*(1.-exp(-43*t)))))*exp(-7.*t)
		data.encode_s16(2*i,int(clampf(sample_value,-1.,1.)*28000.))
	s.format=AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate=22050
	s.data=data
	if id<2:
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_end=22050
	player.stream=s
	player.volume_db=-10.
	add_child(player)
	return player

func pulse(at,axis,size):
	var row=rings[ring_index]
	ring_index=(ring_index+1)%rings.size()
	row[1]=0.
	row[2]=size
	var n=row[0]
	n.transform=Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())),at)
	n.scale=Vector3.ONE*.21
	n.visible=true
	if not g.muted and not g.qa and size>3.:sounds[2].play()

func reset_fx():
	wake.clear()
	ground_cd=0.
	firing=false
	glove.visible=false
	for m in lines+eyes+[flare,glow]:m.visible=false
	for s in sounds:s.stop()
	for row in rings:
		row[0].visible=false
		row[1]=1.

func sprint_speed():
	return OVERDRIVE_GROUND if overdrive>0. else SPRINT_SPEED

func end_overdrive():
	if overdrive<=0.:return
	overdrive=0.
	if flying:g.player.velocity=g.player.velocity.limit_length(BOOST_SPEED if boost else 29.)
	g.message("极限模式结束")

func reset_motion():
	overdrive=0.
	reset_fx()
	flying=false
	diving=false
	boost=false
	front=false
	strike=-1.
	lift=0.
	lean=0.
	bank=0.
	gait=0.
	blast_cd=0.
	strike_cd=0.
	wave_cd=0.
	travel=0.

func remember_ground():
	var p=g.player
	if p.is_on_floor() and not g.wet(p.position) and g.indoor=="" and not g.riding and not g.seated:
		dry_spot=p.position
		dry_valid=true

func change():
	remember_ground()
	if g.riding:g.mount(false)
	if g.seated:g.stand()
	g.naiwa.end_form(g)
	g.naiwa.cancel()
	g.naiwa.reset_attack()
	for limb in g.naiwa.view_limbs:limb.visible=false
	g.festival.clear()
	g.shop.reset()
	reset_motion()
	g.player.velocity=Vector3.ZERO
	g.carried.visible=false
	g.tray_time=0.
	active=not active
	if not active and g.wet(g.player.position):
		g.player.position=dry_spot+Vector3.UP*.14 if dry_valid else g.SPAWNS[9]+Vector3.UP*.35
	facing=g.yaw
	g.naiwa.rotation.y=g.yaw
	g.naiwa.position=Vector3.ZERO
	front=active and not g.first_person and g.indoor=="" and g.player.is_on_floor()
	if front:facing+=PI
	g.first_view_visible(not g.first_person)
	if g.indoor=="":
		g.cam.fov=66.
		g.zoom=3.42 if active else 4.46
		g.pitch=.08
	g.message("祖国人    ·    退格键 极限模式    X 飞行    左键 镭射" if active else "奶蛙    ·    退格键 超级奶蛙    左键 拳脚")

func available():
	return g.indoor=="" and not g.seated and not g.riding and not g.carried.visible and g.festival.gear<0

func handle(e):
	if e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:firing=false
	if g.manual or g.photomode or g.overview:return false
	var k=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	if k==96 or (k==KEY_TAB and e.ctrl_pressed) or (k!=0 and e.physical_keycode==96):
		change()
		return true
	if not active:return false
	if k in [KEY_F7,KEY_ESCAPE,KEY_M,KEY_TAB,KEY_L,KEY_F1,KEY_P,KEY_V]:
		reset_fx()
		strike=-1.
		if k==KEY_V:front=false
		return false
	if k==KEY_BACKSPACE:
		if overdrive>0.:
			end_overdrive()
		elif not available() or g.shop.opened:
			g.message("在室外空手时开启极限模式")
		else:
			overdrive=OVERDRIVE_TIME
			front=false
			g.guiding=false
			pulse(g.player.position+Vector3.UP,Vector3.UP,5.5)
			g.message("极限模式    ·    Shift 冲刺    左键 强化镭射")
		return true
	if k in [KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_U,KEY_I]:
		g.message("奶蛙专属动作    ·    按 ~ 切换角色")
		return true
	if k==KEY_X:
		if g.indoor!="" or g.seated or g.carried.visible:
			g.message("在室外空手站立时起飞")
			return true
		if g.riding:g.mount(false)
		remember_ground()
		g.festival.clear()
		g.guiding=false
		front=false
		if flying:
			if g.wet(g.player.position):
				diving=false
				g.player.velocity=Vector3.ZERO
				g.message("水面上方保持悬停    ·    飞到岸上再降落")
				return true
			flying=false
			boost=false
			diving=false
			lift=0.
			g.player.velocity*=.24
			g.message("结束飞行    ·    X 再次悬停")
		else:
			flying=true
			lift=.32 if g.player.is_on_floor() or g.player.position.y<.65 else 0.
			g.player.velocity=Vector3.UP*lift*32.
			pulse(g.player.position+Vector3.UP*.24,Vector3.UP,4.4)
			g.message("空格 上升    Ctrl 下降    Shift 加速    Q 俯冲")
		return true
	if k==KEY_Z:
		if not available():return true
		front=not front
		if not front:facing=g.yaw
		g.first_person=false
		g.first_view_visible(true)
		return true
	if flying and k==KEY_Q:
		diving=not diving
		lift=0.
		front=false
		firing=false
		return true
	if flying and (k in [KEY_B,KEY_E,KEY_N,KEY_F9,KEY_F10] or (k>=KEY_1 and k<=KEY_9 and e.alt_pressed)):
		g.message("飞行中    ·    X 结束飞行后使用")
		return true
	if not available():return false
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if e.button_index==MOUSE_BUTTON_LEFT:
			front=false
			firing=not diving
			return true
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if strike_cd<=0. and not diving:
				front=false
				strike=0.
				strike_cd=.72
			return true
	return false

func clear_sprint_path(motion):
	# Sweep the full player capsule before slide response can remove forward speed.
	# Re-test once for a second overlapping facade. Solid terrain still blocks us.
	var p=g.player
	var dir=motion.normalized()
	var origin=p.global_transform
	var chest=p.position+Vector3.UP
	g.festival.timber.swipe(g.festival,chest,chest+motion+dir*.32,.52)
	# Keep the foot of the sweep clear of floor contact at walking height.
	if not flying:origin.origin.y+=.2
	for i in (4 if overdrive>0. else 2):
		# Start just behind contact so pressing Shift against a wall registers too.
		if not p.test_move(origin.translated(-dir*.08),motion+dir*.08,sweep):break
		var point=sweep.get_position()
		var normal=sweep.get_normal()
		if normal.y>.68 and (not flying or point.y<.30):
			if flying and motion.y<0. and i==0:
				motion.y=0.
				origin.origin.y+=.2
				if motion.is_zero_approx():break
				dir=motion.normalized()
				continue
			break
		if dir.dot(normal)>=-.001:break
		var show_wave=wave_cd<=0.
		if not g.festival.breach.blast(g.festival,point+dir*1.35,14,normal,show_wave):break
		if show_wave:
			pulse(point,normal,6.)
			wave_cd=.11

func physics(dt,axis,fast):
	var p=g.player
	var captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	var up=int(Input.is_key_pressed(KEY_SPACE))-int(Input.is_key_pressed(KEY_CTRL)) if captured else 0
	var forward=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var along=axis.dot(forward)
	var desired=axis+Vector3.UP*up
	if along>0. and up==0:
		var angle=g.pitch if absf(g.pitch)>.095 else 0.
		desired+=(forward*(cos(angle)-1.)-Vector3.UP*sin(angle))*along
	boost=fast and desired.length_squared()>.01 and not diving
	var speed=(OVERDRIVE_FLIGHT if overdrive>0. else BOOST_SPEED) if boost else 29.
	desired=desired.normalized()*speed
	if diving:desired=Vector3.DOWN*94.+axis*12.
	if lift>0.:
		lift=maxf(0.,lift-dt)
		desired.y=maxf(9.,desired.y)
	var accel=330. if boost else (295. if diving else 160.)
	if overdrive>0.:
		# Brake quickly when Shift is released so a turn does not overshoot the map.
		if boost:accel=990.
		elif p.velocity.length()>34.:accel=1350.
	p.velocity=p.velocity.move_toward(desired,dt*accel)
	var old=p.position
	if boost:clear_sprint_path(p.velocity*dt)
	p.move_and_slide()
	p.position=p.position.clamp(Vector3(-726.,0.,-1117.),Vector3(1276.,260.,361.))
	var water=g.wet(p.position)
	if water and p.position.y<1.55:
		p.position.y=1.55
		p.velocity.y=maxf(0.,p.velocity.y)
	if (diving or up<0) and (p.is_on_floor() or (water and p.position.y<=1.56)):
		if diving:
			var at=p.position+Vector3.UP*.46
			g.festival.breach.blast(g.festival,at,12)
			pulse(at,Vector3.UP,16.)
			strike_cd=.5
		flying=water
		boost=false
		diving=false
		p.velocity=Vector3.ZERO
		return
	if boost:
		travel+=old.distance_to(p.position)
		if travel>=28. and overdrive<=0.:
			travel=0.
			pulse(p.position+Vector3.UP,desired.normalized(),2.6)

func rotate_joint(n,x,y=0.,z=0.):
	rig.set_bone_pose_rotation(joint[n],Quaternion.from_euler(Vector3(x,y,z)))

func pose(dt):
	var p=g.player
	var v=p.velocity
	var ground=Vector2(v.x,v.z).length()
	var forward=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var travel_dir=clampf(v.dot(forward)/22.,0.,1.)
	var move=ground>.45
	var rate=1.-exp(-dt*11.)
	var posed=front and not move and not g.first_person and not firing and strike<0. and g.festival.gear<0
	if move:front=false
	var target=facing
	if posed:target=g.yaw+PI
	elif flying or firing or strike>=0. or g.first_person or g.festival.gear>=0:target=g.yaw
	elif move:target=atan2(-v.x,-v.z)
	if g.riding or g.seated:target=g.naiwa.rotation.y
	facing=lerp_angle(facing,target,1.-exp(-dt*(32. if firing else 15.)))
	if firing:facing=g.yaw
	rotation.y=facing
	step+=dt*(12.6 if ground>7 else 8.8)
	var walking=move and p.is_on_floor() and not flying and not g.seated
	gait=lerpf(gait,(1. if ground>7 else .68) if walking else 0.,rate)
	var swing=sin(step)*gait
	var flight_angle=-minf(1.55,1.16+g.pitch*.55)*travel_dir if flying else 0.
	if diving:flight_angle=-2.15
	lean=lerpf(lean,flight_angle,rate)
	var drift=clampf(v.dot(Vector3.RIGHT.rotated(Vector3.UP,g.yaw))/45.,-.54,.54)
	bank=lerpf(bank,-drift if flying else 0.,rate)
	var extension=0.
	if strike>=0.:extension=smoothstep(.09,.215,strike)*(1.-smoothstep(.29,.54,strike))
	var breathing=.009*sin(time*2.5)
	var height=.04*absf(sin(step))*gait+breathing+.015
	if flying:height+=.10+.05*sin(time*2.85)
	if g.seated:height=-.93
	if g.riding:height=.17
	var pivot=Vector3.UP*1.01
	model.rotation=Vector3(lean,0.,bank)
	model.position=pivot-model.basis*pivot+Vector3.UP*height
	var tilt=-.13*gait-.14*extension
	rotate_joint("Spine",tilt,.12*swing-.26*extension,-.025*swing)
	var head=-lean-tilt-(g.pitch if firing or flying else 0.)
	rotate_joint("Head",clampf(head,-.83,1.16),-.11*swing+.24*extension,.03*sin(time*1.74))
	for side in [-1,1]:
		var key="L" if side>0 else "R"
		var stride=swing*side
		var arm=-.61*stride-.15*gait-.13*absf(lean)
		var bend=.11+.43*gait
		var thigh=.74*stride+.16*gait
		var knee=-.09-.74*gait*maxf(0.,-side*cos(step))
		if not p.is_on_floor() and not g.seated:
			thigh=.28 if side==1 else .06
			knee=-.38 if side==1 else -.14
			if flying:
				thigh*=1.-travel_dir
				knee*=1.-travel_dir*.84
		if g.seated or g.riding:
			thigh=1.55 if g.seated else 1.03+side*.44*sin(g.naiwa.cycle_angle)
			knee=-thigh
			arm=.48 if g.seated else .94
			bend=.82 if g.seated else .48
		if g.festival.gear>=0 and g.festival.gear not in [2,3]:
			arm=.88
			bend=.68
		if side==1 and strike>=0.:
			arm=lerpf(arm,1.68-lean,extension)
			bend=lerpf(bend,.04,extension)
		rotate_joint("Arm"+key,arm,0.,side*(.018+.095*absf(lean)+.016*cos(time*2.5)))
		rotate_joint("Elbow"+key,bend)
		rotate_joint("Mantle"+key,arm*.18,0.,side*extension*.08)
		rotate_joint("Thigh"+key,thigh)
		rotate_joint("Knee"+key,knee)
		rotate_joint("Foot"+key,clampf(-(thigh+knee)*.46,-.6,.65))
	var wind=clampf(v.length()/25.,0.,1.)
	for i in 6:
		var ripple=sin(time*(3.5+wind*6.)-i*.96)*(.025+wind*.07)
		var angle=-.035-.065*gait if i==0 else 0.
		if g.seated:angle=-.56 if i==0 else (-.25 if i==1 else 0.)
		rotate_joint("Cape"+str(i),angle+ripple,0.,.045*sin(time*3.-i*.77))



func beam_segment(m,a,b,width):
	var dir=b-a
	if dir.length_squared()<.0001:
		m.visible=false
		return
	m.visible=true
	var rot=Basis(Quaternion(Vector3.BACK,dir.normalized()))
	m.transform=Transform3D(rot.scaled_local(Vector3(width,width,dir.length())),(a+b)*.5)

func heat(dt):
	var f=g.festival
	var cam=g.cam
	var sight=-cam.global_basis.z
	var start=cam.position
	var dest=start+sight*HEAT_RANGE
	var hit=f.surface_ray(start,dest)
	if hit:dest=hit.position
	var head=rig.global_transform*rig.get_bone_global_pose(joint.Head)
	var base=head*Vector3(0.,.13,-.088)
	if g.first_person:base=start
	else:
		# Use the reticle for close trunks, then check for cover from the eyes.
		var aim=f.tree_aim(base,dest)
		if aim!=dest:dest=aim+sight*.02
	# Prevent an offset third-person camera from shooting through nearby cover.
	var close_hit=f.surface_ray(base,dest)
	if close_hit:
		hit=close_hit
		dest=hit.position
	var target=null
	var radius=base.distance_to(dest)
	for t in f.targets:
		var pt=Geometry3D.get_closest_point_to_segment(t.position,base,dest)
		if pt.distance_to(t.position)<.97 and base.distance_to(pt)<radius:
			radius=base.distance_to(pt)
			target=t
			dest=pt
	var wood=f.timber.trace(base,dest)
	if wood:
		dest=wood.position
		target=wood.obj
	dot=dest
	blocked=hit.size()>0 or target!=null
	for i in 2:
		var side=2*i-1
		var pos=head*Vector3(side*.035,.13,-.089)
		if g.first_person:
			pos=start+cam.global_basis*Vector3(side*.109,-.014,-.082)
		eyes[i].visible=not g.first_person
		eyes[i].position=pos
		eyes[i].scale=Vector3.ONE*.039
		var width=(.011 if not g.first_person else .0026)*(1.85 if overdrive>0. else 1.)
		beam_segment(lines[i*2],pos,dest,width)
		beam_segment(lines[i*2+1],pos,dest,width*2.85)
	flare.visible=blocked
	glow.visible=blocked
	if not blocked:
		blast_cd=maxf(0.,blast_cd)
		return
	flare.position=dest
	flare.scale=Vector3.ONE*(.18+.062*sin(time*47.))
	glow.position=dest-sight*.36
	glow.light_energy=(7. if overdrive>0. else 4.2)+sin(time*49.)
	if blast_cd>0.:return
	blast_cd+=HEAT_PERIOD
	if wood:
		f.timber.fell(f,wood.obj,dest)
		return
	if target!=null:
		f.targets.erase(target)
		f.burst(dest,"ff7545")
		target.queue_free()
		g.shop.coins+=15 if f.targets.is_empty() else 5
		g.shop.save()
		g.chirp(1)
		return
	# Keep the ray smooth every frame, but meter geometry cuts independently.
	if hit and f.breach.pending.size()-f.breach.cursor<32:
		if dest.y>.25 or hit.normal.y<.6:
			f.breach.blast(f,dest,15 if overdrive>0. else 13,hit.normal,true,hit.get("panel"))
		else:
			if ground_cd<=0.:
				var force=1. if overdrive>0. else .72
				f.effects.ground_hit(g,dest,force)
				ground_cd=.14 if overdrive>0. else .20

func strike_hit():
	var at=g.player.position+Vector3.UP*1.44
	var dir=-g.cam.global_basis.z
	var hit=g.festival.surface_ray(at,at+dir*6.4)
	var center=hit.position if hit else at+dir*2.2
	pulse(center,dir,4.3)
	g.festival.timber.swipe(g.festival,at,at+dir*6.4,.9)
	g.festival.timber.area(g.festival,center,2.65)
	if hit:g.festival.breach.blast(g.festival,center,11,hit.normal,true,hit.get("panel"))

func tick(dt):
	if not active:return
	if not flying:remember_ground()
	if g.overview or g.manual or g.photomode:
		if firing or sounds[1].playing:reset_fx()
		return
	if overdrive>0. and not g.shop.opened:
		if not available() or dt>=overdrive:end_overdrive()
		else:overdrive-=dt
	time+=dt
	ground_cd=maxf(0.,ground_cd-dt)
	wave_cd=maxf(0.,wave_cd-dt)
	# Carry frame overshoot across continuous hits without storing missed attacks.
	blast_cd=maxf(-HEAT_PERIOD*.5,blast_cd-dt) if firing and blast_cd>0. else 0.
	strike_cd=maxf(0.,strike_cd-dt)
	if not available() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or (not DisplayServer.window_is_focused() and g.test==""):
		firing=false
		strike=-1.
	if strike>=0.:
		var old=strike
		strike+=dt
		if old<.2 and strike>=.2:strike_hit()
		if strike>.57:strike=-1.
	pose(dt)
	wake.step(self,dt)
	if g.indoor=="" and not g.festival.scoped and g.festival.gear<0:
		g.cam.fov=lerpf(g.cam.fov,(88. if overdrive>0. else 80.) if boost else 66.,1.-exp(-dt*5.))
	glove.visible=g.first_person and strike>=0.
	if glove.visible:
		var reach=smoothstep(.055,.205,strike)*(1.-smoothstep(.24,.52,strike))
		glove.rotation=Vector3(2.06-.17*reach,.32*reach,-.16)
		glove.position=Vector3(.265-.154*reach,-.31+.228*reach,-.32-.232*reach)
		glove.scale=Vector3.ONE*.89
	if firing:heat(dt)
	elif eyes[0].visible or lines[0].visible or flare.visible:
		for m in lines+eyes+[flare,glow]:m.visible=false
	for i in 2:
		var on=firing if i==0 else flying and g.player.velocity.length()>5.
		if not on or g.muted or g.qa:sounds[i].stop()
		elif not sounds[i].playing:sounds[i].play()
	sounds[1].volume_db=-8. if boost or diving else -17.
	sounds[0].pitch_scale=1.+.03*sin(time*22.)
	for row in rings:
		if row[1]>=1.:continue
		row[1]=minf(1.,row[1]+dt*2.25)
		var t=row[1]
		row[0].scale=Vector3.ONE*(.22+sqrt(t)*row[2])
		row[0].material_override.albedo_color=Color(2.,.53,.14,(1.-t)*.58) if overdrive>0. else Color(.87,1.4,1.9,(1.-t)*.42)
		if t>=1.:row[0].visible=false

func draw(w,h):
	if not active or not available():return
	var center=Vector2(w,h)*.5
	if g.deck.folded and (overdrive>0. or flying):
		var y=158 if g.shop.boost>0. else 104
		g.panel(w-248,y,222,46,"0c222eee")
		var left="极限 %d s"%ceili(overdrive) if overdrive>0. else "飞行"
		g.label(left,w-232,y+29,17,"ffda8b")
		g.label("%d km/h"%(g.player.velocity.length()*3.6),w-126,y+29,17)
		if overdrive>0.:g.ui.draw_rect(Rect2(w-231,y+38,187*overdrive/OVERDRIVE_TIME,2),Color("ff9865"))
	elif overdrive>0.:
		var panel_y=(158 if g.shop.boost>0. else 104)+(90 if flying else 0)
		g.panel(w-248,panel_y,222,76,"2d1722f2")
		g.label("极限模式   %02d 秒"%ceili(overdrive),w-231,panel_y+27,20,"ffca72")
		g.label("强化镭射   ·   退格键结束",w-231,panel_y+52,15,"ffe0cc")
		g.ui.draw_rect(Rect2(w-231,panel_y+61,187,4),Color("673439"))
		g.ui.draw_rect(Rect2(w-231,panel_y+61,187*overdrive/OVERDRIVE_TIME,4),Color("ff7645"))
	var accent=Color("ff4331" if firing else "ffbf91")
	if not front:
		g.ui.draw_arc(center,9.,0.,TAU,32,Color("1d181db0"),3.5)
		g.ui.draw_arc(center,9.,0.,TAU,32,accent,1.55)
		g.ui.draw_circle(center,2.,Color.WHITE)
		for d in [-1,1]:g.ui.draw_line(center+Vector2(12*d,0),center+Vector2(17*d,0),accent,1.6)
	if flying and not g.deck.folded:
		var y=158 if g.shop.boost>0. else 104
		g.panel(w-248,y,222,80,"211d2bf2")
		g.ui.draw_rect(Rect2(w-232,y+14,3,16),Color("fa5341"))
		g.label("俯冲" if diving else ("极速飞行" if boost else "自由飞行"),w-220,y+28,18,"ffbea1")
		g.label("%03d km/h    %d m"%[g.player.velocity.length()*3.6,g.player.position.y],w-231,y+61,19,"fff6e3")
	if flying and (boost or diving) and overdrive<=0.:
		for i in 22:
			var a=i*2.4
			var dir=Vector2(cos(a),sin(a))
			var r=.34+.4*fposmod(time*1.7+i*.37,1.)
			var start=center+dir*Vector2(w,h)*r
			g.ui.draw_line(start,start+dir*68.,Color(1.,.93,.8,.19),1.35)
	var x=25.
	if g.action_text=="" and not g.deck.folded:
		g.panel(x,h-122,596,41,"0c222eee")
		g.label("左键  镭射眼       右键  重拳       X  "+("结束飞行" if flying else "起飞"),x+16,h-95,16,"ffddbb")
		g.label("退格键  "+("结束极限" if overdrive>0. else "极限模式"),x+436,h-95,17,"ffb764")
		g.ui.draw_rect(Rect2(x+16,h-88,400*(1.-strike_cd/.72),2.),Color("fc7256"))

