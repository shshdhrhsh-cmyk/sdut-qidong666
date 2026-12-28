shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float clock;
uniform sampler2D clouds:repeat_enable,filter_linear_mipmap;
varying flat vec4 info;
void vertex(){
 float age=clock-INSTANCE_CUSTOM.x;
 float t=age/max(.001,INSTANCE_CUSTOM.y);
 float kind=INSTANCE_CUSTOM.z;
 float salt=INSTANCE_CUSTOM.w;
 info=vec4(t,kind,salt,age);
 float r=length(MODEL_MATRIX[0].xyz);
 vec3 p=MODEL_MATRIX[3].xyz+COLOR.rgb*age;
 float grow=kind<0.5?0.18+1.05*(1.-exp(-8.*t)):0.46+1.28*t;
 if(kind>1.5)grow=0.68+t;
 if(kind>2.5)grow=0.38+1.34*(1.-exp(-4.*t));
 if(kind<0.5)p.y+=age*age*1.4;
 vec3 v=(VIEW_MATRIX*vec4(p,1.)).xyz;
 v.xy+=VERTEX.xy*r*grow;
 if(t>=1.||t<0.||v.z>-.32)v=vec3(0.,0.,2.);
 POSITION=PROJECTION_MATRIX*vec4(v,1.);
}
void fragment(){
 vec2 q=UV-.5;
 float t=info.x;
 float seed=info.z;
 vec2 st=q*.31+vec2(seed,seed*.34+info.w*.14);
 float n=texture(clouds,st).r*.7+texture(clouds,st*2.9+vec2(.2,-info.w*.2)).r*.3;
 float edge=1.-2.1*length(q)+(n-.5)*1.65;
 float a=smoothstep(.02,.53,edge);
 vec3 col;
 if(info.y<.5){
  float h=clamp(1.-t*3.5+(n-.5)*1.8+edge*.27,0.,1.);
  col=mix(vec3(.018,.016,.015),vec3(.155,.138,.118),n*n+t*.37);
  col+=mix(vec3(3.6,.34,.012),vec3(4.,2.4,.87),smoothstep(.49,.95,h))*smoothstep(.04,.65,h);
  a*=.95*(1.-smoothstep(.32,1.,t));
 }else if(info.y<1.5){
  col=mix(vec3(.3,.26,.21),vec3(.83,.79,.72),n);
  a*=.54*(1.-t);
 }else if(info.y>2.5){
  col=mix(vec3(.18,.146,.112),vec3(.69,.61,.49),n);
  a*=.61*(1.-smoothstep(.12,1.,t));
 }else{
  col=vec3(7.,3.65,.9);
  a=pow(max(0.,1.-length(q)*2.),2.)*(1.-t);
 }
 ALBEDO=col;
 ALPHA=a;
}


