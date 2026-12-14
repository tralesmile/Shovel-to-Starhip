shader_type spatial;
render_mode unshaded, cull_back;
// The face of Gran's hanging scale: enamel dial, coloured weight bands, ticks, a swinging
// needle (0..1 round a 270 degree sweep) and a gold flash when a good fish lands.

uniform float needle = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

vec2 dir(float k) {
	float a = mix(-2.356, 2.356, k);
	return vec2(sin(a), cos(a));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.x, p.y);
	float k = (a + 2.356) / 4.712;
	vec3 col = vec3(0.95, 0.91, 0.79) * (1.0 - 0.14 * r * r);
	if (k >= 0.0 && k <= 1.0 && r > 0.62 && r < 0.8) {
		col = k < 0.3 ? vec3(0.45, 0.7, 0.35) : (k < 0.65 ? vec3(0.95, 0.72, 0.2) : vec3(0.85, 0.28, 0.18));
	}
	if (k >= -0.02 && k <= 1.02 && r > 0.66 && r < 0.86) {
		float t = abs(fract(k * 10.0 + 0.5) - 0.5) / 10.0 * 4.712 * r;
		if (t < 0.018) col = vec3(0.16, 0.11, 0.08);
	}
	if (r > 0.87) col = mix(vec3(0.72, 0.52, 0.2), vec3(1.0, 0.86, 0.45), smoothstep(-0.4, 1.0, p.y));
	vec2 n = dir(clamp(needle, -0.03, 1.08));
	if (seg(p - vec2(0.03, -0.04), -n * 0.18, n * 0.74) < 0.035) col *= 0.72;
	if (seg(p, -n * 0.18, n * 0.74) < mix(0.055, 0.012, clamp(dot(p, n), 0.0, 1.0))) col = vec3(0.7, 0.1, 0.08);
	if (r < 0.11) col = vec3(0.25, 0.18, 0.1);
	col += vec3(1.0, 0.82, 0.3) * flash * (0.35 + 0.65 * step(0.87, r));
	col += vec3(0.16) * smoothstep(0.12, 0.0, abs(p.x * 0.6 + p.y - 0.55)) * step(r, 0.86);
	ALBEDO = col;
}
