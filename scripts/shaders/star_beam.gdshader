shader_type spatial;
// Starlight Lamps: a faint light shaft that is brightest at the lens, fades down the cone and
// glitters with drifting star-dust. Additive, unshaded, no depth write.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.7, 0.88, 1.0);
uniform float strength : hint_range(0.0, 2.0) = 0.55;

varying vec3 obj;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }

void vertex() { obj = VERTEX; }

void fragment() {
	float along = clamp(0.5 - obj.y / 18.0, 0.0, 1.0);   // 0 at the lens, 1 at the far end
	float fade = pow(1.0 - along, 1.6);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);   // soft rim, no hard cone edge
	vec3 cell = floor(vec3(obj.x * 2.5, obj.y * 1.2 + TIME * 0.8, obj.z * 2.5));
	float dust = step(0.93, hash(cell)) * (0.5 + 0.5 * sin(TIME * 5.0 + hash(cell + 3.0) * 20.0));
	ALBEDO = tint * (fade * edge * strength + dust * fade * 1.4);
	ALPHA = 1.0;
}
