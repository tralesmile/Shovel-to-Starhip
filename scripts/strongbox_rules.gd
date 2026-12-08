class_name StrongboxRules
extends RefCounted
## Pure maths for the Mayor's Strongbox: dragging it on a chain, denting it open, and
## cracking its dial by ear. No scene state, so every rule here is unit tested.

const ROPE := 3.4               ## slack length from the car's hitch to the box
const FRICTION := 7.0           ## how hard a very heavy box resists sliding (m/s2)
const PULL := 4.0               ## how fast a stretched chain takes up the stretch
const SNAP_AT := 5.5            ## this much stretch and the hook flies off
const DENT_MAX := 100.0
const SCRAPE_FREE := 3.0        ## slower than this, dragging does no harm
const SCRAPE_RATE := 1.0       ## dents per second per m/s above that
const KNOCK_FREE := 2.5
const KNOCK_RATE := 3.2
const JERK_FREE := 4.0
const JERK_RATE := 1.3
const BLOW_CAP := 13.0          ## no single blow does more than this, so a drag lasts long enough to be chased
const BLOW_GAP := 0.6           ## seconds before the next blow can count

const DIAL_SPEED := 0.3         ## turns per second
const DIAL_WINDOW := 0.06       ## how close (in turns) a press must be
const WARM_RANGE := 0.25
const NUMBERS := 3
const MAX_FUMBLES := 3
const TICKS_PER_TURN := 20

const RESTOCK_DAYS := 3
const POUCH := 45               ## dollars in one bag of coins


## One step of a dragged box. `rope` is the current chain length. Returns
## {vel, jerk, taut, stretch}: jerk is the sudden speed the chain forced on the box.
static func tow_step(pos: Vector3, vel: Vector3, hitch: Vector3, hitch_vel: Vector3, rope: float, delta: float) -> Dictionary:
	var flat := Vector2(vel.x, vel.z)
	flat = flat.move_toward(Vector2.ZERO, FRICTION * delta)
	var to := Vector2(hitch.x - pos.x, hitch.z - pos.z)
	var d := to.length()
	var jerk := 0.0
	var taut := d >= rope - 0.02 and d > 0.001
	if d > rope and d > 0.001:
		var n := to / d
		var want := Vector2(hitch_vel.x, hitch_vel.z).dot(n) + (d - rope) * PULL
		var have := flat.dot(n)
		if have < want:
			flat += n * (want - have)
			jerk = want - have
	return {"vel": Vector3(flat.x, vel.y, flat.y), "jerk": jerk, "taut": taut, "stretch": maxf(0.0, d - rope)}


static func snaps(stretch: float) -> bool:
	return stretch > SNAP_AT


static func scrape_damage(speed: float, delta: float) -> float:
	return maxf(0.0, speed - SCRAPE_FREE) * SCRAPE_RATE * delta


## `lost` is the speed a collision took away in one frame.
static func knock_damage(lost: float) -> float:
	return minf(BLOW_CAP, maxf(0.0, lost - KNOCK_FREE) * KNOCK_RATE)


static func jerk_damage(jerk: float) -> float:
	return minf(BLOW_CAP, maxf(0.0, jerk - JERK_FREE) * JERK_RATE)


## Points along the chain, sagging towards the ground when it is slack.
static func chain_points(a: Vector3, b: Vector3, rope: float, count: int, floor_y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sag := maxf(0.0, rope - a.distance_to(b)) * 0.55 + 0.06
	for i in count:
		var t := float(i) / float(maxi(1, count - 1))
		var p := a.lerp(b, t)
		p.y = maxf(minf(floor_y, p.y), p.y - sag * 4.0 * t * (1.0 - t))
		out.append(p)
	return out


## The three numbers (as fractions of a turn). Same seed, same combination.
static func combination(seed_n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4099 + seed_n * 31
	var out: Array = []
	var last := 0.0
	for i in NUMBERS:
		# Each number sits well away from where the last one was found.
		var n := fposmod(last + rng.randf_range(0.3, 0.7), 1.0)
		out.append(n)
		last = n
	return out


## The dial swaps direction for every number, like a real one.
static func dial_dir(index: int) -> float:
	return 1.0 if index % 2 == 0 else -1.0


static func turn_dist(a: float, b: float) -> float:
	var d := fposmod(a - b, 1.0)
	return minf(d, 1.0 - d)


## 0 = cold, 1 = dead on. Drives the tick pitch and the dial's glow.
static func warmth(angle: float, target: float) -> float:
	return clampf(1.0 - turn_dist(angle, target) / WARM_RANGE, 0.0, 1.0)


static func hits(angle: float, target: float) -> bool:
	return turn_dist(angle, target) <= DIAL_WINDOW


static func restocked(day: int, emptied_day: int) -> bool:
	return emptied_day <= 0 or day >= emptied_day + RESTOCK_DAYS


## What spills out. Cracking it quietly keeps everything; dragging it loses some.
static func haul(quiet: bool) -> Dictionary:
	if quiet:
		return {"mayor_coins": 9, "golden_dentures": 1, "polished_gem": 1}
	return {"mayor_coins": 7, "golden_dentures": 1}
