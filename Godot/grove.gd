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
# Natural North China (Shandong) campus tree palette: rich greens with subtle warm autumn accents
var palette=["3d6b40","748d42","30583c","a98436","995441","577c42","2a5746"]

func _init():
	var sh=Shader.new()
	sh.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float winter;
varying vec3 pos;
void vertex(){
 float leaf=COLOR.a;
 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 pos=w;
 float wind=sin(TIME*1.3+w.x*.37+w.z*.41)+.4*cos(TIME*2.0+w.z*1.3);
 VERTEX.x+=wind*leaf*clamp(VERTEX.y*.009,0.,.010);
 VERTEX.y+=wind*leaf*.002;
}
void fragment(){
 if (!FRONT_FACING) NORMAL=-NORMAL;
 NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz,COLOR.a*.46));
 float face=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float nearleaf=1.-smoothstep(14.,54.,distance(pos,CAMERA_POSITION_WORLD));
 float leafnoise=fract(52.982*fract(dot(floor((pos.xy+pos.z)*6.5),vec2(.06711,.00583))));
 if(COLOR.a>.5 && leafnoise<nearleaf*(.065+.40*(1.-smoothstep(.0,.42,face))))discard;
 float light=.72+.14*sin(pos.x*2.9+pos.y*1.8)*sin(pos.z*3.7+pos.y);
 float fleck=fract(52.982*fract(dot(floor((pos.xz+pos.y)*16.),vec2(.06711,.00583))));
 light+=.46*(fleck-.5)*(1.-smoothstep(18.,78.,distance(pos,CAMERA_POSITION_WORLD)));
 // Soft sunlit canopy glow instead of flat emissive wash
 EMISSION=COLOR.rgb*.038*COLOR.a;
 ALBEDO=mix(COLOR.rgb*light,vec3(.78,.85,.92),winter*COLOR.a*.82);
 ROUGHNESS=.84;
 BACKLIGHT=COLOR.rgb*.38*COLOR.a;
}
"""
	shader_mat.shader=sh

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
	for i in 7:
		var p=i*TAU/7
		var q=(i+1)*TAU/7
		var d=v*cos(p)+u*sin(p)
		var e=v*cos(q)+u*sin(q)
		var k=col.lerp(Color(0.015,0.010,0.005,0),rng.randf_range(0.0,.38))
		k.a=0
		tri(a+d*r,b+d*t,a+e*r,k)
		tri(a+e*r,b+d*t,b+e*t,k)

func crown(center,r,col,faraway):
	anchor=center
	smooth_leaf=true
	var peak=center+Vector3.UP*r.y
	var low=center-Vector3.UP*r.y*.85
	var last=[]
	var count=6 if faraway else 9
	var layers=2 if faraway else 4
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
	if faraway:return
	# Irregular leaf silhouettes around the sunlit crown.
	for i in 48:
		var a=rng.randf()*TAU
		var el=rng.randf_range(-.98,1.14)
		var v=Vector3(cos(a)*cos(el),sin(el),sin(a)*cos(el))
		var p=center+v*r*rng.randf_range(.84,1.18)
		var k=col*rng.randf_range(.85,1.72)
		k.a=1
		var side=Vector3(-sin(a),0,cos(a))*.023
		var up=Vector3.UP*rng.randf_range(.018,.038)
		tri(p-side,p+up+v*.017,p+side,k)
		tri(p+side,p-up+v*.013,p-side,k)

func create_tree(kind,faraway):
	mesh_tool=SurfaceTool.new()
	mesh_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed=733+kind
	var base=Color(palette[kind]).srgb_to_linear()
	var r=rng.randf_range(.015,.038)
	# Subtle whitewashed lower trunk (authentic Chinese university campus detail!)
	limb(Vector3.ZERO,Vector3.UP*.145,.034,.028,Color(.66,.64,.59,0))
	limb(Vector3.UP*.145,Vector3(r,.54,0),.028,.017,bark)
	limb(Vector3(r,.54,0),Vector3(0,.91,0),.017,.004,bark)
	var num=5 if faraway else 14
	for j in num:
		var a=2.4*j+.37*kind
		var dir=Vector3(cos(a),0,sin(a))
		var u=float(j)/num
		var leaf_pos=dir*(.25-.18*u)*(.62 if kind==6 else 1.04)+Vector3.UP*(.52+u*.43)
		var branch=Vector3(r*.72,.32+u*.32,0)
		var middle=branch.lerp(leaf_pos,.53)-Vector3.UP*.042
		if not faraway:
			limb(branch,middle,.016,.009,bark)
			limb(middle,leaf_pos,.009,.004,bark)
			limb(middle,leaf_pos+Vector3(.052,.051,-.019),.006,.003,bark)
		var size=Vector3(.188,.162,.182)*rng.randf_range(.82,1.26)
		if kind==6: size*=Vector3(.72,1.32,.72)
		if faraway: size*=1.36
		crown(leaf_pos,size,base*(.56+.68*u),faraway)
	var m=mesh_tool.commit()
	m.surface_set_material(0,shader_mat)
	return m

var owner_game
func plant(x,z,h,kind,base_y=0.):
	if base_y==0.: base_y=owner_game.lakeside.bank_height(x,z)
	var key=Vector3i(floori(x/106),floori(z/106),kind)
	if not flora.has(key): flora[key]=[]
	var transform=Transform3D(Basis(Vector3.UP,fmod(abs(x+z),6.28)).scaled(Vector3.ONE*h),Vector3(x,base_y,z))
	flora[key].append(transform)
	var f=owner_game.festival
	var auto=f.current==null
	if auto:f.begin(Vector3(x,base_y+3,z),"tree")
	f.index[transform]=f.current
	if auto:f.current=null

func bake(world):
	var variants=[]
	for i in palette.size():variants.append([create_tree(i,false),create_tree(i,true)])
	for key in flora:
		for lod in 2:
			var group=MultiMesh.new()
			group.transform_format=MultiMesh.TRANSFORM_3D
			group.mesh=variants[key.z][lod]
			group.instance_count=flora[key].size()
			for i in group.instance_count:
				group.set_instance_transform(i,flora[key][i])
				world.festival.register(group,i,flora[key][i])
			var inst=MultiMeshInstance3D.new()
			inst.multimesh=group
			if lod==0:
				inst.visibility_range_end=128
				inst.visibility_range_end_margin=6
			else:
				inst.visibility_range_begin=128
				inst.visibility_range_begin_margin=6
				inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(inst)
			all.append(inst)
	flora.clear()
