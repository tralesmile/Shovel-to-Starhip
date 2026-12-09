shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Thin lines of air that stream past when you are really shifting. Soft at both ends.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
varying float along;

void vertex() {
	along = VERTEX.z;
}

void fragment() {
	float fade = 1.0 - smoothstep(0.2, 0.5, abs(along) / 1.4);
	ALBEDO = vec3(0.85, 0.93, 1.0);
	ALPHA = fade * strength * 0.5;
}
