shader_type spatial;
// Animal eyeshine: a small glow over each eye that lights up only while a headlamp cone is on it.
// One shared material; the car feeds it the lamp position, direction and reach every frame.
render_mode blend_add, unshaded, depth_draw_never;

uniform float lamp_on = 0.0;
uniform vec3 lamp_pos;
uniform vec3 lamp_dir = vec3(0.0, 0.0, 1.0);
uniform float lamp_range = 22.0;
uniform float lamp_cos = 0.85;   // cosine of the cone half-angle
uniform vec3 tint : source_color = vec3(0.75, 1.0, 0.55);

varying float lit;

void vertex() {
	vec3 to = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - lamp_pos;
	float d = length(to);
	float cone = smoothstep(lamp_cos - 0.04, lamp_cos + 0.03, dot(to / max(d, 0.001), lamp_dir));
	lit = lamp_on * cone * (1.0 - smoothstep(lamp_range * 0.85, lamp_range, d));
	// Unlit: collapse to nothing. Far off: swell a little so the two dots still read in the dark.
	VERTEX *= step(0.01, lit) * (1.0 + clamp((d - 6.0) / 14.0, 0.0, 1.2));
}

void fragment() {
	float core = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = tint * lit * (0.5 + core * 2.5);
}
