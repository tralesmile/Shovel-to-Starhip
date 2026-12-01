shader_type sky;
// Day / sunset / night sky with a sun, a moon and twinkling stars.

uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float day = 1.0;
uniform float sunset = 0.0;
uniform float night = 0.0;
uniform float flash = 0.0;       // lightning: 0..1 whole-sky flash
uniform float space = 0.0;      // 0 on the ground .. 1 above the air (and on the Moon)
uniform float rainbow = 0.0;    // after the rain: 0 none .. 1 bright arc
uniform float overcast = 0.0;   // rain: 0 clear .. 1 grey storm

uniform vec3 day_top : source_color = vec3(0.30, 0.55, 0.92);
uniform vec3 day_horizon : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 sunset_top : source_color = vec3(0.36, 0.34, 0.62);
uniform vec3 sunset_horizon : source_color = vec3(1.0, 0.55, 0.38);
uniform vec3 night_top : source_color = vec3(0.02, 0.03, 0.10);
uniform vec3 night_horizon : source_color = vec3(0.08, 0.10, 0.22);
uniform vec3 ground : source_color = vec3(0.22, 0.32, 0.22);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = EYEDIR;
	float w = max(day + sunset + night, 0.001);
	vec3 top = (day_top * day + sunset_top * sunset + night_top * night) / w;
	vec3 hor = (day_horizon * day + sunset_horizon * sunset + night_horizon * night) / w;
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(hor, top, pow(h, 0.55));
	vec3 grey = vec3(dot(col, vec3(0.33))) * vec3(0.78, 0.82, 0.9);
	col = mix(col, grey, overcast * 0.85);
	col += vec3(0.75, 0.82, 1.0) * flash * (0.7 + 1.1 * pow(h, 0.5));
	float sd = dot(d, normalize(sun_dir));
	// Warm glow around the sun at sunrise/sunset.
	col += vec3(1.0, 0.45, 0.2) * pow(max(sd, 0.0), 6.0) * sunset * 0.7;
	// Sun disc + halo.
	float sun = smoothstep(0.9990, 0.9994, sd) * (1.0 - overcast);
	col = mix(col, vec3(1.0, 0.95, 0.8), sun * (1.0 - night));
	col += vec3(1.0, 0.9, 0.7) * pow(max(sd, 0.0), 120.0) * 0.4 * (1.0 - night);
	// A rainbow opposite the sun (the arc's centre is kept low enough that it always shows).
	if (rainbow > 0.001) {
		vec3 sn = normalize(sun_dir);
		vec3 axis = normalize(vec3(-sn.x, clamp(-sn.y, -0.3, -0.12), -sn.z));
		float ang = degrees(acos(clamp(dot(d, axis), -1.0, 1.0)));
		for (int k = 0; k < 2; k++) {
			// k = 1 is the faint outer bow with its colours the other way round.
			float x = k == 0 ? (ang - 38.5) / 5.0 : (53.5 - ang) / 5.0;
			if (x > -0.15 && x < 1.15) {
				float hue = 0.76 * (1.0 - clamp(x, 0.0, 1.0));
				vec3 band_col = clamp(abs(fract(hue + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
				float band = smoothstep(-0.15, 0.2, x) * (1.0 - smoothstep(0.8, 1.15, x));
				col = mix(col, band_col * 0.85 + 0.2, band * rainbow * smoothstep(-0.01, 0.1, d.y) * (k == 0 ? 0.55 : 0.18));
			}
		}
	}
	// Moon opposite the sun.
	float md = dot(d, -normalize(sun_dir));
	float moon = smoothstep(0.9988, 0.9992, md);
	col = mix(col, vec3(0.92, 0.94, 1.0), moon * night);
	col += vec3(0.6, 0.7, 1.0) * pow(max(md, 0.0), 200.0) * 0.3 * night;
	// Stars.
	vec3 cell = floor(d * 220.0);
	float s = hash(cell);
	float star = step(0.9965, s) * (0.6 + 0.4 * sin(TIME * 2.0 + s * 100.0));
	col += vec3(star) * night * smoothstep(0.02, 0.2, d.y);
	// Below the horizon fade to a dark ground colour (hidden by terrain anyway).
	col = mix(col, ground * (0.3 + 0.7 * (1.0 - night)), smoothstep(0.0, -0.08, d.y));
	// Above the air: black sky, a dense star field and a faint river of light.
	if (space > 0.0) {
		vec3 deep = vec3(0.004, 0.005, 0.018);
		float river = pow(max(1.0 - abs(dot(d, normalize(vec3(0.35, 0.75, 0.55)))), 0.0), 9.0);
		deep += vec3(0.05, 0.035, 0.09) * river * (0.6 + 0.8 * hash(floor(d * 60.0)));
		vec3 c2 = floor(d * 300.0);
		float s2 = hash(c2 + 3.0);
		float pin = step(0.9955 - river * 0.006, s2) * (0.35 + 0.65 * fract(s2 * 91.7));
		deep += pin * mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.9, 0.7), fract(s2 * 37.3)) * (0.8 + 0.2 * sin(TIME * 2.5 + s2 * 300.0));
		col = mix(col, deep, space);
	}
	COLOR = col;
}
