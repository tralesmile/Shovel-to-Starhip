shader_type sky;
// Day / sunset / night sky with a sun, a cratered moon with phases, a Milky Way and shooting stars.

uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float day = 1.0;
uniform float sunset = 0.0;
uniform float night = 0.0;
uniform float flash = 0.0;       // lightning: 0..1 whole-sky flash
uniform float space = 0.0;      // 0 on the ground .. 1 above the air (and on the Moon)
uniform float rainbow = 0.0;    // after the rain: 0 none .. 1 bright arc
uniform float overcast = 0.0;   // rain: 0 clear .. 1 grey storm

uniform float moon_phase = 0.0;  // 0 full .. 0.5 new .. 1 full again
uniform vec3 meteor_from = vec3(1.0, 1.0, 0.0);
uniform vec3 meteor_to = vec3(0.0, 1.0, 1.0);
uniform vec3 con_a[16];
uniform vec3 con_b[16];
uniform int con_n = 0;
uniform float con_glow = 0.0;    // spyglass: 0 hidden .. 1 constellation lines drawn
uniform float meteor_p = -1.0;   // shooting star: 0..1 along its path, < 0 none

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

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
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
	// Moon opposite the sun: a shaded ball with dark seas, craters and a phase.
	vec3 m = -normalize(sun_dir);
	float md = dot(d, m);
	float phi = moon_phase * 6.28318;
	float shine = 0.25 + 0.75 * (0.5 + 0.5 * cos(phi));
	col += vec3(0.6, 0.7, 1.0) * pow(max(md, 0.0), 200.0) * 0.35 * night * shine * (1.0 - overcast);
	vec3 mu = normalize(cross(m, vec3(0.0, 0.0, 1.0)));
	vec3 mv = cross(mu, m);
	vec2 l = vec2(dot(d, mu), dot(d, mv)) / 0.052;
	float r2 = dot(l, l);
	float disc = 0.0;
	if (md > 0.0 && r2 < 1.0) {
		disc = (1.0 - smoothstep(0.9, 1.0, r2)) * night * (1.0 - overcast);
		vec3 n = vec3(l, sqrt(1.0 - r2));
		float lit = smoothstep(-0.08, 0.18, dot(n, vec3(sin(phi), 0.0, cos(phi))));
		float seas = smoothstep(0.35, 0.75, noise3(n * 2.3 + 4.0));
		vec3 surf = mix(vec3(0.95, 0.95, 0.99), vec3(0.62, 0.65, 0.76), seas);
		for (int k = 0; k < 6; k++) {
			vec3 c = normalize(vec3(hash(vec3(float(k), 1.0, 2.0)) - 0.5, hash(vec3(float(k), 3.0, 4.0)) - 0.5, 0.35));
			float cr = 0.09 + 0.11 * hash(vec3(float(k), 5.0, 6.0));
			float q = length(n - c) / cr;
			surf *= 1.0 - 0.18 * (1.0 - smoothstep(0.55, 0.85, q));
			surf += vec3(0.14) * smoothstep(0.75, 0.95, q) * (1.0 - smoothstep(0.95, 1.2, q));
		}
		surf *= 0.85 + 0.15 * n.z;
		col = mix(col, mix(col + vec3(0.02, 0.025, 0.04), surf, lit), disc);
	}
	// The Milky Way: a soft dusty river across the night.
	float up = smoothstep(0.0, 0.25, d.y) * night * (1.0 - overcast);
	float band = pow(max(1.0 - abs(dot(d, normalize(vec3(0.55, 0.35, -0.75)))), 0.0), 7.0);
	if (up > 0.001) {
		float dust = noise3(d * 9.0) * 0.65 + noise3(d * 27.0) * 0.35;
		col += vec3(0.10, 0.09, 0.17) * band * smoothstep(0.25, 0.85, dust) * up;
	}
	// A shooting star: bright head, tail thinning away behind it.
	if (meteor_p >= 0.0 && night > 0.0) {
		vec3 head = normalize(mix(meteor_from, meteor_to, meteor_p));
		vec3 tail = normalize(mix(meteor_from, meteor_to, max(meteor_p - 0.35, 0.0)));
		vec3 seg = head - tail;
		float t = clamp(dot(d - tail, seg) / max(dot(seg, seg), 0.00001), 0.0, 1.0);
		float dist = length(d - tail - seg * t);
		float streak = (1.0 - smoothstep(0.0, 0.0008 + 0.0028 * t, dist)) * t * t;
		float glow = pow(max(dot(d, head), 0.0), 9000.0);
		col += (vec3(0.8, 0.88, 1.0) * streak * 1.6 + vec3(1.0, 0.95, 0.8) * glow) * sin(3.14159 * meteor_p) * night * (1.0 - overcast);
	}
	// Gran's constellations: soft chalk lines with bright end stars, only while she is looking.
	if (con_glow > 0.001) {
		float lines = 0.0;
		float dots = 0.0;
		for (int i = 0; i < 16; i++) {
			if (i >= con_n) { break; }
			vec3 a = normalize(con_a[i]);
			vec3 b = normalize(con_b[i]);
			vec3 sg = b - a;
			float t = clamp(dot(d - a, sg) / max(dot(sg, sg), 0.00001), 0.0, 1.0);
			float dist = length(d - a - sg * t);
			lines = max(lines, 1.0 - smoothstep(0.0015, 0.005, dist));
			dots = max(dots, max(1.0 - smoothstep(0.004, 0.011, length(d - a)), 1.0 - smoothstep(0.004, 0.011, length(d - b))));
		}
		float pulse = 0.8 + 0.2 * sin(TIME * 2.5);
		col += (vec3(0.55, 0.75, 1.0) * lines * 0.55 + vec3(1.0, 0.95, 0.8) * dots) * con_glow * pulse * smoothstep(0.0, 0.15, d.y) * night * (1.0 - overcast);
	}
	// Stars.
	vec3 cell = floor(d * 220.0);
	float s = hash(cell);
	float star = step(0.9965 - band * 0.006, s) * (0.6 + 0.4 * sin(TIME * 2.0 + s * 100.0));
	col += vec3(star) * night * smoothstep(0.02, 0.2, d.y) * (1.0 - disc) * (1.0 - overcast);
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
