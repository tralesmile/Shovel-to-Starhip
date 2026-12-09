shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// A hand-woven rag rug: concentric oval bands in the piece's colours, woven thread lines, a
// worn patch where feet land and a little firelight warmth. UV.x/y are 0..1 across the mat.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 band_a : source_color = vec4(0.78, 0.26, 0.2, 1.0);
uniform vec4 band_b : source_color = vec4(0.93, 0.74, 0.4, 1.0);
uniform vec4 band_c : source_color = vec4(0.2, 0.33, 0.38, 1.0);
uniform float warmth = 0.0;

varying vec2 puv;

void vertex() {
	puv = UV;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 q = (puv - 0.5) * 2.0;
	float d = length(q);
	if (d > 1.0) {
		discard;
	}
	float bands = d * 4.2;
	float id = floor(bands);
	float m = mod(id, 3.0);
	vec3 col = m < 0.5 ? band_a.rgb : (m < 1.5 ? band_b.rgb : band_c.rgb);
	// woven thread lines across the bands
	float weave = 0.5 + 0.5 * sin(puv.x * 150.0) * sin(puv.y * 120.0);
	col *= 0.86 + 0.14 * weave;
	// dark stitch line between bands
	float edge = abs(fract(bands) - 0.5);
	col *= 0.78 + 0.22 * smoothstep(0.0, 0.09, 0.5 - edge);
	// worn middle
	float wear = hash(floor(puv * 40.0)) * smoothstep(0.7, 0.0, d);
	col = mix(col, col * 0.8 + vec3(0.06), wear * 0.25);
	col += vec3(0.1, 0.035, 0.0) * warmth;
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
