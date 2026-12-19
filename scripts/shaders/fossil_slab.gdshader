shader_type spatial;
// Gran's fossil: a pale slab with a silly long-necked skeleton pressed in it (spine, ribs, skull,
// a tail). Dust lies over it and brushes away in patches as `dust` falls from 1 to 0.
uniform float dust : hint_range(0.0, 1.0) = 1.0;
uniform float glint = 0.0;
varying vec3 obj;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { obj = VERTEX; }
void fragment() {
	vec2 p = obj.xz;
	vec3 stone = mix(vec3(0.38, 0.32, 0.25), vec3(0.48, 0.42, 0.33), noise(p * 7.0));
	float spine = smoothstep(0.045, 0.03, abs(p.y - 0.06 * sin(p.x * 3.0))) * step(-0.75, p.x) * step(p.x, 0.62);
	float rib = 0.0;
	float cell = fract(p.x * 4.6);
	float rx = smoothstep(0.2, 0.1, abs(cell - 0.5));
	float arc = smoothstep(0.05, 0.02, abs(abs(p.y) - 0.34 * sqrt(max(0.0, 1.0 - pow((p.x + 0.05) / 0.6, 2.0)))));
	rib = rx * arc * step(-0.55, p.x) * step(p.x, 0.45);
	float skull = smoothstep(0.17, 0.14, length((p - vec2(0.82, 0.02)) * vec2(0.8, 1.2)));
	float eye = smoothstep(0.035, 0.02, length(p - vec2(0.86, 0.06)));
	float bone = clamp(spine + rib + skull, 0.0, 1.0);
	vec3 col = mix(stone, vec3(0.93, 0.89, 0.76), bone);
	col = mix(col, vec3(0.2, 0.15, 0.1), eye * skull);
	col += vec3(1.0, 0.9, 0.55) * glint * bone * 0.25 * (0.5 + 0.5 * sin(p.x * 14.0 - TIME * 5.0));
	float cover = smoothstep(dust - 0.12, dust + 0.12, noise(p * 4.0 + 3.0) * 0.8 + 0.1 + 0.15 * (1.0 - length(p) * 0.5));
	float d = step(0.001, dust) * (1.0 - smoothstep(dust * 1.0 - 0.2, dust * 1.0 + 0.2, 1.0 - cover));
	d = dust > 0.995 ? 1.0 : d;
	col = mix(col, vec3(0.36, 0.26, 0.17), d * 0.9);
	ALBEDO = col;
	ROUGHNESS = mix(0.7, 0.95, d);
}
