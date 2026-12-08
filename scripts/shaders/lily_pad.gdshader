shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Lily pads on one quad each: a notched round leaf with veins, riding the same swell as the water.
// INSTANCE_CUSTOM.r varies the green and the spin of the notch; .g marks a pad in flower.

varying vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.5 + TIME * 1.3) * 0.04 + cos(w.z * 0.4 + TIME) * 0.04;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float spin = custom.r * 6.2831;
	float gap = abs(mod(a - spin + 3.14159, 6.2831) - 3.14159);
	if (r > 0.96 + sin(a * 7.0 + spin) * 0.03 || (gap < 0.32 && r > 0.08)) {
		discard;
	}
	vec3 col = mix(vec3(0.13, 0.38, 0.15), vec3(0.32, 0.58, 0.2), custom.r);
	float veins = 1.0 - smoothstep(0.02, 0.09, abs(sin((a - spin) * 4.5)) * r);
	col = mix(col, col * 1.45, veins * 0.6 * step(0.1, r));
	col = mix(col, vec3(0.45, 0.4, 0.16), smoothstep(0.82, 0.96, r));
	if (custom.g > 0.5) {
		float petals = 0.34 + 0.12 * abs(cos((a + spin) * 4.0));
		if (r < petals) {
			col = mix(vec3(1.0, 0.55, 0.72), vec3(1.0, 0.92, 0.95), r / petals);
		}
		if (r < 0.1) {
			col = vec3(1.0, 0.82, 0.2);
		}
	}
	ALBEDO = col;
	ROUGHNESS = 0.55;
}
