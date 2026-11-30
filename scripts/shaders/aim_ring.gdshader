shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The landing marker under the aim arc: a pulsing ring with four turning ticks.

uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.9);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + TIME * 1.8;
	float pulse = 0.04 * sin(TIME * 7.0);
	float ring = smoothstep(0.07, 0.03, abs(r - (0.62 + pulse)));
	float ticks = step(0.86, cos(a * 4.0)) * smoothstep(0.7, 0.74, r) * smoothstep(1.0, 0.92, r);
	float dot_ = smoothstep(0.14, 0.09, r);
	float m = max(max(ring, ticks), dot_);
	float edge = max(smoothstep(0.13, 0.07, abs(r - (0.62 + pulse))) - ring, 0.0);
	ALBEDO = mix(vec3(0.12, 0.08, 0.05), tint.rgb, step(0.01, m));
	ALPHA = max(m * tint.a, edge * 0.5);
}
