shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// Oven fire on a quad: layered scrolling noise tongues. `heat` (0..1) sets height and colour
// (dull red embers -> orange -> white-gold); `flare` is a short burst when you stoke it.

uniform float heat = 0.5;
uniform float flare = 0.0;
uniform float fuel = 1.0;   // 0 = embers only

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float h = clamp(heat * 0.85 + flare * 0.6, 0.05, 1.3);
	float y = 1.0 - uv.y;                      // 0 at the floor of the firebox
	float x = (uv.x - 0.5) * 2.0;
	float n1 = vnoise(vec2(uv.x * 5.0, y * 4.0 - TIME * 3.2));
	float n2 = vnoise(vec2(uv.x * 9.0 + 3.0, y * 7.0 - TIME * 5.5));
	float n = n1 * 0.6 + n2 * 0.4;
	float height = (0.18 + 0.82 * h) * mix(0.35, 1.0, fuel);
	float yy = y / max(height, 0.05);
	float width = (1.0 - yy * 0.85) * (0.55 + 0.35 * h);
	float body = smoothstep(width, width * 0.2, abs(x + (n - 0.5) * 0.6 * yy)) * smoothstep(1.0, 0.35, yy + (n - 0.5) * 0.5);
	vec3 ember = vec3(0.75, 0.12, 0.04);
	vec3 mid = vec3(1.0, 0.5, 0.08);
	vec3 hot = vec3(1.0, 0.92, 0.6);
	float core = smoothstep(0.7, 0.0, yy) * (0.4 + 0.6 * h);
	vec3 col = mix(ember, mid, smoothstep(0.1, 0.55, h) * (1.0 - yy * 0.5));
	col = mix(col, hot, core * smoothstep(0.4, 0.9, h + flare * 0.4));
	// glowing coal bed along the floor
	float bed = smoothstep(0.16, 0.0, y) * (0.6 + 0.4 * vnoise(vec2(uv.x * 14.0, TIME * 1.5)));
	ALBEDO = col * body * 1.5 + ember * bed * (0.5 + h);
	ALPHA = clamp(body + bed * 0.8, 0.0, 1.0);
}
