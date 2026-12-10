// Leaf pile: a springy dome of raked leaves, each one a leaf-shaped cut-out quad.
// Mixed autumn colours (green, gold, rust, brown) by per-leaf seed, the leaves on top
// shiver in the day's wind, and `jiggle` (0..1, after a dive) makes the outer leaves
// shudder and splay. `fluff` < 1 = the pile is slumped flat, leaves splay out sideways.
// Fake translucency: leaves facing the sun glow warm at the edges.
// INSTANCE_CUSTOM: x,y = random seeds, z = height on the dome (0 base, 1 top).
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform float fluff = 1.0;
uniform float jiggle = 0.0;
uniform vec3 green : source_color = vec3(0.48, 0.6, 0.22);
uniform vec3 gold : source_color = vec3(0.93, 0.68, 0.18);
uniform vec3 rust : source_color = vec3(0.78, 0.33, 0.12);
uniform vec3 brown : source_color = vec3(0.5, 0.33, 0.16);
global uniform vec2 wind_dir;

varying float seed_a;
varying float seed_b;
varying float top;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	seed_a = c.x;
	seed_b = c.y;
	top = c.z;
	vec3 v = VERTEX;
	// Each leaf curls a little along its length.
	v.z += (v.y * v.y) * 1.6 * (c.x - 0.3);
	// Wind shiver on the leaves near the top of the dome.
	vec2 wd = length(wind_dir) > 0.01 ? normalize(wind_dir) : vec2(0.92, 0.39);
	float shiver = sin(TIME * (6.0 + c.y * 5.0) + c.x * 12.0) * 0.25 * top * (0.4 + 0.6 * c.y);
	// After a dive the leaves flap wildly and settle.
	float flap = jiggle * sin(TIME * (18.0 + c.x * 10.0) + c.y * 6.28) * (1.2 + top);
	float ang = shiver + flap;
	v = vec3(v.x, v.y * cos(ang) - v.z * sin(ang), v.y * sin(ang) + v.z * cos(ang));
	VERTEX = v;
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// Wind drags top leaves downwind a touch (world space -> local).
	vec3 drift = (inverse(MODEL_MATRIX) * vec4(wd.x, 0.0, wd.y, 0.0)).xyz * top * 0.04 * (0.5 + 0.5 * sin(TIME * 1.3 + base.x));
	VERTEX += drift;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Leaf silhouette: pointed tip and stem end, slightly serrated edge.
	float edge = (1.0 - p.y * p.y) * (0.6 + 0.05 * sin(p.y * 22.0 + seed_a * 6.0));
	if (abs(p.x) > edge) discard;
	float pick = fract(seed_a * 3.7 + seed_b * 1.3);
	vec3 col = pick < 0.25 ? green : (pick < 0.55 ? gold : (pick < 0.8 ? rust : brown));
	col *= 0.8 + seed_b * 0.35;
	// Leaves lower in the pile are in each other's shade.
	col *= mix(0.55, 1.05, top);
	float vein = smoothstep(0.08, 0.02, abs(p.x)) + smoothstep(0.05, 0.0, abs(p.x * 2.0 - (p.y + 1.0) * 0.5 * sign(p.x))) * 0.3;
	col = mix(col, col * 1.25, clamp(vein, 0.0, 1.0));
	ALBEDO = col * (FRONT_FACING ? 1.0 : 0.82);
	// Thin leaves let a little warm light through.
	BACKLIGHT = col * 0.35;
}
