// Leaf litter: a crown's worth of leaves lying where a felled tree came down.
// Boots scuff them: leaves near `kick_pos` are shoved aside, flipped and tossed a little,
// then they drift back to rest. The whole patch browns and thins out over `life` seconds.
// INSTANCE_CUSTOM: x,y,z = random seeds, w = unused.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform float age = 0.0;
uniform float life = 90.0;
uniform vec3 kick_pos = vec3(0.0, -999.0, 0.0);   // world-space feet (y far away = nobody)
uniform float kick_radius = 0.9;
uniform float kick = 0.0;                         // 0..1, how hard the feet are moving through
uniform vec3 tint : source_color = vec3(0.42, 0.62, 0.24);
uniform vec3 dry : source_color = vec3(0.72, 0.5, 0.22);

varying float shade;
varying float brown;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 away = base.xz - kick_pos.xz;
	float d = length(away);
	float near = (1.0 - smoothstep(kick_radius * 0.35, kick_radius, d)) * step(abs(base.y - kick_pos.y), 1.2) * kick;
	vec3 v = VERTEX;
	// scuffed leaves flip up on their edge and spin a little
	float flip = near * (0.9 + c.x * 1.2) * sin(TIME * (7.0 + c.y * 5.0) + c.z * 6.28);
	v = vec3(v.x, v.y * cos(flip) - v.z * sin(flip), v.y * sin(flip) + v.z * cos(flip));
	// shrink away at the end of the patch's life (each leaf on its own clock)
	float gone = smoothstep(life * (0.55 + c.z * 0.35), life * (0.6 + c.z * 0.4), age);
	v *= 1.0 - gone;
	vec2 push_w = (d > 0.001 ? away / d : vec2(c.x - 0.5, c.y - 0.5)) * near * 0.35;
	vec3 push = (inverse(MODEL_MATRIX) * vec4(push_w.x, 0.0, push_w.y, 0.0)).xyz;
	push.y += near * (0.08 + 0.12 * abs(sin(TIME * 9.0 + c.x * 6.28)));
	VERTEX = v + push;
	shade = c.x;
	brown = clamp(age / life * 1.6 + c.y * 0.35 - 0.2, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (abs(p.x) > (1.0 - p.y * p.y) * 0.62) discard;
	float vein = smoothstep(0.09, 0.02, abs(p.x));
	vec3 col = mix(tint, dry, brown) * (0.78 + shade * 0.45);
	col = mix(col, vec3(0.95, 0.78, 0.25), step(0.86, shade));
	ALBEDO = mix(col, col * 1.3, vein);
	// leaves that lie face-up catch a little more light than ones tucked underneath
	ALBEDO *= FRONT_FACING ? 1.0 : 0.8;
}
