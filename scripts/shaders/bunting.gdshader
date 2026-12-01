shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Triangle flags on a string. UV.y is 0 on the string and 1 at the tip; the tip flaps.
// Each flag takes its colour from the vertex colour.

#include "res://scripts/shaders/toon_light.gdshaderinc"

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float flap = sin(TIME * 6.5 + w.x * 1.9 + w.z * 1.4) * 0.6 + sin(TIME * 11.0 + w.x * 3.1) * 0.25;
	VERTEX += NORMAL * flap * 0.16 * UV.y;
	VERTEX.y += abs(flap) * 0.04 * UV.y;
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.9 + 0.1 * step(0.5, fract(UV.y * 3.0)));
	EMISSION = COLOR.rgb * 0.12;
	ROUGHNESS = 1.0;
}
