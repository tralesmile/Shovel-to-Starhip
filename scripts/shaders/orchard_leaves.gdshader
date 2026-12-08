// Living foliage for home-grown trees: the clump breathes with passing gusts, the leaf tips
// flutter, and a dappled two-tone + blossom speckle is painted from world position.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec3 tint : source_color = vec3(0.3, 0.62, 0.22);
uniform vec3 shade_tint : source_color = vec3(0.13, 0.38, 0.2);
uniform vec3 blossom : source_color = vec3(0.93, 0.5, 0.64);
uniform float blossom_amount = 0.0;
uniform float flutter = 1.0;

varying vec3 wpos;
varying vec3 lpos;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(17.1, 113.5, 51.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.55 + 0.45 * sin(TIME * 0.6 + w.x * 0.18 + w.z * 0.11);
	// lumpy leafy silhouette instead of a smooth ball
	VERTEX += NORMAL * (noise(VERTEX * 9.0) - 0.45) * 0.22;
	VERTEX.x += sin(TIME * 1.7 + w.x * 1.3 + w.y) * 0.035 * gust * flutter;
	VERTEX.z += cos(TIME * 1.4 + w.z * 1.1 + w.y) * 0.03 * gust * flutter;
	VERTEX += NORMAL * sin(TIME * 5.0 + w.x * 9.0 + w.z * 7.0 + w.y * 8.0) * 0.012 * gust * flutter;
	wpos = w;
	lpos = VERTEX;
}

void fragment() {
	float n = noise(lpos * 7.5);
	float light = smoothstep(-0.35, 0.7, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + (n - 0.5) * 1.1);
	vec3 col = mix(shade_tint, tint, light);
	col = mix(col, tint * 1.28, step(0.68, noise(lpos * 13.0)) * light);
	float spot = step(1.0 - blossom_amount * 0.32, noise(lpos * 19.0 + vec3(4.0)));
	ALBEDO = mix(col, blossom, spot);
	RIM = 0.25;
	EMISSION = col * 0.05;
}
