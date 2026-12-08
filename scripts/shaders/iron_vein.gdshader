shader_type spatial;
// A seam of iron in the cave wall: dark slate with wandering rusty bands that catch the lamp
// and winking flecks, so you can spot it coming at speed.

uniform vec3 rock : source_color = vec3(0.23, 0.21, 0.26);
uniform vec3 rust : source_color = vec3(0.86, 0.42, 0.2);
uniform vec3 shine : source_color = vec3(1.0, 0.82, 0.6);
uniform float ripe = 1.0; // 0 once mined

varying vec3 local;

void vertex() {
	local = VERTEX;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	float wave = local.y * 3.2 + sin(local.x * 3.1 + local.z * 1.7) * 0.9 + sin(local.z * 4.3) * 0.5;
	float band = smoothstep(0.55, 0.85, sin(wave * 2.0)) * ripe;
	float pulse = 0.75 + 0.25 * sin(TIME * 3.0 - local.y * 4.0);
	float fleck = step(0.93, hash(floor(local * 9.0))) * ripe;
	float wink = fleck * pow(max(0.0, sin(TIME * 4.0 + hash(floor(local * 9.0) + 3.0) * 40.0)), 8.0);
	ALBEDO = mix(rock, rust, band);
	ROUGHNESS = mix(0.95, 0.4, band);
	METALLIC = band * 0.35;
	EMISSION = rust * band * 0.55 * pulse + shine * wink * 2.5;
}
