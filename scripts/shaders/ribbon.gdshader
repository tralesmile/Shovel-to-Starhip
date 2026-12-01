shader_type spatial;
render_mode cull_disabled;
// A rag tied to a rope: pinned at the top, whipping more toward the loose end.
uniform vec3 tint : source_color = vec3(0.9, 0.22, 0.2);

void vertex() {
	float loose = UV.y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 7.0 + world.x * 1.7 + loose * 4.0) + 0.5 * sin(TIME * 11.0 + world.z * 2.3);
	VERTEX.z += wave * 0.09 * loose;
	VERTEX.x += wave * 0.04 * loose;
}

void fragment() {
	if (UV.y > 0.86 && abs(UV.x - 0.5) < (UV.y - 0.86) * 3.2) {
		discard;
	}
	ALBEDO = tint * (0.9 + 0.1 * sin(UV.y * 30.0));
	BACKLIGHT = tint * 0.4;
	ROUGHNESS = 1.0;
}
