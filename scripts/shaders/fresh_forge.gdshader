shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Overlay for something just made at the workbench: it glows fresh from the hammer and cools.
// `heat` 1 -> 0 runs white-hot rims through orange to dull red and out. `mark` 1 adds Gran's Mark:
// a gold sheen that sweeps across the piece on a slant.
uniform float heat = 1.0;
uniform float mark = 0.0;
uniform float sweep = 0.0;   // 0..1 position of the sheen band

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = hash(floor(wp * 22.0)) * 0.35 + 0.65;
	float flicker = 0.85 + 0.15 * sin(TIME * 17.0 + wp.y * 9.0);
	vec3 hot = mix(vec3(0.55, 0.06, 0.02), vec3(1.0, 0.55, 0.12), smoothstep(0.2, 0.6, heat));
	hot = mix(hot, vec3(1.0, 0.93, 0.75), smoothstep(0.75, 1.0, heat));
	vec3 col = hot * (0.25 + fres * 1.2) * n * flicker * heat * heat;
	// Gran's Mark: a slanted band of gold light sweeping over.
	float s = wp.x * 0.7 + wp.y - (sweep * 3.0 - 1.5);
	float band = smoothstep(0.22, 0.0, abs(fract(s * 0.5) - 0.5) * 2.0 - 0.0);
	col += vec3(1.0, 0.8, 0.3) * band * mark * (0.5 + fres);
	ALBEDO = col;
	ALPHA = 1.0;
}
