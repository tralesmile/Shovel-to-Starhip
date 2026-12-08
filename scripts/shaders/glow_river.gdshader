shader_type spatial;
render_mode unshaded, cull_disabled;
// The glow-water far below the Deep Line: slow swirling ribbons of light on dark water,
// drifting downstream, with the odd bright eddy. Unshaded so it lights the mood on its own.

uniform vec3 deep : source_color = vec3(0.02, 0.05, 0.12);
uniform vec3 glow : source_color = vec3(0.1, 0.75, 0.8);
uniform vec3 hot : source_color = vec3(0.75, 1.0, 0.85);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(world.x * 0.21 + TIME * 0.9) * 0.25 + sin(world.z * 0.17 - TIME * 0.7) * 0.25;
}

void fragment() {
	vec2 p = world.xz * 0.11;
	p.y -= TIME * 0.12;
	for (int i = 0; i < 3; i++) {
		p += 0.55 * vec2(sin(p.y * 1.7 + TIME * 0.25), cos(p.x * 1.5 - TIME * 0.2));
	}
	float ribbon = pow(1.0 - abs(sin(p.x * 1.4) * sin(p.y * 1.1)), 9.0);
	float eddy = pow(max(0.0, sin(p.x * 0.7) * cos(p.y * 0.9)), 6.0);
	vec3 col = mix(deep, glow, ribbon * 0.85 + eddy * 0.25);
	ALBEDO = mix(col, hot, ribbon * eddy);
}
