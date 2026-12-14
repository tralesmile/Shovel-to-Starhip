shader_type spatial;
// Scorched ground where a star came down: black burst with rays and cooling ember cracks.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float heat = 1.0;    // 1 just landed .. 0 cold
uniform float fade = 1.0;
uniform float seed = 0.0;

float h(vec2 p) {
	return fract(sin(dot(p + seed, vec2(127.1, 311.7))) * 43758.5453);
}

float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float ray = n(vec2(a * 5.0, 1.0)) * 0.35 + n(vec2(a * 13.0, 7.0)) * 0.15;
	float scorch = 1.0 - smoothstep(0.35 + ray, 0.55 + ray, r);
	float crack = 1.0 - smoothstep(0.02, 0.09, abs(n(p * 5.0) - 0.5));
	float ember = crack * (1.0 - smoothstep(0.1, 0.65, r)) * heat;
	ember *= 0.75 + 0.25 * sin(TIME * 5.0 + n(p * 3.0) * 12.0);
	vec3 col = mix(vec3(0.06, 0.045, 0.05), vec3(1.0, 0.45, 0.08), ember);
	col = mix(col, vec3(1.0, 0.85, 0.5), heat * (1.0 - smoothstep(0.0, 0.3, r)) * 0.8);
	ALBEDO = col;
	ALPHA = clamp(scorch * 0.85 + ember, 0.0, 1.0) * fade;
}
