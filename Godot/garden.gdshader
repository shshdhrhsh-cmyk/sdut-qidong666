shader_type spatial;
render_mode cull_disabled;
uniform vec4 tone : source_color;
uniform sampler2D spray : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform bool blooms=false;
uniform int season=1;
uniform float winter=0.;
uniform float rain=0.;
uniform bool economy=false;
varying vec3 p;
varying vec3 wn;
varying vec3 local;
void vertex(){
	vec3 base=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 phase=base.zxy*vec3(5.,4.,7.)+base.yzx*vec3(4.,13.,7.);
	float branch=sin(phase.x)*cos(phase.y)+.66*sin(phase.z*3.);
	vec3 scale=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local=VERTEX;
	VERTEX+=NORMAL*min(vec3(.046),.065/max(vec3(.13),scale))*branch;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float rnd(vec2 v){return fract(52.982*fract(dot(v,vec2(.06711,.00583))));}
void fragment(){
	float d=distance(CAMERA_POSITION_WORLD,p);
	vec3 w=pow(abs(wn),vec3(3.));
	w/=max(.001,dot(w,vec3(1.)));
	vec2 uv=abs(wn.y)>.56?p.xz:(abs(wn.x)>.68?p.yz:p.xy);
	float detail=1.-smoothstep(12.,economy?24.:62.,d);
	float facing=abs(dot(NORMAL,VIEW));
	float noise=texture(grain,(p.xz-p.y*.37)*.21).r;
	float shoot=texture(grain,uv*vec2(.88,.69)).r;
	float leaf=texture(spray,uv*1.6).r;
	if(detail>.01 && !economy){
		leaf=dot(w,vec3(texture(spray,p.zy*1.88).r,texture(spray,p.xz*1.91).r,texture(spray,p.xy*1.82).r));
		leaf+=texture(spray,(uv+vec2(.28,.38))*.86).r*.52;
	}
	if(!economy && (noise*.35+shoot*.42+leaf*.33)<(.224+.16*(1.-smoothstep(.05,.55,facing)))*detail)discard;
	float light=clamp(.68+.62*local.y+.54*(noise-.35)+.63*(shoot-.48)+.40*leaf,.12,1.33);
	vec3 green=blooms?vec3(.055,.105,.024):tone.rgb;
	vec3 c=green*mix(vec3(.54,.7,.59),vec3(1.07,1.,.74),noise);
	c*=light*(.68+1.18*leaf);
	if(blooms && season!=3){
		vec2 cell=uv*vec2(18.,17.);
		cell.x+=floor(cell.y)*.48;
		float seed=rnd(floor(cell));
		vec2 q=fract(cell)-.5;
		q+=.23*vec2(seed-.5,rnd(floor(cell)+1.)-.5);
		float len=length(q);
		float angle=atan(q.y,q.x);
		float flower=1.-smoothstep(.275,.39,len-.085*cos(angle*5.+seed*9.));
		flower*=smoothstep(.22,.3,seed)*smoothstep(-.5,.12,local.y+noise*.62);
		vec3 petal=mix(tone.rgb*(.43+.6*seed),vec3(.65,.28,.03),1.-smoothstep(.01,.12,len));
		c=mix(c,petal*light,mix(.31,flower,detail));
	}
	if(season==0)c*=vec3(1.02,1.1,1.08);
	if(season==2)c*=vec3(1.37,.86,.77);
	if(season==3)c=mix(c*.66,vec3(.14,.104,.045)*light,.44);
	c*=1.-rain*.34;
	float snow=smoothstep(.13,.89,wn.y+noise*.37+shoot*.33);
	ALBEDO=mix(c,vec3(.68,.73,.81)*(.72+.54*noise),snow*winter);
	ROUGHNESS=.86-.23*rain;
	BACKLIGHT=c*.23;
}