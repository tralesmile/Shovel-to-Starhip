shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// The curtain of light in a race gate.
// state 0: faint (not yet), 1: next one (rising arrows), flash: just passed (green burst).

uniform float state = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float side = smoothstep(0.35, 1.0, abs(p.x));
	float floor_glow = 1.0 - smoothstep(0.0, 0.5, p.y);
	float fade = 1.0 - smoothstep(0.55, 1.0, p.y);
	float v = fract(p.y * 3.2 + abs(p.x) * 1.1 - TIME * 1.7);
	float arrows = smoothstep(0.0, 0.1, v) * (1.0 - smoothstep(0.25, 0.36, v)) * (1.0 - smoothstep(0.5, 0.75, abs(p.x)));
	vec3 col = vec3(1.0, 0.78, 0.15);
	float a = state * (side * 0.35 + floor_glow * 0.18 + arrows * 0.55) * fade;
	a += (1.0 - state) * side * 0.06 * fade;
	// Burst: a ring that races outward from the middle.
	float r = length(vec2(p.x, (p.y - 0.4) * 1.4));
	float ring = 1.0 - smoothstep(0.0, 0.18, abs(r - (1.0 - flash) * 1.3));
	vec3 burst = vec3(0.35, 1.0, 0.5);
	col = mix(col, burst, clamp(flash * 1.6, 0.0, 1.0));
	a += flash * (ring * 0.9 + 0.2 * fade);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 0.85);
}
