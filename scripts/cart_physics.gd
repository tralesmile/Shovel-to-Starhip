class_name CartPhysics
extends RefCounted
## Pure rules for the Goat Cart (all tested): the trailer that follows the hitch, how a load
## slows the goat, the two-wheel lean that throws cargo out of hard corners, the bouncy bed
## that loses a few pieces on a heavy landing, and what the sell bin pays for a cartload.

const CAP_KG := 150.0
const RAILS_CAP_KG := 240.0
const DRAW_LEN := 1.65         ## hitch ring to axle
const HITCH_BACK := 0.5        ## hitch ring behind the goat's middle, per unit of goat scale
const MAX_ARTIC := 1.2         ## radians the cart may fold against the goat (no full jackknife)
const WHEEL_R := 0.46
const TRACK := 1.46            ## wheel to wheel
const LOADED_SPEED := 0.76     ## goat speed share with a full cart
const EMPTY_SPEED := 0.96
const STIFF := 46.0
const DAMP := 9.0
const LEAN_PER_ACCEL := 0.025
const CALM_SPEED := 5.0         ## below this the cart barely leans, however tight the turn
const WILD_SPEED := 10.0
const HOP_SLACK := 0.2          ## the shafts stop the bed bouncing far above the goat
const SPILL_ANGLE := 0.34
const NET_SPILL_ANGLE := 0.5
const LIFT_ANGLE := 0.17       ## past this the inside wheel leaves the ground
const MAX_TILT := 0.62
const LAND_SPILL_SPEED := 5.0  ## landing faster than this bounces cargo out
const LAND_SPILL_MIN := 4      ## a nearly empty cart has nothing loose on top
const BULK_BONUS := 0.15
const HITCH_REACH := 9.0       ## how near the goat must be to be called into the shafts
const SADDLE_REACH := 3.8      ## how near the hitch ring to clip on from the saddle
const MAX_MODELS := 96
const MUD_PER_METRE := 1.0 / 260.0
const WASH_PER_SEC := 1.0 / 22.0


static func capacity(rails: bool) -> float:
	return RAILS_CAP_KG if rails else CAP_KG


static func fits(cargo: Array, id: String, rails: bool) -> bool:
	return BarrowPhysics.rides(id) and BarrowPhysics.load_kg(cargo) + BarrowPhysics.weight_of(id) <= capacity(rails) + 0.001


static func speed_mult(frac: float) -> float:
	return lerpf(EMPTY_SPEED, LOADED_SPEED, clampf(frac, 0.0, 1.0))


static func forward(heading: float) -> Vector2:
	return Vector2(sin(heading), cos(heading))


## One step of the trailer (positions are ground x, z). The wheels cannot slide sideways, so
## the axle is dragged along the line to the hitch: it cuts corners and swings back into line.
## Returns {"axle", "heading"}.
static func trail(hitch: Vector2, axle: Vector2, goat_heading: float) -> Dictionary:
	var d := hitch - axle
	var heading := goat_heading if d.length() < 0.001 else atan2(d.x, d.y)
	var artic := wrapf(heading - goat_heading, -PI, PI)
	if absf(artic) > MAX_ARTIC:
		heading = wrapf(goat_heading + signf(artic) * MAX_ARTIC, -PI, PI)
	return {"axle": hitch - forward(heading) * DRAW_LEN, "heading": heading}


## The sideways pull that leans the cart: gentle at a walk, all of it at a gallop.
static func side_accel(speed: float, yaw_rate: float) -> float:
	return speed * yaw_rate * lerpf(0.3, 1.0, clampf((speed - CALM_SPEED) / (WILD_SPEED - CALM_SPEED), 0.0, 1.0))


## One step of the roll spring. `side_accel` = speed x yaw rate. Returns {tilt, vel, over}.
static func roll(tilt: float, vel: float, side_accel: float, frac: float, netted: bool, delta: float) -> Dictionary:
	var f := clampf(frac, 0.0, 1.0)
	var target := side_accel * LEAN_PER_ACCEL * (0.35 + 0.65 * f)
	var d := minf(delta, 1.0 / 30.0)
	var v := vel + ((target - tilt) * STIFF - vel * DAMP) * d
	var t := clampf(tilt + v * d, -MAX_TILT, MAX_TILT)
	var limit := NET_SPILL_ANGLE if netted else SPILL_ANGLE
	return {"tilt": t, "vel": v, "over": absf(t) > limit and f > 0.0}


