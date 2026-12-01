shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Toadstool flesh: warm cream with soft upright fibres, a mossy blush at the foot and a gentle
// inner light so stems never turn to grey concrete in their own shade.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec3 flesh : source_color = vec3(0.97, 0.9, 0.74);
uniform vec3 fibre : source_color = vec3(0.83, 0.68, 0.52);
uniform vec3 foot : source_color = vec3(0.55, 0.6, 0.5);
uniform float inner_light = 0.2;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float a = atan(obj_pos.z, obj_pos.x);
	float lines = smoothstep(0.55, 0.95, sin(a * 19.0 + sin(obj_pos.y * 3.1 + a * 3.0) * 1.4));
	lines *= 0.55 + 0.45 * sin(obj_pos.y * 5.3 + a * 7.0);
	vec3 col = mix(flesh, fibre, clamp(lines, 0.0, 1.0));
	col = mix(foot, col, smoothstep(0.0, 0.45, obj_pos.y));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = col * inner_light;
}
