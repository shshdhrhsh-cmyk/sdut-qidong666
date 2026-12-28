extends Node3D
# NaiWa's imported GLB contains the rig and the authored motion clips.
var laugh_voice=AudioStreamPlayer.new()
var model
var animator:AnimationPlayer
var pose=""
var pose_seconds=0.
var jumping=false
var cycle_angle=0.

var seconds=0.
var facing=false

func _ready():
	name="NaiWa"
	laugh_voice.stream=preload("res://art/Laugh.wav")
	laugh_voice.volume_db=-4.
	add_child(laugh_voice)
	model=preload("res://art/NaiWa.glb").instantiate()
	add_child(model)
	animator=model.find_child("AnimationPlayer",true,false)
	for key in animator.get_animation_list():
		animator.get_animation(key).loop_mode=Animation.LOOP_LINEAR
	animator.get_animation("Laugh").loop_mode=Animation.LOOP_NONE
	combat_ready()
	animator.play("Idle")
	animator.advance(0.)
	print("NaiWa animations ",animator.get_animation_list())

func cancel():
	laugh_voice.stop()
	pose=""
	pose_seconds=0.
	facing=false

func gesture(key,angle):
	laugh_voice.stop()
	if key==KEY_Z:
		rotation.y=angle+PI
		facing=true
		pose=""
		pose_seconds=0.
	else:
		var next="Laugh" if key==KEY_X else "Hug" if key==KEY_I else "Wave"
		pose=next if pose!=next else ""
		if pose=="Laugh":laugh_voice.play()
		pose_seconds=6.0 if pose=="Laugh" else 1.9 if pose=="Wave" else 0.
		facing=true
		rotation.y=angle+PI

func perform(g,dt):
	seconds+=dt
	var speed=Vector2(g.player.velocity.x,g.player.velocity.z).length()
	if g.overview or g.manual or g.photomode: speed=0.
	if g.seated or g.riding or g.player.is_on_floor() or is_zero_approx(g.player.velocity.y):jumping=false
	elif g.player.velocity.y>1.:jumping=true
	var air=jumping
	if g.riding or g.seated or air or speed>.12 or g.carried.visible:cancel()
	if pose_seconds>0 and (not g.photomode or pose=="Laugh"):
		pose_seconds-=dt
		if pose_seconds<=0:
			if pose=="Laugh":g.shop.reward(0)
			pose=""
	var next="Idle"
	var rate=1.
	var center=Vector3.ZERO
	var s=g.shop
	model.transform=Transform3D.IDENTITY
	if s.move==1 or s.move==2 or s.bounce_scale>0.:
		var roll=s.move==1
		next="Tuck" if roll else "Hug"
		var t=clampf(s.elapsed/s.roll_time(),0.,1.)
		var tilt=-TAU*(2.+floorf((s.rank_now-1)*.5))*smoothstep(.04,.96,t) if roll else clampf(-1.32+g.player.velocity.y*.067,-1.56,-.46)
		if s.move<0:tilt*=(s.bounce_scale/.21)
		var tuck=minf(1.,minf(t,1.-t)*6.) if roll else 0.
		var squash=.24*sin(t*PI) if roll else (sin(s.bounce_scale*PI/.21) if s.bounce_scale>0. else 0.)
		model.rotation.x=tilt
		var pivot=Vector3.UP+Vector3.FORWARD*tuck*.16
		var basis2=model.basis.scaled(Vector3(1.+squash*.13,1.-squash*.30,1.))
		model.transform=Transform3D(basis2,Vector3.UP*(1.-tuck*.29-squash*.24-(.43*abs(sin(tilt)) if not roll else 0.))-basis2*pivot)
	elif g.festival.gear in [2,3]:
		next="Sit"
		center.y=.34
	elif g.riding:
		next="Cycle"
		center=Vector3(0,.393,.216).rotated(Vector3.UP,rotation.y)
		rate=0.
	elif g.seated:
		next="Sit"
		center.y=-.566
	elif air:
		next="Jump"
	elif g.carried.visible:
		next="Serve" if speed>.12 else "Hold"
		g.carried.position=Vector3(0,1.114+.018*sin(seconds*8.) if speed>.12 else 1.114,-.635)
	elif speed>.12:
		next="Run" if speed>7. else "Walk"
		rate=clampf(speed/4.4 if next=="Walk" else speed/10.,.82,1.56)
	elif not pose.is_empty():next=pose
	if combo>=0.:next="Idle"
	elif laughing and next=="Idle":next="Laugh"
	if animator.current_animation!=next:
		var snap=next in ["Sit","Cycle"] or animator.current_animation in ["Sit","Cycle"]
		animator.play(next,0. if snap else (.08 if next in ["Jump","Tuck"] or animator.current_animation=="Tuck" else .19))
	animator.speed_scale=rate
	if next=="Cycle":
		animator.seek((1.+fposmod(cycle_angle,TAU)/TAU*30.)/30.,true)
	if not g.seated:
		var height=g.surface_lift(g.player.position)
		center.y+=height
		if g.riding:g.ride.position.y=height
	position=center


