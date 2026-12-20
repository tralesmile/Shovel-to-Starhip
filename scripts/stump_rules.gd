class_name StumpRules
extends RefCounted
## Run 101: the pure rules of heaving an old stump out. Hold to heave: tension climbs and the
## weakest root wears. Let go and it rocks back; grab again on the rock-back and each heave gets
## stronger (momentum, like freeing a stuck cart). Strain too long at the top and your grip slips.

const ROOTS := 4
const ROOT_HP := 0.45
const BITE := 0.45            ## tension below this does not hurt a root
const ROCK_MIN := 0.2         ## seconds after letting go: the stump is on its way back
const ROCK_MAX := 0.75
const LET_GO := 1.5           ## this long without grabbing again and you step away
const SLIP := 1.1             ## seconds flat out before your hands slide off
const MAX_MOMENTUM := 3
const JOLT := 0.3             ## tension lost when a root goes
const LEVER_WEAR := 1.6


static func fresh() -> Dictionary:
	return {"tension": 0.0, "momentum": 0, "strain": 0.0, "since": 99.0, "held": false}


static func cap(momentum: int) -> float:
	return 0.7 + 0.1 * clampi(momentum, 0, MAX_MOMENTUM)


static func pull_rate(momentum: int) -> float:
	return 0.75 + 0.3 * clampi(momentum, 0, MAX_MOMENTUM)


static func in_rock_window(since: float) -> bool:
	return since >= ROCK_MIN and since <= ROCK_MAX


static func living(roots: Array) -> int:
	return roots.filter(func(h): return float(h) > 0.0).size()


## The root that goes next: the living one with the least left in it (-1 if none).
static func weakest(roots: Array) -> int:
	var best := -1
	for i in roots.size():
		if float(roots[i]) > 0.0 and (best < 0 or float(roots[i]) < float(roots[best])):
			best = i
	return best


## One tick. Mutates `s` and `roots`. Returns {rocked, snapped (root index or -1), slipped, out}.
static func step(s: Dictionary, roots: Array, held: bool, lever: bool, delta: float) -> Dictionary:
	var ev := {"rocked": false, "snapped": -1, "slipped": false, "out": false}
	if held and not s["held"]:
		if in_rock_window(s["since"]):
			s["momentum"] = mini(MAX_MOMENTUM, int(s["momentum"]) + 1)
			ev["rocked"] = true
		else:
			s["momentum"] = 0
		s["strain"] = 0.0
	s["held"] = held
	if not held:
		s["since"] = float(s["since"]) + delta
		s["strain"] = 0.0
		s["tension"] = maxf(0.0, float(s["tension"]) - 2.5 * delta)
		if float(s["since"]) > ROCK_MAX:
			s["momentum"] = 0
		return ev
	s["since"] = 0.0
	var top := cap(s["momentum"])
	s["tension"] = minf(top, float(s["tension"]) + pull_rate(s["momentum"]) * delta)
	var t: float = s["tension"]
	var i := weakest(roots)
	if i >= 0 and t > BITE:
		roots[i] = float(roots[i]) - (t - BITE) * delta * (LEVER_WEAR if lever else 1.0)
		if float(roots[i]) <= 0.0:
			roots[i] = 0.0
			ev["snapped"] = i
			s["tension"] = maxf(0.0, t - JOLT)
			s["strain"] = 0.0
			ev["out"] = living(roots) == 0
			return ev
	if t >= top - 0.001:
		s["strain"] = float(s["strain"]) + delta
		if float(s["strain"]) >= SLIP and not lever:    # the lever never slips
			ev["slipped"] = true
			s["tension"] = 0.0
			s["momentum"] = 0
			s["strain"] = 0.0
			s["since"] = 99.0
			s["held"] = false
	return ev


## Run 108: pad rumble (weak motor, strong motor) for a heave. The heavy motor wakes once the
## roots start to bite, and shudders harder the closer your grip is to slipping.
static func rumble(tension: float, strain: float, held: bool) -> Vector2:
	if not held:
		return Vector2.ZERO
	var weak := clampf(tension * 0.45, 0.0, 1.0)
	var strong := clampf((tension - BITE) * 0.9, 0.0, 1.0) + clampf(strain / SLIP, 0.0, 1.0) * 0.5
	return Vector2(weak, clampf(strong, 0.0, 1.0))


# ---------------------------------------------------------------- Tow Chain (run 106)

const TOW_ROPE := 4.5        ## longer than a haul chain: room for a run-up
const YANK_MIN := 2.0        ## a take-up gentler than this (m/s) does nothing
const YANK_WEAR := 0.08      ## root health lost per m/s above that
const PULL_WEAR := 0.07      ## per second of steady straining: it works, slowly


## Damage from the chain snapping tight at `speed` m/s. One yank takes one root at most.
static func yank_wear(speed: float, spring: bool) -> float:
	return clampf((speed - YANK_MIN) * YANK_WEAR * (1.25 if spring else 1.0), 0.0, ROOT_HP)


## Wear the weakest root. Returns {snapped (root index or -1), out}.
static func wear_root(roots: Array, damage: float) -> Dictionary:
	var i := weakest(roots)
	if i < 0 or damage <= 0.0:
		return {"snapped": -1, "out": false}
	roots[i] = float(roots[i]) - damage
	if float(roots[i]) > 0.001:
		return {"snapped": -1, "out": false}
	roots[i] = 0.0
	return {"snapped": i, "out": living(roots) == 0}


## Run 121: a ridden goat on the chain. She is lighter and slower than a car, so a smaller take-up
## counts, yanks bite a little less and steady leaning is slower; but she never needs a car park.
const GOAT_YANK_MIN := 1.5
const GOAT_YANK_WEAR := 0.07
const GOAT_PULL_WEAR := 0.05


static func goat_wear(speed: float, yanked: bool, straining: bool, delta: float) -> float:
	if yanked and speed > GOAT_YANK_MIN:
		return clampf((speed - GOAT_YANK_MIN) * GOAT_YANK_WEAR, 0.0, ROOT_HP)
	return GOAT_PULL_WEAR * delta if straining else 0.0
