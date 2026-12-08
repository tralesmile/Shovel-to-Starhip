shader_type spatial;
// The Mayor's Strongbox: brushed brass with rows of rivets. Every knock leaves darker
// scuffs and dents, and just before it gives way the seams leak golden light.

uniform vec3 brass : source_color = vec3(1.0, 0.76, 0.24);
uniform vec3 shade : source_color = vec3(0.62, 0.42, 0.12);
uniform float dents : hint_range(0.0, 1.0) = 0.0;
uniform vec3 half_size = vec3(0.55, 0.62, 0.5);

varying vec3 local;
varying vec3 n_local;

void vertex() {
	local = VERTEX;
	n_local = NORMAL;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	// Position on the face we are looking at, and how far it is from that face's edges.
	vec3 an = abs(n_local);
	vec2 uv = an.x > 0.5 ? local.zy : (an.y > 0.5 ? local.xz : local.xy);
	vec2 hs = an.x > 0.5 ? half_size.zy : (an.y > 0.5 ? half_size.xz : half_size.xy);
	vec2 edge = hs - abs(uv);
	float e = min(edge.x, edge.y);
	float band = 1.0 - smoothstep(0.1, 0.115, e);
	vec2 cell = fract(uv / 0.17) - 0.5;
	float rivet = band * (1.0 - smoothstep(0.14, 0.2, length(cell))) * step(0.025, e);
	float brushed = noise(vec3(uv.x * 3.0, uv.y * 90.0, 0.0));
	vec3 col = mix(brass * (0.9 + 0.2 * brushed), shade, band * 0.75);
	col = mix(col, brass * 1.35, rivet);
	float scuff = smoothstep(0.78 - dents * 0.4, 0.86 - dents * 0.4, noise(local * 5.5)) * step(0.01, dents);
	col = mix(col, shade * 0.4, scuff);
	ALBEDO = col;
	METALLIC = 0.35 - scuff * 0.25;
	ROUGHNESS = 0.34 + brushed * 0.12 + scuff * 0.45;
	float seam = (1.0 - smoothstep(0.0, 0.018, abs(e - 0.11))) * smoothstep(0.55, 1.0, dents);
	EMISSION = vec3(1.0, 0.76, 0.25) * seam * (1.6 + sin(TIME * 11.0) * 0.8) + col * 0.2;
}
