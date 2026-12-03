shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Soft cartoon coat for animals: two-tone patches fixed to the body, fine tufty
// streaks and a warm rim of backlit fluff, on the shared cartoon lighting.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 patch_color : source_color = vec4(1.0);
uniform float patch_amount : hint_range(0.0, 1.0) = 0.0;   // 0 = plain coat
uniform float patch_scale = 4.0;
uniform float patch_seed = 0.0;
uniform float tuft = 0.07;      // strength of the fine streaks
uniform float mud : hint_range(0.0, 1.0) = 0.0;   // 0 clean .. 1 caked in wallow mud
uniform vec4 mud_color : source_color = vec4(0.33, 0.22, 0.14, 1.0);
uniform float fluff = 0.22;     // strength of the soft edge glow

varying vec3 local_pos;
varying float world_y;
uniform float foot_y = 0.0;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	// Position in the part's own space, scaled by its transform so patches keep their size.
	local_pos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec3 c = base_color.rgb;
	if (patch_amount > 0.0) {
		float n = vnoise(local_pos * patch_scale + vec3(patch_seed)) * 0.75 + vnoise(local_pos * patch_scale * 2.7) * 0.25;
		c = mix(c, patch_color.rgb, smoothstep(1.0 - patch_amount - 0.02, 1.0 - patch_amount + 0.02, n));
	}
	float streak = vnoise(local_pos * vec3(55.0, 22.0, 55.0));
	c *= 1.0 + (streak - 0.5) * 2.0 * tuft;
	// Bellies sit a little warmer and darker so the round shapes read.
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	c *= mix(vec3(0.86, 0.8, 0.76), vec3(1.0), smoothstep(-0.7, 0.35, wn.y));
	if (mud > 0.0) {
		// Mud sticks low and in clumps: belly and legs first, then splotches creeping up the back.
		vec3 wn2 = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float clump = vnoise(local_pos * 9.0 + vec3(3.7)) * 0.7 + vnoise(local_pos * 23.0) * 0.3;
		float low = smoothstep(0.7, 0.12, world_y - foot_y) * 0.55 + smoothstep(0.1, -0.7, wn2.y) * 0.45;
		float cover = clamp(low * 1.3 + (clump - 0.55) * 1.4, 0.0, 1.0) * smoothstep(0.0, 0.5, mud) + smoothstep(0.7, 1.0, mud) * step(0.45, clump);
		vec3 mc = mud_color.rgb * (0.85 + 0.3 * vnoise(local_pos * 60.0));
		// wet-dark in the clumps, drier lighter crust at the rim
		mc = mix(mc, mc * 1.35, smoothstep(0.35, 0.6, clump) * (1.0 - mud * 0.6));
		c = mix(c, mc, clamp(cover * smoothstep(0.0, 0.25, mud) * 1.15, 0.0, 1.0));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = c * edge * fluff * 0.45;
}
