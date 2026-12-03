shader_type spatial;
render_mode unshaded, cull_disabled;
// Stew surface: a thick coloured broth with popping bubble rings. `boil` 0..1 speeds and enlarges the bubbles,
// `surge` flashes the rim gold-white as the pot is about to boil over.
uniform vec3 broth : source_color = vec3(0.8, 0.4, 0.15);
uniform float boil = 0.3;
uniform float surge = 0.0;
varying vec2 lp;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { lp = VERTEX.xz; }

void fragment() {
	float r = length(lp);
	vec2 q = lp * (7.0 + 4.0 * boil);
	vec2 cell = floor(q);
	vec2 f = fract(q) - 0.5;
	float seed = h21(cell);
	float t = fract(TIME * (0.4 + 0.9 * boil) + seed);
	float rad = mix(0.04, 0.34, t) * (0.6 + 0.8 * boil);
	float d = length(f + (vec2(h21(cell + 3.1), h21(cell + 7.7)) - 0.5) * 0.3);
	float ring = smoothstep(0.05, 0.0, abs(d - rad)) * (1.0 - t) * step(0.35 - 0.3 * boil, seed);
	float swirl = 0.5 + 0.5 * sin(atan(lp.y, lp.x) * 3.0 + r * 9.0 - TIME * (0.8 + boil));
	vec3 col = broth * (0.75 + 0.25 * swirl);
	col += vec3(1.0, 0.95, 0.8) * ring * 0.8;
	float rim = smoothstep(0.78, 1.0, r / 0.6);
	col = mix(col, vec3(1.0, 0.9, 0.5), rim * surge * 0.85);
	ALBEDO = col;
}
