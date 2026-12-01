// Puddles and rain rings, shared by the terrain and the road overlay.
// The map (baked by wet.gd) holds the wetness at which each point floods.
uniform sampler2D puddle_map : filter_linear, repeat_disable, hint_default_white;
uniform float puddle_extent = 128.0;
uniform float wetness = 0.0;      // 0 dry .. 1 soaked
uniform float raining = 0.0;      // rain falling right now (drives the rings)
uniform vec4 pours[4];            // puddles you poured: x, z, radius, fill
uniform vec3 sky_mirror = vec3(0.6, 0.72, 0.9);
uniform vec3 sun_mirror = vec3(0.0, 1.0, 0.0);
uniform float sun_glint = 1.0;

float pud_hash(vec2 p) {
	return fract(sin(dot(p, vec2(269.5, 183.3))) * 43758.5453);
}

// How far above its flood point this spot is: > 0 means under water.
float flood_margin(vec2 p) {
	float m = -1.0;
	vec2 uv = p / puddle_extent + 0.5;
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
		float v = texture(puddle_map, uv).r;
		if (v < 0.995) {
			m = wetness - v;
		}
	}
	for (int i = 0; i < 4; i++) {
		if (pours[i].w > 0.0) {
			vec2 d = p - pours[i].xy;
			float a = atan(d.y, d.x);
			float r = pours[i].z * (0.84 + 0.11 * sin(a * 3.0 + 4.1) + 0.05 * sin(a * 5.0 + 9.43));
			float q = length(d) / r;
			if (q < 1.0) {
				m = max(m, pours[i].w - (0.05 + 0.92 * q * q));
			}
		}
	}
	return m;
}

// Expanding raindrop rings: x = brightness, yz = surface tilt.
vec3 rain_rings(vec2 p, float t) {
	vec3 sum = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * (layer == 0 ? 1.9 : 2.7) + float(layer) * vec2(0.37, 0.61);
		vec2 base = floor(q);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = base + vec2(float(i), float(j));
				float h = pud_hash(c + float(layer) * 17.0);
				float life = fract(t * (0.9 + 0.5 * h) + h * 7.0);
				vec2 at = c + 0.2 + 0.6 * vec2(pud_hash(c + 3.1), pud_hash(c + 8.7));
				vec2 d = q - at;
				float dist = length(d);
				float ring = (1.0 - smoothstep(0.0, 0.07, abs(dist - life * 0.85))) * (1.0 - life) * (1.0 - life);
				sum.x += ring;
				sum.yz += d / max(dist, 0.001) * ring;
			}
		}
	}
	return sum;
}

// The mirror colour of standing water seen from `view` (world space, pointing at the eye).
vec3 water_mirror(vec2 p, vec3 view, float t, out float fresnel) {
	vec2 tilt = vec2(sin(p.x * 3.1 + t * 1.3) + sin(p.y * 4.3 - t * 1.1), sin(p.y * 2.7 + t * 1.5) + sin(p.x * 3.7 - t)) * 0.008;
	float glow = 0.0;
	if (raining > 0.02) {
		vec3 r = rain_rings(p, t);
		glow = r.x * raining;
		tilt += r.yz * 0.22 * raining;
	}
	vec3 n = normalize(vec3(tilt.x, 1.0, tilt.y));
	fresnel = 0.28 + 0.72 * pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 refl = reflect(-view, n);
	// A fake sky in the water: brighter near the horizon, with slow cloud blotches.
	vec2 cloud_at = refl.xz / max(refl.y, 0.25) * 1.4 + p * 0.06 + vec2(t * 0.02, 0.0);
	float cloud = smoothstep(0.2, 1.0, sin(cloud_at.x * 2.1) * sin(cloud_at.y * 1.7) + sin(cloud_at.x * 4.7 + cloud_at.y * 3.9) * 0.35);
	// Deeper blue where the water looks straight up, pale near the horizon.
	vec3 sky = mix(sky_mirror * 1.2, sky_mirror * vec3(0.55, 0.74, 1.0), clamp(refl.y * 1.3, 0.0, 1.0));
	sky = mix(sky, sky_mirror * 1.45, cloud * 0.45);
	float glint = pow(max(dot(refl, normalize(sun_mirror)), 0.0), 240.0) * sun_glint;
	return sky + vec3(1.0, 0.93, 0.75) * glint * 1.6 + vec3(0.8, 0.9, 1.0) * glow * 0.45;
}
