shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// A puffy cartoon heart on a flat card, drawn from a distance field (no textures): dark rim,
// glossy highlight and a heartbeat. `broken` splits it down a zigzag for gifts that go badly.

uniform vec4 colour : source_color = vec4(1.0, 0.25, 0.42, 1.0);
uniform float broken = 0.0;
uniform float fade = 1.0;
uniform float beat = 1.0;

void vertex() {
	// Billboard that keeps the node's scale.
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(s.x, 0.0, 0.0, 0.0), vec4(0.0, s.y, 0.0, 0.0), vec4(0.0, 0.0, s.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

// Heart distance function by Inigo Quilez (2D distance functions, MIT licence), point at the bottom (0,0), top near y = 1.1.
float heart_sdf(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		vec2 q = p - vec2(0.25, 0.75);
		return sqrt(dot(q, q)) - sqrt(2.0) / 4.0;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

void fragment() {
	float pump = 1.0 + beat * 0.07 * pow(abs(sin(TIME * 5.0)), 6.0);
	vec2 p = vec2((UV.x - 0.5) * 1.45, (1.0 - UV.y) * 1.45 - 0.17) / pump;
	if (broken > 0.5) {
		float zig = (abs(fract(p.y * 3.2) - 0.5) - 0.25) * 0.28;
		float side = sign(p.x - zig);
		if (abs(p.x - zig) < 0.045) { discard; }
		p.x -= side * 0.05;
		p.y += side * 0.04;
	}
	float d = heart_sdf(p);
	if (d > 0.075) { discard; }
	vec3 base = broken > 0.5 ? vec3(0.42, 0.44, 0.55) : colour.rgb;
	vec3 c = base * (0.78 + 0.34 * smoothstep(0.1, 1.0, p.y));
	c += vec3(0.75) * smoothstep(0.13, 0.03, length((p - vec2(-0.26, 0.82)) * vec2(1.0, 1.45)));
	c = mix(c, vec3(0.2, 0.03, 0.08), smoothstep(-0.015, 0.0, d));
	ALBEDO = c;
	ALPHA = fade;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
}
