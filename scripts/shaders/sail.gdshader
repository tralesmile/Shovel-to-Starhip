shader_type spatial;
render_mode cull_disabled;
// Patchwork sailcloth on a windmill blade: billows in the wind, stitched seams, mismatched
// patches (Gran mends with whatever is to hand) and sunlight glowing through from behind.
uniform vec3 cloth : source_color = vec3(0.95, 0.9, 0.76);
uniform float billow = 0.16;
uniform float gust = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	float belly = sin(UV.x * PI) * sin(clamp(UV.y, 0.0, 1.0) * PI);
	float ripple = sin(TIME * 5.0 * gust + UV.y * 9.0 + UV.x * 3.0) * 0.25;
	VERTEX.z -= belly * billow * (1.0 + ripple) * gust;
}

void fragment() {
	vec2 grid = vec2(UV.x * 3.0, UV.y * 8.0);
	vec2 cell = floor(grid);
	vec2 f = fract(grid);
	vec3 col = cloth;
	float h = hash(cell + vec2(3.0, 7.0));
	if (h > 0.84) {
		col = h > 0.92 ? vec3(0.72, 0.2, 0.17) : vec3(0.25, 0.42, 0.66);
	}
	float edge = min(min(f.x, 1.0 - f.x) * 0.55, min(f.y, 1.0 - f.y) * 0.4);
	float seam = 1.0 - smoothstep(0.008, 0.018, edge);
	float stitch = step(0.5, fract((UV.x * 3.0 + UV.y * 8.0) * 6.0));
	col = mix(col, vec3(0.35, 0.25, 0.16), seam * stitch * 0.85);
	col *= 0.94 + 0.06 * hash(floor(UV * vec2(60.0, 200.0)));
	ALBEDO = col;
	BACKLIGHT = col * 0.55;
	ROUGHNESS = 1.0;
}
