shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Where your smell is going: a widening plume on the grass with wavy bands rolling downwind.
// UV.y runs from you (0) to the far end (1). Its edges match the Wind.scent_at() sums.

uniform float reach = 17.0;
uniform float base_half = 1.1;
uniform float spread = 0.34;
uniform float fade = 1.0;
uniform float smelt = 0.0;      // 1 = an animal is in it
uniform float cut_off = 1.0;    // mud shortens the plume
uniform float muddy = 0.0;

void fragment() {
	float along = UV.y * reach;
	float half_w = base_half + along * spread;
	float widest = base_half + reach * spread;
	float across = (UV.x - 0.5) * 2.0 * widest;
	float edge = abs(across) / half_w;
	float inside = 1.0 - smoothstep(0.82, 1.0, edge);
	// Wiggly stink lines sliding away from you.
	float wave = along * 2.3 - TIME * 4.2 + sin(across * 2.1 + TIME * 1.7) * 0.85;
	float band = smoothstep(0.72, 0.96, sin(wave));
	float rim = smoothstep(0.68, 0.86, edge) * inside;
	float tail = 1.0 - smoothstep(cut_off * 0.62, cut_off, UV.y);
	float start = smoothstep(0.03, 0.1, UV.y);
	vec3 calm = mix(vec3(0.98, 1.0, 0.9), vec3(0.62, 0.42, 0.22), muddy);
	vec3 col = mix(calm, vec3(1.0, 0.45, 0.1), smelt);
	ALBEDO = col;
	ALPHA = inside * tail * start * fade * (0.07 + band * 0.3 + rim * 0.22) * (1.0 + smelt * 0.55);
}
