shader_type spatial;
render_mode unshaded, cull_back;
// The churn's window: cream sloshing behind glass. Froth first, then it thickens, speckles
// with yellow grains and finally clumps into butter floating in thin buttermilk.

uniform float level = 0.0;      // 0 empty .. 1 two milks in
uniform float progress = 0.0;   // 0 cream .. 1 butter
uniform float slosh = 0.0;      // kick from the last stroke

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float surface = level * 0.74 + sin(uv.x * 11.0 + TIME * 9.0) * 0.07 * slosh
			+ sin(uv.x * 6.0 + TIME * 2.0) * 0.012;
	vec3 glass = mix(vec3(0.10, 0.08, 0.07), vec3(0.22, 0.19, 0.16), uv.y);
	vec3 col = glass;
	if (uv.y < surface && level > 0.0) {
		vec3 cream = mix(vec3(0.97, 0.97, 0.93), vec3(1.0, 0.93, 0.68), smoothstep(0.1, 0.8, progress));
		// Grains and clumps: a jittered grid whose dots swell as the butter breaks.
		vec2 g = uv * vec2(7.0, 9.0) + vec2(sin(TIME * 1.3) * 0.2, TIME * 0.15 + slosh * 0.6);
		vec2 cell = floor(g);
		vec2 f = fract(g) - 0.5 - (vec2(hash(cell), hash(cell + 7.0)) - 0.5) * 0.4;
		float r = smoothstep(0.3, 1.0, progress) * (0.18 + 0.34 * hash(cell + 3.0));
		float grain = 1.0 - smoothstep(r - 0.05, r + 0.05, length(f));
		cream = mix(cream, vec3(1.0, 0.76, 0.12), grain * step(0.02, r));
		// Froth bubbles near the top while it is still only cream.
		float froth = step(0.72, hash(floor(uv * 40.0 + vec2(0.0, TIME * 3.0))))
				* smoothstep(surface - 0.14, surface, uv.y) * (1.0 - progress);
		col = cream + vec3(froth * 0.2) - vec3((surface - uv.y) * 0.12);
		col += vec3(smoothstep(surface - 0.025, surface, uv.y) * 0.1);
	}
	// A glassy highlight stripe.
	col += vec3(0.16) * (1.0 - smoothstep(0.0, 0.05, abs(uv.x + uv.y * 0.35 - 0.38)));
	ALBEDO = col;
}
