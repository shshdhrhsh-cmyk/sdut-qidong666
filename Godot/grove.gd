extends RefCounted
# Tree prototype meshes shared across the campus. Vertex colours are linear.
var rng=RandomNumberGenerator.new()
var anchor=Vector3.ZERO
var smooth_leaf=false
var mesh_tool:SurfaceTool
var bark=Color("614736").srgb_to_linear()
var shader_mat=ShaderMaterial.new()
var flora={}
var all=[]
var detail_groups=[]
var distant_groups=[]
var hedge_groups=[]
var hedge_meshes=[]
# Per-instance colour keeps mixed stands in a small number of batches.
var palette=["396638","658340","28583a","928340","995441","53803e","2e583d","376136","5a843d","718c3c"]
var colors=[]
func _init():
	for tone in palette:colors.append(Color(tone).srgb_to_linear())
	var sh=Shader.new()
	sh.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float winter;
uniform sampler2D clusters : repeat_enable,filter_linear_mipmap;
varying vec3 foliage_normal;

varying vec3 pos;
void vertex(){
 if (COLOR.a>.5) COLOR.rgb*=INSTANCE_CUSTOM.rgb;
 float leaf=COLOR.a;
 foliage_normal=normalize(mat3(MODEL_MATRIX)*NORMAL);
 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 pos=w;

 float wind=sin(TIME*1.3+w.x*.37+w.z*.41)+.4*cos(TIME*2.0+w.z*1.3);
 VERTEX.x+=wind*leaf*clamp(VERTEX.y*.009,0.,.010);
 VERTEX.y+=wind*leaf*.002;
}
void fragment(){
 if(COLOR.a>.5) NORMAL=normalize(mat3(VIEW_MATRIX)*foliage_normal);
 else if(!FRONT_FACING) NORMAL=-NORMAL;
 float leaf=COLOR.a;
 float dist=distance(pos,CAMERA_POSITION_WORLD);
 vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
 float face=abs(dot(NORMAL,VIEW));
 NORMAL=normalize(mix(NORMAL,up,leaf*.43));
 vec2 uv=pos.xz+pos.y*vec2(.46,.84);
 float broad=texture(clusters,uv*.0625).r;
 float fine=texture(clusters,(pos.zy-pos.x*vec2(.78,-.64))*.19).r;
 float t=1.-smoothstep(35.,124.,dist);
 float fleck=texture(clusters,uv*.48).r;
 float porous=(.32+.18*(1.-smoothstep(.04,.53,face)))*t;
 if(leaf>.5 && mix(fine,fleck,.48)<porous)discard;
 float dapple=clamp(1.+.85*(broad-.5)+.77*(fine-.5)+.95*(fleck-.5)*t,.49,1.50);
 vec3 lit=mix(vec3(.68,.81,.72),vec3(1.15,1.09,.85),broad);
 float bark=.72+.34*texture(clusters,vec2(pos.x+pos.z,pos.y*.10)*.5).r;
 vec3 base=COLOR.rgb*mix(vec3(bark),lit*dapple*.83,leaf);
 ALBEDO=mix(base,vec3(.78,.85,.92),winter*leaf*.82);
 EMISSION=base*.066*leaf;
 ROUGHNESS=.89;
 BACKLIGHT=base*.45*leaf;
}
"""
	shader_mat.shader=sh
	var pattern=FastNoiseLite.new()
	pattern.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	pattern.frequency=.094
	pattern.fractal_octaves=4
	pattern.seed=1588
	var tex=pattern.get_seamless_image(384,384)
	tex.generate_mipmaps()
	shader_mat.set_shader_parameter("clusters",ImageTexture.create_from_image(tex))

func tri(a,b,c,tint):
	var normal=(c-a).cross(b-a).normalized()
	mesh_tool.set_normal(normal)
	mesh_tool.set_color(tint)
	for v in [a,b,c]:
		if smooth_leaf:mesh_tool.set_normal((v-anchor).normalized())
		mesh_tool.add_vertex(v)

func limb(a,b,r,t,col):
	var n=(b-a).normalized()
	var v=n.cross(Vector3.FORWARD).normalized()
	var u=n.cross(v)
	for i in 5:
		var p=i*TAU/5
		var q=(i+1)*TAU/5
		var d=v*cos(p)+u*sin(p)
		var e=v*cos(q)+u*sin(q)
		var k=col.lerp(Color(0.015,0.010,0.005,0),rng.randf_range(0.0,.38))
		k.a=0
		tri(a+d*r,b+d*t,a+e*r,k)
		tri(a+e*r,b+d*t,b+e*t,k)

func crown(center,r,col,faraway,compact=false):
	anchor=center
	smooth_leaf=true
	var peak=center+Vector3.UP*r.y
	var low=center-Vector3.UP*r.y*.85
	var last=[]
	var count=4 if compact else (5 if faraway else 8)
	var layers=2 if faraway else 3
	for j in layers:
		var ring=[]
		var ang=PI*(j+1)/(layers+1)
		for i in count:
			var yaw=TAU*(i+.3*(j%2))/count
			var rad=sin(ang)*rng.randf_range(.78,1.22)
			ring.append(center+Vector3(cos(yaw)*rad,cos(ang)+rng.randf_range(-.14,.14),sin(yaw)*rad)*r)
		for i in count:
			var a=ring[i]
			var b=ring[(i+1)%count]
			var shade=col*(rng.randf_range(.82,1.16)*(1.32-j*.68/layers))
			shade.a=1
			if j==0: tri(peak,a,b,shade)
			if j==layers-1: tri(low,b,a,shade)
			if j!=0:
				tri(a,last[(i+1)%count],b,shade)
				tri(last[i],last[(i+1)%count],a,shade)
		last=ring
	smooth_leaf=false

func create_tree(kind,faraway,minimum=false):
	mesh_tool=SurfaceTool.new()
	mesh_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed=733+kind
	var slim=kind==1
	if kind==2:
		var columns=2 if minimum else 4
		var size=Vector3(.39 if minimum else .25,.51,.37)
		for j in columns*2:
			var x=(j%columns+.5)/columns-.5
			var z=(floori(float(j)/columns)-.5)*.41
			crown(Vector3(x,.46,z),size,Color.WHITE*rng.randf_range(.72,1.03),true,true)
	else:
		var r=.013 if slim else .032
		var trunk=Color(.75,.71,.60,0)
		if faraway:
			limb(Vector3.ZERO,Vector3.UP*.56,.021,.014,bark)
		else:
			limb(Vector3.ZERO,Vector3.UP*.129,.023,.020,trunk)
			limb(Vector3.UP*.129,Vector3(r,.48,0),.02,.015,bark)
			limb(Vector3(r,.48,0),Vector3(0,.91,0),.015,.004,bark)
		var num=(3 if minimum else 4) if faraway else 11
		for j in num:
			var a=2.4*j+.37*kind
			var dir=Vector3(cos(a),0,sin(a))
			var u=float(j)/num
			var leaf_pos=dir*(.25-.20*u)*(.41 if slim else 1.03)+Vector3.UP*((.45+u*.51) if slim else (.51+u*.357))
			var branch=Vector3(r*.72,.27+u*.32,0)
			var middle=branch.lerp(leaf_pos,.53)-Vector3.UP*.032
			if not faraway:
				limb(branch,middle,.012,.007,bark)
				limb(middle,leaf_pos,.007,.003,bark)
			var size=Vector3(.209,.182,.206)*rng.randf_range(.9,1.18)
			if slim:size*=Vector3(.61,1.16,.61)
			if faraway:size*=Vector3(1.47,1.42,1.47) if minimum else Vector3(1.36,1.32,1.36)
			crown(leaf_pos,size,Color.WHITE*(.54+.54*u),faraway,faraway)
	var m=mesh_tool.commit()
	m.surface_set_material(0,shader_mat)
	return m

var owner_game
var tree_count=0
func plant(x,z,h,kind,base_y=0.):
	if base_y==0.:base_y=owner_game.lakeside.bank_height(x,z)
	var upright=kind==6
	var key=Vector3i(floori(x/118),floori(z/118),1 if upright else 0)
	if not flora.has(key):flora[key]=[]
	# Stable individual variation, with a gradual rise over the outer 50 m.
	var edge=minf(minf(x+729.,1280.-x),minf(z+1120.,365.-z))
	var rim=1.-smoothstep(8.,56.,edge)
	var age=sin(x*31.17+z*7.81)*.13+cos(z*2.13-x*10.21)*.07
	var nominal=h*(1.24 if upright else 1.09)
	var size=clampf(nominal*(.965+age+rim*.225),5.9,22.8)
	var width=clampf(nominal*(.95+.61*age+.134*sin(x*.87+z*.3)+rim*.024),5.6,19.5)
	var basis=Basis(Vector3.UP,fmod(abs(x+z),6.28)).scaled_local(Vector3(width,size,width))
	var tr=Transform3D(basis,Vector3(x,base_y,z))
	flora[key].append([tr,kind])
	tree_count+=1
	var f=owner_game.festival
	var auto=f.current==null
	if auto:f.begin(Vector3(x,base_y+3,z),"tree")
	f.current.height=size
	f.current.crown=width*(.18 if upright else .36)
	f.current.stem=maxf(.40,width*.031)
	f.index[tr]=f.current
	if auto:f.current=null
	return size

func hedge(p,angle,length,width,h,tone):
	var key=Vector3i(floori(p.x/118),floori(p.y/118),2)
	if not flora.has(key):flora[key]=[]
	var b=Basis(Vector3.UP,angle).scaled_local(Vector3(length,h,width))
	flora[key].append([Transform3D(b,Vector3(p.x,0.,p.y)),7+tone])

func bake(world):
	var variants=[]
	# Reuse both MultiMesh slots. Only their shared prototype meshes change.
	for i in 2:
		variants.append([create_tree(i,false),create_tree(i,true),create_tree(i,true,true)])
	hedge_meshes=[create_tree(2,false),create_tree(2,false,true)]
	variants.append(hedge_meshes)
	for key in flora:
		var shrub=key.z==2
		if flora[key].is_empty():continue
		for lod in (1 if shrub else 2):
			var group=MultiMesh.new()
			group.transform_format=MultiMesh.TRANSFORM_3D
			group.use_custom_data=true
			group.mesh=variants[key.z][lod]
			group.instance_count=flora[key].size()
			for i in group.instance_count:
				var pair=flora[key][i]
				var tr=pair[0]
				group.set_instance_transform(i,tr)
				var c=colors[pair[1]]*(.98+.15*sin(tr.origin.x*4.17+tr.origin.z*1.7))
				group.set_instance_custom_data(i,c)
				if not shrub:world.festival.register(group,i,tr)
			var inst=MultiMeshInstance3D.new()
			inst.multimesh=group
			if lod==0:
				if shrub:hedge_groups.append(inst)
				else:detail_groups.append([group,variants[key.z]])
				inst.visibility_range_end=248 if shrub else 137
				inst.visibility_range_end_margin=6
			else:
				distant_groups.append([group,variants[key.z]])
				inst.visibility_range_begin=137
				inst.visibility_range_begin_margin=6
				inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(inst)
			all.append(inst)
	flora.clear()

func reduce_detail(on):
	# Keep the transforms and object handles stable when C toggles geometry cost.
	for entry in detail_groups:
		entry[0].mesh=entry[1][1 if on else 0]
	for entry in distant_groups:
		entry[0].mesh=entry[1][2 if on else 1]
	for inst in hedge_groups:
		inst.multimesh.mesh=hedge_meshes[1 if on else 0]
		inst.visibility_range_end=125 if on else 248
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
