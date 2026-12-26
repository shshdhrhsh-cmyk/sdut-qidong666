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
	vec3 tint=mix(vec3(1.,.82,.56),vec3(.72,.84,1.),stars);
	c+=tint*(.18*pow(s,10.)+.58*pow(s,120.)+3.8*smoothstep(.9993,.99968,s))*(1.-cloudy*.92);
	vec2 st=(v.xz/(h+1.))*860.;
	float sparkle=hash(floor(st));
	c+=smoothstep(.9982,1.,sparkle)*max(0.,1.-length(fract(st)-.5)*2.)*stars*1.4;
	// Soft layered cumulus clouds with sunward rim lighting
	vec2 uv=u*.85+vec2(sky_time*.007,sky_time*.0025);
	float f=fbm(uv)+fbm(uv*2.35)*.24;
	float f_sun=fbm(uv+sunvec.xz*.045);
	float a=smoothstep(.58-cloudy*.35,.88-cloudy*.30,f);
	float shade=clamp(.68+(f-f_sun)*1.6,0.45,1.18);
	vec3 puff=cloud*shade+tint*pow(s,10.)*.22;
	c=mix(c,puff,a*smoothstep(.004,.11,h)*(1.-stars*.6));
	COLOR=c;
}
