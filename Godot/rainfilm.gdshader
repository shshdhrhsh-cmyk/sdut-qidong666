shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, blend_mix;
#include "res://reflection.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 haze : source_color;
varying vec3 world;
varying float upward;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	upward=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
	VERTEX.y+=.001/max(.0001,length(MODEL_MATRIX[1].xyz));
}
void fragment(){
	vec3 delta=CAMERA_POSITION_WORLD-world;
	float d=length(delta);
	if(upward<.65 || d>100. || world.y>.32) discard;
	vec2 uv=world.xz;
	float field=texture(grain,uv*.0038).r;
	float rill=texture(grain,uv*.022).r;
	float stone=texture(grain,uv*.235).r;
	float pool=smoothstep(.41,.66,.72*field+.24*rill+.04*stone);
	float coverage=(1.-smoothstep(48.,99.,d))*(.07+.9*pool);
	if(coverage<.015) discard;
	vec2 cell=uv*2.9;
	vec2 seed=floor(cell);
	float cycle=fract(sin(dot(seed,vec2(81.3,16.71)))*734.7+TIME*1.95);
	vec2 v=fract(cell)-.5;
	float ring=(1.-cycle)*sin(57.*(length(v)-cycle*.42))*exp(-55.*abs(length(v)-cycle*.42));
	vec2 tilt=vec2(stone-.5,rill-.5)*(.097-.079*pool)+v*ring*.143;
	vec3 normal=normalize(vec3(tilt.x,1.,tilt.y));
	vec3 ray=reflect(-delta/d,normal);
	vec4 bank=shore(VERTEX,mat3(VIEW_MATRIX)*ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,VIEW_MATRIX[1].xyz);
	vec3 reflection=mix(haze*.61,bank.rgb*.93,bank.a);
	float fresnel=pow(clamp(1.-abs(dot(delta/d,normal)),.0,1.),3.);
	ALBEDO=reflection;
	ALPHA=coverage*(.15+.58*fresnel);
}