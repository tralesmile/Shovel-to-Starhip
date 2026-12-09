// Wind sway: tops of trees and grass move, bases stay put.
// Gusts are travelling fronts that roll across the meadow in the day's wind direction (global wind_dir).
uniform float wind = 0.0;
global uniform vec2 wind_dir;

vec3 apply_wind(vec3 v, mat4 model, float time) {
	if (wind <= 0.0) {
		return v;
	}
	vec3 origin = model[3].xyz;
	float h = max(v.y, 0.0);
	vec2 wd = length(wind_dir) > 0.01 ? normalize(wind_dir) : vec2(0.92, 0.39);
	float along = dot(origin.xz, wd);
	float phase = time * 1.6 + origin.x * 0.35 + origin.z * 0.27;
	// A gust front 90 m wide drifting downwind; trees lean hard as it passes, then settle.
	float front = sin(along * 0.07 - time * 0.55);
	float gust = 0.55 + 0.45 * smoothstep(-0.2, 0.9, front);
	float lean = gust * gust;
	vec2 push = wd * (0.55 + 0.9 * lean) + vec2(sin(phase), cos(phase * 0.8)) * 0.35 * gust;
	v.x += push.x * wind * h * h;
	v.z += push.y * wind * h * h;
	// Leaf flutter: fast small ripple that grows toward the top.
	float flutter = sin(time * 7.0 + v.x * 3.1 + v.z * 2.7 + origin.x) * wind * 0.12 * h * lean;
	v.x += flutter;
	v.y += flutter * 0.5;
	return v;
}
