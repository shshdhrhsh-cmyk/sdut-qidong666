shader_type spatial;
varying vec2 board;
varying float end_distance;
void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX*size;
	// Run the fibres along the longest axis, even on rotated battens.
	vec3 uvw = size.x > max(size.z,size.y) ? local.xyz : (size.y > size.z ? local.yzx : local.zxy);
	board = vec2(uvw.x,uvw.y+uvw.z) + MODEL_MATRIX[3].xz;
	end_distance = max(max(size.x,size.y),size.z)*.5-abs(uvw.x);
}
void fragment() {
	float wave = board.y+.006*sin(board.x*4.3)+.003*sin(board.x*12.+board.y*15.);
	float rings = wave*190.+3.*sin(wave*29.);
	float detail = 1.-smoothstep(.5,3.,fwidth(rings));
	float wood = .94 + .09*sin(wave*49.) + detail*(.087*sin(rings)+.024*cos(rings*2.3));
	ALBEDO = vec3(.53,.255,.102)*wood*(.85+.15*smoothstep(.0,.036,end_distance));
	ROUGHNESS = .56+.09*detail*sin(rings);
}