# Colossal form shares the size timer and camera, with its own contact volume.
const TITAN_SCALE=48.
var titan=false
var laughing=false
var roar=AudioStreamPlayer.new()
var strike=AudioStreamPlayer.new()
var combo=-1.
var kicking=false
var kick_next=false
var buffered=false
class CombatPose extends SkeletonModifier3D:
	var frog
	func _process_modification():
		frog.layer_pose()

var sk
var last_contact=Vector3.INF
var saved_view=[]

func combat_ready():
	
	sk=model.find_children("*","Skeleton3D",true,false)[0]
	# Skeleton3D restores the authored pose after the modifier has been rendered.
	var layer=CombatPose.new()
	layer.frog=self
	sk.add_child(layer)
	add_child(roar)
	add_child(strike)
	roar.stream=preload("res://art/Roar.wav")

func laugh_toggle(on):
	laughing=on
	if on:roar.play()
	else:roar.stop()

func reset_attack():
	combo=-1.
	kicking=false
	kick_next=false
	buffered=false
	strike.stop()

func begin_attack(g):
	# Keep the orbit camera's framing and the character's heading independent.
	var framed=facing
	cancel()
	facing=framed
	if g.first_person:rotation.y=g.yaw
	combo=0.
	kicking=kick_next
	kick_next=not kicking
	buffered=false
	strike.stream=preload("res://art/Kick.wav") if kicking else preload("res://art/Punch.wav")
	strike.play()

func end_form(g):
	if not titan:return
	titan=false
	laugh_toggle(false)
	reset_attack()
	g.zoom=saved_view[0]
	g.pitch=saved_view[1]
	g.first_person=saved_view[2]
	g.shop.size_change(1.)
	g.message("奶蛙恢复原形   ·   F7 修复校园")

func combat_input(g,e):
	if g.manual or g.photomode or g.overview:return false
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	if key==KEY_BACKSPACE:
		if titan:end_form(g);return true
		if g.indoor!="" or g.riding or g.seated or g.carried.visible or g.shop.move>=0 or g.festival.gear in [2,3] or not g.player.is_on_floor():
			g.message("在室外下车、空手站稳后变身")
			return true
		g.festival.clear()
		cancel()
		reset_attack()
		saved_view=[g.zoom,g.pitch,g.first_person]
		g.first_person=false
		g.zoom=3.75
		g.pitch=.24
		rotation.y=g.yaw
		g.shop.size_change(TITAN_SCALE)
		g.shop.giant=60.
		titan=true
		last_contact=Vector3.INF
		laugh_toggle(true)
		g.shop.pulse(3)
		return true
	if titan:
		if key==KEY_X:laugh_toggle(not laughing);return true
		if key==KEY_F7:end_form(g);return false
		if key in [KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_E,KEY_B,KEY_V,KEY_I,KEY_U,KEY_Z,KEY_N,KEY_TAB,KEY_P]:
			g.message("按退格键解除超级奶蛙")
			return true
	var click=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	if (key==KEY_PERIOD or click) and g.festival.gear<0 and not g.riding and not g.seated and not g.carried.visible and g.shop.move<0:
		if combo<0:begin_attack(g)
		else:buffered=true
		return true
	return false

func combat_step(g,dt):
	roar.volume_db=-80. if g.muted or g.qa else -6.
	strike.volume_db=-80. if g.muted or g.qa else -2.
	var pause=g.manual or g.photomode or g.overview
	roar.stream_paused=pause
	strike.stream_paused=pause
	if pause:return
	if titan and last_contact.distance_squared_to(g.player.position)>12.:
		last_contact=g.player.position
		g.festival.breach.crush(g.festival,last_contact,22.)
	if g.riding or g.seated or g.carried.visible or g.festival.gear>=0 or g.shop.move>=0:
		if combo>=0 or kick_next:reset_attack()
		return
	if combo<0:return
	var prev=combo
	if g.first_person:rotation.y=g.yaw
	combo+=dt
	var mark=.4 if kicking else .38
	if prev<mark and combo>=mark:
		var front=Vector3.FORWARD.rotated(Vector3.UP,rotation.y)
		if titan:
			g.festival.breach.crush(g.festival,g.player.position+front*35.,18.)
		elif g.indoor=="":
			var size=g.shop.factor
			var origin=g.player.position+Vector3.UP*size*(.82 if kicking else 1.16)
			g.festival.timber.swipe(g.festival,origin,origin+front*size*(3.4 if kicking else 2.9),.68*size)
	if combo>=1.08:
		combo=-1.
		if buffered:begin_attack(g)

func twist(bone,axis,angle):
	var i=sk.find_bone(bone)
	var parent_basis=sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
	var turn=Quaternion(parent_basis.transposed()*axis,angle)
	sk.set_bone_pose_rotation(i,(turn*sk.get_bone_pose_rotation(i)).normalized())