## The bed's height chases the road under the hitch on a soft spring, so it hops after the goat.
## Returns {y, vy, impact}: `impact` is the speed it hit the ground this step (0 = no hit).
static func hop(y: float, vy: float, goat_y: float, ground: float, delta: float) -> Dictionary:
	var d := minf(delta, 1.0 / 30.0)
	var target := maxf(goat_y, ground)
	var v := vy
	if target - y > 0.04:
		v += ((target - y) * 55.0 - v * 8.0) * d     # yanked up by the shafts
	else:
		v -= 16.0 * d                                # wheels in the air fall on their own
	var ny := y + v * d
	if ny > target + HOP_SLACK and v > 0.0:
		ny = maxf(y, target + HOP_SLACK)
		v = 0.0
	var impact := 0.0
	if ny <= target:
		if v < -1.6 and target - ground < 0.1:
			impact = -v
		ny = target
		v = impact * 0.22 if impact > 2.5 else 0.0   # one small rebound off the wheels
	return {"y": ny, "vy": v, "impact": impact}


## How many pieces a heavy landing flings out. The rope net keeps them all in.
static func landing_spill(impact: float, pieces: int, netted: bool) -> int:
	if netted or impact < LAND_SPILL_SPEED or pieces < LAND_SPILL_MIN:
		return 0
	return mini(3, 1 + int((impact - LAND_SPILL_SPEED) * 0.6))


static func spill_count(tilt: float, pieces: int, netted: bool) -> int:
	if pieces <= 0:
		return 0
	var limit := NET_SPILL_ANGLE if netted else SPILL_ANGLE
	return mini(pieces, (1 if netted else 2) + int(maxf(0.0, absf(tilt) - limit) * 14.0))


## What the sell bin pays for a tipped load: {total, sold, kept (unsellable ids)}.
static func bulk_sale(cargo: Array) -> Dictionary:
	var base := 0
	var sold := 0
	var kept: Array = []
	for id in cargo:
		var price := int(GameState.ITEMS.get(str(id), {}).get("sell", 0))
		if price > 0:
			base += price
			sold += 1
		else:
			kept.append(id)
	return {"total": base + int(round(base * BULK_BONUS)), "sold": sold, "kept": kept}


## What [E] does at the cart on foot: "sell", "unhitch", "hitch", "tip" or "none".
static func action(pieces: int, near_bin: bool, hitched: bool, goat_ready: bool) -> String:
	if pieces > 0 and near_bin:
		return "sell"
	if hitched:
		return "unhitch"
	if goat_ready:
		return "hitch"
	return "tip" if pieces > 0 else "none"


## Where piece `i` sits in the bed (local space, +Z forward): rows of four, three deep, stacked.
static func slot_pos(i: int) -> Vector3:
	var layer := i / 12
	var col := i % 4
	var row := (i / 4) % 3
	var jitter := Vector3(sin(i * 2.3), 0.0, cos(i * 1.7)) * 0.03
	return Vector3((col - 1.5) * 0.23 * (1.0 - 0.04 * mini(layer, 5)), 0.74 + 0.125 * layer,
		(row - 1) * 0.4 + 0.07 * ((layer % 2) * 2 - 1)) + jitter


## How high the heap stands above the bed floor (for the net to drape over).
static func heap_height(pieces: int) -> float:
	var shown := mini(pieces, MAX_MODELS)
	return 0.0 if shown <= 0 else 0.13 * (1 + (shown - 1) / 12)


## Mud climbs the paintwork as the wheels turn and washes off again in the rain.
static func mud_step(mud: float, metres: float, wet: float, raining: bool, delta: float) -> float:
	var m := mud + metres * MUD_PER_METRE * (1.0 + 3.0 * clampf(wet, 0.0, 1.0))
	if raining:
		m -= delta * WASH_PER_SEC
	return clampf(m, 0.0, 1.0)
