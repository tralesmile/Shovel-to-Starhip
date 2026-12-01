shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Glossy party balloon: it wobbles in the breeze (more when the cart is moving fast),
// has a hot specular sheen and lets a little light through its rim.

uniform vec4 colour : source_color = vec4(0.95, 0.25, 0.3, 1.0);
uniform float speed = 0.0;      // 0..1, how hard it is being dragged along
uniform float phase = 0.0;

void vertex() {
	float t = TIME * (2.2 + speed * 7.0) + phase;
	float up = clamp(VERTEX.y * 2.2 + 0.5, 0.0, 1.0);
	float squish = sin(t * 1.7 + VERTEX.y * 9.0) * (0.015 + speed * 0.05);
	VERTEX.xz *= 1.0 + squish;
	VERTEX.x += sin(t) * up * (0.02 + speed * 0.05);
	VERTEX.z += cos(t * 0.8) * up * 0.02 - speed * up * 0.14;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	ALBEDO = colour.rgb;
	ROUGHNESS = 0.18;
	SPECULAR = 0.7;
	EMISSION = colour.rgb * (rim * 0.55 + 0.06);
}
