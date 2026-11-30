shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// One cartoon feather on a flat card: a leaf-shaped vane with a pale quill, slanted barbs
// and a couple of ragged splits, cut out with alpha scissor.

uniform vec4 tint : source_color = vec4(1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;            // x across, y from tip (-1) to quill end (1)
	float along = p.y;
	float width = 0.92 * sqrt(max(0.0, 1.0 - pow((along + 0.12) / 0.9, 2.0)));
	float barb = fract((along - abs(p.x) * 0.75) * 7.0);
	// Ragged splits where the barbs have parted.
	float split = step(0.86, barb) * step(0.55, abs(p.x) / max(width, 0.001)) * step(0.5, fract(along * 2.3 + sign(p.x) * 0.37));
	float vane = step(abs(p.x), width) * (1.0 - split);
	float quill = step(abs(p.x), 0.07) * step(-0.75, along);
	float a = max(vane, quill);
	vec3 c = tint.rgb * (0.86 + 0.14 * smoothstep(0.0, 0.5, barb));
	c *= mix(0.88, 1.06, 1.0 - clamp(abs(p.x), 0.0, 1.0));
	c = mix(c, min(tint.rgb * 1.25 + 0.12, vec3(1.0)), quill);
	ALBEDO = c;
	ALPHA = a * fade;
	ALPHA_SCISSOR_THRESHOLD = 0.05 + (1.0 - fade) * 0.9;
}
