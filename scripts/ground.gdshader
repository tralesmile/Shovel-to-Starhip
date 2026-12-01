shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Terrain: grass with soft colour variation, sandy shores, rocky slopes,
// warmer hilltops, and worn dirt paths with ragged edges.

#include "res://scripts/shaders/toon_light.gdshaderinc"
#include "res://scripts/shaders/puddle.gdshaderinc"

uniform vec3 grass_a : source_color = vec3(0.27, 0.48, 0.27);
uniform vec3 grass_b : source_color = vec3(0.35, 0.56, 0.30);
uniform vec3 grass_dark : source_color = vec3(0.21, 0.39, 0.22);
uniform vec3 hill_top : source_color = vec3(0.45, 0.58, 0.30);
uniform vec3 dirt : source_color = vec3(0.62, 0.46, 0.30);
uniform vec3 sand : source_color = vec3(0.86, 0.78, 0.55);
uniform vec3 rock : source_color = vec3(0.52, 0.5, 0.48);

uniform vec3 hollow = vec3(0.0, 0.0, 0.0);   // Glowcap Hollow: centre x, centre z, radius
uniform float hollow_night = 0.0;
uniform vec3 moss_a : source_color = vec3(0.19, 0.40, 0.36);
uniform vec3 moss_b : source_color = vec3(0.27, 0.30, 0.44);
uniform vec3 fleck : source_color = vec3(0.45, 1.0, 0.82);

varying vec3 world_pos;
varying vec3 world_nrm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world_pos.xz;
	float n = noise(p * 0.08) * 0.6 + noise(p * 0.3) * 0.3 + noise(p * 1.5) * 0.1;
	vec3 col = mix(grass_a, grass_b, smoothstep(0.3, 0.7, n));
	float patches = smoothstep(0.62, 0.8, noise(p * 0.05 + 7.0));
	col = mix(col, grass_dark, patches * 0.6);
	// Hilltops dry out a little.
	col = mix(col, hill_top, smoothstep(2.0, 8.0, world_pos.y) * 0.6);
	// Rocky where it's steep.
	float slope = 1.0 - world_nrm.y;
	col = mix(col, rock, smoothstep(0.32, 0.45, slope));
	// Sandy near water.
	col = mix(col, sand, 1.0 - smoothstep(-0.75, -0.35, world_pos.y));
	// Paths: farm gate -> road, farm -> house, farm -> store, store -> spaceport.
	float d = seg(p, vec2(0.0, 5.0), vec2(0.0, 11.5));
	d = min(d, seg(p, vec2(-1.0, 7.0), vec2(-12.5, 1.8)));
	d = min(d, seg(p, vec2(1.0, 7.5), vec2(14.0, 8.8)));
	d = min(d, seg(p, vec2(14.0, 8.8), vec2(24.0, -8.0)));
	d = min(d, seg(p, vec2(24.0, -8.0), vec2(31.0, -18.0)));
	// The trail north to Glowcap Hollow, skirting the Rockfall.
	d = min(d, seg(p, vec2(-1.0, -5.5), vec2(-6.5, -17.0)));
	d = min(d, seg(p, vec2(-6.5, -17.0), vec2(-7.0, -36.0)));
	d = min(d, seg(p, vec2(-7.0, -36.0), vec2(-0.5, -45.0)));
	d += (noise(p * 0.9) - 0.5) * 0.45;
	float path = 1.0 - smoothstep(0.55, 0.85, d);
	vec3 dirt_col = dirt * (0.9 + 0.2 * noise(p * 3.0));
	col = mix(col, dirt_col, path);
	vec3 shine = vec3(0.0);
	if (hollow.z > 0.0) {
		float hd = distance(p, hollow.xy) + (noise(p * 0.22) - 0.5) * 7.0;
		float inside = 1.0 - smoothstep(hollow.z - 2.0, hollow.z + 2.5, hd);
		vec3 moss = mix(moss_a, moss_b, smoothstep(0.35, 0.68, noise(p * 0.17 + 3.0)));
		moss *= 0.9 + 0.2 * noise(p * 2.2);
		col = mix(col, moss, inside * (1.0 - path * 0.6));
		// Glowing lichen: little round flecks, each breathing on its own beat.
		vec2 cell = floor(p * 1.6);
		float h = hash(cell);
		vec2 at = vec2(hash(cell + 7.1), hash(cell + 13.7)) * 0.6 + 0.2;
		float dot_r = distance(fract(p * 1.6), at);
		float spark = step(0.82, h) * (1.0 - smoothstep(0.05, 0.13, dot_r)) * inside * (1.0 - path);
		float beat = 0.65 + 0.35 * sin(TIME * 1.6 + h * 60.0);
		col = mix(col, fleck, spark * 0.75);
		shine = fleck * spark * beat * (0.15 + 1.5 * hollow_night) + moss * inside * hollow_night * 0.12;
	}
	if (wetness > 0.001 || pours[0].w > 0.0) {
		float m = flood_margin(p);
		// Rain soaks in: darker everywhere, darkest on the bare paths.
		float damp = smoothstep(0.0, 0.35, wetness);
		col *= 1.0 - damp * mix(0.17, 0.3, path);
		// A ring of churned mud round every puddle.
		float mud = smoothstep(-0.2, -0.02, m) * (0.75 + 0.5 * noise(p * 4.0));
		col = mix(col, vec3(0.2, 0.13, 0.08), clamp(mud, 0.0, 1.0) * 0.75);
		float water = smoothstep(-0.012, 0.028, m);
		if (water > 0.001) {
			float fres = 0.0;
			vec3 mirror = water_mirror(p, normalize(CAMERA_POSITION_WORLD - world_pos), TIME, fres);
			vec3 bed = vec3(0.12, 0.13, 0.13);
			col = mix(col, bed * (1.0 - fres), water);
			shine = mix(shine, mirror * (0.34 + 0.72 * fres), water);
			// A bright lip where the water meets the mud, so the edge reads from far off.
			shine += sky_mirror * (1.0 - smoothstep(0.004, 0.05, abs(m - 0.03))) * 0.16 * water;
		}
		// Rain pocks the soaked ground too, faintly.
		if (raining > 0.02 && water < 0.5) {
			shine += vec3(0.55, 0.65, 0.8) * rain_rings(p, TIME).x * raining * 0.07 * damp;
		}
	}
	ALBEDO = col;
	EMISSION = shine;
	ROUGHNESS = 1.0;
}
