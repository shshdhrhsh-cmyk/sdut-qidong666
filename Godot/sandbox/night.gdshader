shader_type sky;
void sky() {
	vec3 dir = normalize(EYEDIR);
	float glow = exp(-6.0 * abs(dir.y + 0.30));
	vec3 c = mix(vec3(0.008, 0.019, 0.064), vec3(0.046, 0.13, 0.21), glow);
	vec3 p = dir * 102.0;
	vec3 cell = floor(p);
	float star = fract(sin(dot(cell, vec3(13.1, 83.7, 52.3))) * 2765.0);
	float bead = 1.0 - smoothstep(0.02, 0.21, length(fract(p) - 0.5));
	c += vec3(0.55, 0.8, 1.0) * bead * smoothstep(0.92, 1.0, star);
	COLOR = c;
}
