shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A rare drop's light shaft: bright at the loot, gone by the tip, soft at the edges, with
// slow bands of light climbing it so it reads as magic rather than a pole.

uniform vec4 tint : source_color = vec4(1.0);
uniform float height = 4.0;
uniform float strength = 0.55;

varying float rise;

void vertex() {
	rise = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
}

void fragment() {
	float fade = pow(1.0 - rise, 1.7);
	float band = 0.8 + 0.2 * sin(rise * height * 5.0 - TIME * 3.5);
	float edge = smoothstep(0.0, 0.75, abs(dot(normalize(NORMAL), normalize(VIEW))));
	ALBEDO = tint.rgb;
	ALPHA = fade * band * edge * strength;
}
