shader_type spatial;
uniform vec4 tone:source_color;
uniform int mode;
uniform bool economy = false;
uniform bool blue_glass = false;
uniform sampler2D woodland : hint_default_black,filter_linear_mipmap,repeat_disable;
uniform float afterglow=0.;
uniform float rain=0.;
uniform float winter=0.;
uniform vec3 skycolor:source_color;
varying vec3 p;
varying vec3 wn;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(mat3(MODEL_MATRIX)*NORMAL);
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
void fragment(){
	vec3 c=tone.rgb;
	vec2 u=p.xz;
	float dist=length(CAMERA_POSITION_WORLD-p);
	float near_detail=1.-smoothstep(14.,95.,dist);
	float mid_detail=1.-smoothstep(45.,280.,dist);
	// Skip pavement noise on glass, water and dry facades.
	float grain=0.;
	float med=0.;
	float blot=0.;
	if(mode==0 || (mode==1 && near_detail>0.)){
		grain=hash(floor(u*26.));
		med=fbm(u*.28);
	}
	if(mode<=2 || rain>0.) blot=fbm(u*.065);
	float wet=rain*(.25+.75*smoothstep(.3,.72,blot));
	ROUGHNESS=.84;
	if(mode==0){
		// Granite plaza pavers with subtle tonal variety and crisp recessed joints
		vec2 grid=u/vec2(1.2,.68);
		// Measure before staggering rows. The half-tile offset is not a pixel footprint.
		vec2 span=max(fwidth(grid),vec2(.004));
		grid.x+=mod(floor(grid.y),2.)*.5;
		vec2 edge=.5-abs(fract(grid)-.5);
		// Box-filter the two joint directions separately at grazing angles.
		vec2 reach=.5*span-edge;
		vec2 joint=clamp((reach+.016)/span,0.,1.)-clamp((reach-.016)/span,0.,1.);
		float resolved=1.-smoothstep(.12,.48,max(span.x,span.y));
		float seam=max(joint.x,joint.y)*resolved;
		float tile_var=mix(.5,hash(floor(grid)),resolved);
		float stone_m=.44;
		if(!economy || near_detail>0.) stone_m=mix(.44,fbm(u*1.8),economy ? near_detail : 1.);
		c*=(.79+.11*blot+.06*med+near_detail*(.11*(tile_var-.45)-.34*seam+.045*(grain-.5))+.04*(stone_m-.5));
		// Subtle warm-cool variation across wide plazas
		c=mix(c,c*vec3(.96,.94,.91),smoothstep(.4,.8,blot)*.35);
		ROUGHNESS=clamp(.78+.12*tile_var-.08*stone_m-wet*.66,.08,.95);
		c=mix(c,vec3(.82,.88,.93),winter*(.28+.55*blot));
	}else if(mode==1){
		// Realistic dark slate asphalt with aggregate micro-texture and subtle wear
		float agg=0.;
		if(near_detail>0.) agg=n(u*11.)*.22+n(u*29.)*.16+grain*.18;
		float wear=fbm(u*vec2(.045,.11));
		float crack=smoothstep(.482,.499,abs(n(u*.42+.18*med)-.5));
		c*=mix(0.46,0.68,wear);
		c*=.84+.24*blot+near_detail*(agg-.14)-.12*near_detail*crack;
		c=mix(c,vec3(.07,.078,.092),.22*(1.-wear));
		// Subtle expansion joint across wide roads
		c*=1.-.10*near_detail*smoothstep(.465,.498,abs(fract(u.y/8.+.015*med)-.5));
		ROUGHNESS=clamp(.88-.08*wear-.76*wet,.10,.96);
		c=mix(c,vec3(.74,.80,.89),winter*smoothstep(.42,.82,blot));
	}else if(mode==2){
		// Manicured campus lawn with mowing stripes, natural olive/meadow tones & fine turf texture
		float stripe=0.5+0.5*sin((u.x*0.38+u.y*0.09)*1.0);
		float lawn_patch=fbm(u*.022);
		float turf=.44;
		if(!economy || mid_detail>0.) turf=mix(.44,fbm(u*.45),economy ? mid_detail : 1.);
		float blade=0.;
		if(near_detail>0.) blade=n(u*5.5)*.6+(economy ? .2 : n(u*16.)*.4);
		vec3 deep_g=vec3(.045,.102,.028);
		vec3 mid_g=vec3(.082,.158,.041);
		vec3 warm_g=vec3(.132,.182,.048);
		c=mix(deep_g,mid_g,smoothstep(.18,.82,blot*.62+turf*.38));
		// Blend pale, sun-dried patches into the existing turf without extra noise taps.
		float meadow=.48*lawn_patch+.32*blot+.20*turf;
		c=mix(c,warm_g,smoothstep(.36,.69,meadow)*.64);
		float straw=smoothstep(.51,.68,meadow+.05*near_detail*(blade-.5));
		c=mix(c,vec3(.228,.184,.071),straw*.60*(1.-wet));
		// Subtle mowing lines visible from aerial & midground views
		c*=0.945+0.095*smoothstep(.25,.75,stripe)*mid_detail;
		// Micro turf crispness up close, organic variation far away
		c*=.88+.18*turf+near_detail*(blade-.45)*.34;
		float bed=texture(woodland,(u+vec2(750.,1140.))/vec2(2048.,1536.)).r;
		c*=mix(vec3(1.),vec3(.34,.46,.31),bed);
		ROUGHNESS=.94-wet*.18;
		c=mix(c,vec3(.77,.84,.90),winter*(.78+.18*blot));
	}else if(mode==3){
		// Warm architectural brick with courses, subtle efflorescence & base AO
		float face_x=abs(wn.x)>.5?p.z:p.x;
		vec2 uv=vec2(face_x,p.y)/vec2(.44,.16);
		uv.x+=.5*mod(floor(uv.y),2.);
		vec2 e=abs(fract(uv)-.5);
		float mortar=smoothstep(.44,.495,max(e.x,e.y));
		float bvar=hash(floor(uv));
		c*=.88+.12*(bvar-.4)+near_detail*(.10*(bvar-.5)-.28*mortar);
		c=mix(c,c*vec3(1.06,.95,.90),bvar*.25);
		// Ground contact ambient occlusion
		c*=.68+.32*smoothstep(0.,2.2,p.y);
		ROUGHNESS=.87-wet*.32;
	}else if(mode==4){
		// Organic campus lake water: multi-octave ripples, crisp Fresnel sky reflection, deep jade body
		vec2 w1=u*vec2(.32,.48)+vec2(TIME*.18,-TIME*.14);
		vec2 w2=u*vec2(-.65,.54)+vec2(-TIME*.22,TIME*.19);
		vec2 w3=u*vec2(1.45,1.25)+vec2(TIME*.36,.28*TIME);
		float h1=n(w1)-.5;
		float h2=n(w2)-.5;
		float h3=n(w3)-.5;
		vec2 grad=vec2(h1*.35+h2*.3+h3*.22,h2*.38-h1*.25+h3*.25);
		vec3 water_n=normalize(vec3(grad.x*.18,1.,grad.y*.18));
		NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(water_n,0.)).xyz,.72));
		vec3 vv=normalize(CAMERA_POSITION_WORLD-p);
		float ndotv=clamp(dot(water_n,vv),0.0,1.0);
		float fres=0.04+0.88*pow(1.0-ndotv,4.0);
		vec3 deep=vec3(.014,.067,.083);
		vec3 shallow=vec3(.045,.161,.142);
		// Water near the island and bridge reflects reeds and the stone balustrades.
		float shore=length((u-vec2(531.,-552.))/vec2(19.,14.));
		float shade=1.-smoothstep(.8,1.44,shore);
		float body=clamp(fbm(u*.032)*1.2+.42*shade,0.,1.);
		vec3 water_col=mix(deep,shallow,body*.65);
		// Sky reflection driven by Fresnel
		vec3 sky_refl=mix(skycolor*vec3(.78,.90,1.02),skycolor*vec3(1.12,1.15,1.18),smoothstep(0.,.5,abs(grad.x+grad.y)));
		c=mix(water_col,sky_refl,clamp(fres*.82,0.08,0.88));
		// Soft dappled bank shadow reflection variation
		float bank=fbm(u*.075+vec2(1.7,-3.1));
		c=mix(c,vec3(.016,.058,.042),smoothstep(.60,.86,bank)*.28);
		// Fine sunlit water sparkle
		float sparkle=pow(max(0.,n(u*2.6+vec2(TIME*.65,-TIME*.52))-.35)*1.54,5.0)*mid_detail;
		c*=1.-.29*shade;
		c+=vec3(.65,.78,.82)*sparkle*(1.-afterglow*.8)*.35;
		ROUGHNESS=.09+wet*.04;
		METALLIC=.12;
		SPECULAR=.85;
		EMISSION=c*.06;
	}else if(mode==5){
		// Architectural curtain-wall & window glazing with crisp sky reflection & subtle interiors
		float face_x=abs(wn.x)>.5?p.z:p.x;
		vec2 glass=vec2(face_x,p.y);
		vec2 room=floor(glass/vec2(3.6,3.7));
		float rhash=hash(room);
		float lit=smoothstep(.42,.74,rhash);
		vec2 pane=glass/vec2(1.65,1.85);
		vec2 q=fract(pane);
		float frame=1.-smoothstep(.018,.048,min(min(q.x,1.-q.x),min(q.y,1.-q.y)));
		frame*=1.-smoothstep(.06,.36,max(fwidth(pane.x),fwidth(pane.y)));
		// Blinds/curtains inside random rooms
		float blinds=step(.62,hash(floor(pane)+vec2(3.1,7.4)))*smoothstep(.25,.75,q.y);
		// Fresnel-based sky reflection
		vec3 vv=normalize(CAMERA_POSITION_WORLD-p);
		float fres=0.14+0.68*pow(1.0-abs(dot(normalize(wn),vv)),3.2);
		float wave_r=fbm(vec2(glass.x*.09,glass.y*.16)+VIEW.xy*.35);
		vec3 interior=mix(vec3(.028,.048,.066),vec3(.075,.11,.135),rhash);
		interior+=blinds*vec3(.18,.155,.12)*(.75+.25*sin(glass.y*28.));
		vec3 refl=skycolor*mix(vec3(.72,.84,.98),vec3(1.05,1.08,1.12),wave_r);
		float canopy=1.-smoothstep(3.,19.,p.y+wave_r*5.);
		refl=mix(refl,vec3(.072,.14,.126),canopy*.62);
		c=mix(interior,refl,clamp((fres+.17)*(.55+.35*wave_r)*(1.-afterglow*.65),.12,.82));
		// Cooler blue glazing, with the strongest sky reflection above tree level.
		if(blue_glass){
			float sky_band=smoothstep(3.,18.,p.y+2.*wave_r);
			vec3 cool=mix(vec3(.036,.093,.139),skycolor*vec3(.50,.68,.84),sky_band);
			c=mix(c,cool,(.32+.12*sky_band)*(1.-afterglow));
		}
		// Subtle vertical spandrel recess shadow
		float bay=fract(glass.x/3.6);
		float bevel=smoothstep(.0,.09,min(bay,1.-bay));
		c*=.76+.24*bevel;
		// Crisp dark anodized aluminum mullion frames
		c=mix(c,vec3(.048,.056,.065),frame*(1.-smoothstep(65.,190.,dist)));
		EMISSION=vec3(1.,.62,.28)*afterglow*lit*(.42+.55*hash(room+2.1))*(1.-frame)*(1.-blinds*.4);
		ROUGHNESS=.11;
		METALLIC=.42;
		SPECULAR=.9;
	}else if(mode==6){
		// Natural cedar/teak wood planks with organic grain
		vec2 wood=vec2(p.x*3.6+p.z*.25,p.y*12.+p.z*.55);
		float plank=smoothstep(.46,.495,abs(fract(p.z*1.7)-.5));
		c*=.78+.22*fbm(wood)+.08*n(wood*5.)-.16*plank*near_detail;
		ROUGHNESS=.76-wet*.35;
	}else{
		// Precast architectural stone / limestone / plaster facade with crisp jointing & weathering
		float face_x=abs(wn.x)>.5?p.z:p.x;
		vec2 face=vec2(face_x,p.y);
		vec2 panel=face/vec2(1.8,.9);
		float m=max(abs(fract(panel.x)-.5),abs(fract(panel.y)-.5));
		float worn=.44;
		if(!economy || mid_detail>0.) worn=fbm(face*vec2(.9,.16));
		c*=.90+.08*hash(floor(panel))+.07*(worn-.45)+near_detail*(.06*(hash(floor(face*32.))-.5)-.17*smoothstep(.472,.498,m));
		// Soft ground-level ambient occlusion
		c*=.72+.28*smoothstep(0.,2.4,p.y);
		// Subtle floor-band weathering streak on vertical walls
		float wall_mask=1.-abs(wn.y);
		c*=mix(1.0,.90+.10*smoothstep(0.,.55,fract((p.y+.15)/3.7)),wall_mask);
		// Slight darker dust variation on flat roofs so aerials look textured
		if(wn.y>.7){
			float rnoise=fbm(u*.14);
			c*=.84+.18*rnoise;
			ROUGHNESS=.90;
		}else{
			ROUGHNESS=.82-wet*.28;
		}
	}
	ALBEDO=c;
}
