shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A fish seen from above through the river: a soft dark body with a beating tail.
// UV.x runs tail (0) to nose (1), UV.y across. Old Whiskers gets his whiskers and a pale glint.

uniform float beat = 5.0;          // tail beats; faster when fleeing or fighting
uniform float whiskers = 0.0;      // 1 for the legend
uniform float strength = 0.66;     // how dark
uniform float phase = 0.0;

void fragment() {
	float x = UV.x;
	float wag = sin(x * 5.0 + TIME * beat + phase) * 0.11 * (1.0 - x) * (1.0 - x * 0.4);
	float y = (UV.y - 0.5) + wag;
	// Body: fat behind the head, pinched at the wrist of the tail, then the fork.
	float body = 0.2 * sqrt(max(0.0, 1.0 - pow((x - 0.66) / 0.32, 2.0)));
	if (x < 0.66) {
		body = mix(0.025, 0.2, smoothstep(0.2, 0.66, x));
	}
	float tail = (x < 0.24) ? mix(0.21, 0.025, smoothstep(0.03, 0.24, x)) * step(0.03, x) : 0.0;
	float notch = (x < 0.11) ? (0.11 - x) * 1.1 : 0.0;
	float half_w = max(body, tail);
	float a = 1.0 - smoothstep(half_w - 0.025, half_w + 0.025, abs(y));
	a *= step(notch, abs(y)) * step(0.025, x) * step(x, 0.985);
	// Side fins.
	float fin = 1.0 - smoothstep(0.0, 0.03, abs(abs(y) - (0.24 - (x - 0.55) * 0.7)));
	a = max(a, fin * step(0.5, x) * step(x, 0.66) * 0.7);
	vec3 col = vec3(0.02, 0.07, 0.1);
	if (whiskers > 0.5) {
		for (int i = 0; i < 2; i++) {
			float k = float(i);
			float curl = 0.1 + (0.93 - x) * (0.9 + k * 0.9) + sin(TIME * 2.0 + x * 14.0 + k) * 0.015;
			float w = 1.0 - smoothstep(0.004, 0.016, abs(abs(y) - curl));
			a = max(a, w * step(0.62 + k * 0.1, x) * step(x, 0.92));
		}
		// Two old eyes that catch the light.
		float eye = 1.0 - smoothstep(0.012, 0.026, length(vec2((x - 0.88) * 1.0, abs(y) - 0.085)));
		col = mix(col, vec3(1.0, 0.86, 0.35), eye);
		a = max(a, eye);
	}
	ALBEDO = col;
	ALPHA = a * strength;
}
