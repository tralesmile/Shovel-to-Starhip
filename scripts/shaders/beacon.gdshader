shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// The pillar of light over a map pin: soft edges, rings climbing it, fading out toward the top
// and thinning away as you walk up to it so it never gets in your face.
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);
uniform float height = 40.0;

varying float up;
varying float near_fade;

void vertex() {
	up = VERTEX.y / height + 0.5;
	vec3 base = (MODEL_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0)).xyz;
	near_fade = smoothstep(3.0, 14.0, distance(base.xz, CAMERA_POSITION_WORLD.xz));
}

void fragment() {
	float face = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float rings = 0.65 + 0.35 * smoothstep(0.6, 1.0, sin(up * 60.0 - TIME * 4.0));
	float fade = (1.0 - smoothstep(0.25, 1.0, up)) * smoothstep(0.0, 0.03, up);
	ALBEDO = tint;
	ALPHA = face * rings * fade * near_fade * 0.7;
}
