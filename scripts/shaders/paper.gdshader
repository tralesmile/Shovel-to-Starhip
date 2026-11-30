shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// A note pinned by its top edge: the loose bottom lifts and curls in the breeze, with grain,
// foxed edges and rows of scribbled "handwriting" worked out from the UVs (no textures).

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 paper : source_color = vec4(0.97, 0.93, 0.8, 1.0);
uniform vec4 ink : source_color = vec4(0.22, 0.18, 0.25, 1.0);
uniform float seed = 1.0;
uniform float flutter = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	float loose = UV.y * UV.y;
	float gust = 0.55 + 0.45 * sin(TIME * 0.9 + seed);
	VERTEX.z += loose * flutter * gust * (0.035 + 0.025 * sin(TIME * 6.0 + seed * 3.0 + UV.x * 4.0));
}

void fragment() {
	vec3 c = paper.rgb * (0.95 + 0.08 * hash(floor(UV * 60.0) + seed));
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	c *= 0.8 + 0.2 * smoothstep(0.0, 0.09, edge);
	float row = floor(UV.y * 9.0);
	float across = abs(fract(UV.y * 9.0) - 0.5);
	float word = step(0.24, hash(vec2(floor(UV.x * 11.0 + hash(vec2(row, seed)) * 5.0), row + seed)));
	float squiggle = step(across, 0.13 + 0.07 * sin(UV.x * 150.0 + row * 7.0));
	float on = squiggle * word * step(1.5, row) * step(row, 7.5) * step(0.12, UV.x) * step(UV.x, 0.88);
	c = mix(c, ink.rgb, on * 0.78);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * 0.16;
}
