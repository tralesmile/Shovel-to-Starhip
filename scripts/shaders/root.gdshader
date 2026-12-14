shader_type spatial;
render_mode cull_disabled;
// Run 101: old stump roots. Ridged bark running along the root (UV.x), damp soil clinging near
// the ground, and as `stress` rises the bark splits to show pale stretched fibres that quiver.

uniform float stress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 bark : source_color = vec3(0.34, 0.22, 0.13);
uniform vec3 soil : source_color = vec3(0.2, 0.13, 0.08);
uniform vec3 fibre : source_color = vec3(0.93, 0.8, 0.55);

varying vec3 world;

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
	float quiver = max(stress - 0.6, 0.0) * 0.04;
	VERTEX += NORMAL * sin(TIME * 55.0 + UV.x * 17.0) * quiver * UV.x;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ridge = noise(vec2(UV.x * 7.0, UV.y * 22.0));
	vec3 col = bark * (0.7 + 0.6 * ridge);
	float dirt = smoothstep(0.16, 0.0, world.y) * (0.5 + noise(world.xz * 18.0));
	col = mix(col, soil, clamp(dirt, 0.0, 1.0));
	float split = noise(vec2(UV.x * 16.0, UV.y * 40.0));
	float show = smoothstep(1.0 - stress * 0.75, 1.02 - stress * 0.75, split) * step(0.3, stress);
	col = mix(col, fibre, show);
	ALBEDO = col;
	EMISSION = fibre * show * max(stress - 0.55, 0.0) * 0.8;
	ROUGHNESS = 0.95;
}