func layer_pose():
	if laughing:
		sk.set_bone_pose_position(sk.find_bone("Laugh"),Vector3(0,.184,-.219))
		sk.set_bone_pose_scale(sk.find_bone("Laugh"),Vector3(1.,1.+.1*sin(seconds*23.),1.))
		twist("Head",Vector3.RIGHT,.12+.08*sin(seconds*21.))
	if combo<0:return
	var t=combo
	var wind=0. if kicking else sin(PI*clampf(t/.31,0.,1.))
	var jab=0. if kicking else smoothstep(.2,.38,t)*(1.-smoothstep(.47,.87,t))
	var knee=smoothstep(0.,.28,t)*(1.-smoothstep(.56,.98,t)) if kicking else 0.
	var kick=smoothstep(.22,.4,t)*(1.-smoothstep(.52,.81,t)) if kicking else 0.
	twist("Spine",Vector3.UP,.48*wind-.62*jab+.36*knee)
	twist("Spine",Vector3.RIGHT,.19*jab-.24*knee)
	twist("Arm.R",Vector3.RIGHT,-.54*wind+1.41*jab+.43*knee)
	twist("Arm.R",Vector3.UP,-.65*jab)
	twist("Forearm.R",Vector3.RIGHT,1.46*wind-.22*jab+.9*knee)
	twist("Arm.L",Vector3.RIGHT,.43*wind-.47*jab-.58*knee)
	twist("Forearm.L",Vector3.RIGHT,1.13*(wind+jab)+.6*knee)
	twist("Thigh.L",Vector3.RIGHT,1.31*knee+.34*kick)
	twist("Calf.L",Vector3.RIGHT,-1.29*knee+1.34*kick)
	twist("Foot.L",Vector3.RIGHT,-.44*kick)

func titan_hud(g,w,h):
	var x=w*.5-210
	g.panel(x,h-100,420,76,"102a35f5")
	g.label("超级奶蛙    48×     %02d 秒"%ceili(g.shop.giant),x+20,h-71,21,"ffdc85")
	g.label("左键  "+("踢腿" if kick_next else "挥拳")+"     X  "+("停止大笑" if laughing else "恢复大笑")+"     退格  取消",x+20,h-43,16)
	g.ui.draw_rect(Rect2(x+13,h-32,394*g.shop.giant/60.,4),Color("78ebcc"))

# Reuse the frog's skin, colours and webbed digits as independent camera meshes.
var view_limbs=[]
func make_limb(camera,parts,origin):
	var body=model.find_child("NaiWa_Body",true,false)
	var a=body.mesh.surface_get_arrays(0)
	var weights=a[Mesh.ARRAY_WEIGHTS]
	var bones=a[Mesh.ARRAY_BONES]
	var vertices=a[Mesh.ARRAY_VERTEX]
	var indices=a[Mesh.ARRAY_INDEX]
	var keep=PackedByteArray()
	keep.resize(vertices.size())
	var ids=[]
	for i in body.skin.get_bind_count():
		if body.skin.get_bind_name(i) in parts:ids.append(i)
	for i in vertices.size():
		var influence=0.
		for j in range(i*4,i*4+4):
			if bones[j] in ids:influence+=weights[j]
		keep[i]=int(influence>.48)
		vertices[i]-=origin
	var filtered=PackedInt32Array()
	for t in range(0,indices.size(),3):
		if keep[indices[t]] and keep[indices[t+1]] and keep[indices[t+2]]:
			filtered.append(indices[t])
			filtered.append(indices[t+1])
			filtered.append(indices[t+2])
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_INDEX]=filtered
	a[Mesh.ARRAY_BONES]=null
	a[Mesh.ARRAY_WEIGHTS]=null
	var limb=MeshInstance3D.new()
	limb.mesh=ArrayMesh.new()
	limb.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	limb.material_override=body.mesh.surface_get_material(0)
	limb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	limb.visible=false
	camera.add_child(limb)
	view_limbs.append(limb)

func eye_attack(g):
	for limb in view_limbs:limb.visible=false
	if not g.first_person or titan or combo<0. or g.overview or g.photomode or g.festival.gear>=0:return
	if view_limbs.is_empty():
		make_limb(g.cam,["Arm.L","Forearm.L","Hand.L"],Vector3(.624,.825,-.107))
		make_limb(g.cam,["Thigh.R","Calf.R","Foot.R"],Vector3(-.273,.098,.036))
	var t=combo
	var limb=view_limbs[int(kicking)]
	var lift=smoothstep(0.,.21,t)*(1.-smoothstep(.69,1.,t))
	var reach=smoothstep(.18,.38,t)*(1.-smoothstep(.47,.83,t))
	var at=Vector3(.38,-.51,-.31)+Vector3(-.09,.28,-.03)*lift+Vector3(-.19,.15,-.28)*reach
	var angle=Vector3(1.3+.36*reach,.62+.16*reach,-.05*reach)
	if kicking:
		at=Vector3(-.17,-.65,-.35)+Vector3(0,.28,-.04)*lift+Vector3(.09,.25,-.31)*reach
		angle=Vector3(2.25-.24*reach,-.31,.14)
	limb.transform=Transform3D(Basis.from_euler(angle).scaled(Vector3.ONE*.45),at*.45)
	limb.visible=true

