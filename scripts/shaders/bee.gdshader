// A fat cartoon bee body: black and gold stripes, fuzzy rim.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

varying float band;

void vertex() {
	band = VERTEX.z;
}

void fragment() {
	float stripe = step(0.0, sin(band * 120.0 + 1.0));
	vec3 col = mix(vec3(1.0, 0.76, 0.1), vec3(0.09, 0.06, 0.04), stripe);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = col;
	EMISSION = col * 0.25 + vec3(1.0, 0.85, 0.5) * rim * 0.3;
}
