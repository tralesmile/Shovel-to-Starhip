shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Split firewood: growth rings and drying checks on the sawn ends, long torn fibres on the split
// face, bark on the curved side. As it seasons (dry 0..1) the pale wet wood turns tan-grey and
// radial cracks open from the heart, so a ready stack can be read at a glance.
// Mesh space: the log runs along local y.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 bark_color : source_color = vec4(0.45, 0.29, 0.18, 1.0);
uniform vec4 fresh_color : source_color = vec4(1.0, 0.82, 0.46, 1.0);
uniform vec4 dry_color : source_color = vec4(0.84, 0.69, 0.50, 1.0);
uniform int surface = 0;      // 0 sawn end, 1 split face, 2 bark
uniform float dry = 0.0;
uniform float seed = 0.0;

varying vec3 lpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec3 wood = mix(fresh_color.rgb, dry_color.rgb, dry);
	vec3 col;
	if (surface == 0) {
		float r = length(lpos.xz);
		float a = atan(lpos.z, lpos.x);
		float wob = noise(lpos.xz * 14.0 + seed) * 0.02;
		float rings = smoothstep(0.5, 0.95, abs(sin((r + wob) * 105.0)));
		col = wood * (1.0 - mix(0.26, 0.14, dry) * rings);
		col = mix(col, wood * 0.55, 1.0 - smoothstep(0.012, 0.045, r));   // the pith
		// Drying checks: thin wedges from the heart, wider the longer it has seasoned.
		for (int k = 0; k < 3; k++) {
			float at = hash(vec2(seed + float(k) * 3.7, 1.0)) * 6.2831 - 3.14159;
			float d = abs(atan(sin(a - at), cos(a - at))) * r;
			float reach = 0.07 + 0.11 * hash(vec2(seed, float(k) + 2.0));
			float crack = (1.0 - smoothstep(0.0, 0.012 * dry + 0.0005, d)) * (1.0 - smoothstep(reach * 0.6, reach, r));
			col *= 1.0 - 0.7 * crack * step(0.05, dry);
		}
		col = mix(col, bark_color.rgb, smoothstep(0.188, 0.2, r));
	} else if (surface == 1) {
		float across = lpos.x + lpos.z;
		float fibre = noise(vec2(across * 55.0 + seed, lpos.y * 4.0));
		float streak = noise(vec2(across * 17.0, lpos.y * 1.5 + seed));
		col = wood * (0.84 + 0.3 * fibre) * (0.9 + 0.2 * streak);
		col = mix(col, wood * 0.66, smoothstep(0.6, 0.8, noise(vec2(across * 9.0 + seed, lpos.y * 2.2))) * 0.6);
	} else {
		float a = atan(lpos.z, lpos.x);
		vec2 ring = vec2(cos(a), sin(a)) * 4.2;
		float warp = noise(vec2(lpos.y * 2.6 + seed, ring.x + ring.y)) * 2.4;
		float ridge = abs(noise(ring * 1.7 + vec2(warp * 0.4, lpos.y * 1.3 + seed)) - 0.5) * 2.0;
		col = mix(bark_color.rgb, bark_color.rgb * 0.45, 1.0 - smoothstep(0.05, 0.32, ridge));
		col *= 0.88 + 0.28 * noise(ring * 3.1 + vec2(lpos.y * 9.0, seed));
		col = mix(col, col * vec3(1.05, 1.02, 0.95) * 1.1, dry);
	}
	ALBEDO = col;
	// A little lift so the ringed ends still read under the lean-to.
	EMISSION = surface == 2 ? vec3(0.0) : col * 0.1;
	ROUGHNESS = 1.0;
}
