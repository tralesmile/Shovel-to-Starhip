shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Gran's folk-art paintwork for the Goat Cart: planked red boards with cream trim, hand-painted
// daisies on a wavy vine, paint chipped back to the wood along the edges, and road mud that
// climbs from the bottom as you travel (and washes off in the rain).

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 paint : source_color = vec4(0.78, 0.2, 0.16, 1.0);
uniform vec4 trim : source_color = vec4(0.98, 0.9, 0.66, 1.0);
uniform vec4 leaf : source_color = vec4(0.24, 0.55, 0.34, 1.0);
uniform vec4 bare_wood : source_color = vec4(0.66, 0.46, 0.27, 1.0);
uniform vec2 half_size = vec2(0.75, 0.2);   // half length and half height of the painted face
uniform int along_axis = 2;                 // 0: the board runs along x, 2: along z
uniform float mud = 0.0;
uniform float flowers = 1.0;

varying vec3 lpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float u = along_axis == 0 ? lpos.x : lpos.z;
	float v = lpos.y;
	vec3 col = paint.rgb;
	// Two planks, each its own shade, with a dark gap and a faint grain showing through.
	col *= 0.93 + 0.1 * hash(vec2(step(0.0, v), 3.0));
	col *= 1.0 - 0.45 * (1.0 - smoothstep(0.004, 0.011, abs(v + 0.005)));
	col *= 0.95 + 0.07 * noise(vec2(u * 5.0, v * 70.0));
	// Cream trim lines inset from the edges.
	vec2 inset = half_size - vec2(abs(u), abs(v));
	float edge = min(inset.x, inset.y);
	float line = smoothstep(0.024, 0.03, edge) * (1.0 - smoothstep(0.042, 0.048, edge));
	col = mix(col, trim.rgb, line);
	if (flowers > 0.5 && inset.x > 0.07) {
		float vine_y = sin(u * 13.4) * half_size.y * 0.22 - half_size.y * 0.04;
		float vine = 1.0 - smoothstep(0.006, 0.013, abs(v - vine_y));
		col = mix(col, leaf.rgb, vine);
		// Leaves: little tilted ovals between the blooms.
		float lc = floor(u / 0.235) * 0.235 + 0.1175;
		vec2 lp = vec2(u - lc, v - sin(lc * 13.4) * half_size.y * 0.22 + half_size.y * 0.04 - 0.035);
		lp = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * lp;
		col = mix(col, leaf.rgb * 1.15, 1.0 - smoothstep(0.85, 1.05, length(lp / vec2(0.045, 0.018))));
		// Daisies: five fat petals round a gold middle.
		float cell = floor(u / 0.47 + 0.5);
		float cx = cell * 0.47;
		if (half_size.x - abs(cx) > 0.12) {
			vec2 p = vec2(u - cx, v - sin(cx * 13.4) * half_size.y * 0.22 + half_size.y * 0.04);
			float r = length(p);
			float petal = 0.045 + 0.022 * abs(cos(atan(p.y, p.x) * 2.5 + hash(vec2(cell, 1.0)) * 6.0));
			col = mix(col, trim.rgb, 1.0 - smoothstep(petal - 0.006, petal + 0.002, r));
			col = mix(col, vec3(0.97, 0.62, 0.1), 1.0 - smoothstep(0.019, 0.026, r));
		}
	}
	// Chips: bare wood where knocks have taken the paint off near the edges.
	float chip = noise(vec2(u * 21.0, v * 27.0)) + noise(vec2(u * 63.0, v * 61.0)) * 0.35;
	chip = smoothstep(1.04, 1.1, chip + (1.0 - smoothstep(0.0, 0.045, edge)) * 0.24);
	col = mix(col, bare_wood.rgb, chip);
	// Road mud: a ragged tide line that creeps up the side, with spatter above it.
	float h = (v + half_size.y) / max(half_size.y * 2.0, 0.001);
	float tide = mud * 0.82 + (noise(vec2(u * 9.0, 2.0)) - 0.5) * 0.22 * step(0.02, mud);
	float caked = (1.0 - smoothstep(tide - 0.05, tide + 0.02, h)) * step(0.02, mud);
	float spot = smoothstep(0.86 - mud * 0.2, 0.9 - mud * 0.2, noise(vec2(u * 34.0, v * 38.0))) * smoothstep(0.02, 0.2, mud);
	vec3 dirt = mix(vec3(0.27, 0.18, 0.1), vec3(0.43, 0.31, 0.18), noise(vec2(u * 15.0, v * 19.0)));
	col = mix(col, dirt, max(caked, spot * (1.0 - smoothstep(tide + 0.1, tide + 0.45, h))));
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
