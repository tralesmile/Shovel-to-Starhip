class_name Wet
extends RefCounted
## Rain on the ground (pure, tested): how wet the world is, where the puddles lie, what you can
## belly-slide on and how big a splash makes. The ground shader reads a map baked by this same
## code, so every puddle you can see is a puddle you can stomp.

const FILL_SECONDS := 40.0   ## a dry meadow floods fully in this long under rain
const DRY_DAYS := 0.55       ## share of a game day for a soaked world to dry in sunshine
const NIGHT_DRY := 0.4       ## nights dry this much slower
const MORNING_AFTER := 0.85  ## how wet a sunny morning is after a rainy day
const RAIN_MORNING := 0.55   ## already puddly when you wake into rain

## x, z, radius, threshold (the wetness at which the first water shows; low = fills first).
const SPOTS: Array[Vector4] = [
	Vector4(0.4, 9.4, 1.5, 0.10), Vector4(-7.6, 6.7, 1.3, 0.18), Vector4(-10.6, 3.1, 1.1, 0.40),
	Vector4(7.2, 8.5, 1.6, 0.14), Vector4(19.6, -4.2, 1.5, 0.30), Vector4(27.4, -13.1, 1.9, 0.22),
	Vector4(-6.7, -21.2, 1.4, 0.35), Vector4(-7.2, -30.4, 1.8, 0.16), Vector4(14.1, -1.9, 2.2, 0.26),
	Vector4(-11.4, -2.0, 1.5, 0.45), Vector4(-14.2, 11.2, 1.5, 0.30), Vector4(-8.0, 15.2, 1.3, 0.20),
	Vector4(6.8, 17.0, 1.5, 0.12), Vector4(23.0, 15.1, 1.4, 0.34), Vector4(21.2, 5.4, 2.8, 0.20),
	Vector4(-20.0, 15.4, 1.3, 0.40), Vector4(2.6, -13.4, 1.3, 0.50),
]
const MAP_EXTENT := 128.0    ## metres across the baked puddle map, centred on the farm
const MAP_RES := 512
const DRY_VALUE := 1.0       ## map value for ground that never floods

## Belly slides: friction in m/s per second.
const PUDDLE_FRICTION := 2.4
const GRASS_FRICTION := 5.2
const SLIDE_WET := 0.3       ## wetness at which grass turns slippery
const SLIDE_START := 6.0     ## you need a proper run-up
const SLIDE_BOOST := 1.3
const SLIDE_MAX := 11.5
const SLIDE_END := 2.4
const SLIDE_STEER := 1.7     ## radians per second of steering while on your tummy


## One tick of the weather on the ground. `day_len` is the real seconds in a game day.
static func step(wet: float, raining: bool, day_amount: float, delta: float, day_len: float) -> float:
	if raining:
		return minf(1.0, wet + delta / FILL_SECONDS)
	var sun := lerpf(NIGHT_DRY, 1.0, clampf(day_amount, 0.0, 1.0))
	return maxf(0.0, wet - delta * sun / (DRY_DAYS * day_len))


## How wet the ground is on waking, given yesterday's and today's weather.
static func morning(before: float, yesterday_wet: bool, today_wet: bool) -> float:
	if today_wet:
		return maxf(RAIN_MORNING, MORNING_AFTER if yesterday_wet else 0.0)
	return MORNING_AFTER if yesterday_wet else maxf(0.0, before - 0.6)


## The wobbly outline: how far the water reaches at this angle, as a share of the radius.
static func ragged(angle: float, seed_value: float) -> float:
	return 0.84 + 0.11 * sin(angle * 3.0 + seed_value) + 0.05 * sin(angle * 5.0 + seed_value * 2.3)


## The wetness at which this point of a round puddle goes under (DRY_VALUE = never).
static func disc_value(x: float, z: float, cx: float, cz: float, radius: float, threshold: float, seed_value: float) -> float:
	var dx := x - cx
	var dz := z - cz
	if absf(dx) > radius or absf(dz) > radius:
		return DRY_VALUE
	var d := sqrt(dx * dx + dz * dz) / (radius * ragged(atan2(dz, dx), seed_value))
	if d >= 1.0:
		return DRY_VALUE
	# Deep middle first, spreading out as the rain goes on.
	return threshold + (0.97 - threshold) * d * d


