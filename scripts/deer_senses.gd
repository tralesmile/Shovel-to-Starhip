class_name DeerSenses
extends RefCounted
## Pure sums (all tested) for how a deer notices you: eyes, ears and nose. Each gives a rate in
## "alarm per second"; awareness fills from 0 to 1 and at 1 the whole herd bolts.

const SIGHT_RANGE := 16.0
const SIGHT_HALF_ANGLE := 2.0     ## radians either side of the nose: only straight behind is blind
const HEAD_DOWN_SIGHT := 0.18     ## grazing deer barely look up: your chance to creep closer
const HEAR_RANGE := 12.0
const PERK_AT := 0.35             ## ears up, head up, staring
const FORGET := 0.22              ## awareness lost per second when nothing is wrong
const STARTLE_RANGE := 3.2        ## closer than this on your feet and they are off at once


## `bearing` is the angle between where the deer faces and where you are (0 = dead ahead).
static func sight(dist: float, bearing: float, crouched: bool, cover: bool, speed: float, head_down: bool) -> float:
	if dist > SIGHT_RANGE or absf(bearing) > SIGHT_HALF_ANGLE:
		return 0.0
	var near := 1.0 - dist / SIGHT_RANGE
	var seen := 0.95 * near
	if speed < 0.3:
		seen *= 0.35          # statues are hard to spot
	elif speed > 6.0:
		seen *= 2.2
	if crouched:
		seen *= 0.12 if cover else 0.38
	if head_down:
		seen *= HEAD_DOWN_SIGHT
	return seen


static func hearing(dist: float, speed: float, crouched: bool) -> float:
	if speed < 0.3 or crouched:
		return 0.0
	var reach := HEAR_RANGE * (1.5 if speed > 6.0 else 0.65)
	if dist > reach:
		return 0.0
	return (1.9 if speed > 6.0 else 0.75) * (1.0 - dist / reach)


static func smell(scent: float) -> float:
	return scent * 1.15


## [total rate, loudest sense]: the sense is "" when nothing gives you away.
static func combine(see: float, hear: float, sniff: float) -> Array:
	var total := see + hear + sniff
	if total <= 0.001:
		return [0.0, ""]
	var why := "see"
	if hear > see and hear >= sniff:
		why = "hear"
	elif sniff > see and sniff > hear:
		why = "smell"
	return [total, why]


## A deer busy with a bait pile pays far less attention.
static func distracted(rate: float, eating: bool) -> float:
	return rate * (0.45 if eating else 1.0)


static func step_awareness(a: float, rate: float, delta: float) -> float:
	if rate > 0.02:
		return minf(1.0, a + rate * delta)
	return maxf(0.0, a - FORGET * delta)


static func mark_text(a: float, why: String) -> String:
	if a < 0.12:
		return ""
	var word: String = {"see": "huh?", "hear": "what was that?", "smell": "sniff sniff?"}.get(why, "?")
	return word if a >= PERK_AT else "?"
