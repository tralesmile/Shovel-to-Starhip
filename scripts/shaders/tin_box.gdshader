shader_type spatial;
// Great-Gran's biscuit tin: hand-painted enamel with a cream band, gold stars and a little
// rocket on the lid, chipped down to rusty metal at the corners.
render_mode cull_back;

uniform vec3 half_size = vec3(0.3, 0.1, 0.22);
uniform float is_lid : hint_range(0.0, 1.0) = 0.0;

varying vec3 obj;
varying vec3 onrm;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	obj = VERTEX;
	onrm = NORMAL;
}

void fragment() {
	vec3 paint = vec3(0.62, 0.09, 0.08);
	vec3 cream = vec3(0.93, 0.83, 0.6);
	vec3 gold = vec3(0.95, 0.68, 0.18);
	float metal = 0.25;
	vec3 col = paint;
	if (abs(onrm.y) < 0.5) {   // sides: a cream band with gold piping
		float h = abs(obj.y) / half_size.y;
		if (h < 0.45) col = cream;
		if (abs(h - 0.55) < 0.08) { col = gold; metal = 0.8; }
		float u = (abs(onrm.x) > 0.5 ? obj.z : obj.x) * 11.0;
		if (h < 0.45 && length(vec2(fract(u) - 0.5, obj.y * 11.0)) < 0.2) col = paint;
	}
	if (is_lid > 0.5 && onrm.y > 0.5) {
		vec2 p = obj.xz / half_size.xz;   // -1..1, -z is the rocket's nose
		if (max(abs(p.x), abs(p.y)) > 0.8) { col = gold; metal = 0.8; }
		else {
			vec2 cell = floor(p * 5.0);
			if (hash(vec3(cell, 3.0)) > 0.8 && length(fract(p * 5.0) - 0.5) < 0.17) col = gold;
			float body = length(p / vec2(0.2, 0.52));
			float fins = step(0.18, p.y) * step(p.y, 0.6) * step(abs(p.x), (p.y - 0.1) * 0.8);
			float flame = step(0.55, p.y) * step(abs(p.x), (0.78 - p.y) * 0.5);
			if (flame > 0.5) col = vec3(1.0, 0.55, 0.1);
			if (fins > 0.5) col = vec3(0.12, 0.35, 0.5);
			if (body < 1.0) col = cream;
			if (length((p - vec2(0.0, -0.12)) * vec2(1.0, 0.75)) < 0.09) col = vec3(0.2, 0.55, 0.75);
		}
	}
	// Chips and rust creep in from the edges, and a little dirt from seventy years down there.
	vec3 e = abs(obj) / half_size;
	float corner = max(min(e.x, e.y), max(min(e.y, e.z), min(e.x, e.z)));
	float n = noise(obj * 28.0);
	float rust = smoothstep(0.62, 0.72, n * 0.55 + corner * corner * 0.45);
	col = mix(col, vec3(0.3, 0.13, 0.05) * (0.7 + noise(obj * 90.0) * 0.7), rust);
	col = mix(col, vec3(0.2, 0.12, 0.06), smoothstep(0.62, 0.8, noise(obj * 9.0 + 4.0)) * 0.55);
	ALBEDO = col;
	METALLIC = mix(metal, 0.05, rust);
	ROUGHNESS = mix(0.35, 0.95, rust);
}
