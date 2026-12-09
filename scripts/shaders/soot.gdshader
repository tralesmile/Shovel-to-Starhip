shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
// Laid over the farmer after a trip down a chimney: blotchy black soot that wears off.

uniform float amount = 1.0;

varying vec3 lpos;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float n = noise(lpos * 6.0) * 0.7 + noise(lpos * 19.0) * 0.3;
	ALBEDO = vec3(0.035, 0.03, 0.028);
	ALPHA = smoothstep(0.84 - amount * 0.55, 1.0 - amount * 0.45, n) * 0.9;
}
