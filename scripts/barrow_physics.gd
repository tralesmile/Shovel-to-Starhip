class_name BarrowPhysics
extends RefCounted
## Pure rules for Gran's wheelbarrow (all tested): how much it holds, how a load slows and
## widens your turns, and the balance spring that tips cargo out if you corner like a maniac.

const CAP_KG := 60.0
const BOARDS_CAP_KG := 100.0
const WALK := 4.7
const WALK_FULL := 3.4
const RUN := 7.4
const RUN_FULL := 5.3
const TURN := 5.4         ## rad/s, empty
const TURN_FULL := 2.8
const STIFF := 60.0
const DAMP := 12.0
const LEAN_PER_ACCEL := 0.026
const SPILL_ANGLE := 0.42  ## radians of roll before things fall out
const SPRING_STEADY := 0.88 ## the Sprung Wheel keeps only this share of the lean
const BULK_BONUS := 0.1    ## the sell bin pays extra for a whole barrow-load


static func capacity(boards: bool) -> float:
	return BOARDS_CAP_KG if boards else CAP_KG


static func weight_of(id: String) -> float:
	return float(GameState.ITEM_WEIGHT.get(id, 0.2))


static func load_kg(cargo: Array) -> float:
	var w := 0.0
	for id in cargo:
		w += weight_of(str(id))
	return w


## Only things that exist as physical objects ride in the tray: no loot, tools or seeds.
static func rides(id: String) -> bool:
	return id in GameState.DROPPABLE or id in ["moon_cheese", "moon_rock"]


static func fits(cargo: Array, id: String, boards: bool) -> bool:
	return rides(id) and load_kg(cargo) + weight_of(id) <= capacity(boards) + 0.001


static func push_speed(frac: float, sprint: bool) -> float:
	var f := clampf(frac, 0.0, 1.0)
	return lerpf(RUN, RUN_FULL, f) if sprint else lerpf(WALK, WALK_FULL, f)


static func turn_rate(frac: float) -> float:
	return lerpf(TURN, TURN_FULL, clampf(frac, 0.0, 1.0))


## One step of heading and speed: the barrow only goes where its wheel points.
## Asking to go backwards slows you down while you swing it round.
static func steer(heading: float, speed: float, wish: Vector2, frac: float, sprint: bool, delta: float) -> Dictionary:
	var want_speed := 0.0
	var next_heading := heading
	if wish.length() > 0.1:
		var diff := wrapf(atan2(wish.x, wish.y) - heading, -PI, PI)
		var step := clampf(diff, -turn_rate(frac) * delta, turn_rate(frac) * delta)
		next_heading = wrapf(heading + step, -PI, PI)
		want_speed = push_speed(frac, sprint) * clampf(cos(diff) * 0.4 + 0.6, 0.2, 1.0)
	var accel := lerpf(14.0, 7.0, clampf(frac, 0.0, 1.0)) * (1.6 if want_speed < speed else 1.0)
	var next_speed := move_toward(speed, want_speed, accel * delta)
	var yaw_rate := wrapf(next_heading - heading, -PI, PI) / maxf(delta, 0.0001)
	return {"heading": next_heading, "speed": next_speed, "yaw_rate": yaw_rate}


## One step of the roll spring. `side_accel` = speed x yaw rate. Returns {tilt, vel, over}.
static func balance(tilt: float, vel: float, side_accel: float, frac: float, steady: bool, delta: float) -> Dictionary:
	var target := side_accel * LEAN_PER_ACCEL * (0.3 + clampf(frac, 0.0, 1.0))
	if steady:
		target *= SPRING_STEADY
	var d := minf(delta, 1.0 / 30.0)   # a long frame must not explode the spring
	var v := vel + ((target - tilt) * STIFF - vel * DAMP) * d
	var t := clampf(tilt + v * d, -0.75, 0.75)
	return {"tilt": t, "vel": v, "over": absf(t) > SPILL_ANGLE and frac > 0.0}


## How many pieces fall out when you go over the limit: more the further you lean.
static func spill_count(tilt: float, pieces: int) -> int:
	if pieces <= 0:
		return 0
	return mini(pieces, 1 + int(maxf(0.0, absf(tilt) - SPILL_ANGLE) * 12.0))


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


## Where piece number `i` sits in the tray (local space): rows of three, stacking upwards.
static func slot_pos(i: int) -> Vector3:
	var layer := i / 6
	var col := i % 3
	var row := (i / 3) % 2
	var jitter := Vector3(sin(i * 2.3), 0.0, cos(i * 1.7)) * 0.035
	return Vector3((col - 1) * 0.22 * (1.0 - 0.08 * layer), 0.52 + 0.13 * layer, -0.17 + row * 0.38 + 0.1 * (layer % 2)) + jitter
