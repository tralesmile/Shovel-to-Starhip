shader_type spatial;
// Starlight Lamps: a faint light shaft that is brightest at the lens, fades down the cone and
// glitters with drifting star-dust. Additive, unshaded, no depth write.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.7, 0.88, 1.0);
uniform float strength : hint_range(0.0, 2.0) = 0.55;

uniform float haze : hint_range(0.0, 1.0) = 0.0;   // rain or fog thickens the shaft

varying vec3 obj;
varying vec3 wpos;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }

void vertex() {
	obj = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = clamp(0.5 - obj.y / 18.0, 0.0, 1.0);   // 0 at the lens, 1 at the far end
	float fade = pow(1.0 - along, 1.6);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);   // soft rim, no hard cone edge
	vec3 q = vec3(obj.x * 4.0, obj.y * 2.0 + TIME * 1.2, obj.z * 4.0);
	vec3 cell = floor(q);
	float mote = smoothstep(0.4, 0.15, length(fract(q) - 0.5));   // round specks, not square tiles
	float dust = step(0.9, hash(cell)) * mote * (0.5 + 0.5 * sin(TIME * 5.0 + hash(cell + 3.0) * 20.0));
	// In thick air the beam turns solid: rolling mist banks, and raindrops flash as they fall through it.
	float mist = 0.75 + 0.25 * sin(wpos.x * 1.7 + TIME * 1.3) * sin(wpos.z * 1.3 - TIME * 0.9 + wpos.y * 2.0);
	vec3 r = vec3(wpos.x * 8.0, (wpos.y + TIME * 14.0) * 1.6, wpos.z * 8.0);
	float thin = smoothstep(0.45, 0.15, length(fract(r).xz - 0.5));
	float streak = step(0.9, hash(floor(r))) * thin * haze;
	float body = fade * edge * strength * mix(1.0, 2.2 * mist, haze);
	ALBEDO = tint * (body + (dust + streak * 1.6) * fade * 1.4);
	ALPHA = 1.0;
}
