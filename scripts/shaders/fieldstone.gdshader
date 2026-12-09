shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Dry-laid fieldstone: rounded stones of different greys and browns in pale mortar, a little moss
// outside and soot licking up the firebox. The pattern lives in world space, so every block of a
// hearth or chimney joins up into one piece of masonry.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 base : source_color = vec4(0.62, 0.58, 0.54, 1.0);
uniform vec4 mortar : source_color = vec4(0.82, 0.77, 0.66, 1.0);
uniform float soot = 0.0;
uniform float moss = 0.25;
uniform float stone_size = 0.19;

varying vec3 wpos;
varying vec3 wnorm;

vec3 hash3(vec2 p) {
	vec3 q = vec3(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)), dot(p, vec2(419.2, 371.9)));
	return fract(sin(q) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 an = abs(wnorm);
	vec2 uv = an.y > 0.7 ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	uv /= stone_size;
	uv.y *= 1.35;
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	float best = 8.0;
	float second = 8.0;
	vec3 id = vec3(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec3 h = hash3(i + o);
			float d = length(o + 0.15 + h.xy * 0.7 - f);
			if (d < best) {
				second = best;
				best = d;
				id = h;
			} else if (d < second) {
				second = d;
			}
		}
	}
	vec3 stone = base.rgb * mix(0.78, 1.18, id.z);
	stone = mix(stone, stone * vec3(1.12, 0.94, 0.78), step(0.7, id.x) * 0.8);
	stone *= 1.08 - 0.25 * best;                 // each stone bulges
	float joint = 1.0 - smoothstep(0.04, 0.13, second - best);
	vec3 col = mix(stone, mortar.rgb, joint);
	col = mix(col, vec3(0.33, 0.47, 0.22), moss * smoothstep(0.55, 0.9, hash3(floor(uv * 3.0)).y) * step(0.6, an.y + id.y * 0.4));
	col = mix(col, vec3(0.07, 0.06, 0.055), soot * (0.65 + 0.35 * id.y));
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
