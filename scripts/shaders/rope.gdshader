shader_type spatial;
// Twisted hemp: diagonal strands with a darker groove, and a pale rim so it reads against sky.
uniform vec3 hemp : source_color = vec3(0.78, 0.6, 0.34);

varying float around;

void vertex() {
	around = atan(NORMAL.y, NORMAL.x);
}

void fragment() {
	float twist = fract(UV.x * 5.0 + around * 0.477);
	float groove = smoothstep(0.0, 0.18, twist) * smoothstep(1.0, 0.82, twist);
	ALBEDO = hemp * mix(0.55, 1.05, groove);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = hemp * rim * 0.25;
	ROUGHNESS = 0.95;
}
