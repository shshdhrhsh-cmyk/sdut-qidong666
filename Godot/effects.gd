extends RefCounted
var pools=[]
var mats=[]
var cursor=[0,0]
var clock=10.
var rng=RandomNumberGenerator.new()
var light=OmniLight3D.new()
var boom=AudioStreamPlayer3D.new()
var last=-1.
func setup(g):
	rng.randomize()
	var noise=NoiseTexture2D.new()
	noise.width=256
	noise.height=256
	noise.seamless=true
	var gen=FastNoiseLite.new()
	gen.frequency=.044
	gen.fractal_octaves=5
	noise.noise=gen
	for i in 2:
		var mi=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=QuadMesh.new() if i==0 else BoxMesh.new()
		mm.instance_count=448 if i==0 else 1344
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://plume.gdshader") if i==0 else preload("res://fragments.gdshader")
		if i==0:mat.set_shader_parameter("clouds",noise)
		mat.set_shader_parameter("clock",clock)
		mm.mesh.material=mat
		mi.multimesh=mm
		mi.custom_aabb=AABB(Vector3(-1500,-200,-1600),Vector3(3100,650,2800))
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
		mats.append(mat)
		pools.append(mm)
	light.light_color=Color("ff9f49")
	light.omni_range=18.
	light.light_energy=0.
	g.add_child(light)
	var samples=PackedByteArray()
	samples.resize(32000)
	var low=0.
	for j in 16000:
		var t=j/24000.
		var n=rng.randf_range(-1.,1.)
		low=lerpf(low,n,.095)
		var bass=sin(TAU*(44.*t+.9*(1.-exp(-48.*t))))
		var val=.51*bass*exp(-10.*t)+low*1.9*exp(-6.*t)+n*.43*exp(-35.*t)
		samples.encode_s16(j*2,int(clampf(val,-1.,1.)*28000))
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=24000
	stream.data=samples
	boom.stream=stream
	boom.max_polyphony=3
	boom.unit_size=36.
	boom.volume_db=-8.
	g.add_child(boom)
func step(dt):
	clock+=dt
	if dt>4.:
		for m in marks:m.visible=false
	for m in mats:m.set_shader_parameter("clock",clock)
	light.light_energy*=exp(-18.*dt)
func push(i,p,v,size,life,k):
	var mm=pools[i]
	var j=cursor[i]
	cursor[i]=(j+1)%mm.instance_count
	mm.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(size),p))
	mm.set_instance_color(j,Color(v.x,v.y,v.z,1.))
	mm.set_instance_custom_data(j,Color(clock,life,rng.randf_range(.55,2.) if i else k,k if i else rng.randf_range(0.,10.)))
func flash(p,r):
	push(0,p,Vector3.ZERO,Vector3.ONE*r,.135,2.)
func smoke(p,r,life):
	push(0,p,Vector3(0,.83,0),Vector3.ONE*r,life,1.)
func leaves(at,center,height):
	# Reuse the existing fragment pool. Negative material IDs are leaves and wood.
	var root=center-Vector3.UP*3.
	for i in 16:
		var dir=Vector3(cos(i*2.4),0.,sin(i*2.4))
		var leaf=i<11
		var p=root+Vector3.UP*height*rng.randf_range(.43,.76)+dir*rng.randf_range(.12,1.35) if leaf else at
		var scale=Vector3(.41,.08,.24) if leaf else Vector3(.18,.44,.15)
		var v=dir*rng.randf_range(.6,4.4)+Vector3.UP*rng.randf_range(1.,4.7)
		push(1,p,v,scale*rng.randf_range(.6,1.4),1.62 if leaf else .88,-1. if leaf else -2.)
