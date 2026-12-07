// Falling leaves: each instance flutters down on its own rhythm, tumbles, then lies flat on the grass.
// INSTANCE_CUSTOM: x,y,z = random seeds, w = height above the ground it started at.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform float age = 0.0;
uniform float life = 5.0;
uniform vec3 tint : source_color = vec3(0.35, 0.68, 0.25);
uniform vec3 drift = vec3(0.35, 0.0, 0.15);

varying float shade;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float speed = 0.55 + c.x * 0.7;
	float t = max(age - c.z * 0.35, 0.0);
	float land_at = c.w / speed;
	float ft = min(t, land_at);
	float air = 1.0 - smoothstep(land_at - 0.35, land_at, t);
	float spin = ft * (3.0 + c.y * 5.0) + c.x * 6.28;
	vec3 v = VERTEX;
	// tumble in the air, settle flat on the ground
	float tip = sin(spin * 0.8) * 1.2 * air;
	v = vec3(v.x, v.y * cos(tip) - v.z * sin(tip), v.y * sin(tip) + v.z * cos(tip));
	float yaw = c.y * 6.28 + ft * (c.z - 0.5) * 6.0;
	v = vec3(v.x * cos(yaw) + v.z * sin(yaw), v.y, -v.x * sin(yaw) + v.z * cos(yaw));
	// the end of its life: curl up and shrink away
	v *= 1.0 - smoothstep(life - 0.9, life, age);
	float sway = sin(ft * (2.2 + c.z * 2.0) + c.x * 6.28) * (0.25 + c.y * 0.3);
	vec3 move = vec3(sway + drift.x * ft, -speed * ft + abs(cos(ft * 3.0 + c.y * 6.28)) * 0.1 * air, cos(ft * 1.9 + c.y * 6.28) * 0.25 + drift.z * ft);
	VERTEX = v + move + vec3(0.0, 0.03, 0.0);
	shade = c.x;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// almond leaf outline
	if (abs(p.x) > (1.0 - p.y * p.y) * 0.62) discard;
	float vein = smoothstep(0.09, 0.02, abs(p.x));
	vec3 col = tint * (0.8 + shade * 0.45);
	col = mix(col, vec3(0.95, 0.8, 0.25), step(0.82, shade));  // a few golden ones
	ALBEDO = mix(col, col * 1.35, vein);
	EMISSION = col * 0.12;
}
