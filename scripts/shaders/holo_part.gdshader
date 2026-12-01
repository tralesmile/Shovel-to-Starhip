shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// Build-ghost hologram: bright rim, rising scanlines and a gentle breathing pulse.
// tint is green when the part fits and red when it does not.

uniform vec4 tint : source_color = vec4(0.3, 1.0, 0.55, 1.0);

varying vec3 world_pos;

void vertex() {
	VERTEX *= 1.02 + 0.015 * sin(TIME * 5.0);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float scan = smoothstep(0.55, 1.0, sin(world_pos.y * 62.0 - TIME * 7.0) * 0.5 + 0.5);
	float sweep = smoothstep(0.92, 1.0, fract(world_pos.y * 0.7 - TIME * 0.65));
	ALBEDO = tint.rgb * (0.75 + rim + sweep);
	ALPHA = clamp(0.22 + rim * 0.55 + scan * 0.16 + sweep * 0.3, 0.0, 0.85);
}
