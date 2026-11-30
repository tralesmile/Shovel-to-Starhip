shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A soft shaft of treasure light: brightest at the bottom, fading upward, with slow turning rays.

uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.35, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float height = 3.2;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float up = clamp(local_pos.y / height + 0.5, 0.0, 1.0);
	float ang = atan(local_pos.z, local_pos.x);
	float rays = 0.65 + 0.35 * sin(ang * 7.0 + TIME * 1.6) * sin(ang * 3.0 - TIME * 1.1);
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = tint.rgb;
	ALPHA = pow(1.0 - up, 1.6) * rays * rim * strength * 0.55;
}
