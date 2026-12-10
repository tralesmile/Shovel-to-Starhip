shader_type spatial;
// Run 95: Robin's Bird Table. Weathered planks with silvered grain; part 0 = post (grain
// up the length, a grey weather line near the foot), 1 = tray (seed crumbs and white
// bird-lime splats), 2 = roof (green moss creeping over the upper face, lichen dots).

uniform vec4 tint : source_color = vec4(0.55, 0.4, 0.24, 1.0);
uniform float part = 0.0;

varying vec3 lp;
varying vec3 ln;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	// Grain runs along the longest axis of each piece: up for the post, across for boards.
	vec2 g = part < 0.5 ? vec2(lp.x + lp.z, lp.y) : vec2(lp.z, lp.x);
	float grain = vnoise(vec2(g.x * 60.0, g.y * 5.0)) * 0.6 + vnoise(vec2(g.x * 140.0, g.y * 9.0)) * 0.4;
	vec3 c = tint.rgb * (0.78 + 0.3 * grain);
	// Weathering: silver-grey where the rain has bleached the wood.
	float weather = smoothstep(0.35, 0.8, vnoise(lp.xz * 9.0 + lp.y * 4.0));
	c = mix(c, vec3(0.56, 0.54, 0.5), weather * 0.35);
	float rough = 0.9;
	if (part > 0.5 && part < 1.5 && ln.y > 0.5) {
		// Tray: a scatter of seed crumbs and a few chalky splats.
		vec2 cell = floor(lp.xz * 38.0);
		float seed = step(0.88, h21(cell)) * step(length(fract(lp.xz * 38.0) - 0.5), 0.3);
		c = mix(c, vec3(0.82, 0.7, 0.42), seed);
		float lime = step(0.93, h21(floor(lp.xz * 9.0) + 7.0)) * smoothstep(0.32, 0.18, length(fract(lp.xz * 9.0) - 0.5));
		c = mix(c, vec3(0.94, 0.94, 0.9), lime * 0.9);
	} else if (part > 1.5) {
		// Roof: moss on the upper face, thicker toward the ridge, with yellow lichen dots.
		float up = clamp(ln.y * 1.4, 0.0, 1.0);
		float moss = up * smoothstep(0.35, 0.65, vnoise(lp.xz * 22.0) * 0.7 + vnoise(lp.xz * 70.0) * 0.3 + 0.1);
		c = mix(c, vec3(0.28, 0.42, 0.16) * (0.8 + 0.4 * vnoise(lp.xz * 120.0)), moss);
		float lichen = step(0.93, h21(floor(lp.xz * 55.0))) * up;
		c = mix(c, vec3(0.8, 0.76, 0.42), lichen * 0.45);
		rough = 1.0;
	} else {
		// Post: a darker damp band near the ground.
		c *= mix(0.7, 1.0, smoothstep(0.0, 0.25, lp.y + 0.55));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}
