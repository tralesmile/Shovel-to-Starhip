shader_type spatial;
render_mode diffuse_lambert, specular_disabled, world_vertex_coords;
// A woven heap of straw: three layers of thin crossing stalks with dark gaps between them,
// each stalk its own shade, on the shared cartoon lighting.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 straw : source_color = vec4(0.93, 0.74, 0.28, 1.0);
uniform float density = 26.0;     // stalks per metre

varying vec3 wpos;

void vertex() {
	wpos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// One layer of stalks lying at `angle`: returns (coverage, shade).
vec2 layer(vec2 p, float angle, float offset) {
	vec2 q = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * p;
	q.y += sin(q.x * 9.0 + offset) * 0.012;                     // a gentle bend
	float lane = floor(q.y * density + offset);
	float run = floor(q.x * 4.5 + hash(vec2(lane, offset)) * 9.0);
	float h = hash(vec2(lane, run + offset));
	float across = abs(fract(q.y * density + offset) - 0.5) * 2.0;
	float cover = step(across, 0.72) * step(0.28, h);
	return vec2(cover, 0.72 + 0.5 * h - across * 0.18);
}

void fragment() {
	vec2 p = wpos.xz + vec2(wpos.y * 0.6, wpos.y * 0.35);
	vec3 c = straw.rgb * 0.46;                                    // shadow between stalks
	vec2 a = layer(p, 0.35, 3.1);
	vec2 b = layer(p, 1.75, 17.7);
	vec2 d = layer(p, 2.8, 41.3);
	c = mix(c, straw.rgb * a.y * 0.86, a.x);
	c = mix(c, straw.rgb * b.y * 0.98, b.x);
	c = mix(c, min(straw.rgb * d.y * 1.14, vec3(1.0)), d.x);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * 0.2;
}
