shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// A boar's wallow: a ragged-edged patch of churned mud with a wet, glossy middle,
// slow ripples and the odd bubble that swells and pops.

varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) + (vnoise(wpos.xz * 2.1) - 0.5) * 0.42 + (vnoise(wpos.xz * 6.0) - 0.5) * 0.12;
	float churn = vnoise(wpos.xz * 4.2) * 0.65 + vnoise(wpos.xz * 11.0) * 0.35;
	float wet = smoothstep(0.62, 0.38, r + (churn - 0.5) * 0.25);
	vec3 dry = mix(vec3(0.34, 0.21, 0.11), vec3(0.47, 0.31, 0.17), step(0.55, churn));
	vec3 deep = vec3(0.19, 0.11, 0.07);
	vec3 c = mix(dry, deep, wet);
	// Ripples drifting across the wet part, and bubbles.
	float ripple = smoothstep(0.9, 1.0, sin(length(p - vec2(0.18, -0.1)) * 26.0 - TIME * 2.2));
	c += vec3(0.16, 0.12, 0.09) * ripple * wet * smoothstep(0.6, 0.1, r);
	vec2 cell = floor(wpos.xz * 2.4);
	vec2 q = fract(wpos.xz * 2.4) - 0.5 - (vec2(hash(cell), hash(cell + 7.0)) - 0.5) * 0.4;
	float phase = fract(TIME * (0.18 + hash(cell + 3.0) * 0.2) + hash(cell + 11.0));
	float bubble = step(0.6, hash(cell + 5.0)) * smoothstep(0.035, 0.0, abs(length(q) - phase * 0.17)) * (1.0 - phase);
	c += vec3(0.5, 0.38, 0.26) * bubble * wet;
	float sky = smoothstep(0.55, 0.75, vnoise(wpos.xz * 1.3 + vec2(TIME * 0.05, 0.0)));
	c = mix(c, vec3(0.5, 0.56, 0.66), sky * wet * 0.32);
	ALBEDO = c;
	ROUGHNESS = mix(1.0, 0.25, wet);
	SPECULAR = mix(0.1, 0.6, wet);
	ALPHA = smoothstep(1.0, 0.9, r);
}
