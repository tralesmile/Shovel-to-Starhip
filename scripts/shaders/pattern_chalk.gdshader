shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
// A pattern you cannot make yet: drawn in chalk on the blueprint. Solid pale body with hatching,
// bright edges and a pencil line that sweeps up it, so even thin tools read clearly.

uniform vec3 chalk : source_color = vec3(0.78, 0.9, 1.0);

varying vec3 obj_pos;

void vertex() {
	obj_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.4);
	float hatch = smoothstep(0.45, 0.75, sin((FRAGCOORD.x + FRAGCOORD.y) * 0.75) * 0.5 + 0.5);
	float face = clamp(NORMAL.y * 0.5 + NORMAL.x * 0.25 + 0.6, 0.0, 1.0);
	float sweep = smoothstep(0.9, 1.0, fract(obj_pos.y * 0.8 - TIME * 0.5));
	ALBEDO = mix(chalk * (0.45 + 0.4 * face), vec3(1.0), max(rim, sweep));
	ALPHA = clamp(0.62 + hatch * 0.22 + rim * 0.4 + sweep * 0.3, 0.0, 1.0);
}
