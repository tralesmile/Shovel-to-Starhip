shader_type spatial;
render_mode diffuse_lambert, cull_back;
// The drill's core-sample gauge: a slice through the ground showing the three seams, the shaft
// the bit has cut so far and winking crystals in the deep. Compatibility-safe, no textures.

uniform float depth : hint_range(0.0, 1.0) = 0.0;
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform vec2 seams = vec2(0.25, 0.625);

varying vec3 local_pos;
uniform vec2 half_size = vec2(0.36, 0.95);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// u across the slab, v down it (0 top, 1 bottom), from the face we read it by.
	float u = local_pos.z / half_size.x * 0.5 + 0.5;
	float v = 0.5 - local_pos.y / half_size.y * 0.5;
	float wavy = 0.018 * sin(u * 13.0) + 0.011 * sin(u * 31.0 + 2.0);
	float y = v + wavy;
	vec2 cell = floor(vec2(u * 14.0, v * 38.0));
	float grain = hash(cell);
	vec3 col = mix(vec3(0.42, 0.27, 0.15), vec3(0.55, 0.38, 0.22), step(0.6, grain));
	vec3 glow = vec3(0.0);
	if (y > seams.x) {
		col = mix(vec3(0.45, 0.43, 0.45), vec3(0.55, 0.52, 0.52), step(0.55, grain));
		float vein = smoothstep(0.55, 0.95, sin(u * 9.0 + y * 46.0) * 0.5 + 0.5);
		col = mix(col, vec3(0.95, 0.52, 0.22), vein);
	}
	if (y > seams.y) {
		col = mix(vec3(0.17, 0.13, 0.32), vec3(0.27, 0.2, 0.45), step(0.5, grain));
		float wink = step(0.88, grain) * pow(0.5 + 0.5 * sin(TIME * 3.5 + grain * 80.0), 5.0);
		glow = vec3(0.4, 0.9, 1.0) * (step(0.88, grain) * 0.35 + wink * 1.3);
	}
	// Seam lines.
	col *= 1.0 - 0.35 * (1.0 - step(0.008, abs(y - seams.x)));
	col *= 1.0 - 0.35 * (1.0 - step(0.008, abs(y - seams.y)));
	// The shaft cut so far, with the bit's bright (or red hot) tip.
	float shaft = 1.0 - step(0.12, abs(u - 0.5));
	float cut = shaft * step(v, depth);
	col = mix(col, vec3(0.05, 0.04, 0.04), cut);
	glow *= 1.0 - cut;
	float rail = shaft * (1.0 - step(0.012, abs(abs(u - 0.5) - 0.11))) * step(v, depth);
	col = mix(col, vec3(0.8, 0.8, 0.85), rail);
	float tip = (1.0 - step(0.2, abs(u - 0.5) + abs(v - depth) * 5.0));
	vec3 tip_col = mix(vec3(1.0, 0.95, 0.7), vec3(1.0, 0.25, 0.05), heat);
	col = mix(col, tip_col, tip);
	glow += tip_col * tip * (0.5 + heat);
	ALBEDO = col;
	EMISSION = glow;
	ROUGHNESS = 0.85;
}
