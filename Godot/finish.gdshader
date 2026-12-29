shader_type spatial;
uniform vec4 tone:source_color;
uniform int mode;
uniform bool economy = false;
uniform bool blue_glass = false;
uniform sampler2D woodland : hint_default_black,filter_linear_mipmap,repeat_disable;
uniform float afterglow=0.;
uniform float rain=0.;
uniform float winter=0.;
uniform int season=1;
uniform vec3 skycolor:source_color;
varying vec3 p;
varying vec3 wn;
uniform sampler2D scan:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D micro:hint_default_white,filter_linear_mipmap,repeat_enable;
uniform vec3 high_sky:source_color;
uniform vec3 sunshine;
varying vec3 local_m;
varying vec3 dims;

void vertex(){
	dims=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_m=VERTEX*dims;
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash(vec2 v){
	vec3 q=fract(vec3(v.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
}
float n(vec2 pos){
	vec2 i=floor(pos);vec2 u=fract(pos);u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float fbm(vec2 pos){
	float f=0.;float a=.5;
	for(int i=0;i<2;i++){f+=n(pos)*a;pos=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*pos;a*=.5;}
	// Keep mean brightness when omitting the highest octave.
	if(economy) return f + .0625;
	return f + n(pos)*a;
}
float seam(vec2 st,float half_joint) {
	vec2 span=max(fwidth(st),vec2(.001));
	vec2 edge=.5-abs(fract(st)-.5);
	vec2 reach=.5*span-edge;
	vec2 cut=clamp((reach+half_joint)/span,0.,1.)-clamp((reach-half_joint)/span,0.,1.);
	return max(cut.x,cut.y)*(1.-smoothstep(.22,.82,max(span.x,span.y)));
}

void fragment(){
	vec3 c=tone.rgb;
	vec2 u=p.xz;
	vec3 vv=normalize(CAMERA_POSITION_WORLD-p);
	float dist=length(CAMERA_POSITION_WORLD-p);
	float nd=1.-smoothstep(12.,economy?32.:86.,dist);
	float md=1.-smoothstep(55.,economy?125.:300.,dist);
	float far_ao=1.-smoothstep(.1,2.8,max(0.,p.y));
	float patch_n=0.48;
	if(mode<3 || rain>.0 || mode==8)patch_n=fbm(u*.093);
	float wet=rain*(.33+.67*smoothstep(.32,.72,patch_n));
	bool horizontal=abs(wn.y)>.66;
	vec3 across=horizontal?vec3(1.,0.,0.):normalize(cross(vec3(0.,1.,0.),wn));
	vec3 down=horizontal?vec3(0.,0.,1.):vec3(0.,-1.,0.);
	vec2 face=vec2(dot(p,across),dot(p,down));
	// Centre the projected grid on the building plane, not each individual pane.
	vec2 uv=face;
	float bump=0.;
	float rough=.86;
	float rough_mix=.0;
	SPECULAR=.32;
	if(mode==11){
		// Longitudinal ribs on guiding tiles, with flat joints between units.
		float along=dims.x>dims.z ? local_m.x:local_m.z;
		float lateral=dims.x>dims.z ? local_m.z:local_m.x;
		vec2 grid=vec2(along/.31,lateral/.066);
		float ribs=1.-smoothstep(.14,.24,abs(fract(grid.y+.5)-.5));
		ribs*=smoothstep(.035,.102,.5-abs(fract(grid.x)-.5));
		float tile=1.-smoothstep(.0,.018,.5-abs(fract(grid.x)-.5));
		uv=face*.57;
		float grit=texture(scan,uv).r;
		c*=vec3(.80,.86,.99)*(.77+.71*grit)*(.93+nd*(.22*ribs-.46*tile));
		c*=1.-.37*wet;
		c=mix(c,vec3(.67,.72,.79),winter*.78);
		rough=.78-wet*.44;
		bump=.43;
		if(nd>.0 && horizontal){
			vec3 right=dims.x>dims.z?vec3(0.,0.,1.):vec3(1.,0.,0.);
			NORMAL=normalize(mat3(VIEW_MATRIX)*(wn+right*(sin(grid.y*6.283)*.34*ribs*nd)));
			bump=0.;
		}
	}else if(mode==12){
		vec3 weights=pow(abs(wn),vec3(3.));
		weights/=max(.001,dot(weights,vec3(1.)));
		float fleck=dot(weights,vec3(texture(scan,p.yz*.44).r,texture(scan,p.xz*.44).r,texture(scan,p.xy*.44).r));
		float rock=fbm(p.xz*1.92+p.y*1.3);
		c*=.43+1.29*fleck+.49*rock;
		c=mix(c*.37,c,smoothstep(.09,.52,p.y+rock*.19));
		c*=1.-.42*wet;
		c=mix(c,vec3(.68,.75,.81),winter*smoothstep(.0,.7,wn.y));
		rough=.71-.38*wet;
		uv=face*.44;
		bump=.65;
	}else if(mode==0){
		// Larger flagstones on the forecourts, smaller permeable pavers on footpaths.
		float scale=(min(dims.x,dims.z)<6.0)?1.78:3.55;
		uv=face/scale;
		vec3 slab=texture(scan,uv).rgb;
		float grime=n(u*.43)*.21+patch_n*.16;
		c=mix(vec3(.25,.245,.23),slab*vec3(1.07,1.16,1.29),.87);
		c*=.79+grime;
		// Soft contact at the four raised planters; dimensions follow forecourt().
		if(abs(p.x)<50. && abs(p.z-14.3)<6.) {
			vec2 q=vec2(min(abs(abs(p.x)-24.),abs(abs(p.x)-39.)),abs(p.z-14.3));
			float edge=length(max(vec2(0.),q-vec2(5.2,3.1)));
			c*=.58+.42*smoothstep(.0,.57,edge);
			float under=1.-smoothstep(.33,.61,abs(q.y-3.71));
			c*=1.-.24*under*(1.-smoothstep(4.5,4.85,q.x));
		}
		vec2 zones=face/(scale*2.);
		c*=1.-.30*seam(zones,.003);
		c=mix(c,vec3(.70,.75,.79),winter*(.38+.54*patch_n));
		c*=1.-wet*.47;
		bump=.53;
		rough=.76-.61*wet;
		rough_mix=.35;
	}else if(mode==1 || mode==8){
		uv=face*.265;
		vec2 alt=mat2(vec2(.8,.6),vec2(-.6,.8))*uv*.48;
		vec3 grain=texture(scan,uv).rgb;
		float pattern=n(u*.167);
		float stone=mix(grain.g,texture(scan,alt).g,.38+.47*pattern);
		float along=dims.x>dims.z ? local_m.z:local_m.x;
		float margin=min(dims.x,dims.z)*.5-abs(along);
		float road=step(9.,min(dims.x,dims.z))*step(26.,max(dims.x,dims.z));
		// Broad wear under tyres, sediment near the drainage channel.
		float track=abs(abs(along)-3.85);
		float wheel=1.-smoothstep(.04,.58,abs(track-.89));
		float edge=1.-smoothstep(0.,1.8,margin);
		float tar=clamp(.055+(stone-.105)*.48,.014,.18);
		c=vec3(.94,1.,1.05)*tar*(.79+.34*patch_n+.09*pattern);
		c*=1.-road*(.14*wheel+.25*edge);
		c+=.021*edge*road*pattern;
		if(mode==8){
			float worn=1.-smoothstep(.011,.068,grain.r);
			c=mix(vec3(.52,.50,.44)*tone.rgb*1.5,c,.045+.51*worn);
			c*=.82+.29*pattern;
		}
		float puddle=smoothstep(.46,.57,patch_n*.79+.21*pattern)*rain;
		c*=1.-wet*.56;
		c=mix(c,vec3(.70,.76,.83),winter*smoothstep(.33,.67,patch_n-wheel*road*.17));
		bump=(.55-.38*wet)*(1.-.95*puddle);
		rough=mix(.88-wet*.54,.145,puddle);
		rough_mix=.33*(1.-puddle);
		SPECULAR=.48;
	}else if(mode==2){
		uv=u/2.72;
		float large=n(u*.024);
		float turf=texture(scan,uv).g;
		float change=n(u*.57);
		float meadow=.44*large+.32*patch_n+.24*change;
		float bed=texture(woodland,(u+vec2(750.,1140.))/vec2(2048.,1536.)).r;
		c=mix(vec3(.039,.081,.022),vec3(.126,.18,.044),smoothstep(.17,.81,meadow));
		c=mix(c,vec3(.206,.157,.064),smoothstep(.51,.73,meadow-.16*wet)*.75);
		c*=clamp(.96+3.8*(turf-.12)+.27*(change-.48),.47,1.83);
		if(season==0)c*=vec3(1.06,1.18,1.13);
		if(season==2)c=mix(c,c*vec3(1.76,.83,.62),.58+.39*meadow);
		if(season==3)c=mix(c,vec3(.21,.144,.076)*(.56+meadow),.68);
		c*=mix(vec3(1.),vec3(.40,.52,.34),bed)*(1.-.27*wet);
		c=mix(c,vec3(.78,.84,.91)*(.85+.9*turf),winter*(.76+.20*patch_n));
		rough=.94-.12*wet;
		bump=.87;
	}else if(mode==3){
		uv=face/2.87;
		vec3 baked=texture(scan,uv).rgb;
		float lightness=dot(baked,vec3(.5,.4,.1));
		c*=clamp(.83+(lightness-.083)*3.4,.55,1.72);
		c*=mix(vec3(.96,.86,.81),vec3(.87,.99,1.06),smoothstep(.06,.20,lightness));
		c*=(1.-.39*far_ao)*(1.-.34*wet);
		rough=.79-.36*wet;
		bump=.77;
		rough_mix=.36;
	}else if(mode==4){
		// Crossing capillary ripples perturb the specular response. Sky comes from
		// the environment; only the underwater body colour goes into diffuse.
		vec2 q=mat2(vec2(.894,.447),vec2(-.447,.894))*u*vec2(.51,1.31)+vec2(.13,-.32)*TIME;
		float coarse=fbm(q)-.439;
		float fine=fbm(u*vec2(2.91,4.65)+TIME*vec2(-.33,.54))-.439;
		fine+=.45*sin(u.x*6.3+u.y*14.3+coarse*12.+TIME*2.8)*nd;
		vec2 tilt=vec2(coarse+.6*fine,fbm(q.yx*1.67+3.57)-.439-fine*.64);
		vec3 wave=normalize(vec3(tilt.x*.078,1.,tilt.y*.128));
		NORMAL=normalize(mat3(VIEW_MATRIX)*wave);
		float body=n(u*.047);
		c=mix(vec3(.009,.04,.037),vec3(.028,.095,.084),body);
		float horizon=clamp(1.-abs(dot(vv,wave)),0.,1.);
		c*=.95-.51*horizon;
		rough=.179+.14*rain+.024*coarse;
		vec3 refl_dir=reflect(-vv,wave);
		float glint=pow(max(0.,dot(sunshine,refl_dir)),680.);
		EMISSION=vec3(1.,.68,.38)*glint*(1.-rain)*(1.-afterglow)*.8;
		METALLIC=.095;
		SPECULAR=.64;
	}else if(mode==5){
		// Rooms behind glazing: two virtual depth planes offset by view angle.
		vec2 gl=vec2(face.x,p.y);
		float up=horizontal?1.:0.;
		float tall=step(3.35,dims.y);
		float cosine=clamp(abs(dot(wn,vv)),.0,1.);
		float fres=pow(1.-cosine,4.);
		vec2 size=tall>.5?vec2(1.62,1.97):vec2(1.04,max(.8,dims.y));
		vec2 tile=gl/size;
		if(tall<.5)tile.y=local_m.y/size.y+.5;
		float frame=seam(tile,.015);
		float jitter=hash(floor(tile));
		vec2 unit=vec2(gl.x/3.84,(p.y-.25)/3.7);
		vec2 room=floor(unit);
		float seed=hash(room);
		vec2 view=vec2(dot(across,vv),vv.y)/max(.24,cosine);
		vec2 inside=fract(unit-view*.082);
		vec2 curtain=fract(unit-view*.018);
		float drape=1.-smoothstep(.01,.036,min(curtain.x,1.-curtain.x)-seed*.28);
		float blind=smoothstep(.49,.54,seed)*smoothstep(.22,.29,curtain.y-seed*.48);
		float slats=.9+.10*cos(244.*curtain.y)*nd;
		vec3 room_c=mix(vec3(.009,.016,.021),vec3(.065,.075,.072),seed);
		room_c+=vec3(.14,.126,.098)*(blind*slats+.36*drape)*md;
		room_c*=.6+.4*smoothstep(.0,.23,inside.y);
		vec3 dir=reflect(-vv,wn);
		vec2 sv=dir.xz+vec2(1.8,3.)*dir.y;
		float clouds=fbm(sv*4.6+jitter*.035);
		vec3 sky=mix(skycolor,high_sky,smoothstep(.0,.83,dir.y));
		sky=mix(sky,vec3(.76,.81,.84),.63*smoothstep(.50,.79,clouds)*(1.-afterglow));
		// Tree line at street height. Fade out for the roof skylights.
		float silhouettes=.13*fbm(dir.xz*20.+u*.077)+.072*n(sv*78.);
		float skyline=smoothstep(.115,.22,dir.y+p.y*.022-silhouettes+.08+up);
		vec3 refl=mix(vec3(.024,.05,.041)*(.6+clouds),sky,skyline);
		vec3 tint=blue_glass?vec3(.42,.64,.92):vec3(.52,.65,.74);
		c=mix(room_c*.67,refl*tint,(blue_glass?.57:.35)+.24*fres);
		c*=.64+.25*jitter+.29*seed;
		// More neutral glazing at the curved library facade.
		if(abs(p.x)<125. && abs(p.z+65.)<72.){
			c*=mix(vec3(.85,.88,.77),vec3(.64,.81,.62),float(blue_glass));
			c*=.79+.21*smoothstep(0.,.22,min(fract(tile.y),1.-fract(tile.y)));
		}
		if(!blue_glass)c*=vec3(.83,.83,.82);
		float lit=smoothstep(.64,.68,seed);
		float trim=frame*md;
		c=mix(c,vec3(.035,.043,.053),trim);
		float light=afterglow*lit*(.23+.64*hash(room+3.2))*(1.-trim)*(1.-blind*.45);
		EMISSION=mix(vec3(1.,.56,.23),vec3(.85,.89,1.),smoothstep(.65,.9,seed))*light;
		rough=mix(.18,.44,trim);
		METALLIC=.24;
		SPECULAR=.46;
	}else if(mode==6){
		vec2 wood=face*vec2(1.1,14.);
		float grain=fbm(wood+sin(face.x*.7)*.18);
		c*=.56+.71*grain+.22*n(wood*6.);
		rough=.63-wet*.33;
	}else{
		bool granite=mode==9 || (horizontal && p.y>5.);
		uv=face/(mode==9?2.85:2.2);
		float fleck=texture(scan,uv).g;
		float detail=(fleck-(mode==9?.076:.25))*(mode==9?2.8:.74);
		vec2 st=face/(mode==10?vec2(1.05,.57):vec2(1.56,.78));
		float joints=seam(st,.007);
		float unitTone=hash(floor(st))-.5;
		float stain=fbm(face*vec2(1.43,.118));
		float streak=.55*stain+.45*n(face*vec2(.21,.052));
		float splash=1.-smoothstep(0.,.46+streak*1.65,p.y);
		c*=granite?.83:(mode==10?.74:.82);
		if(mode==10)c*=vec3(.77,.75,.8);
		else c*=vec3(.92,.963,1.);
		c*=1.+md*(detail+.13*unitTone-.30*joints)+.29*(streak-.48);
		c*=1.-splash*.33;
		c*=1.-wet*(horizontal?.53:.21);
		if(horizontal && p.y>.25)c=mix(c,vec3(.76,.83,.91),.83*winter);
		rough=(granite?.65:.83)-wet*(horizontal?.54:.23);
		rough_mix=.23;
		bump=granite?.42:.31;
	}
	if(nd>.0 && bump>.0 && !economy){
		vec2 xy=texture(relief,uv).rg*2.-1.;
		vec3 pert=normalize(wn+(across*xy.x-down*xy.y)*nd*bump);
		NORMAL=normalize(mat3(VIEW_MATRIX)*pert);
		rough+=rough_mix*(texture(micro,uv).r-.55)*nd;
	}
	ROUGHNESS=clamp(rough,.06,1.);
	ALBEDO=max(c,vec3(.001));
}
