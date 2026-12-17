shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, blend_mix;
// Toon fire: a camera-facing tongue (turns round Y only) eaten away by rising noise, painted in
// three hard bands (red rim, orange body, butter-yellow heart). `lean` bends the tips (world x, z).

uniform float strength = 1.0;       // 0 = out, 1 = roaring
uniform vec2 lean = vec2(0.0);      // tip offset as a fraction of height
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - origin;
	vec3 right = normalize(vec3(to_cam.z, 0.0, -to_cam.x) + vec3(0.0001, 0.0, 0.0));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float up = 1.0 - UV.y;
	float sway = sin(TIME * 7.0 + seed * 5.0 - up * 4.0) * 0.07 * up;
	vec3 wp = origin + right * (VERTEX.x * sx + sway * sy) + vec3(0.0, VERTEX.y * sy, 0.0);
	wp += vec3(lean.x, 0.0, lean.y) * up * up * sy;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;            // 0 at the logs
	float x = (UV.x - 0.5) * 2.0;
	float n = vnoise(vec2(x * 2.2 + seed * 7.0, y * 3.5 - TIME * 3.4)) * 0.65
			+ vnoise(vec2(x * 5.0 - seed * 3.0, y * 7.0 - TIME * 6.0)) * 0.35;
	// teardrop: round foot, pointed tip
	float width = sqrt(clamp(y * 5.0, 0.0, 1.0)) * (1.0 - y * 0.8) * 0.85;
	float d = width - abs(x + (n - 0.5) * 0.7 * y) - max(y - 0.25, 0.0) * (n - 0.25) * 1.5;
	if (d < 0.02 || strength <= 0.01) {
		discard;
	}
	vec3 col = vec3(0.85, 0.17, 0.03);
	if (d > 0.14 + y * 0.12) {
		col = vec3(1.0, 0.5, 0.04);
	}
	if (d > 0.34 + y * 0.35) {
		col = vec3(1.0, 0.88, 0.35);
	}
	ALBEDO = col * 1.25;
	ALPHA = smoothstep(0.02, 0.07, d) * (1.0 - smoothstep(0.75, 1.0, y));
}
