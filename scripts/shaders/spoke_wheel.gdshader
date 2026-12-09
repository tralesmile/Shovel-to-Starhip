shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// One quad per wheel: bright spokes when slow, smeared into a shimmering disc when quick,
// with a red reflector that draws a ring as it goes round.

uniform float blur : hint_range(0.0, 1.0) = 0.0;
uniform float spin = 0.0;          // wheel angle in radians
uniform float spokes = 14.0;
uniform vec3 metal : source_color = vec3(0.86, 0.88, 0.94);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 0.96) discard;
	float a = atan(p.y, p.x) + spin;
	// sharp spokes: thin lines of constant width in metres, not in angle
	float step_a = TAU / spokes;
	float off = abs(mod(a + step_a * 0.5, step_a) - step_a * 0.5) * r;
	float sharp = 1.0 - smoothstep(0.014, 0.026, off);
	// the smear: faint disc with two bright sweeps that creep backwards like a real camera sees
	float sweep = pow(abs(cos(a * 1.0 - spin * 1.12)), 18.0);
	float rings = 0.5 + 0.5 * sin(r * 38.0);
	float soft = 0.13 + 0.22 * sweep + 0.05 * rings;
	float alpha = mix(sharp, soft, blur);
	vec3 col = metal * (0.85 + 0.25 * sweep * blur);
	// hub
	float hub = 1.0 - smoothstep(0.09, 0.11, r);
	// reflector, one dot when still, a red ring at speed
	vec2 q = vec2(cos(a), sin(a)) * r;
	float dot_a = 1.0 - smoothstep(0.07, 0.09, distance(q, vec2(0.66, 0.0)));
	float ring_a = (1.0 - smoothstep(0.015, 0.045, abs(r - 0.66))) * 0.7;
	float refl = mix(dot_a, ring_a, blur);
	col = mix(col, vec3(1.0, 0.22, 0.1), refl);
	col = mix(col, vec3(0.55, 0.57, 0.62), hub);
	alpha = max(max(alpha, hub), refl);
	if (alpha < 0.03) discard;
	ALBEDO = col;
	ALPHA = alpha;
}
