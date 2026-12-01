shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The garage floor: a chalk blueprint. Faint paper when parked; while building, the
// 5 x 7 deck cells light up with a nose arrow and a soft pulse that runs nose-ward.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec2 size = vec2(4.6, 5.8);   // metres covered by the plane
uniform float cell = 0.6;
uniform float editing = 0.0;
uniform float layer_glow = 0.0;       // which build layer is active, 0..2 (tints the lines)

varying vec2 pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	pos = VERTEX.xz;
}

void fragment() {
	vec3 paper = vec3(0.09, 0.22, 0.42);
	float grain = hash(floor(pos * 38.0));
	vec3 col = paper * (0.9 + 0.18 * grain);
	// Deck cells: centred on the origin, 5 across and 7 along.
	vec2 half_deck = vec2(2.5, 3.5) * cell;
	float inside = step(abs(pos.x), half_deck.x) * step(abs(pos.y), half_deck.y);
	vec2 g = abs(fract((pos + half_deck) / cell + 0.5) - 0.5) * cell;
	float line = (1.0 - smoothstep(0.008, 0.026, min(g.x, g.y))) * inside;
	vec2 f = abs(fract(pos / (cell * 0.25) + 0.5) - 0.5) * cell * 0.25;
	float fine = (1.0 - smoothstep(0.002, 0.01, min(f.x, f.y))) * 0.18;
	// Chunky border.
	vec2 edge = size * 0.5 - abs(pos);
	float border = 1.0 - smoothstep(0.09, 0.11, min(edge.x, edge.y));
	float dash = step(0.5, fract((pos.x + pos.y) * 2.2 + TIME * editing * 0.6));
	// Nose arrow beyond the +z end of the deck.
	vec2 a = pos - vec2(0.0, half_deck.y + 0.34);
	float arrow = step(0.0, a.y + 0.14) * step(abs(a.x), (0.18 - a.y) * 0.9) * step(a.y, 0.18);
	float pulse = smoothstep(0.82, 1.0, fract(pos.y * 0.32 - TIME * 0.55)) * inside * editing;
	vec3 chalk = mix(vec3(0.82, 0.92, 1.0), vec3(1.0, 0.86, 0.45), layer_glow * 0.5);
	col = mix(col, chalk, clamp(line * (0.35 + 0.65 * editing) + fine, 0.0, 1.0));
	col = mix(col, mix(vec3(0.95, 0.72, 0.2), vec3(0.12, 0.12, 0.14), dash), border);
	col = mix(col, vec3(1.0, 0.85, 0.35), arrow);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = chalk * (line * 0.55 * editing + pulse * 0.35) + vec3(1.0, 0.8, 0.3) * arrow * 0.35 * editing;
}
