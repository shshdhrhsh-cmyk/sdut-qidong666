uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
vec2 project_uv(vec3 pos, mat4 projection){
	vec4 point=projection*vec4(pos,1.);
	return point.xy/point.w*.5+.5;
}
vec3 unproject(vec2 uv, mat4 inv_proj){
	float z=textureLod(depth_buffer,uv,0.).r;
	vec4 view=inv_proj*vec4(uv*2.-1.,z,1.);
	return view.xyz/max(view.w,.00001);
}
// Follow the reflected ray in view space. Use depth to reject the bottom
// and objects between the viewer and the water, then refine the first hit.
vec4 shore(vec3 start,vec3 ray,mat4 proj,mat4 inv_proj,vec3 up){
	float near_t=.16;
	float t=1.;
	vec4 color=vec4(0.);
	for(int i=0;i<11;i++){
		vec3 q=start+ray*t;
		if(q.z>=-.02)break;
		vec2 uv=project_uv(q,proj);
		if(any(lessThan(uv,vec2(.001))) || any(greaterThan(uv,vec2(.999))))break;
		vec3 hit=unproject(uv,inv_proj);
		if(hit.z>=q.z && dot(hit-start,up)>.075){
			float far_t=t;
			for(int j=0;j<3;j++){
				float mid=.5*(near_t+far_t);
				vec3 probe=start+mid*ray;
				vec2 test_uv=project_uv(probe,proj);
				vec3 sample_pos=unproject(test_uv,inv_proj);
				if(sample_pos.z>probe.z && dot(sample_pos-start,up)>.064)far_t=mid;
				else near_t=mid;
			}
			q=start+ray*far_t;
			uv=project_uv(q,proj);
			hit=unproject(uv,inv_proj);
			vec2 edge=min(uv,1.-uv);
			float conf=smoothstep(.0,.046,min(edge.x,edge.y));
			conf*=1.-smoothstep(1.6+.09*t,4.2+.28*t,abs(hit.z-q.z));
			color=vec4(textureLod(frame,uv,0.).rgb,conf);
			break;
		}
		near_t=t;
		t=t*1.65+.68;
	}
	return color;
}
