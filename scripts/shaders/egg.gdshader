shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// A speckled brown-cream egg that tapers at the top. `crack` (0..1) draws a jagged split
// creeping round its middle with side branches, with warm light leaking out as it opens.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 shell : source_color = vec4(0.96, 0.87, 0.72, 1.0);
uniform float half_height = 0.095;
uniform float crack : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_pos;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
	float up = clamp(VERTEX.y / half_height, -1.0, 1.0);
	VERTEX.xz *= 1.0 - 0.16 * max(up, 0.0) - 0.03 * up;         // pointier top, plumper base
}

float zig(float x) {
	float i = floor(x);
	return mix(hash(vec3(i, 1.0, 7.0)), hash(vec3(i + 1.0, 1.0, 7.0)), fract(x)) - 0.5;
}

void fragment() {
	vec3 cell = floor(local_pos * 190.0);
	float speck = step(0.93, hash(cell));
	vec3 c = mix(shell.rgb, shell.rgb * vec3(0.55, 0.4, 0.3), speck * 0.75);
	float ang = atan(local_pos.z, local_pos.x);
	float h = local_pos.y / half_height;
	float glow = 0.0;
	if (crack > 0.0) {
		// The main split runs round the waist, growing from the front both ways.
		float line_y = 0.12 + zig(ang * 4.2) * 0.34 + zig(ang * 11.0) * 0.12;
		float reach = crack * 3.35;
		float from_front = abs(atan(sin(ang - 1.57), cos(ang - 1.57)));
		float width = 0.035 + 0.09 * smoothstep(0.65, 1.0, crack);
		float main_line = step(abs(h - line_y), width) * step(from_front, reach);
		float branch = step(abs(fract(ang * 1.9 + zig(h * 9.0) * 0.5) - 0.5), 0.035)
			* step(abs(h - line_y), 0.5 * crack) * step(from_front, reach);
		glow = max(main_line, branch * step(0.35, crack));
		c = mix(c, vec3(0.22, 0.13, 0.08), glow);
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	EMISSION = c * vec3(0.46, 0.37, 0.27) + vec3(1.0, 0.7, 0.25) * glow * smoothstep(0.55, 1.0, crack) * 1.4;
}
