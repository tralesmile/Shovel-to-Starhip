shader_type canvas_item;
// Gran's map: the baked valley drawn on parchment. Land you have not seen is hidden under
// drifting ink-wash cloud with a ragged, darker tide line along the edge of what you know.
uniform sampler2D fog_tex : filter_linear, repeat_disable;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 19.1) * 0.15;
}

void fragment() {
	vec3 land = texture(TEXTURE, UV).rgb;
	float grain = fbm(UV * 190.0) - 0.5;
	vec3 paper = vec3(0.93, 0.84, 0.61);
	vec3 drawn = mix(land, land * paper * 1.18, 0.45) + grain * 0.07;
	vec2 warp = vec2(fbm(UV * 14.0), fbm(UV * 14.0 + 31.0)) - 0.5;
	float seen = texture(fog_tex, UV + warp * 0.055).r;
	float cloud = fbm(UV * 7.0 + vec2(TIME * 0.045, TIME * 0.02));
	float swirl = fbm(UV * 15.0 - vec2(TIME * 0.06, 0.0) + cloud * 2.0);
	vec3 unknown = mix(vec3(0.66, 0.55, 0.37), vec3(0.84, 0.74, 0.52), smoothstep(0.25, 0.8, swirl)) + grain * 0.06;
	float k = smoothstep(0.36, 0.62, seen);
	vec3 col = mix(unknown, drawn, k);
	float tide = smoothstep(0.2, 0.46, seen) * (1.0 - smoothstep(0.46, 0.72, seen));
	col = mix(col, vec3(0.36, 0.24, 0.12), tide * 0.55);
	vec2 d = abs(UV - 0.5) * 2.0;
	col *= 1.0 - 0.34 * pow(max(d.x, d.y), 6.0);
	COLOR = vec4(col, 1.0);
}
