shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Gran's millstone: pale grit with the radial furrows a real stone is dressed with, and a coat of
// flour that thickens the more she has ground. Spinning is done by rotating the mesh.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 stone_color : source_color = vec4(0.62, 0.6, 0.57, 1.0);
uniform vec4 flour_color : source_color = vec4(0.97, 0.95, 0.9, 1.0);
uniform float dust = 0.2;          // 0..1 how floury it is
uniform float furrows = 14.0;
uniform float glow = 0.0;          // warm friction glow while it runs fast
varying vec3 lpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float a = atan(lpos.z, lpos.x);
	float r = length(lpos.xz);
	// Furrows: a saw-tooth in angle that leans with the radius (harp dressing).
	float f = fract((a / TAU) * furrows + r * 1.6);
	float groove = smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.55, 0.7, f));
	float grit = hash(floor(lpos.xz * 38.0 + lpos.y * 11.0));
	vec3 col = stone_color.rgb * (0.9 + 0.2 * grit);
	col *= mix(0.72, 1.0, groove);
	// Flour settles in the grooves first, then over everything.
	float coat = clamp(dust * (0.55 + 0.9 * (1.0 - groove)) + (grit - 0.5) * 0.25 * dust, 0.0, 1.0);
	col = mix(col, flour_color.rgb, coat);
	ALBEDO = col;
	EMISSION = vec3(1.0, 0.5, 0.2) * glow * 0.25 * groove;
	ROUGHNESS = 1.0;
}
