shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Flat expanding rings left on the water by a splash. `age` runs 0..1.

uniform float age = 0.0;
uniform vec4 tint : source_color = vec4(0.85, 0.93, 1.0, 1.0);

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = atan(q.y, q.x);
	float r = length(q) * (1.0 + 0.035 * sin(a * 7.0 + age * 9.0));
	float lead = 1.0 - smoothstep(0.0, 0.1 - 0.05 * age, abs(r - (0.15 + 0.8 * age)));
	float trail = (1.0 - smoothstep(0.0, 0.05, abs(r - (0.05 + 0.55 * age)))) * 0.6;
	// A foamy churned middle that clears first.
	float foam = (1.0 - smoothstep(0.1, 0.45, r)) * max(0.0, 1.0 - age * 2.6) * (0.6 + 0.4 * sin(a * 11.0 + r * 23.0));
	ALBEDO = tint.rgb;
	ALPHA = clamp(lead + trail + foam, 0.0, 1.0) * (1.0 - age) * (1.0 - age * 0.3);
}
