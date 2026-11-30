shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Felled trunks: deep ridged bark with moss on whatever faces the sky, and growth rings on the
// sawn ends. The sawmill hides everything past its blade with a world-space clip plane.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 bark_color : source_color = vec4(0.45, 0.29, 0.18, 1.0);
uniform vec4 wood_color : source_color = vec4(0.88, 0.68, 0.42, 1.0);
uniform vec4 moss_color : source_color = vec4(0.30, 0.50, 0.22, 1.0);
uniform int surface = 0;          // 0 bark (log runs along local y), 1 end grain
uniform float seed = 0.0;
uniform vec4 clip_plane = vec4(0.0, 0.0, 0.0, -1.0);   // xyz normal, w distance: hide below it

varying vec3 lpos;
varying vec3 wpos;
varying vec3 wnormal;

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
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (dot(wpos, clip_plane.xyz) < clip_plane.w) {
		discard;
	}
	vec3 col;
	if (surface == 0) {
		float a = atan(lpos.z, lpos.x);
		// Sample round a circle so the ridges meet up with no seam.
		vec2 ring = vec2(cos(a), sin(a)) * 4.2;
		float warp = noise(vec2(lpos.y * 2.6 + seed, ring.x + ring.y)) * 2.4;
		float ridge = abs(noise(ring * 1.7 + vec2(warp * 0.4, lpos.y * 1.3 + seed)) - 0.5) * 2.0;
		float groove = 1.0 - smoothstep(0.05, 0.32, ridge);
		float flake = noise(ring * 3.1 + vec2(lpos.y * 9.0, seed));
		col = bark_color.rgb * (0.86 + 0.3 * flake);
		col = mix(col, bark_color.rgb * 0.45, groove);
		float moss = smoothstep(0.55, 0.92, wnormal.y) * smoothstep(0.45, 0.72, noise(vec2(lpos.y * 2.1 + seed * 3.0, ring.x * 0.8)));
		col = mix(col, moss_color.rgb * (0.85 + 0.3 * flake), moss);
	} else {
		float r = length(lpos.xz);
		float wob = noise(lpos.xz * 11.0 + seed) * 0.022;
		float rings = smoothstep(0.55, 0.95, abs(sin((r + wob) * 88.0)));
		col = wood_color.rgb * (1.0 - 0.24 * rings);
		col = mix(col, wood_color.rgb * 0.62, 1.0 - smoothstep(0.015, 0.06, r));   // dark heart
		float split = 1.0 - smoothstep(0.0, 0.05, abs(atan(lpos.z, lpos.x) - (hash(vec2(seed, 1.0)) * 5.0 - 2.5)));
		col *= 1.0 - 0.4 * split * smoothstep(0.03, 0.12, r);
		col = mix(col, bark_color.rgb, smoothstep(0.226, 0.24, r));
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
