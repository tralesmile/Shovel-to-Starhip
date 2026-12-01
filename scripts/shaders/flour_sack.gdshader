shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Hessian sack: woven cross-hatch, a stencilled turnip, and flour dust on the shoulders.

#include "res://scripts/shaders/toon_light.gdshaderinc"

uniform vec4 cloth : source_color = vec4(0.82, 0.7, 0.5, 1.0);
uniform vec4 ink : source_color = vec4(0.72, 0.2, 0.22, 1.0);
uniform vec4 flour : source_color = vec4(0.98, 0.96, 0.92, 1.0);
uniform float dusty = 0.6;
varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float weave = 0.88 + 0.12 * step(0.5, fract(lpos.x * 60.0)) * step(0.5, fract(lpos.y * 60.0 + 0.5)) + 0.07 * sin(lpos.y * 140.0);
	vec3 col = cloth.rgb * weave;
	// stencilled badge on the +z face
	vec2 q = (lpos.xy - vec2(0.0, -0.01)) * 9.0;
	float badge = 1.0 - smoothstep(0.55, 0.62, length(q * vec2(1.0, 0.85)));
	float cut = step(0.0, lpos.z) * badge * (1.0 - smoothstep(0.0, 0.18, abs(q.x) - 0.2 + q.y * 0.35 * 0.0));
	col = mix(col, ink.rgb, cut * 0.8);
	float shoulder = smoothstep(0.0, 0.2, lpos.y + 0.05) * dusty;
	col = mix(col, flour.rgb, clamp(shoulder * 0.8 + 0.12 * dusty, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
