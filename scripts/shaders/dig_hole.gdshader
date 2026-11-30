shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// A dug hole on flat ground without cutting the terrain: a ragged disc that ray-marches into an
// imaginary cylinder underneath it (interior mapping), so you see soil bands on the far wall and
// a dark floor that shifts correctly as the camera moves. `deep` grows with every shovel strike.

uniform float radius = 0.62;
uniform float deep = 0.3;
uniform float seed = 0.0;
uniform vec4 topsoil : source_color = vec4(0.46, 0.30, 0.17, 1.0);
uniform vec4 subsoil : source_color = vec4(0.62, 0.40, 0.22, 1.0);
uniform vec4 clay : source_color = vec4(0.36, 0.20, 0.13, 1.0);

#include "res://scripts/shaders/toon_light.gdshaderinc"

varying vec3 local_pos;
varying vec3 cam_local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	local_pos = VERTEX;
	cam_local = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
}

void fragment() {
	vec2 p = local_pos.xz;
	float ang = atan(p.y, p.x);
	// The wobble samples a circle in noise space so the edge has no seam.
	float edge = radius * (0.9 + 0.2 * noise(vec2(cos(ang), sin(ang)) * 3.5 + 5.0));
	if (length(p) > edge) {
		discard;
	}
	vec3 o = vec3(p.x, 0.0, p.y);
	vec3 d = normalize(local_pos - cam_local);
	d.y = min(d.y, -0.02);
	float t_floor = deep / -d.y;
	float a = max(dot(d.xz, d.xz), 0.00001);
	float b = 2.0 * dot(o.xz, d.xz);
	float c = dot(o.xz, o.xz) - edge * edge;
	float t_wall = (-b + sqrt(max(b * b - 4.0 * a * c, 0.0))) / (2.0 * a);
	vec3 col;
	if (t_wall < t_floor) {
		vec3 h = o + d * t_wall;
		float down = clamp(-h.y / max(deep, 0.01), 0.0, 1.0);
		float wave = noise(vec2(atan(h.z, h.x) * 5.0, h.y * 9.0)) * 0.09;
		float band = -h.y + wave;
		col = band < 0.1 ? topsoil.rgb : (band < 0.34 ? subsoil.rgb : clay.rgb);
		// Pebbles stuck in the wall.
		col = mix(col, vec3(0.62, 0.6, 0.55), step(0.86, noise(vec2(atan(h.z, h.x) * 14.0, h.y * 26.0))));
		col *= mix(1.0, 0.42, down);
	} else {
		vec3 h = o + d * t_floor;
		col = clay.rgb * (0.5 + 0.3 * noise(h.xz * 14.0));
		col *= mix(0.95, 0.5, clamp(deep, 0.0, 1.0));
		col *= mix(1.0, 0.6, smoothstep(edge * 0.55, edge, length(h.xz)));
	}
	// A crumbly lip.
	col = mix(col, topsoil.rgb * 0.95, smoothstep(edge - 0.07, edge, length(p)));
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
