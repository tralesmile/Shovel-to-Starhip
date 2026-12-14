shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// Water in an open tank: the surface tilts with the slosh spring, ripples when moving and
// laps a foam line against the walls. UV 0..1 across the surface.

uniform vec2 slosh = vec2(0.0);        // surface slope along local x and z
uniform float agitation = 0.0;         // 0 still .. 1 churning
uniform vec4 deep : source_color = vec4(0.10, 0.38, 0.62, 0.95);
uniform vec4 shallow : source_color = vec4(0.38, 0.74, 0.92, 0.9);

varying vec2 flat_pos;

void vertex() {
	flat_pos = VERTEX.xz;
	float w = sin(VERTEX.x * 17.0 + TIME * 7.0) * cos(VERTEX.z * 13.0 - TIME * 5.3);
	float amp = 0.006 + 0.03 * agitation;
	VERTEX.y += dot(slosh, VERTEX.xz) + w * amp;
	float dx = cos(VERTEX.x * 17.0 + TIME * 7.0) * cos(VERTEX.z * 13.0 - TIME * 5.3) * 17.0 * amp;
	float dz = -sin(VERTEX.x * 17.0 + TIME * 7.0) * sin(VERTEX.z * 13.0 - TIME * 5.3) * 13.0 * amp;
	NORMAL = normalize(vec3(-(slosh.x + dx), 1.0, -(slosh.y + dz)));
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	float wall = min(edge.x, edge.y);
	float lap = sin((UV.x + UV.y) * 31.0 + TIME * 4.0) * 0.012 * (1.0 + 2.0 * agitation);
	float foam = 1.0 - smoothstep(0.025, 0.06 + 0.05 * agitation, wall + lap);
	float rings = sin(length(flat_pos - vec2(0.08 * sin(TIME * 0.7), 0.1)) * 46.0 - TIME * 5.0);
	float glint = smoothstep(0.86, 1.0, rings) * 0.35;
	float view = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 col = mix(shallow.rgb, deep.rgb, view);
	col = mix(col, vec3(0.93, 0.98, 1.0), clamp(foam + glint, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = mix(shallow.a, deep.a, view);
	ROUGHNESS = 0.08;
	METALLIC = 0.1;
	EMISSION = col * 0.06;
}
