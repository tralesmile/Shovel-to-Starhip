shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// One big floppy ostrich plume on a card: a bowed quill with loose, separate barbs that
// droop, sway in their own time and stream back when she sprints.

uniform vec4 tint : source_color = vec4(0.98, 0.97, 0.93, 1.0);
uniform vec4 shade : source_color = vec4(0.72, 0.7, 0.78, 1.0);
uniform float stream : hint_range(0.0, 1.0) = 0.0;   // how hard the wind of running pulls

varying float phase;

void vertex() {
	// UV.y 0 = root of the quill, 1 = tip.
	phase = dot(MODEL_MATRIX[3].xyz, vec3(2.3, 3.1, 1.7));
	float k = UV.y * UV.y;
	VERTEX.z += sin(TIME * (2.2 + stream * 14.0) + phase + UV.y * 3.0) * k * (0.02 + stream * 0.07);
	VERTEX.x += sin(TIME * (1.7 + stream * 11.0) + phase * 1.7) * k * (0.012 + stream * 0.03);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float t = UV.y;
	// A plump outline that is narrow at the quill and rounded and frilly at the tip.
	float width = sin(clamp(t * 0.92 + 0.06, 0.0, 1.0) * 3.14159) * 0.78 + 0.2 * t;
	float barb = fract((t - abs(x) * 0.55) * 11.0 + sin(x * 9.0 + phase) * 0.12);
	float gap = step(0.62, barb) * step(0.34, abs(x) / max(width, 0.01));
	float frill = 0.9 + 0.1 * sin(t * 47.0 + x * 13.0 + phase);
	float vane = step(abs(x), width * frill) * (1.0 - gap);
	float quill = step(abs(x), 0.06 * (1.0 - t * 0.6)) * step(t, 0.9);
	if (max(vane, quill) < 0.5) {
		discard;
	}
	vec3 c = mix(shade.rgb, tint.rgb, smoothstep(0.0, 0.65, t));
	c *= 0.9 + 0.1 * smoothstep(0.0, 0.4, barb);
	c = mix(c, min(tint.rgb * 1.12, vec3(1.0)), quill * 0.7);
	ALBEDO = c * (FRONT_FACING ? 1.0 : 0.86);
}
