shader_type spatial;
// Gran's wish lantern: thin paper lit from the flame below, creased and sagging until the hot air fills it.
render_mode cull_disabled, unshaded;

uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float slack : hint_range(0.0, 1.0) = 1.0;
uniform vec3 paper : source_color = vec3(0.93, 0.87, 0.74);
uniform vec3 flame_col : source_color = vec3(1.0, 0.55, 0.16);

varying vec3 obj;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	obj = VERTEX;
	float up = clamp(VERTEX.y / 0.62 + 0.5, 0.0, 1.0);
	float a = atan(VERTEX.z, VERTEX.x);
	// limp paper: the crown droops and folds in, the hoop at the bottom keeps its shape
	float fold = 0.5 + 0.5 * sin(a * 5.0 + up * 7.0);
	VERTEX.xz *= 1.0 - slack * up * (0.25 + 0.35 * fold);
	VERTEX.y -= slack * up * up * 0.3;
	VERTEX.xz *= 1.0 + 0.012 * sin(TIME * 9.0 + a * 3.0 + up * 12.0) * glow;
}

void fragment() {
	float up = clamp(obj.y / 0.62 + 0.5, 0.0, 1.0);
	float a = atan(obj.z, obj.x);
	float fibre = noise(vec2(a * 22.0, obj.y * 14.0)) * 0.6 + noise(vec2(a * 6.0, obj.y * 55.0)) * 0.4;
	float rib = smoothstep(0.93, 1.0, abs(cos(a * 4.0)));
	float flick = 0.92 + 0.05 * sin(TIME * 13.0) + 0.03 * sin(TIME * 31.0 + 1.7);
	float heat = glow * flick;
	vec3 cold = paper * (0.42 + 0.16 * up);
	vec3 lit = mix(vec3(1.0, 0.86, 0.5), flame_col, smoothstep(0.0, 0.95, up));
	vec3 col = mix(cold, lit * (1.25 - 0.35 * up), heat);
	col *= 0.86 + 0.24 * fibre;
	col *= 1.0 - 0.28 * rib;
	// a little red painted star on two faces
	vec2 q = vec2((fract(a / 3.14159265) - 0.5) * 0.9, obj.y - 0.04);
	float th = atan(q.y, q.x);
	float star = smoothstep(0.012, 0.0, length(q) - 0.085 * (0.7 + 0.3 * cos(5.0 * th - 1.5708)));
	col = mix(col, col * vec3(0.85, 0.3, 0.22), star * 0.85);
	ALBEDO = col;
}
