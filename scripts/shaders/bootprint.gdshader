shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// A boot print pressed into wet ground: a dark dip in the shape of a sole with a heel, tread
// bars, and a lip of squeezed-up mud around it. INSTANCE_CUSTOM.r = how soft the ground was
// (deeper dip), .g = the time it was made. Prints dry out and fade on their own.

uniform float now = 0.0;
uniform float life = 70.0;
uniform float dryness = 0.0;   // 0 soaked .. 1 dry: prints fade as the ground dries

varying float soft;
varying float kind;   // 0 boot, 1 cloven hoof
varying float age;

void vertex() {
	soft = INSTANCE_CUSTOM.r;
	kind = INSTANCE_CUSTOM.b;
	age = now - INSTANCE_CUSTOM.g;
}

float sdf_oval(vec2 p, vec2 r) {
	return length(p / r) - 1.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;   // toe points along -Z of the quad
	float toe = sdf_oval(p - vec2(0.0, -0.36), vec2(0.5, 0.52));
	float heel = sdf_oval(p - vec2(0.0, 0.58), vec2(0.4, 0.32));
	float d = min(toe, heel);
	if (kind > 0.5) {
		// Cloven hoof: two pointed lobes side by side (toe toward +Z), plus dew-claw dots when deep.
		vec2 q = vec2(abs(p.x) - 0.3, p.y);
		q.x += q.y * -0.18;   // lobes splay apart toward the toe
		float lobe = sdf_oval(q - vec2(0.0, 0.05), vec2(0.24, 0.68 - max(-q.y, 0.0) * 0.25));
		float claw = sdf_oval(vec2(abs(p.x) - 0.38, p.y - 0.78), vec2(0.1, 0.1)) + (1.0 - soft) * 0.8;
		d = min(lobe, claw);
	}
	float sole = smoothstep(0.1, -0.1, d);
	float bars = step(0.5, fract(p.y * 5.0)) * sole * (1.0 - step(0.5, kind));
	float lip = smoothstep(0.55, 0.05, d) * (1.0 - sole);
	float fade = (1.0 - smoothstep(life * 0.45, life, age)) * (1.0 - smoothstep(0.55, 1.0, dryness));
	vec3 wet_dark = vec3(0.13, 0.085, 0.045);
	vec3 ridge = vec3(0.3, 0.2, 0.11);
	ALBEDO = mix(ridge, wet_dark, sole) * (1.0 - bars * 0.35);
	ROUGHNESS = mix(1.0, 0.25, sole * (1.0 - smoothstep(0.0, life * 0.5, age)));
	ALPHA = max(sole * mix(0.5, 0.92, soft), lip * 0.55 * soft) * fade;
}
