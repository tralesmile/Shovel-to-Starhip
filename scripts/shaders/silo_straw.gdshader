shader_type spatial;
// Straw: fibre streaks along local Y, two warm tones, a little wind sway at the tips.
uniform vec3 tone_a : source_color = vec3(0.93, 0.78, 0.3);
uniform vec3 tone_b : source_color = vec3(0.72, 0.52, 0.16);
uniform float sway = 0.03;
varying vec3 lpos;

float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void vertex() {
	lpos = VERTEX;
	float tip = clamp(VERTEX.y, 0.0, 1.0);
	VERTEX.x += sin(TIME * 2.1 + VERTEX.z * 5.0 + VERTEX.y * 3.0) * sway * tip;
}

void fragment() {
	float col = floor(lpos.x * 22.0 + lpos.z * 17.0);
	float fibre = h(col);
	float streak = smoothstep(0.35, 0.9, fibre * 0.7 + 0.3 * sin(lpos.y * 18.0 + fibre * 6.0));
	ALBEDO = mix(tone_b, tone_a, streak);
	ROUGHNESS = 0.95;
}
