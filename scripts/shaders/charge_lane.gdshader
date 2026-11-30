shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The warning painted on the grass before a boar charges: marching chevrons that fill the
// lane as he winds up. UV.y runs from the far end (0) to the boar (1).

uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float locked : hint_range(0.0, 1.0) = 0.0;
uniform float length_m = 10.0;

void fragment() {
	float along = 1.0 - UV.y;
	float across = abs(UV.x - 0.5) * 2.0;
	float chevron = fract(along * length_m * 0.75 + across * 0.45 - TIME * mix(1.6, 4.0, locked));
	float band = step(0.5, chevron);
	float edge = smoothstep(0.82, 0.9, across);
	float shown = step(along, fill);
	vec3 warn = mix(vec3(1.0, 0.62, 0.05), vec3(1.0, 0.16, 0.08), locked);
	ALBEDO = mix(warn, vec3(1.0, 0.95, 0.6), edge * 0.35);
	float a = max(band * 0.42, edge * 0.8) + 0.1;
	ALPHA = a * mix(0.18, 1.0, shown) * smoothstep(1.0, 0.86, along) * smoothstep(0.0, 0.06, along);
}
