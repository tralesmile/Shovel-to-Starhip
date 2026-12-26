class_name TowRules
extends RefCounted
## Pure maths for towing heavy things behind the car on the Tow Chain (run 96): felled trunks
## that skid along on one end, and boulders that roll. Snowrunner/Valheim-style: the chain hangs
## slack until the car pulls it tight, then the load is yanked into motion with a clank and the
## car's back end dips. Snag the load on a tree and the hook pings off. A Spring Hitch (car part)
## soaks up the yanks and keeps hold through a snag. No scene state here, so it is all unit tested.

const HOOK_REACH := 7.0       ## the car must be parked this close to hook up
const ROPE := 3.2             ## slack chain from the hitch to the load
const JERK_FREE := 2.5        ## gentler take-ups than this make no clank
const JERK_CAP := 14.0
const SLACK_TIME := 0.18      ## slack this long and the next take-up counts as a yank
const SNAG_GAP := 1.6         ## a trunk this far from where the chain wants it is caught on something...
const SNAG_TIME := 0.5        ## ...for this long and the hook pops off
const SPRING_SNAG_TIME := 1.6 ## the Spring Hitch holds on through a snag for longer
const PULL := 4.0             ## how hard a stretched chain hauls a rolling boulder in
const SNAP_AT := 4.5          ## a boulder this far past the chain's length pops the hook
const SPRING_SOFTEN := 0.45   ## the Spring Hitch passes on this much of every yank
const LIFT := 0.12            ## the chained end of a trunk rides this high off the ground
const LIFT_TAUT := 0.14       ## and this much more while the chain is pulling


## One step of the chained end of a trunk: it stays where it is while the chain is slack and is
## dragged along behind the hitch once the chain is tight. Returns {head, taut, pulled}: `pulled`
## is how far the chain dragged it this step.
static func head_step(head: Vector2, hitch: Vector2, rope: float) -> Dictionary:
	var d := head - hitch
	var dist := d.length()
	if dist <= rope or dist < 0.001:
		return {"head": head, "taut": dist >= rope - 0.05, "pulled": 0.0}
	return {"head": hitch + d / dist * rope, "taut": true, "pulled": dist - rope}


## How hard the chain snapped tight: only a take-up after slack counts (m/s of sudden speed).
static func jerk(pulled: float, delta: float, slack_for: float) -> float:
	if pulled <= 0.0 or delta <= 0.0 or slack_for < SLACK_TIME:
		return 0.0
	return minf(JERK_CAP, pulled / delta)


## What the car feels of a yank.
static func felt(j: float, spring: bool) -> float:
	return j * (SPRING_SOFTEN if spring else 1.0)


## The car's top speed (as a fraction) with this load on the back.
static func tow_top(kind: String, sections: int, spring: bool) -> float:
	var top := 0.8
	if kind == "trunk":
		top = 0.95 - 0.07 * float(clampi(sections, 1, 5))
	elif kind == "boulder":
		top = 0.78
	if spring:
		top += 0.06
	return clampf(top, 0.5, 0.95)


## How long a trunk may stay caught before the hook gives.
static func snag_limit(spring: bool) -> float:
	return SPRING_SNAG_TIME if spring else SNAG_TIME


## One step of a rolling boulder on the chain (no ground friction: it rolls). Returns
## {vel, jerk, stretch}.
static func roll_step(pos: Vector3, vel: Vector3, hitch: Vector3, hitch_vel: Vector3, rope: float) -> Dictionary:
	var flat := Vector2(vel.x, vel.z)
	var to := Vector2(hitch.x - pos.x, hitch.z - pos.z)
	var d := to.length()
	var j := 0.0
	if d > rope and d > 0.001:
		var n := to / d
		var want := Vector2(hitch_vel.x, hitch_vel.z).dot(n) + (d - rope) * PULL
		var have := flat.dot(n)
		if have < want:
			flat += n * (want - have)
			j = want - have
	return {"vel": Vector3(flat.x, vel.y, flat.y), "jerk": minf(JERK_CAP, j), "stretch": maxf(0.0, d - rope)}


static func pops(stretch: float, spring: bool) -> bool:
	return stretch > SNAP_AT * (1.6 if spring else 1.0)


## How high the chained end of a trunk rides: a little higher while the chain hauls it, with a
## skipping bounce that grows with speed (it hops over every tussock).
static func head_lift(taut: bool, speed: float, t: float) -> float:
	var bounce := absf(sin(t * 11.0)) * clampf(speed / 12.0, 0.0, 1.0) * 0.12
	return LIFT + (LIFT_TAUT if taut else 0.0) + bounce


## Run 117: a ridden goat on the chain. The hitch is her tail end; a goat is no car, so a taut
## chain with a boulder behind it holds her pace down and the hook gives sooner.
const GOAT_BACK := 1.15       ## the chain's hitch sits this far behind the goat
const GOAT_PACE := 0.58       ## her pace fraction while the chain is hauling a boulder
const GOAT_SNAP := 0.7        ## a goat's hook gives at this fraction of a car's stretch


static func goat_hitch(pos: Vector3, yaw: float) -> Vector3:
	return pos - Vector3(sin(yaw), 0.0, cos(yaw)) * GOAT_BACK