# Ballistic chips use the shared GPU pool even if all rigid bodies are busy.
func spray(at,normal,power,reduced,job=null):
	var amount=(23 if reduced else 54) if job!=null else (16 if reduced else 35)
	for j in amount:
		var angle=j*2.4+rng.randf_range(-.25,.25)
		var out=Vector3(cos(angle),0.,sin(angle))
		var start=at+out*1.4
		if job!=null:
			start=at+job.frame.basis*(out*job.size*.48)
		var velocity=(out*rng.randf_range(6.,16.)+normal*5.+Vector3.UP*rng.randf_range(2.,11.))*power
		if job!=null:
			velocity+=out*rng.randf_range(1.,7.)+Vector3.UP*rng.randf_range(0.,3.)
		var size=rng.randf_range(.13,.76)*power
		push(1,start,velocity,Vector3(size,size*.7,size*.83),rng.randf_range(1.6,2.8),.35)

func ground_hit(g,p,force):
	# Cosmetic only. No terrain edits or structural damage.
	var k=force*clampf(g.cam.position.distance_to(p)/9.,.37,1.)
	var at=p+Vector3.UP*.33*k
	flash(at,7.*k)
	light.position=at+Vector3.UP*.42
	light.light_energy=5.*k
	if not g.muted and clock-last>.22:
		boom.position=at
		boom.pitch_scale=rng.randf_range(1.23,1.46)
		boom.play()
		last=clock
	for i in 5:
		var outward=Vector3(cos(i*2.4),0.,sin(i*2.4))
		push(0,at+outward*.44*k,(outward*1.45+Vector3.UP*1.65)*k,Vector3.ONE*3.65*k,.69,0.)
		push(0,at,outward*3.2*k+Vector3.UP*.6,Vector3.ONE*2.76*k,.91,3.)
	for i in (10 if g.reduced else 18):
		var dir=Vector3(cos(i*2.4),rng.randf_range(.4,1.4),sin(i*2.4))
		push(1,at,dir*rng.randf_range(4.,11.)*k,Vector3(.22,.16,.23)*k,.54 if i%2 else .87,2. if i%2 else .35)

func hit(g,p,power,normal):
	if normal.length()>.9:scorch(g,p,normal,power)
	var at=p+normal*.76
	flash(at,16.*power)
	spray(at,normal,power,g.reduced)
	light.position=at
	light.light_energy=10.*power
	if not g.muted and clock-last>.105:
		boom.position=at
		boom.pitch_scale=rng.randf_range(.83,1.12)
		boom.play()
		last=clock
	for j in 9:
		var dir=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.45,1.),rng.randf_range(-1.,1.))
		push(0,at+dir*1.85*power,dir*1.35+Vector3.UP*1.45,Vector3.ONE*rng.randf_range(5.,8.)*power,rng.randf_range(1.25,2.24),0.)
		if j<4:smoke(at+dir*3.,4.2*power,1.5)
	for j in 31:
		var dir=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.4,1.),rng.randf_range(-1.,1.)).normalized()
		var v=(dir+normal*.54)*rng.randf_range(6.,17.)+Vector3.UP*3.
		var s=rng.randf_range(.14,.82)*power
		push(1,at+dir*1.7,v,Vector3(s,s*.61,s*.39),rng.randf_range(1.65,3.1) if j<17 else .52,0. if j<17 else 2.)

var marks=[]
var texture
var next=0
func scorch(g,p,normal,k):
	if texture==null:
		var im=Image.create(128,128,false,Image.FORMAT_RGBA8)
		var n=FastNoiseLite.new()
		n.frequency=.082
		for x in 128:
			for y in 128:
				var h=n.get_noise_2d(x,y)
				var d=Vector2(x-64,y-64).length()/64.
				var a=(1.-smoothstep(.46,.99,d+h*.21))*(.89+h*.24)
				im.set_pixel(x,y,Color(.076,.049,.032,a))
		im.generate_mipmaps()
		texture=ImageTexture.create_from_image(im)
	var m
	if marks.size()<28:
		m=Decal.new()
		m.texture_albedo=texture
		m.upper_fade=.22
		m.lower_fade=.22
		m.distance_fade_enabled=true
		m.distance_fade_begin=112.
		g.add_child(m)
		marks.append(m)
	else:
		m=marks[next]
		next=(next+1)%28
	m.visible=true
	m.size=Vector3(17.,11.,17.)*k
	m.position=p-normal*3.3*k
	m.basis=Basis(Quaternion(Vector3.UP,normal.normalized()))
