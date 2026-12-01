shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Giant toadstool cap on the shared cartoon lighting: raised pale spots scattered in 3D (so they
// never stretch over the dome), a darker rolled lip, fanned gills underneath that glow after dark,
// and a jelly wobble that rings through the cap when something lands on it.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec3 cap_color : source_color = vec3(0.86, 0.2, 0.28);
uniform vec3 spot_color : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 gill_color : source_color = vec3(0.98, 0.86, 0.72);
uniform vec3 glow_color : source_color = vec3(0.35, 1.0, 0.85);
uniform float radius = 1.0;
uniform float spot_density = 3.2;   // spot cells per cap radius
uniform float night = 0.0;
uniform float self_glow = 0.0;      // glowing kinds shine a little even by day
uniform float jiggle = 0.0;         // 0..1, set when bounced on, eases back to 0

varying vec3 obj_pos;
varying float under;

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void vertex() {
	obj_pos = VERTEX / radius;
	under = step(NORMAL.y, -0.35);
	float edge = length(VERTEX.xz) / radius;
	float wave = sin(TIME * 22.0 - edge * 7.0) * jiggle;
	VERTEX.y += wave * 0.16 * radius * (0.25 + edge * edge);
	VERTEX.xz *= 1.0 + wave * 0.05;
}

// Distance to the nearest jittered spot centre, and that spot's size roll.
vec2 spots(vec3 p) {
	vec3 cell = floor(p);
	vec2 best = vec2(9.0, 0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 c = cell + vec3(float(x), float(y), float(z));
				float h = hash3(c);
				vec3 at = c + 0.2 + 0.6 * vec3(h, hash3(c + 17.0), hash3(c + 43.0));
				float d = distance(p, at) / (0.16 + 0.26 * hash3(c + 5.0));
				if (d < best.x) {
					best = vec2(d, h);
				}
			}
		}
	}
	return best;
}

void fragment() {
	float r = length(obj_pos.xz);
	vec3 col;
	vec3 glow = vec3(0.0);
	if (under > 0.5) {
		float a = atan(obj_pos.z, obj_pos.x);
		float gills = smoothstep(0.2, 0.75, abs(sin(a * 34.0 + sin(r * 9.0) * 0.6)));
		col = mix(gill_color * 0.55, gill_color, gills);
		float ring = 0.7 + 0.3 * sin(TIME * 1.7 - r * 8.0);
		glow = glow_color * gills * (0.12 + 1.1 * night + self_glow * 0.6) * ring * smoothstep(0.15, 0.6, r);
	} else {
		vec2 s = spots(obj_pos * spot_density);
		float spot = 1.0 - smoothstep(0.82, 1.0, s.x);
		float spot_edge = (1.0 - smoothstep(1.0, 1.25, s.x)) - spot;
		col = mix(cap_color * 1.12, cap_color * 0.82, smoothstep(0.1, 1.0, r));
		col = mix(col, cap_color * 0.6, clamp(spot_edge, 0.0, 1.0));
		col = mix(col, spot_color, spot);
		col *= 1.0 - 0.25 * smoothstep(0.9, 1.0, r);
		glow = glow_color * spot * (0.7 * night + self_glow * 0.35) * (0.75 + 0.25 * sin(TIME * 2.2 + s.y * 20.0));
		glow += col * self_glow * 0.18;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = glow + col * 0.06;
}
