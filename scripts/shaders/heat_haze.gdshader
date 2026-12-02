shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Heat haze: re-samples the screen with a rising wobble. `strength` is the UV offset (0 = invisible).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float strength = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	// Fade at the quad edges so no hard rectangle shows.
	float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float w = sin(UV.y * 22.0 - t * 5.0 + UV.x * 6.0) * 0.6 + sin(UV.y * 37.0 - t * 8.3 + UV.x * 11.0) * 0.4;
	vec2 off = vec2(w, w * 0.35) * strength * edge;
	ALBEDO = texture(screen_tex, uv + off).rgb;
	ALPHA = step(0.0005, strength) * edge;
}