static func flood_value(x: float, z: float) -> float:
	var v := DRY_VALUE
	for i in SPOTS.size():
		var s := SPOTS[i]
		v = minf(v, disc_value(x, z, s.x, s.y, s.z, s.w, i * 1.7))
	return v


## 0 dry .. 1 properly deep. `pours` are puddles you made yourself: {x, z, r, fill}.
static func depth(x: float, z: float, wet: float, pours: Array = []) -> float:
	var d := clampf((wet - flood_value(x, z)) * 6.0, 0.0, 1.0)
	for p in pours:
		var v := disc_value(x, z, float(p["x"]), float(p["z"]), float(p["r"]), 0.05, 4.1)
		if v < DRY_VALUE:
			d = maxf(d, clampf((float(p["fill"]) - v) * 6.0, 0.0, 1.0))
	return d


## Slide friction here, or -1 when the ground has no slip in it at all.
static func friction(wet: float, water_depth: float) -> float:
	if water_depth > 0.05:
		return PUDDLE_FRICTION
	return GRASS_FRICTION if wet >= SLIDE_WET else -1.0


static func can_slide(speed: float, ground_friction: float) -> bool:
	return speed >= SLIDE_START and ground_friction > 0.0


static func slide_launch(vel: Vector2) -> Vector2:
	return vel.normalized() * minf(SLIDE_MAX, vel.length() * SLIDE_BOOST)


## One frame on your tummy: friction bleeds speed and you can only lean the line a little.
static func slide_step(vel: Vector2, wish: Vector2, ground_friction: float, delta: float) -> Vector2:
	var speed := maxf(0.0, vel.length() - maxf(ground_friction, GRASS_FRICTION if ground_friction < 0.0 else 0.0) * delta
		- (9.0 * delta if ground_friction < 0.0 else 0.0))
	if speed <= 0.0:
		return Vector2.ZERO
	var dir := vel.normalized()
	if wish.length() > 0.01:
		var turn := clampf(dir.angle_to(wish), -SLIDE_STEER * delta, SLIDE_STEER * delta)
		dir = dir.rotated(turn)
	return dir * speed


## 0..1 splash size from how hard you came down and how fast you were going.
static func splash_power(fall: float, flat_speed: float) -> float:
	return clampf((fall - 2.0) / 7.0 + flat_speed / 40.0, 0.0, 1.0)


## How far the water from a stomp flies.
static func splash_reach(power: float) -> float:
	return 1.4 + 2.6 * clampf(power, 0.0, 1.0)


## Car tyres on standing water keep only part of their grip.
static func tyre_grip(water_depth: float) -> float:
	return 1.0 - 0.5 * clampf(water_depth * 2.0, 0.0, 1.0)


## A rainbow wants a still-damp world, no rain and some sun.
static func rainbow(raining: bool, wet: float, day_amount: float) -> float:
	if raining:
		return 0.0
	return smoothstep(0.08, 0.45, wet) * clampf(day_amount, 0.0, 1.0)


## The puddle map for the shaders: red = wetness at which each texel floods.
static func bake(res: int = MAP_RES) -> Image:
	var img := Image.create(res, res, false, Image.FORMAT_RF)
	img.fill(Color(DRY_VALUE, 0, 0))
	var px := MAP_EXTENT / res
	for i in SPOTS.size():
		var s := SPOTS[i]
		var x0 := maxi(0, floori((s.x - s.z + MAP_EXTENT * 0.5) / px))
		var x1 := mini(res - 1, ceili((s.x + s.z + MAP_EXTENT * 0.5) / px))
		var z0 := maxi(0, floori((s.y - s.z + MAP_EXTENT * 0.5) / px))
		var z1 := mini(res - 1, ceili((s.y + s.z + MAP_EXTENT * 0.5) / px))
		for j in range(z0, z1 + 1):
			for k in range(x0, x1 + 1):
				var x := (k + 0.5) * px - MAP_EXTENT * 0.5
				var z := (j + 0.5) * px - MAP_EXTENT * 0.5
				var v := disc_value(x, z, s.x, s.y, s.z, s.w, i * 1.7)
				if v < img.get_pixel(k, j).r:
					img.set_pixel(k, j, Color(v, 0, 0))
	return img
