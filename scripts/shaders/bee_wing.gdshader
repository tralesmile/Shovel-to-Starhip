// Two blurred wings that really flap: the tips rise and fall around the bee's back.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

void vertex() {
	float flap = sin(TIME * 70.0 + float(INSTANCE_ID) * 2.3);
	VERTEX.y += abs(VERTEX.x) * flap * 0.9;
}

void fragment() {
	vec2 p = vec2(abs(UV.x - 0.5) * 2.0 - 0.55, (UV.y - 0.5) * 2.0);
	float d = length(vec2(p.x * 2.1, p.y));
	ALBEDO = vec3(0.92, 0.97, 1.0);
	ALPHA = smoothstep(1.0, 0.7, d) * 0.55;
}
