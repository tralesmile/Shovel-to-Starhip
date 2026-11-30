shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// A cloven hoofprint pressed into the turf: two pointed toes and two dew-claw dots.
// INSTANCE_CUSTOM.r is freshness: new prints are dark and wet, old ones fade into the grass.

varying float fresh;

void vertex() {
	fresh = INSTANCE_CUSTOM.r;
}

float toe(vec2 p) {
	p.x -= p.y * p.y * 0.12;
	float w = 0.17 * (1.0 - smoothstep(-0.05, 0.62, p.y) * 0.8);
	return length(vec2(p.x / max(w, 0.02), p.y / 0.55)) - 1.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;       // toes point along -Z of the quad
	float d = min(toe(vec2(p.x + 0.23, p.y - 0.18)), toe(vec2(-p.x + 0.23, p.y - 0.18)));
	float dew = min(length(p - vec2(-0.3, -0.62)), length(p - vec2(0.3, -0.62))) - 0.1;
	float inside = max(smoothstep(0.08, -0.08, d), smoothstep(0.03, -0.03, dew));
	float rim = smoothstep(0.45, 0.1, d) * (1.0 - inside);
	ALBEDO = mix(vec3(0.62, 0.5, 0.3), vec3(0.2, 0.12, 0.06), inside);
	ROUGHNESS = mix(1.0, 0.5, fresh * inside);
	ALPHA = max(inside * mix(0.55, 0.95, fresh), rim * 0.3 * fresh);
}
