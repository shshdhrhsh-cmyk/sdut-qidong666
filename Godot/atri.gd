extends Node3D
# The source faces +Z after glTF conversion. Game forward is -Z.
const SCENE = preload("res://art/Atri.glb")
const GESTURES = {KEY_U:"Wave", KEY_I:"Bow", KEY_X:"Spin", KEY_Z:""}
const LOOPS = ["Idle","Walk","Run","Cycle","Seat","Hold","Carry","Aim","AimWalk","Glide","Fall"]
var model: Node3D
var skeleton: Skeleton3D
var animator: AnimationPlayer
var face: MeshInstance3D
var blink_id := -1
var smile_id := -1
var front := false
var clip := ""
var pose := ""
var elapsed := 0.0
var eye_time := 0.0
var next_blink := 2.45
var smile := 0.0
var in_air := false
var airborne_time := 0.0
var phase := 0
const SKIN = preload("res://atri_skin.gdshader")

func _ready():
	name = "Atri"
	hide()

func load_model():
	if model: return
	model = SCENE.instantiate()
	add_child(model)
	model.rotation.y = PI
	skeleton = model.find_children("*","Skeleton3D",true,false)[0]
	animator = model.find_child("AnimationPlayer",true,false)
	# The campus decides when to advance time (menus and photos freeze a pose).
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for key in LOOPS:
		animator.get_animation(key).loop_mode = Animation.LOOP_LINEAR
	for piece in model.find_children("*","MeshInstance3D",true,false):
		if piece.get_blend_shape_count() > 0:
			face = piece
			blink_id = piece.find_blend_shape_by_name("Blink")
			smile_id = piece.find_blend_shape_by_name("Smile")
		for i in piece.mesh.get_surface_count():
			var mat = piece.mesh.surface_get_material(i).duplicate()
			var kind = mat.resource_name
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.metallic_specular = .19 if kind != "AtriBrass" else .55
			if kind == "AtriSkin":
				var skin = ShaderMaterial.new()
				skin.shader = SKIN
				piece.set_surface_override_material(i,skin)
				continue
			if kind == "AtriEyes":
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.albedo_color = Color(1.18,1.06,1.11)
				piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.set_surface_override_material(i,mat)
	animation("Idle",0.)
	animator.advance(0.)

func reset(angle:float, greet:=false):
	rotation.y = angle + (PI if greet else 0.)
	front = greet
	pose = ""
	position = Vector3.ZERO
	in_air = false
	airborne_time = 0.
	elapsed = 0.
	eye_time = 0.
	next_blink = 2.45
	smile = 0.
	if model:
		clip = ""
		animation("Idle",0.)
		animator.seek(0.,true)
		face.set_blend_shape_value(blink_id,0.)
		face.set_blend_shape_value(smile_id,0.)

func animation(next:String,blend:float):
	if clip == next:return
	clip = next
	animator.play(next,blend)

func gesture(key,game):
	if game.riding or game.seated or game.carried.visible or game.player.velocity.length()>.2:
		game.message("空手站稳后再摆动作")
		return
	game.first_person = false
	game.guiding = false
	game.first_view_visible(true)
	pose = GESTURES[key] if pose != GESTURES[key] else ""
	elapsed = 0.
	front = true
	rotation.y = game.yaw+PI
	game.zoom = 2.25
	game.pitch = .032
	animation("Idle" if pose.is_empty() else pose,.16)

func expression(dt:float):
	eye_time += dt
	if eye_time>next_blink+.19:
		phase = (phase+1)%4
		next_blink = [2.8,3.6,2.3,4.1][phase]
		eye_time = 0.
	var close = smoothstep(next_blink,next_blink+.077,eye_time)*(1.-smoothstep(next_blink+.085,next_blink+.185,eye_time))
	if pose=="Bow" or pose=="Spin":
		close = maxf(close,smoothstep(.32,.56,elapsed)*(1.-smoothstep(1.22,1.55,elapsed)))
	smile = move_toward(smile,.91 if pose!="" else .08,dt*4.4)
	face.set_blend_shape_value(blink_id,close)
	face.set_blend_shape_value(smile_id,smile)

func step(g,dt:float):
	if g.photomode or g.manual or g.overview:return
	var velocity = g.player.velocity
	var speed = Vector2(velocity.x,velocity.z).length()
	var moving = speed>.13
	var gear = g.festival.gear
	var vehicle = gear in [2,3]
	var aiming = gear>=0 and not vehicle
	if g.player.is_on_floor() or g.riding or g.seated or vehicle:
		airborne_time = 0.
		in_air = false
	elif absf(velocity.y)>.3 or in_air:
		airborne_time += dt
		in_air = in_air or velocity.y>1. or airborne_time>.21
	if moving or g.riding or g.seated or in_air or gear>=0 or g.first_person or g.carried.visible or g.festival.jet:
		pose = ""
		front = false
	if pose!="":
		elapsed += dt
		if elapsed>=animator.get_animation(pose).length-.065:pose = ""
	if g.seated or g.riding or vehicle:rotation.y = g.naiwa.rotation.y
	elif g.first_person or aiming or g.festival.jet:rotation.y = g.yaw
	elif moving:rotation.y = lerp_angle(rotation.y,atan2(-velocity.x,-velocity.z),1.-exp(-dt*14.))
	var center = Vector3.ZERO
	var next = "Idle"
	var rate = 1.
	if vehicle or g.seated:
		next = "Seat"
		center.y = .53 if vehicle else -.635
	elif g.riding:
		next = "Cycle"
		center = Vector3(0,.31,.146).rotated(Vector3.UP,rotation.y)
	elif in_air:
		next = "Glide" if g.festival.jet else ("Jump" if velocity.y>.0 else "Fall")
	elif g.carried.visible:
		next = "Carry" if moving else "Hold"
	elif aiming:
		next = "AimWalk" if moving else "Aim"
	elif moving:
		next = "Run" if speed>7. else "Walk"
		rate = clampf(speed/9.7,.9,1.42) if next=="Run" else clampf(speed/3.95,.68,1.32)
	elif pose!="":
		next = pose
	if not g.seated and g.indoor=="":
		var lift = g.surface_lift(g.player.position)
		center.y += lift
		if g.riding:g.ride.position.y = lift
	position = center
	var snap = next in ["Cycle","Seat"] or clip in ["Cycle","Seat"]
	animation(next,0. if snap else (.09 if in_air else .155))
	if g.riding:
		animator.seek(g.naiwa.cycle_angle*animator.current_animation_length/TAU,true)
		animator.advance(0.)
	else:
		animator.advance(dt*rate)
	expression(dt)

