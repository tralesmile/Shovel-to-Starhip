shader_type canvas_item;
// Slipstream wind streaks around the screen edge while you draft or boost.

uniform float strength = 0.0;
uniform vec4 tint : source_color = vec4(0.8, 0.95, 1.0, 1.0);

float hash(float n) {
	return fract(sin(n * 91.7) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.78, 1.0);
	float ang = atan(p.y, p.x);
	float r = length(p);
	float lane = floor(ang * 38.0);
	float pick = step(0.72, hash(lane));
	float flow = fract(r * 1.8 - TIME * (2.4 + hash(lane + 5.0)) + hash(lane + 9.0));
	float streak = smoothstep(0.0, 0.25, flow) * (1.0 - smoothstep(0.25, 0.75, flow));
	float thin = 1.0 - smoothstep(0.2, 0.5, abs(fract(ang * 38.0) - 0.5));
	float edge = smoothstep(0.42, 0.85, r);
	COLOR = vec4(tint.rgb, pick * streak * thin * edge * strength * 0.75);
}
