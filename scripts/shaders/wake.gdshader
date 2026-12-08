shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
// The raft's wake: a ribbon trailing the stern. UV.x runs across (0..1), UV.y is age (0 new, 1 gone),
// COLOR.a is how fast we were going. Two bright arms of a V with churned foam between.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

uniform float daylight = 1.0;   // unshaded, so we dim it ourselves after dark
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float side = abs(UV.x - 0.5) * 2.0;
	float age = UV.y;
	float n = noise(world_pos.xz * 3.2 + vec2(TIME * 0.9, -TIME * 0.6));
	float arms = smoothstep(0.5, 0.72, side + (n - 0.5) * 0.35) * (1.0 - smoothstep(0.9, 1.0, side));
	float churn = smoothstep(0.52, 0.8, n) * (1.0 - smoothstep(0.1, 0.75, side)) * (1.0 - smoothstep(0.0, 0.55, age));
	float a = clamp(arms + churn, 0.0, 1.0) * (1.0 - age) * (1.0 - age) * COLOR.a;
	ALBEDO = vec3(0.95, 0.99, 1.0) * daylight;
	ALPHA = clamp(a * 1.5, 0.0, 0.95);
}
