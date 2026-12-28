shader_type spatial;
render_mode cull_disabled;
uniform float clock;
varying flat vec3 tint;
varying flat float hot;
void vertex(){
 float t=clock-INSTANCE_CUSTOM.x;
 float life=INSTANCE_CUSTOM.y;
 float s=INSTANCE_CUSTOM.z;
 float k=INSTANCE_CUSTOM.w;
 vec3 v=COLOR.rgb;
 vec3 p=MODEL_MATRIX[3].xyz;
 float ground=(v.y+sqrt(max(.0,v.y*v.y+44.*max(.0,p.y-.14))))/22.;
 float b=max(t-ground,0.);
 p.xz+=v.xz*(t-b*.8);
 p.y=max(.14,p.y+v.y*t-11.*t*t)+max(.0,b*(ground*22.-v.y)*.24-11.*b*b);
 float theta=(t-b)*s*13.;
 float c=cos(theta),d=sin(theta);
 mat3 rot=mat3(vec3(c,d,0.),vec3(-d,c,0.),vec3(0.,0.,1.))*mat3(vec3(1.,0.,0.),vec3(0.,c,d),vec3(0.,-d,c));
 vec3 local=rot*(mat3(MODEL_MATRIX)*VERTEX);
 if(k>1.5)local=normalize(v-vec3(0.,22.*t,0.))*VERTEX.z*.85+VERTEX*.055;
 float fade=1.-smoothstep(.76,1.,t/life);
 VERTEX=(VIEW_MATRIX*vec4(p+local*fade,1.)).xyz;
 if(t<0.||t>=life)VERTEX=vec3(0.,0.,2.);
 NORMAL=mat3(VIEW_MATRIX)*rot*NORMAL;
 MODELVIEW_MATRIX=mat4(1.);
 MODELVIEW_NORMAL_MATRIX=mat3(1.);
 tint=k>1.5?vec3(.91,.23,.03):mix(vec3(.082,.054,.041),vec3(.56,.43,.31),fract(s*7.));
 hot=k>1.5?3.5*fade:max(0.,.47-t*2.);
 if(k>.2&&k<.5){
  tint=mix(vec3(.065,.048,.035),vec3(.46,.39,.32),fract(s*13.));
  hot=0.;
 }
 if(k>.5&&k<1.5){
  tint=mix(vec3(.065,.145,.186),vec3(.48,.69,.78),fract(s*4.));
  hot=0.;
 }
 if(k<-.5){
  hot=0.;
  tint=k< -1.5 ? vec3(.31,.14,.044) : mix(vec3(.053,.16,.023),vec3(.46,.57,.072),fract(s*3.));
 }
}
void fragment(){ALBEDO=tint;EMISSION=hot*vec3(1.,.32,.036);}
