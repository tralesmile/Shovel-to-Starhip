shader_type canvas_item;
// One friendship heart in the talk box: it fills with rippling pink as the bond grows,
// and a full one glints. Drawn from a distance field, no textures.

uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float glint = 1.0;

// Heart distance function by Inigo Quilez (2D distance functions, MIT licence).
float heart_sdf(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		vec2 q = p - vec2(0.25, 0.75);
		return sqrt(dot(q, q)) - sqrt(2.0) / 4.0;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.5, (1.0 - UV.y) * 1.5 - 0.19);
	float d = heart_sdf(p);
	float aa = fwidth(d) + 0.001;
	vec3 empty = vec3(0.25, 0.17, 0.24);
	vec3 pink = vec3(1.0, 0.28, 0.46) * (0.8 + 0.3 * p.y);
	float level = fill * 1.2 - 0.05 + sin(p.x * 9.0 + TIME * 3.0) * 0.035 * step(fill, 0.999);
	vec3 c = mix(empty, pink, step(p.y, level) * step(0.001, fill));
	c += vec3(0.7) * smoothstep(0.13, 0.03, length((p - vec2(-0.26, 0.82)) * vec2(1.0, 1.45))) * (0.25 + 0.75 * fill);
	float sweep = fract(TIME * 0.45) * 4.0 - 2.0;
	c += vec3(0.5) * smoothstep(0.12, 0.0, abs(p.x + p.y - 0.6 - sweep)) * step(0.999, fill) * glint;
	c = mix(c, vec3(1.0, 0.9, 0.92), smoothstep(-0.07, -0.055, d));
	COLOR = vec4(c, smoothstep(aa, -aa, d - 0.03));
}
