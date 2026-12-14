shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// Gran's chalk take-off mark: hoof-width chevrons on the grass that point at the fence and
// march toward it. It turns gold, with glints, while you are in the perfect spot.

uniform float hot : hint_range(0.0, 1.0) = 0.0;      // 0 = chalk white, 1 = gold
uniform float alpha : hint_range(0.0, 1.0) = 0.8;
uniform float flash : hint_range(0.0, 1.0) = 0.0;    // burst after a perfect take-off

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;                  // x along the rails, y toward the fence (-1)
	float march = fract((p.y + abs(p.x) * 0.5) * 1.8 + TIME * mix(0.6, 2.2, hot));
	float chevron = smoothstep(0.42, 0.5, march) * (1.0 - smoothstep(0.82, 0.9, march));
	float edge = smoothstep(1.0, 0.75, abs(p.x)) * smoothstep(1.0, 0.55, abs(p.y));
	float grain = 0.75 + 0.25 * step(0.28, hash(floor(UV * vec2(90.0, 45.0))));   // chalk speckle
	vec3 chalk = vec3(0.97, 0.96, 0.9);
	vec3 gold = vec3(1.0, 0.8, 0.18);
	float glint = step(0.985, hash(floor(UV * vec2(40.0, 20.0)) + floor(TIME * 9.0))) * hot;
	float line = smoothstep(0.1, 0.04, abs(p.y)) * smoothstep(1.0, 0.85, abs(p.x));
	ALBEDO = mix(chalk, gold, hot) + vec3(glint) + vec3(flash);
	ALPHA = clamp((chevron * 0.85 + line) * edge * grain + glint + flash * edge * 0.7, 0.0, 1.0) * alpha;
}
