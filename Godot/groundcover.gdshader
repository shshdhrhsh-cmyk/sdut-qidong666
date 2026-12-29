shader_type spatial;
render_mode cull_disabled;
uniform bool fallen=false;
uniform float snow=0.;
uniform float rain=0.;
uniform int season=1;
varying float shade;
varying vec3 pos;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	shade=fract(sin(dot(root.xz,vec2(8.14,13.67)))*865.96);
	float d=distance(root,CAMERA_POSITION_WORLD);
	float scale=1.-smoothstep(19.,43.,d);
	if(fallen){
		if(season==1 && shade<.70)scale=0.;
		if(season==0 && shade<.37)scale=0.;
		if(season==3 && shade<.42)scale=0.;
		scale*=1.-snow;
		VERTEX.y+=.53*abs(UV.x-.5)+.36*UV.y;
		VERTEX*=scale*(season==0?.63:.9);
	}else{
		float tip=COLOR.g;
		float breeze=.023*sin(root.x*.4+VERTEX.z+TIME*2.43+root.z*.66);
		VERTEX.x+=tip*breeze;
		VERTEX.y*=scale*(1.-snow)*(season==3?.56:1.);
	}
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 c;
	if(fallen){
		float mid=abs(UV.x-.5+.069*sin(6.28*UV.y));
		float edge=pow(max(.0,sin(3.14159*UV.y)),.82)*.43;
		if(mid>edge+sin(UV.y*53.)*.024)discard;
		c=mix(vec3(.28,.064,.019),vec3(.8,.41,.07),shade);
		if(season==0)c=mix(vec3(.96,.38,.52),vec3(.99,.82,.83),shade);
		if(season==1)c*=vec3(.58,.68,.34);
		if(season==3)c*=.48;
		c*=.79+.31*UV.y+.17*(1.-smoothstep(.0,.037,mid));
	}else{
		c=mix(vec3(.078,.139,.041),vec3(.189,.274,.042),shade);
		if(season==0)c*=vec3(1.06,1.19,1.23);
		if(season==2)c=mix(c,vec3(.36,.164,.031),.61);
		if(season==3)c=vec3(.21,.161,.091);
		c*=COLOR.r*(.45+COLOR.g*.86);
		BACKLIGHT=c*.24;
		NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,.71));
	}
	ALBEDO=c*(1.-rain*.26);
	ROUGHNESS=.82-rain*.21;
}