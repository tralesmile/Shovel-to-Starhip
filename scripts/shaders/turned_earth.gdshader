shader_type spatial;
render_mode depth_draw_opaque;
// Run 101: the raw crater a stump leaves: lumpy damp clods, a darker hollow in the middle,
// pale torn rootlets, and a ragged edge that fades into the grass.

uniform vec3 damp : source_color = vec3(0.19, 0.11, 0.06);
uniform vec3 crumb : source_color = vec3(0.48, 0.32, 0.18);
uniform vec3 rootlet : source_color = vec3(0.86, 0.74, 0.5);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ragged = 0.82 + 0.3 * noise(p * 4.0);
	if (r > ragged) {
		discard;
	}
	float clod = noise(p * 9.0) * 0.6 + noise(p * 23.0) * 0.4;
	vec3 col = mix(damp, crumb, smoothstep(0.35, 0.8, clod));
	col *= mix(0.45, 1.15, smoothstep(0.1, 0.75, r));
	float a = atan(p.y, p.x);
	float thread = smoothstep(0.96, 1.0, sin(a * 11.0 + noise(p * 6.0) * 5.0)) * step(0.3, r) * step(r, 0.62);
	col = mix(col, rootlet, thread);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	NORMAL_MAP = vec3(0.5 + (noise(p * 9.0 + 3.0) - 0.5) * 0.8, 0.5 + (noise(p * 9.0 + 7.0) - 0.5) * 0.8, 1.0);
}
