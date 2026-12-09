shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One sheet of the smoke that gathers under your ceiling: slow churning wisps, thinned out in a
// circle round you so you can still see what you are doing.

uniform vec4 tone : source_color = vec4(0.34, 0.32, 0.33, 1.0);
uniform float density = 0.0;
uniform vec3 hole = vec3(0.0);
uniform float seed = 0.0;

varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * 1.15 + seed * 7.3;
	vec2 swirl = vec2(noise(p * 0.7 + TIME * 0.11), noise(p * 0.7 - TIME * 0.09)) * 1.8;
	float n = noise(p + swirl + vec2(TIME * 0.16, -TIME * 0.07)) * 0.65 + noise(p * 2.7 - swirl + TIME * 0.2) * 0.35;
	float near_you = smoothstep(0.35, 1.15, distance(wpos.xz, hole.xz));
	ALBEDO = tone.rgb * mix(0.75, 1.25, n);
	ALPHA = density * smoothstep(0.18, 0.85, n) * mix(0.25, 1.0, near_you);
}
