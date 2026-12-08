shader_type spatial;
render_mode cull_disabled;
// A fresh axe wound: pale sapwood with growth lines, a darker heart where the blade bit deepest,
// and a wet sheen of sap that catches the light.

uniform vec3 sapwood : source_color = vec3(0.98, 0.82, 0.52);
uniform vec3 heartwood : source_color = vec3(0.62, 0.34, 0.14);
uniform float depth : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	// UV.y: 0 at the lips of the cut, 1 deep in the crease. UV.x runs round the trunk.
	float rings = smoothstep(0.55, 1.0, sin(UV.y * 19.0 + sin(UV.x * 23.0) * 1.2) * 0.5 + 0.5);
	float splinter = step(0.7, fract(sin(floor(UV.x * 46.0) * 12.9898) * 43758.5453)) * (1.0 - UV.y);
	vec3 c = mix(sapwood, heartwood, smoothstep(0.35, 1.0, UV.y) * (0.45 + 0.55 * depth));
	c = mix(c, heartwood, rings * 0.35);
	c = mix(c, sapwood * 1.12, splinter);
	// UV2.x: 0 on the flat chopping floor of the notch, 1 on the sloped roof, which sits in shadow.
	c *= mix(1.12, 0.82, UV2.x);
	// The black line where the blade stopped, and a bark lip round the mouth.
	c = mix(c, vec3(0.16, 0.07, 0.02), smoothstep(0.82, 0.98, UV.y));
	c = mix(c, vec3(0.22, 0.08, 0.05), 1.0 - smoothstep(0.03, 0.1, UV.y));
	ALBEDO = c;
	ROUGHNESS = mix(0.75, 0.2, smoothstep(0.7, 1.0, UV.y) * depth);
	// A glint of wet sap creeping round the crease.
	float glint = (1.0 - smoothstep(0.0, 0.05, abs(fract(UV.x - TIME * 0.18) - 0.5))) * smoothstep(0.6, 0.8, UV.y);
	EMISSION = c * 0.42 + vec3(1.0, 0.75, 0.3) * glint * depth * 0.5;
}
