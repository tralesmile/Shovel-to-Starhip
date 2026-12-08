shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
// The listening dial floating over the Strongbox: tick marks, a needle, and a ring that
// warms from cold blue to hot gold as the needle nears the next number.

uniform float angle = 0.0;   // turns, clockwise from the top
uniform float warmth : hint_range(0.0, 1.0) = 0.0;
uniform int found = 0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = fract(atan(p.x, -p.y) / 6.28318 + 1.0);
	vec3 col = vec3(0.1, 0.08, 0.12);
	float alpha = (1.0 - smoothstep(0.96, 1.0, r)) * 0.92;
	float tick = step(abs(fract(a * 20.0 + 0.5) - 0.5), 0.08) * step(0.66, r) * step(r, 0.8);
	col = mix(col, vec3(0.9, 0.85, 0.7), tick);
	vec3 heat = mix(vec3(0.2, 0.45, 0.85), vec3(1.0, 0.78, 0.15), warmth * warmth);
	float ring = step(0.82, r) * step(r, 0.96);
	col = mix(col, heat * (0.6 + 0.8 * warmth), ring);
	float d = abs(fract(a - angle + 0.5) - 0.5) * 6.28318 * r;
	float needle = (1.0 - smoothstep(0.035, 0.055, d)) * step(r, 0.8);
	col = mix(col, vec3(1.0, 0.35, 0.25), needle);
	// One pip per number found.
	for (int i = 0; i < 3; i++) {
		float pip = 1.0 - smoothstep(0.075, 0.095, length(p - vec2(float(i - 1) * 0.26, 0.36)));
		col = mix(col, i < found ? vec3(0.35, 1.0, 0.45) : vec3(0.3), pip);
	}
	col = mix(col, vec3(0.8, 0.65, 0.3), 1.0 - smoothstep(0.1, 0.13, r));
	ALBEDO = col;
	ALPHA = alpha;
}
