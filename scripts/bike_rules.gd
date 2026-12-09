class_name BikeRules
extends RefCounted
## Pure rules for Gran's Bone-Shaker, the pedal bicycle: pedalling, coasting, hills, leaning,
## bunny hops, wheelies, launches off ramps, and the two-bone reach used to put feet on pedals.

const CRUISE_TOP := 9.0        ## seated pedalling runs out of puff here (m/s)
const SPRINT_TOP := 13.0       ## standing on the pedals
const MAX_SPEED := 19.0        ## downhill with your eyes shut
const PEDAL := 4.2
const PEDAL_STAND := 6.4
const BRAKE := 10.0
const BACK_SPEED := 1.6        ## paddling it backwards with your feet
const GRAVITY := 9.8
const SLOPE_FEEL := 0.85       ## how much of a hill you get
const HOP_MIN := 3.0
const HOP_MAX := 4.7
const HOP_CHARGE := 0.45       ## seconds of crouching on the saddle for a full hop
const WING_FALL := -1.9        ## cardboard wings: sink no faster than this
const WHEELIE_MIN_SPEED := 2.0
const WHEELIE_BALANCE := 0.7   ## radians of nose-up the bike likes to sit at
const WHEELIE_TIP := 1.28      ## past this you meet the ground backside first
const CRASH_SPEED := 8.0
const LAUNCH_MIN := 0.9        ## climb rate (m/s) that throws you off the lip of a ramp


## Rolling resistance (m/s^2) for the ground underneath. wet is 0..1.
static func drag(speed: float, on_road: bool, wet: float) -> float:
	var v := absf(speed)
	return 0.25 + 0.009 * v * v + (0.0 if on_road else 0.3 + 0.5 * clampf(wet, 0.0, 1.0))


## One step of straight-line speed. grade is rise over run in the direction you face.
static func step_speed(speed: float, pedal: float, brake: float, standing: bool, grade: float,
		on_road: bool, wet: float, load_mult: float, delta: float) -> float:
	var v := speed
	var hill := -GRAVITY * SLOPE_FEEL * grade / sqrt(1.0 + grade * grade)
	if pedal > 0.0:
		var top := (SPRINT_TOP if standing else CRUISE_TOP) * clampf(load_mult, 0.5, 1.0)
		if v < top:
			var push := (PEDAL_STAND if standing else PEDAL) * pedal * clampf(1.0 - v / top * 0.55, 0.0, 1.5)
			v += push * clampf(load_mult, 0.5, 1.0) * delta
	v += hill * delta
	var d := drag(v, on_road, wet)
	if brake > 0.0:
		if v > 0.05:
			v = maxf(0.0, v - (BRAKE * brake + d) * delta)
		else:
			v = move_toward(v, -BACK_SPEED * brake, 4.0 * delta)
	else:
		v = move_toward(v, 0.0, d * delta)
	return clampf(v, -BACK_SPEED * 2.0, MAX_SPEED)


## Heading change per second. A bike cannot spin on the spot, and takes wide arcs when quick.
static func turn_rate(steer: float, speed: float) -> float:
	var v := absf(speed)
	var r := minf(2.6, v * 1.1 + 0.35) / (1.0 + v * 0.085)
	return -steer * r * (-1.0 if speed < 0.0 else 1.0)


## How far the whole bike leans into the corner (radians, positive = to the rider's left side up).
static func lean(rate: float, speed: float) -> float:
	return clampf(-atan(speed * rate / GRAVITY), -0.6, 0.6)


## Slope under the wheels from two ground samples.
static func grade(ahead_y: float, behind_y: float, span: float) -> float:
	return clampf((ahead_y - behind_y) / maxf(span, 0.01), -0.8, 0.8)


static func hop_speed(charge: float) -> float:
	return lerpf(HOP_MIN, HOP_MAX, clampf(charge / HOP_CHARGE, 0.0, 1.0))


## Leaving the lip of a ramp or the crest of a hill: how fast you are thrown upward.
static func launch_speed(climb: float) -> float:
	return minf(7.5, climb * 1.65) if climb >= LAUNCH_MIN else 0.0


## One step of the wheelie balance. s = {angle, vel, t}. holding = pulling the bars,
## lean_in = -1 (lean forward / brake) .. 1 (pedal hard, nose higher).
## Returns "down" (front wheel landed), "up" (balancing) or "over" (you tipped off the back).
static func wheelie_step(s: Dictionary, holding: bool, lean_in: float, delta: float) -> String:
	var a: float = s["angle"]
	var av: float = s["vel"]
	if holding:
		s["t"] = float(s["t"]) + delta
		var t: float = s["t"]
		var wobble := sin(t * 2.9) * 2.0 * clampf(t / 3.0, 0.15, 1.0)   # gets twitchier the longer you hold it
		var push := lean_in * (8.2 if lean_in > 0.0 else 7.0)
		av += ((WHEELIE_BALANCE - a) * 14.0 - av * 5.0 + push + wobble) * delta
	else:
		s["t"] = 0.0
		av -= 14.0 * delta
	a += av * delta
	if a <= 0.0:
		s["angle"] = 0.0
		s["vel"] = 0.0
		return "up" if holding else "down"
	s["angle"] = a
	s["vel"] = av
	return "over" if a >= WHEELIE_TIP else "up"


static func new_wheelie() -> Dictionary:
	return {"angle": 0.0, "vel": 0.0, "t": 0.0}


## Showing off gets your breath back (airtime in seconds, or wheelie metres).
static func daring_breath(air_s: float, wheelie_m: float) -> float:
	return (air_s * 22.0 if air_s > 0.35 else 0.0) + wheelie_m * 1.6


## The bottle dynamo: brighter the faster the tyre spins it.
static func dynamo(speed: float) -> float:
	return clampf(absf(speed) / 6.0, 0.0, 1.0)


## 0 = every spoke sharp, 1 = a shimmering disc.
static func spoke_blur(speed: float) -> float:
	return smoothstep(1.5, 8.0, absf(speed))


## Seconds between clacks of the playing card in the spokes (0 = silent).
static func clack_interval(speed: float) -> float:
	var v := absf(speed)
	return 0.0 if v < 0.8 else maxf(0.055, 0.45 / v)


## Where the middle joint of a two-bone limb goes so its end reaches `target`.
## `pole` says which way the knee or elbow should point.
static func bend_joint(root: Vector3, target: Vector3, upper: float, lower: float, pole: Vector3) -> Vector3:
	var to := target - root
	var d := clampf(to.length(), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var dir := to.normalized() if to.length() > 0.0001 else Vector3.DOWN
	var side := pole - dir * pole.dot(dir)
	side = side.normalized() if side.length() > 0.0001 else dir.cross(Vector3.RIGHT).normalized()
	var cos_a := clampf((upper * upper + d * d - lower * lower) / (2.0 * upper * d), -1.0, 1.0)
	return root + dir * upper * cos_a + side * upper * sqrt(1.0 - cos_a * cos_a)
