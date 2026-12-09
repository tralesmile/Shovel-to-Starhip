shader_type spatial;
// Gran's old enamel: deep gloss, a hand-painted cream pinstripe, chips of rust, and mud that
// climbs up from the road and washes off in rain.

uniform vec3 paint : source_color = vec3(0.1, 0.46, 0.52);
uniform vec3 stripe : source_color = vec3(0.97, 0.9, 0.7);
uniform float mud : hint_range(0.0, 1.0) = 0.0;
uniform float striped = 1.0;
varying vec3 wpos;
varying vec3 opos;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(17.1, 31.7, 11.3))) * 43758.5453);
}

void vertex() {
	opos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// stripe runs along the length of each tube (cylinder UVs: x goes round it)
	float line = (1.0 - smoothstep(0.035, 0.06, abs(fract(UV.x * 2.0) - 0.5))) * striped;
	vec3 col = mix(paint, stripe, line);
	float chip = step(0.965, hash(floor(opos * 55.0)));
	col = mix(col, vec3(0.45, 0.22, 0.09), chip * 0.8);
	float low = 1.0 - smoothstep(0.1, 0.25 + mud * 0.6, wpos.y - NODE_POSITION_WORLD.y);
	float speck = step(hash(floor(opos * 38.0)), mud * 1.2);
	float dirty = clamp(low * speck * step(0.02, mud), 0.0, 1.0);
	col = mix(col, vec3(0.3, 0.2, 0.11), dirty);
	ALBEDO = col;
	ROUGHNESS = mix(0.22, 0.85, dirty);
	METALLIC = 0.25 * (1.0 - dirty);
	RIM = 0.5;
	RIM_TINT = 0.4;
	EMISSION = col * 0.08;
}
