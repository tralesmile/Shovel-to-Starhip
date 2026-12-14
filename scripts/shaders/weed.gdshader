shader_type spatial;
render_mode cull_disabled;
// Run 101: the rank weeds of Gran's back patch: olive leaves with straw-dry tips that nod on the wind.

global uniform vec2 wind_dir;
uniform vec3 base : source_color = vec3(0.18, 0.3, 0.1);
uniform vec3 tip : source_color = vec3(0.58, 0.58, 0.24);

varying float h;

void vertex() {
	h = UV.y;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sway = sin(TIME * 1.7 + at.x * 2.1 + at.z * 1.3) * 0.09 + 0.05;
	VERTEX.x += sway * h * h * wind_dir.x;
	VERTEX.z += sway * h * h * wind_dir.y;
}

void fragment() {
	ALBEDO = mix(base, tip, smoothstep(0.35, 1.0, h));
	ROUGHNESS = 0.9;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