## Pace multiplier for the rider: slack = free, hauling = slow, easing between (`now` -> target).
static func goat_pace(now: float, taut: bool, delta: float) -> float:
	return move_toward(now, GOAT_PACE if taut else 1.0, (1.4 if taut else 0.9) * delta)


static func goat_pops(stretch: float) -> bool:
	return stretch > SNAP_AT * GOAT_SNAP


## Run 119: a felled trunk behind the goat. Longer trunks slow her more; she is never stalled outright.
static func goat_trunk_pace(sections: int) -> float:
	return clampf(0.7 - 0.06 * float(sections), 0.35, 0.65)


static func goat_trunk_pops(gap: float, snag: float) -> bool:
	return gap > 5.0 or snag > SNAG_TIME * 0.8


## Run 125: the goat's tip for hauling a boulder all the way to the Rock Muncher. Short hops pay
## nothing; a long honest haul pays 1.2 coins a metre, capped.
const GOAT_TIP_MIN := 8.0
const GOAT_TIP_CAP := 60

static func goat_haul_tip(dist: float) -> int:
	if dist < GOAT_TIP_MIN:
		return 0
	return mini(GOAT_TIP_CAP, int(dist * 1.2))


## Run 127: trunks pay the same per metre plus 2 coins a section, same cap.
static func goat_trunk_tip(dist: float, sections: int) -> int:
	if dist < GOAT_TIP_MIN:
		return 0
	return mini(GOAT_TIP_CAP, int(dist * 1.2) + 2 * maxi(sections, 0))


## Run 129: pulling a stump with the goat: a base fee for the pop plus 3 coins per landed yank.
## No yanks (she was never really pulling) pays nothing.
const GOAT_STUMP_CAP := 30

static func goat_stump_tip(yanks: int) -> int:
	if yanks <= 0:
		return 0
	return mini(GOAT_STUMP_CAP, 5 + 3 * yanks)


## Run 126: the goat's pride pose after a tip. Chest swells up fast, holds, then settles.
## t_left = seconds left of GOAT_PRIDE_TIME; returns the body scale multiplier (1.0 outside the pose).
const GOAT_PRIDE_TIME := 1.6

static func goat_pride_scale(t_left: float) -> float:
	if t_left <= 0.0 or t_left >= GOAT_PRIDE_TIME:
		return 1.0
	var k := 1.0 - t_left / GOAT_PRIDE_TIME
	var swell := smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.7, 1.0, k))
	return 1.0 + 0.16 * swell + 0.03 * sin(k * 18.0) * swell


## run 128: dust kicked up by a hauled boulder. Returns seconds between puffs (0 = none).
const DUST_MIN_SPEED := 1.5
static func drag_dust_gap(speed: float, taut: bool) -> float:
	if not taut or speed < DUST_MIN_SPEED:
		return 0.0
	return clampf(0.45 - speed * 0.03, 0.12, 0.4)


## run 132: soil crumbling off a stump the goat strains against. Returns puff count (0 = none).
static func stump_soil_puffs(out_speed: float, yanked: bool) -> int:
	if out_speed < 0.3 and not yanked:
		return 0
	return clampi(2 + int(out_speed * 1.2) + (4 if yanked else 0), 2, 12)


## run 135: radius of the torn-earth scar left when a stump rips out (bigger for a hard-fought goat tow).
const CRATER_LIFE := 25.0
static func crater_radius(fling: float, yanks: int) -> float:
	return clampf(0.75 + fling * 0.04 + yanks * 0.06, 0.75, 1.3)


## run 136: running through a fresh crater scar kicks soil. Returns puff count (0 = none), by distance from the scar centre.
static func crater_kick(dist: float, r: float, speed: float, cooldown: float) -> int:
	if cooldown > 0.0 or dist > r or speed < 1.0:
		return 0
	return clampi(2 + int(speed * 0.6), 2, 8)


## run 137: dirt clods thrown up around a crater rim. Returns n (x, z, size) triples on a ragged ring just outside radius r.
static func crater_clods(r: float, n: int, seed_v: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var out: Array = []
	for i in n:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(maxi(n, 1))
		var d := r * rng.randf_range(1.0, 1.25)
		out.append(Vector3(cos(a) * d, sin(a) * d, rng.randf_range(0.08, 0.2)))
	return out


## run 131: gamepad rumble (weak motor, strong motor) for a goat-tow yank of strength j, and its length in s.
static func yank_rumble(j: float) -> Vector2:
	if j <= 0.0:
		return Vector2.ZERO
	var k := clampf(j / 12.0, 0.0, 1.0)
	return Vector2(0.15 + 0.35 * k, 0.3 + 0.7 * k)

static func yank_rumble_time(j: float) -> float:
	return 0.12 + 0.18 * clampf(j / 12.0, 0.0, 1.0)


## run 134: the goat bleats at a hard yank (j = yank strength). Returns the pitch, 0 = silent.
const BLEAT_MIN_YANK := 4.0
static func strain_bleat(j: float, cooldown: float) -> float:
	if j < BLEAT_MIN_YANK or cooldown > 0.0:
		return 0.0
	return clampf(1.0 - 0.012 * j, 0.7, 1.0)   # bigger yank = lower, more pained
