shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// Groundbait dissolving on the pond: a murky swirl that spreads, floating crumbs that
// turn with it and little bubble rings. `life` runs 0 (just landed) to 1 (gone).

uniform float life : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float spread = mix(0.3, 1.0, 1.0 - exp(-life * 14.0));
	float r = length(p) / spread;
	float a = atan(p.y, p.x) + (1.0 - r) * 2.6 + TIME * 0.45;
	vec2 sw = vec2(cos(a), sin(a)) * r;
	float n = noise(sw * 3.2 + vec2(TIME * 0.1)) * 0.65 + noise(sw * 7.5) * 0.35;
	float cloud = smoothstep(1.0, 0.25, r + (n - 0.5) * 0.7);
	vec3 col = mix(vec3(0.32, 0.27, 0.1), vec3(0.56, 0.52, 0.2), n);
	float alpha = cloud * 0.62;
	vec2 cell = floor(sw * 9.0);
	vec2 off = fract(sw * 9.0) - 0.5 - (vec2(hash(cell), hash(cell.yx + 3.0)) - 0.5) * 0.5;
	float crumb = step(0.72, hash(cell + 9.0)) * smoothstep(0.2, 0.12, length(off)) * step(r, 0.95);
	col = mix(col, vec3(0.93, 0.78, 0.45), crumb);
	alpha = max(alpha, crumb * 0.95);
	vec2 bc = floor(p * 4.0);
	float t = fract(TIME * 0.7 + hash(bc));
	float ring = smoothstep(0.05, 0.0, abs(length(fract(p * 4.0) - 0.5) - t * 0.38)) * step(0.6, hash(bc + 4.0)) * (1.0 - t) * step(r, 0.8);
	col = mix(col, vec3(0.93, 0.98, 1.0), ring);
	alpha = max(alpha, ring * 0.8);
	ALBEDO = col;
	ALPHA = alpha * (1.0 - smoothstep(0.75, 1.0, life));
}
