shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Boost pad: glowing chevrons that race the way you should. UV.y grows with travel.
// `hit` flashes white for a moment when a cart crosses.

uniform float hit = 0.0;

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y);
	float v = fract(p.y * 3.0 + abs(p.x) * 0.9 - TIME * 2.6);
	float chev = smoothstep(0.0, 0.08, v) * (1.0 - smoothstep(0.42, 0.5, v));
	float edge = smoothstep(0.82, 0.9, abs(p.x));
	vec3 base = vec3(0.07, 0.11, 0.24);
	vec3 hot = mix(vec3(1.0, 0.42, 0.05), vec3(1.0, 0.93, 0.25), fract(p.y * 1.5 - TIME * 1.3));
	vec3 col = mix(base, hot * 1.5, chev * (1.0 - edge));
	col = mix(col, vec3(0.3, 0.95, 1.0) * (1.1 + 0.4 * sin(TIME * 9.0 - p.y * 9.0)), edge);
	ALBEDO = mix(col, vec3(2.0), hit);
	float fade = smoothstep(0.0, 0.07, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	ALPHA = clamp(0.92 * fade + hit, 0.0, 1.0);
}
