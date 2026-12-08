shader_type canvas_item;
// Gran's blueprint paper behind the turning preview: mottled blue sheet, chalk grid, a drafting
// circle that slowly turns, and a warm gold wash when the thing is ready to make.

uniform float ready : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec2 sheet = vec2(420.0, 300.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float grid(vec2 px, float step, float w) {
	vec2 g = abs(fract(px / step - 0.5) - 0.5) * step;
	return 1.0 - smoothstep(0.0, w, min(g.x, g.y));
}

void fragment() {
	vec2 px = UV * sheet;
	vec3 blue = mix(vec3(0.07, 0.19, 0.38), vec3(0.10, 0.27, 0.50), noise(px / 38.0) * 0.7 + noise(px / 7.0) * 0.3);
	vec3 gold = mix(vec3(0.36, 0.25, 0.07), vec3(0.52, 0.38, 0.11), noise(px / 38.0) * 0.7 + noise(px / 7.0) * 0.3);
	vec3 c = mix(blue, gold, ready);
	c += vec3(0.55, 0.72, 0.95) * (grid(px, 24.0, 1.2) * 0.10 + grid(px, 120.0, 1.8) * 0.18);
	// Drafting circle with tick marks under the model.
	vec2 d = (px - sheet * vec2(0.5, 0.54)) * vec2(1.0, 1.0);
	float r = length(d);
	float a = atan(d.y, d.x) + TIME * 0.15;
	float ring = 1.0 - smoothstep(0.6, 2.0, abs(r - sheet.y * 0.38));
	float ticks = step(0.86, fract(a * 36.0 / TAU)) * (1.0 - smoothstep(3.0, 6.0, abs(r - sheet.y * 0.38 - 6.0)));
	c += vec3(0.7, 0.85, 1.0) * (ring * 0.35 + ticks * 0.3);
	// Soft sheen that sweeps across now and then.
	float sweep = smoothstep(0.93, 1.0, 1.0 - abs(fract((UV.x + UV.y) * 0.35 - TIME * 0.12) - 0.5) * 2.0);
	c += vec3(0.8, 0.9, 1.0) * sweep * 0.08;
	float edge = min(min(UV.x, 1.0 - UV.x) * sheet.x, min(UV.y, 1.0 - UV.y) * sheet.y);
	c *= mix(0.6, 1.0, smoothstep(0.0, 26.0, edge));
	c += vec3(1.0, 0.92, 0.6) * flash;
	COLOR = vec4(c, 1.0);
}
