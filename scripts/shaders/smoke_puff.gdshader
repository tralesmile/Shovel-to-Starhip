shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A soft cauliflower puff that always faces you: the chimney's plume.

uniform vec4 tone : source_color = vec4(0.88, 0.87, 0.9, 0.7);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	mat4 face = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	face = face * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = face;
	MODELVIEW_NORMAL_MATRIX = mat3(face);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float lump = noise(UV * 5.0 + COLOR.a * 9.0) * 0.45;
	float body = 1.0 - smoothstep(0.45, 0.8, length(p) + lump - 0.15);
	ALBEDO = tone.rgb * COLOR.rgb * mix(0.82, 1.08, 1.0 - UV.y);
	ALPHA = body * tone.a * COLOR.a;
}
