shader_type spatial;
render_mode cull_disabled;
// Preserve hand-painted cheek and knee tones. A soft directional wrap keeps
// bangs and the tiny nose from casting pitch-black shadows on the face.
void fragment() {
	ALBEDO = COLOR.rgb * vec3(1.0, 0.945, 0.955);
	ROUGHNESS = 0.87;
	SPECULAR = 0.05;
	EMISSION = COLOR.rgb * vec3(0.071, 0.037, 0.034);
}
void light() {
	float wrap = smoothstep(-0.57, 0.89, dot(NORMAL, LIGHT));
	float diffuse = (0.28 + 0.60 * wrap);
	float shadow = LIGHT_IS_DIRECTIONAL ? mix(0.54, 1.0, ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * diffuse * shadow * (1.0/PI);
}
