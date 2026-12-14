shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A small rainbow that stands in the watering spray on sunny days. Quad UV; arc opens downward.

uniform float strength = 0.0;   // 0 hidden .. 1 full

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float r = length(p);
	float t = (r - 0.66) / 0.28;                 // 0 inner (violet) .. 1 outer (red)
	float band = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t));
	float h = (1.0 - clamp(t, 0.0, 1.0)) * 0.78;
	vec3 rgb = clamp(abs(fract(vec3(h) + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	float feet = smoothstep(0.02, 0.4, p.y);
	float shimmer = 0.85 + 0.15 * sin(p.x * 23.0 + TIME * 3.0) * sin(p.y * 19.0 - TIME * 2.0);
	ALBEDO = rgb * shimmer;
	ALPHA = band * feet * strength * 0.36;
}
