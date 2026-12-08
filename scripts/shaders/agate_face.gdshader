shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
// The sawn face of a Thunder Egg: wavy agate bands from the rind in to a dark crystal pocket,
// with tiny flecks that wink as you move. UV = position on the disc in -1..1. Compatibility-safe.

uniform vec3 tint : source_color = vec3(0.6, 0.35, 0.9);
uniform float seed = 1.0;
uniform float glow = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = UV;
	float a = atan(p.y, p.x);
	float wob = 0.045 * sin(a * 5.0 + seed) + 0.03 * sin(a * 11.0 - seed * 2.0);
	float r = length(p) + wob;
	float band = 0.5 + 0.5 * sin(r * 34.0 + sin(r * 9.0 + seed) * 2.0);
	vec3 pale = mix(tint, vec3(1.0, 0.97, 0.92), 0.72);
	vec3 col = mix(tint * 0.7, pale, smoothstep(0.25, 0.8, band));
	// Rind, then bands, then the hollow middle.
	col = mix(col, vec3(0.30, 0.23, 0.18), smoothstep(0.82, 0.9, r));
	float pocket = 1.0 - smoothstep(0.40, 0.5, r);
	col = mix(col, tint * 0.22, pocket);
	float cell = hash(floor(p * 26.0) + seed);
	float wink = step(0.9, cell) * pow(0.5 + 0.5 * sin(TIME * 3.0 + cell * 60.0 + dot(VIEW, vec3(9.0, 7.0, 3.0))), 6.0);
	ALBEDO = col;
	ROUGHNESS = 0.18;
	SPECULAR = 0.7;
	EMISSION = (tint * (pocket * 0.35 + 0.06) + vec3(wink) * (0.5 + pocket)) * glow * (1.0 - smoothstep(0.82, 0.9, r));
}
