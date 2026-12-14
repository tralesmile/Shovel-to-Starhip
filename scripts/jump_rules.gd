class_name JumpRules
extends RefCounted
## Show jumping (pure, tested): take-off timing, clearing and knocking rails, mount gravity.

## Top rail height for Low / Mid / High, in metres.
const HEIGHTS := [0.7, 1.15, 1.6]
const NAMES := ["Low", "Mid", "High"]
const RAIL_SPACING := 0.34
const HALF_WIDTH := 1.25       ## how far from the middle still counts as going through
const HOOF_TUCK := 0.12        ## tucked legs buy this much
## Mounts rise a little heavier than plain gravity and fall heavier still, so a leap feels
## like a leap and not like the Moon.
const RISE_GRAVITY := 1.55
const FALL_GRAVITY := 2.2
const PERFECT_BOOST := 1.1
const GOOD_BOOST := 1.04


static func mount_gravity(vy: float) -> float:
	return RISE_GRAVITY if vy > 0.0 else FALL_GRAVITY


static func apex_height(jump_v: float, g: float) -> float:
	return jump_v * jump_v / (2.0 * g * RISE_GRAVITY)


## The best distance from the rails to leave the ground: the top of the arc lands on them.
static func ideal_takeoff(speed: float, jump_v: float, g: float) -> float:
	return maxf(speed, 1.0) * jump_v / (g * RISE_GRAVITY)


static func window(speed: float) -> float:
	return maxf(0.55, speed * 0.065)


## 2 = perfect, 1 = good, 0 = plain.
static func grade(dist: float, speed: float, jump_v: float, g: float) -> int:
	var off := absf(dist - ideal_takeoff(speed, jump_v, g))
	if speed < 2.0:
		return 0
	if off <= window(speed):
		return 2
	return 1 if off <= window(speed) * 2.0 else 0


static func boost(grade_: int) -> float:
	return PERFECT_BOOST if grade_ == 2 else (GOOD_BOOST if grade_ == 1 else 1.0)


## Heights of the rails in a hurdle at this level, lowest first; the last one is the top.
static func rail_heights(level: int) -> Array:
	var top: float = HEIGHTS[clampi(level, 0, HEIGHTS.size() - 1)]
	var out: Array = []
	var y := top
	while y > 0.2:
		out.append(y)
		y -= RAIL_SPACING
	out.reverse()
	return out


## Did the step from `a` to `b` (hurdle-local: x along the rails, z across them) go through?
## Returns the fraction of the step where it crossed, or -1.
static func crossing(a: Vector2, b: Vector2) -> float:
	if a.y == b.y or (a.y > 0.0) == (b.y > 0.0):
		return -1.0
	var k := a.y / (a.y - b.y)
	return k if absf(lerpf(a.x, b.x, k)) <= HALF_WIDTH else -1.0


## Indices of the rails that the rider's feet (height above the ground) catch.
static func knocked(rails: Array, feet: float) -> Array:
	var out: Array = []
	for i in rails.size():
		if feet + HOOF_TUCK < float(rails[i]):
			out.append(i)
	return out


## Clears a hurdle: the new combo (clean ones in a row), reset by any knock.
static func combo_after(combo: int, clean: bool) -> int:
	return combo + 1 if clean else 0
