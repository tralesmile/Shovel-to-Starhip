shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// A thin film laid over the town road: wet darkening and puddles on the asphalt.

#include "res://scripts/shaders/puddle.gdshaderinc"

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float m = flood_margin(p);
	float water = smoothstep(-0.012, 0.028, m);
	float damp = smoothstep(0.0, 0.35, wetness);
	vec3 col = vec3(0.03, 0.04, 0.06);
	float alpha = damp * 0.2;
	if (water > 0.001) {
		float fres = 0.0;
		vec3 mirror = water_mirror(p, normalize(CAMERA_POSITION_WORLD - world_pos), TIME, fres);
		col = mix(col, mix(vec3(0.12, 0.16, 0.2), mirror, 0.35 + 0.65 * fres), water);
		alpha = mix(alpha, 0.86, water);
	}
	ALBEDO = col;
	ALPHA = alpha;
}
