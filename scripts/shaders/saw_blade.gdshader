shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
// A circular saw blade (flat in local XY): brushed steel, and as it spins up the detail smears
// into bright arcs so it reads as fast even though the teeth can only turn so far per frame.

uniform vec4 steel : source_color = vec4(0.72, 0.76, 0.82, 1.0);
uniform vec4 tooth_tint : source_color = vec4(0.86, 0.9, 0.96, 1.0);
uniform float spin : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 0.75;

varying vec2 p;

void vertex() {
	p = VERTEX.xy;
}

void fragment() {
	float r = length(p) / radius;
	float a = atan(p.y, p.x);
	vec3 col = steel.rgb * (0.9 + 0.1 * sin(r * 90.0));
	col = mix(col, tooth_tint.rgb, smoothstep(0.86, 0.9, r));
	// Slots and holes you can count when it is still.
	float slot = (1.0 - smoothstep(0.05, 0.09, abs(sin(a * 3.0 + r * 2.4)))) * step(0.3, r) * step(r, 0.72);
	col = mix(col, col * 0.35, slot * (1.0 - spin));
	// Motion blur: soft sweeping highlights.
	float arc = pow(max(0.0, sin(a * 2.0 - TIME * 17.0 + r * 7.0)), 6.0);
	float rings = smoothstep(0.6, 1.0, sin(r * 46.0 - TIME * 2.0));
	col += vec3(0.32, 0.34, 0.4) * spin * (arc + rings * 0.35) * step(0.22, r);
	ALBEDO = col;
	METALLIC = 0.35;
	ROUGHNESS = 0.35;
	EMISSION = col * 0.06 * spin;
}
