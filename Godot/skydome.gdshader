shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 haze : source_color;
uniform vec3 cloud : source_color;
uniform vec3 sunvec;
uniform float stars;
uniform float cloudy;
uniform float sky_time;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1136,.0973)); q+=dot(q,q.yxz+31.71);return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
	vec2 i=floor(p);vec2 u=fract(p);u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float fbm(vec2 p){
	float f=0.;float a=.52;
	for(int j=0;j<5;j++){f+=n(p)*a;p=mat2(vec2(1.64,1.26),vec2(-1.26,1.64))*p+13.7;a*=.5;}
	return f;
}
void sky(){
	vec3 v=normalize(EYEDIR);
	float h=clamp(v.y,0.,1.);
	// Crisp Rayleigh-like sky gradient with clean horizon band
	vec3 c=mix(haze,zenith,1.-exp(-h*3.2));
	float horizon_glow=exp(-h*10.0);
	c=mix(c,mix(haze,vec3(1.,.96,.90),.22*(1.-stars)),horizon_glow*.45);
	vec2 u=v.xz/(h+.11);
	float s=max(0.,dot(v,sunvec));
	vec3 tint=mix(mix(vec3(1.,.48,.19),vec3(1.,.91,.77),smoothstep(.08,.63,sunvec.y)),vec3(.72,.84,1.),stars);
	c+=tint*(.22+.56*exp(-sunvec.y*6.))*pow(s,4.)*(1.-stars)*(1.-cloudy);
	c+=tint*(.23*pow(s,10.)+1.35*pow(s,180.)+1.9*pow(s,1520.)+18.*smoothstep(.99989,.99997,s))*(1.-cloudy*.92);
	vec2 st=(v.xz/(h+1.))*860.;
	float sparkle=hash(floor(st));
	c+=smoothstep(.9982,1.,sparkle)*max(0.,1.-length(fract(st)-.5)*2.)*stars*1.4;
	// Soft layered cumulus clouds with sunward rim lighting
	vec2 uv=u*vec2(1.,1.34)+vec2(sky_time*.007,sky_time*.0025);
	float f=.86*fbm(uv)+fbm(uv*2.61)*.25+.12*fbm(uv*8.5);
	float f_sun=fbm(uv+sunvec.xz*.045);
	float a=smoothstep(.605-cloudy*.32,.808-cloudy*.35,f);
	float shade=clamp(1.04+(f_sun-f)*1.35,0.46,1.15);
	vec3 puff=cloud*shade+tint*pow(s,12.)*.55*(1.-stars)*(1.-cloudy);
	c=mix(c,puff,a*smoothstep(.004,.11,h)*(1.-stars*.6));
	float veil=fbm(u*vec2(.9,5.7)+sky_time*.003);
	c=mix(c,cloud*.97,.27*smoothstep(.51,.82,veil)*smoothstep(.06,.42,h)*(1.-stars));
	COLOR=c*(1.12-.12*stars);
}
