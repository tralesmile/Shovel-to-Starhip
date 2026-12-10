shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;
// Run 95: one hand-inked music note on a camera-facing card (robin song). A tilted oval head,
// a stem and a curling flag (two-note "beamed" pair when `pair` > 0.5), with a soft paper
// halo so it reads against grass and sky. Faded by `fade`, wobbled by its own `seed`.

uniform vec4 ink : source_color = vec4(0.9, 0.35, 0.2, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float pair = 0.0;
uniform float seed = 0.0;

void vertex() {
	// Billboard: keep the card facing the camera, with a slow rocking tilt.
	float rock = sin(TIME * 4.0 + seed * 6.28) * 0.25;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec2 v = vec2(VERTEX.x * cos(rock) - VERTEX.y * sin(rock), VERTEX.x * sin(rock) + VERTEX.y * cos(rock));
	v *= length(MODEL_MATRIX[0].xyz);
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + right * v.x + up * v.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

float head(vec2 p, vec2 c) {
	vec2 d = p - c;
	float a = -0.45;
	d = vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
	return length(d / vec2(0.2, 0.135)) - 1.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float s = 1e3;
	if (pair > 0.5) {
		s = min(head(p, vec2(-0.45, -0.55)), head(p, vec2(0.38, -0.42)));
		float stem1 = max(abs(p.x + 0.27) - 0.05, max(-0.55 - p.y, p.y - 0.62));
		float stem2 = max(abs(p.x - 0.56) - 0.05, max(-0.42 - p.y, p.y - 0.75));
		float beam = max(abs(p.y - (0.62 + (p.x + 0.27) * 0.16)) - 0.09, max(-0.32 - p.x, p.x - 0.61));
		s = min(s, min(min(stem1, stem2), beam) * 6.0);
	} else {
		s = head(p, vec2(-0.12, -0.55));
		float stem = max(abs(p.x - 0.06) - 0.05, max(-0.55 - p.y, p.y - 0.75));
		// Curly flag: a thick arc swinging off the top of the stem.
		vec2 f = p - vec2(0.3, 0.42);
		float flag = max(abs(length(f) - 0.3) - 0.07, max(-f.x - 0.25, f.y - 0.33));
		flag = max(flag, -(f.x + 0.3));
		s = min(s, min(stem, flag) * 6.0);
	}
	float ink_a = 1.0 - smoothstep(-0.02, 0.06, s);
	float halo = (1.0 - smoothstep(0.0, 0.9, s)) * 0.55;
	float a = max(ink_a, halo) * fade;
	if (a < 0.4) {
		discard;
	}
	ALBEDO = mix(vec3(1.0, 0.97, 0.88), ink.rgb, ink_a);
}
