shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A ground shock ring: a thin band that refracts the ground behind it (heat-haze style) plus a faint dust tint.
// `t` runs 0..1 over the ring's life; the quad is scaled by the caller so UV radius 0.5 is the outer edge.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.75, 0.7, 0.6, 1.0);
uniform float t = 0.0;
uniform float strength = 0.035;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;                 // 0 centre .. 1 edge
	float front = mix(0.15, 0.96, 1.0 - pow(1.0 - t, 2.5));
	float band = smoothstep(0.16, 0.0, abs(r - front));   // soft ring around the wave front
	float fade = (1.0 - t) * (1.0 - t);
	vec2 dir = normalize(p + vec2(0.0001));
	vec2 suv = SCREEN_UV + dir * band * strength * fade;
	vec3 bg = texture(screen_tex, suv).rgb;
	ALBEDO = mix(bg, tint.rgb, band * 0.28 * fade);
	ALPHA = clamp(band * 1.6 * fade, 0.0, 1.0) * step(r, 1.0);
}
