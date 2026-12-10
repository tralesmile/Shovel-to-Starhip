shader_type spatial;
// Run 94: a garden robin's plumage, painted by position on a plain sphere (no textures).
// `part` 0 = body, 1 = head. In object space the bird faces +Z and up is +Y.
// Olive-brown back and crown, a round orange-red breast and face, a pale grey edge between
// them, white belly underneath; fine feather scallops break up the flat colour, and a soft
// rim light makes the bird look fluffy (puffed out in the cold, as robins do).
// The vertex stage "breathes": the breast swells a little, faster when she is alarmed.
render_mode diffuse_lambert;

uniform float part = 0.0;
uniform float puff = 0.0;          // 0 = sleek, 1 = puffed up (cold, rain or singing)
uniform float alarm = 0.0;         // quick breathing when startled
uniform vec3 back_col : source_color = vec3(0.42, 0.33, 0.2);
uniform vec3 breast_col : source_color = vec3(0.92, 0.42, 0.16);
uniform vec3 belly_col : source_color = vec3(0.93, 0.9, 0.84);
uniform vec3 edge_col : source_color = vec3(0.62, 0.64, 0.66);

varying vec3 v_obj;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	v_obj = normalize(VERTEX);
	float breath = sin(TIME * mix(3.0, 11.0, alarm)) * 0.5 + 0.5;
	float front = smoothstep(0.0, 0.8, v_obj.z);
	VERTEX *= 1.0 + (0.04 * breath * front + 0.08 * puff) * (1.0 - part * 0.5);
}

void fragment() {
	vec3 n = v_obj;
	// Breast: the front, from the throat down to the middle (body), or the face (head).
	float breast;
	float belly = 0.0;
	if (part < 0.5) {
		breast = smoothstep(0.05, 0.4, n.z) * smoothstep(-0.55, -0.1, n.y);
		belly = smoothstep(-0.25, -0.75, n.y) * smoothstep(-0.4, 0.2, n.z);
	} else {
		breast = smoothstep(0.25, 0.6, n.z) * smoothstep(0.45, 0.05, n.y);
	}
	vec3 col = back_col;
	// a thin grey-blue fringe where the orange meets the brown
	float edge = breast * (1.0 - smoothstep(0.55, 0.9, breast)) * step(part, 0.5);
	col = mix(col, edge_col, edge * 0.7);
	col = mix(col, breast_col, smoothstep(0.5, 0.85, breast));
	col = mix(col, belly_col, belly);
	// feather scallops: small rows of overlapping arcs
	vec2 uv = vec2(atan(n.x, n.z) * 5.0, n.y * 9.0);
	vec2 cell = floor(uv);
	vec2 f = fract(uv + vec2(0.5 * mod(cell.y, 2.0), 0.0)) - 0.5;
	float scallop = smoothstep(0.42, 0.5, length(f * vec2(1.0, 1.6)));
	col *= 1.0 - 0.12 * scallop - 0.06 * hash(cell);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	// fluffy rim: feathers catch light at the silhouette
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = col * rim * (0.35 + 0.3 * puff);
}
