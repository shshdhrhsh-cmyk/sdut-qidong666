shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;

#include "res://reflection.gdshaderinc"
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform vec3 sunshine;
uniform vec3 high_sky : source_color;
uniform vec3 skycolor : source_color;
uniform float rain;
uniform float afterglow;
uniform float winter;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 u=world.xz;
	vec3 v=normalize(CAMERA_POSITION_WORLD-world);
	float dist=distance(world,CAMERA_POSITION_WORLD);
	float close=1.-smoothstep(7.,85.,dist);
	vec2 wind=vec2(.0041,.0024)*TIME;
	vec2 q=vec2(.935*u.x-.354*u.y,.354*u.x+.935*u.y);
	float body=texture(ripples,u*.0012).r;
	float roll=texture(ripples,q*vec2(.009,.022)+wind).r-.5;
	float wave=texture(ripples,q*vec2(.026,.094)-wind*3.1+roll*.006).r-.5;
	float crosswave=texture(ripples,u*vec2(.13,.051)+wind*4.9).r-.5;
	float wind_rain=texture(ripples,u*.25+wind*11.).r-.5;
	vec2 slope=vec2(roll*.67+crosswave*.53,wave+.48*roll+crosswave*.23);
	slope+=vec2(.64,-.84)*wind_rain*rain;
	vec3 normal=normalize(vec3(slope.x*.083,1.,slope.y*.105));
	vec3 r=reflect(-v,normal);
	float day=1.-afterglow;
	vec3 sky=mix(skycolor,high_sky,smoothstep(.0,.6,r.y));
	float cloud=texture(ripples,r.xz*.041+vec2(r.y*.064,wind.x*.23)).r;
	sky=mix(sky,vec3(.89,.93,.98),smoothstep(.49,.78,cloud)*.65*day);
	float sun=max(dot(sunshine,r),0.);
	sky+=vec3(1.,.79,.47)*(.56*pow(sun,13.)+1.16*pow(sun,80.))*(1.-rain)*(1.-winter)*day;
	vec3 water=mix(vec3(.012,.043,.04),vec3(.045,.128,.094),body);
	water*=.58+day*.54+.21*wave;
	vec3 reflection=sky*.73;
	if(v.y<.78 && dist<290. && r.y>.002){
		vec4 bank=shore(VERTEX,mat3(VIEW_MATRIX)*r,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,VIEW_MATRIX[1].xyz);
		reflection=mix(reflection,bank.rgb*.81,bank.a*(1.-smoothstep(213.,290.,dist)));
	}
	float fres=.045+.91*pow(1.-max(.0,dot(normal,v)),4.);
	vec3 radiance=mix(water,reflection,.14+.74*fres);
	radiance+=vec3(1.,.86,.6)*pow(sun,1460.)*2.84*(1.-rain)*(1.-winter)*day;
	radiance+=vec3(.024,.032,.029)*max(0.,wind_rain)*rain*close;
	ALBEDO=mix(radiance,skycolor,1.-exp(-dist*(.00064+.00176*rain+.00142*winter)));
}