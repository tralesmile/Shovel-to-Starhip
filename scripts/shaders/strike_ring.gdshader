shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Gran's Good Strikes: a chalk target ring on the bench top and a gold ring that closes on it as
// the hammer comes down. Press as they meet. `close` runs 0 (wide) .. 1 (on the target);
// `flash` > 0 after a graded strike lights the target in `flash_col` and sends a ripple out.
uniform float close = 0.0;
uniform float flash = 0.0;
uniform vec4 flash_col : source_color = vec4(1.0, 0.85, 0.3, 1.0);
uniform float target = 0.32;     // target ring radius in UV-radius units (0..1 = edge)
uniform float shown = 1.0;

float ring(float r, float at, float w) {
	return smoothstep(w, 0.0, abs(r - at));
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;
	float ang = atan(p.y, p.x);
	// Chalk target: a dashed, slightly rough ring with four tick marks.
	float dash = step(0.35, fract(ang * 24.0 / 6.2832));
	float chalk = ring(r, target, 0.045) * mix(0.45, 1.0, dash);
	float ticks = ring(r, target, 0.09) * smoothstep(0.92, 1.0, abs(cos(ang * 2.0)));
	float a_chalk = clamp(chalk + ticks * 0.8, 0.0, 1.0);
	vec3 col = vec3(0.98, 0.97, 0.92) * a_chalk;
	// The closing gold ring: thick and soft far out, thin and hot as it lands.
	float at = target * (1.0 + 1.9 * (1.0 - close));
	float w = mix(0.11, 0.035, close);
	float gold = ring(r, at, w) * smoothstep(0.0, 0.15, close) * (1.0 - flash);
	// A dark halo under the gold ring so it reads on pale planks.
	float halo = ring(r, at, w * 2.2) * smoothstep(0.0, 0.15, close) * (1.0 - flash);
	col = mix(col, vec3(0.25, 0.12, 0.04), halo * 0.5);
	col = mix(col, vec3(1.0, 0.78, 0.18) * (1.1 + 0.6 * close), gold);
	// Flash: the target fills and a ripple runs outward.
	float fill = smoothstep(target + 0.04, target - 0.02, r) * flash * 0.55;
	float ripple = ring(r, target + (1.0 - flash) * 0.6, 0.06) * flash;
	float fl = clamp(fill + ripple * 1.4 + ring(r, target, 0.06) * flash * 1.5, 0.0, 1.0);
	col = mix(col, flash_col.rgb * 1.3, fl);
	ALBEDO = col;
	ALPHA = clamp(max(a_chalk * 0.85, max(gold, max(halo * 0.5, fl))), 0.0, 1.0) * shown;
}
