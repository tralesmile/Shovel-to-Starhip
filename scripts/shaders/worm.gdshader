shader_type spatial;
// A Wriggly Worm (run 92). The mesh is a thin many-ringed cylinder along local Y; the
// vertex stage bends it into a travelling S-wave (the same trick as Godot's "animating
// thousands of fish" vertex-animation tutorial: a sine along the body, phase by position)
// and adds peristalsis, rings that squeeze and swell as the wave runs head to tail.
// The fragment stage paints segment rings, a pale saddle band and a wet, glossy skin.
render_mode diffuse_lambert;

uniform float length_m = 0.34;          // body length (mesh height)
uniform float wiggle = 1.0;             // 0 = still, 1 = crawling, 2+ = squirming in the hand
uniform float seed = 0.0;
uniform vec3 skin : source_color = vec3(0.86, 0.46, 0.48);
uniform vec3 saddle : source_color = vec3(0.95, 0.66, 0.6);

varying float v_t;

void vertex() {
	float t = clamp(VERTEX.y / length_m + 0.5, 0.0, 1.0);   // 0 tail .. 1 head
	v_t = t;
	float ph = TIME * (2.5 + 3.5 * wiggle) + seed * 6.28;
	// side-to-side S wave, larger toward the head
	float sway = sin(t * 9.0 - ph) * 0.035 * wiggle * (0.35 + 0.65 * t);
	// peristalsis: rings squeeze and swell as a wave runs along
	float squeeze = 1.0 + 0.28 * sin(t * 22.0 - ph * 1.7) * min(wiggle, 1.5);
	// taper both ends so it reads as a worm, not a pipe
	float taper = smoothstep(0.0, 0.14, t) * smoothstep(1.0, 0.88, t) * 0.75 + 0.25;
	VERTEX.xz *= squeeze * taper;
	VERTEX.x += sway;
	// the head lifts and sniffs about
	VERTEX.z += smoothstep(0.75, 1.0, t) * sin(ph * 0.6) * 0.02 * wiggle;
}

void fragment() {
	float rings = 0.5 + 0.5 * sin(v_t * 150.0);
	vec3 c = skin * mix(0.82, 1.0, rings);
	// pale saddle (clitellum) a third of the way back from the head
	float band = smoothstep(0.6, 0.63, v_t) * smoothstep(0.73, 0.7, v_t);
	c = mix(c, saddle, band);
	// darker, earthier tail
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.4, v_t));
	ALBEDO = c;
	ROUGHNESS = 0.22;       // wet and shiny
	SPECULAR = 0.7;
	RIM = 0.4;
	RIM_TINT = 0.3;
}
