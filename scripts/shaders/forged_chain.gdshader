shader_type spatial;
// Run 96: hand-forged chain links. Dark blued iron with hammer-dimpled faces, rust blooming in the
// crevices, and the inside of each link (where it rubs on its neighbours) polished bright. While
// the chain is pulling, a glint runs along it from the hitch to the load.

uniform vec3 iron : source_color = vec3(0.22, 0.23, 0.26);
uniform vec3 worn : source_color = vec3(0.78, 0.8, 0.84);
uniform vec3 rust : source_color = vec3(0.48, 0.22, 0.09);
uniform float taut : hint_range(0.0, 1.0) = 0.0;
uniform float rustiness : hint_range(0.0, 1.0) = 0.45;

varying vec3 world;
varying float link_t;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	// Pattern sits on the link itself (offset per link) so the rust does not swim as it moves.
	world = VERTEX + vec3(float(INSTANCE_ID) * 1.73, float(INSTANCE_ID) * 0.61, 0.0);
	// Each link is one MultiMesh instance; INSTANCE_ID runs from the hitch to the load.
	link_t = float(INSTANCE_ID) / 22.0;
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float upward = clamp(wn.y, 0.0, 1.0);
	float dimple = noise(world * 38.0);
	float bloom = noise(world * 9.0 + vec3(3.1, 0.0, 1.7));
	float rusty = smoothstep(0.55 - rustiness * 0.35, 0.85, bloom) * (1.0 - upward * 0.6);
	// The middle of each link's bar is where it rubs on its neighbours: polished bright.
	float rub = smoothstep(0.35, 0.95, 1.0 - abs(UV.y - 0.5) * 2.0) * 0.55;
	vec3 col = mix(iron, worn, rub * (1.0 - rusty));
	col = mix(col, rust * (0.8 + 0.4 * dimple), rusty * 0.85);
	col *= 0.85 + 0.3 * dimple;
	// A glint runs down a pulling chain.
	float run = fract(TIME * 1.6 - link_t);
	float glint = taut * smoothstep(0.92, 1.0, run) * (1.0 - rusty);
	ALBEDO = col;
	METALLIC = mix(0.85, 0.1, rusty);
	ROUGHNESS = mix(0.32, 0.9, rusty) - rub * 0.12;
	EMISSION = vec3(1.0, 0.92, 0.75) * glint * 0.9;
	SPECULAR = 0.6;
}
