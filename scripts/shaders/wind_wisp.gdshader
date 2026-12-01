shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Seed fluff riding the breeze: each instance is a short, curling streak with a bright seed at
// its head. They drift downwind inside a box that follows the player and wrap round forever.

uniform vec3 centre = vec3(0.0);
uniform vec3 box_size = vec3(26.0, 3.2, 26.0);
uniform vec2 wind = vec2(1.0, 0.0);
uniform float fade = 1.0;

varying float life;
varying float seed_v;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	seed_v = r.w;
	float speed = 2.2 + r.w * 1.8;
	vec3 drift = vec3(wind.x, 0.0, wind.y) * speed * TIME;
	vec3 home = vec3(r.x, r.y, r.z) * box_size + drift;
	// Wrap around a box centred on the player, anchored in the world so they do not follow you.
	vec3 corner = centre - vec3(box_size.x * 0.5, -0.25, box_size.z * 0.5);
	vec3 p = corner + mod(home - corner, box_size);
	vec3 along = normalize(vec3(wind.x, 0.0, wind.y));
	vec3 side = vec3(-along.z, 0.0, along.x);
	float u = VERTEX.x + 0.5;       // 0 tail .. 1 head
	float phase = TIME * 3.0 + r.x * 40.0 - u * 3.4;
	float len = 0.8 + r.z * 0.9;
	p += along * (u - 1.0) * len;
	p += vec3(0.0, sin(phase) * 0.12, 0.0) + side * cos(phase * 0.7) * 0.1;
	// A ribbon that always turns its face to the camera.
	vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - p);
	vec3 wide = normalize(cross(along, to_cam));
	float width = mix(0.008, 0.05, u * u) + smoothstep(0.88, 0.96, u) * (1.0 - smoothstep(0.96, 1.0, u)) * 0.05;
	p += wide * VERTEX.y * width * 2.0;
	vec3 edge = abs(p - centre) / (box_size * 0.5);
	life = (1.0 - smoothstep(0.7, 1.0, max(edge.x, edge.z))) * smoothstep(1.5, 3.5, distance(p, INV_VIEW_MATRIX[3].xyz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float head = smoothstep(0.75, 0.95, UV.x);
	float soft = 1.0 - smoothstep(0.2, 0.5, abs(UV.y - 0.5));
	ALBEDO = mix(vec3(0.93, 0.98, 1.0), vec3(1.0, 0.96, 0.72), step(0.7, seed_v));
	ALPHA = soft * smoothstep(0.0, 0.7, UV.x) * (0.45 + head * 0.5) * life * fade;
}
