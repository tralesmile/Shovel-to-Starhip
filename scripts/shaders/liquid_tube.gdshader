shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// A sight glass full of fizzy liquid: the surface slops with a tilt (driven by a spring in code),
// bubbles rise through it and a bright meniscus line marks the top. Local y runs -0.5..0.5.

uniform vec4 liquid : source_color = vec4(0.85, 0.2, 0.15, 1.0);
uniform float fill = 0.5;       // 0..1 of the glass
uniform vec2 tilt = vec2(0.0); // surface slope in local x / z
uniform float fizz = 0.0;      // 0..1 more bubbles
varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float surface = -0.5 + fill + dot(tilt, lpos.xz) * 0.9 + 0.012 * sin(TIME * 7.0 + lpos.x * 30.0) * (0.3 + fizz);
	if (lpos.y > surface || fill <= 0.001) {
		discard;
	}
	vec3 col = liquid.rgb;
	// bubbles: columns of dots rising at different speeds
	vec2 cell = vec2(floor(atan(lpos.z, lpos.x) * 5.0), 0.0);
	float speed = 0.15 + 0.5 * hash(cell) + fizz * 0.6;
	float yy = lpos.y * 9.0 - TIME * speed * 3.0;
	vec2 f = vec2(fract(atan(lpos.z, lpos.x) * 5.0) - 0.5, fract(yy) - 0.5);
	float rad = 0.05 + 0.1 * hash(cell + floor(yy));
	float bub = 1.0 - smoothstep(rad, rad + 0.05, length(f * vec2(0.8, 1.0)));
	col = mix(col, vec3(1.0), bub * (0.35 + 0.4 * fizz));
	// glow near the surface line
	float edge = 1.0 - smoothstep(0.0, 0.05, surface - lpos.y);
	col = mix(col, vec3(1.0, 0.98, 0.9), edge * 0.7);
	if (!FRONT_FACING) {
		col = mix(liquid.rgb, vec3(1.0, 0.95, 0.85), 0.55);   // the foamy top seen from inside
	}
	ALBEDO = col;
	EMISSION = col * 0.18;
	ROUGHNESS = 0.3;
}
