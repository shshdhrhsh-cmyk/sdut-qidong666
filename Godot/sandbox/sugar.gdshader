shader_type spatial;
uniform bool reduced = false;
uniform bool caught = false;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
float grain(vec3 v) {
	v = fract(v * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yxz + 33.33);
	return fract((v.x + v.y) * v.z);
}
void fragment() {
	float filling = UV.x;
	vec3 icing = COLOR.rgb;
	if (!reduced) {
		// Follow each piece through the tumble. Filter subpixel sugar grains.
		float width = length(fwidth(local));
		float speck = grain(floor(local * 23.0));
		float weight = 1.0 - smoothstep(0.012, 0.060, width);
		float stripe = smoothstep(0.84, 0.99, sin((local.x + local.y * 0.52 + local.z * 0.46) * 14.0));
		icing = mix(icing, vec3(1.0, 0.94, 0.8), stripe * (1.0 - filling) * 0.14);
		icing *= 1.0 + (speck - 0.5) * weight * mix(0.16, 0.48, filling);
		icing += vec3(0.22, 0.18, 0.13) * weight * step(0.965, speck);
	}
	if (caught) {
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		EMISSION = vec3(1.0, 0.55, 0.10) * (0.20 + rim * rim);
	}
	ALBEDO = icing;
	ROUGHNESS = mix(0.36, 0.85, filling);
	SPECULAR = 0.35;
}
