shader_type spatial;
render_mode cull_disabled;
// Gran's sail: an old patchwork quilt. It bellies out with the wind (`fill`) and flaps when it can't.

uniform float fill : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	// UV 0..1 across and down; pinned along the top spar, free elsewhere.
	float belly = sin(UV.x * PI) * sin(clamp(UV.y, 0.05, 0.95) * PI);
	float flap = sin(TIME * 9.0 + UV.x * 7.0 + UV.y * 3.0) * (1.0 - fill) * 0.09 * UV.y;
	VERTEX.z += belly * (0.08 + fill * 0.5) + flap;
}

void fragment() {
	vec2 cell = UV * vec2(4.0, 4.0);
	float pick = hash(floor(cell) + 3.0);
	vec3 col = vec3(0.93, 0.87, 0.72);
	if (pick > 0.78) {
		col = vec3(0.80, 0.30, 0.25);
	} else if (pick > 0.60) {
		col = vec3(0.30, 0.50, 0.66);
	} else if (pick > 0.46) {
		col = vec3(0.92, 0.70, 0.28);
	}
	// A polka-dot patch here and there.
	if (hash(floor(cell) + 9.0) > 0.72) {
		col = mix(col, vec3(0.98, 0.96, 0.9), step(length(fract(cell * 4.0) - 0.5), 0.2) * 0.8);
	}
	// Seams with running stitches.
	vec2 f = fract(cell);
	vec2 edge = min(f, 1.0 - f);
	float seam = step(min(edge.x, edge.y), 0.03);
	float stitch = step(abs(min(edge.x, edge.y) - 0.07), 0.012) * step(0.5, fract((cell.x + cell.y) * 9.0));
	col = mix(col, col * 0.6, seam);
	col = mix(col, vec3(0.25, 0.18, 0.12), stitch);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	BACKLIGHT = col * 0.35;
}
