shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Hand-raked dirt race track. UV.x runs across (-1..1), UV.y is metres along the lap.
// Wheel grooves, scattered pebbles, rumble kerbs and a chequered start line.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform float lap_length = 150.0;
uniform float dusk = 0.0;   // 0 day .. 1 night: kerb reflectors light the way

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float across = UV.x;
	float along = UV.y;
	vec2 m = vec2(across * 3.0, along);
	vec3 dirt = mix(vec3(0.74, 0.53, 0.31), vec3(0.88, 0.68, 0.42), noise(m * 0.9));
	dirt *= 0.9 + 0.2 * noise(m * 5.0);
	// Two pairs of wheel grooves that wander a little.
	float wob = (noise(vec2(along * 0.22, 3.0)) - 0.5) * 0.12;
	float groove = 0.0;
	for (int i = 0; i < 2; i++) {
		float c = (i == 0 ? -0.34 : 0.34) + wob;
		groove = max(groove, 1.0 - smoothstep(0.05, 0.12, abs(abs(across - c) - 0.13)));
	}
	dirt *= 1.0 - groove * 0.17 * (0.6 + 0.4 * noise(m * 2.0));
	// Pebbles.
	vec2 cell = floor(m * 3.4);
	vec2 in_cell = fract(m * 3.4) - 0.5 - (vec2(hash(cell + 7.0), hash(cell + 13.0)) - 0.5) * 0.5;
	float pebble = step(0.93, hash(cell)) * (1.0 - smoothstep(0.15, 0.22, length(in_cell)));
	dirt = mix(dirt, vec3(0.78, 0.71, 0.6), pebble);
	// Kerbs: red and cream blocks.
	float kerb = step(0.84, abs(across));
	vec3 kerb_col = mix(vec3(0.86, 0.2, 0.15), vec3(0.96, 0.92, 0.82), step(0.5, fract(along / 1.8)));
	vec3 col = mix(dirt, kerb_col, kerb);
	col *= 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.03, abs(abs(across) - 0.84)));
	// Chequered start / finish line.
	float d = min(along, lap_length - along);
	if (d < 0.55 && abs(across) < 0.84) {
		float c = mod(floor(across * 3.0 / 0.37) + floor((along < 1.0 ? along : along - lap_length) / 0.37 + 4.0), 2.0);
		col = mix(vec3(0.07), vec3(0.96), c);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	// After dark every other kerb block has a cat's-eye reflector that glows.
	float eye = (1.0 - smoothstep(0.05, 0.16, length(vec2((abs(across) - 0.92) * 3.0, mod(along, 1.8) - 0.45))));
	EMISSION = vec3(1.0, 0.72, 0.25) * eye * dusk * 2.2 + col * kerb * dusk * 0.12;
}
