class_name Drench
extends RefCounted
## You get wet (pure, tested). Rain soaks you unless a roof or your Umbrella is overhead; a lit
## campfire dries you fast, shelter dries you slowly. Soggy means slower, puffier and a bit
## sneezy. (Valheim "Wet" idea: shelter and fire matter, rain is not just scenery.)

const SOAK_SECONDS := 45.0     ## standing in open rain: dry to soaked
const UMBRELLA_SOAK := 0.2     ## an umbrella lets through this share of the rain
const SHELTER_DRY := 25.0      ## seconds to dry out under a roof
const FIRE_DRY := 7.0          ## seconds to dry beside a lit fire
const SUN_DRY := 70.0          ## seconds to dry in open dry weather
const FIRE_RANGE := 4.5
const SOGGY := 0.35            ## level at which the HUD says Soggy and effects start to bite


## One tick: new 0..1 wetness.
static func step(level: float, raining: bool, sheltered: bool, near_fire: bool, umbrella: bool, delta: float) -> float:
	var rate := 0.0
	if raining and not sheltered:
		rate = (UMBRELLA_SOAK if umbrella else 1.0) / SOAK_SECONDS
	else:
		rate = -1.0 / (SHELTER_DRY if sheltered else SUN_DRY)
	if near_fire:
		rate = minf(rate, -1.0 / FIRE_DRY)
	return clampf(level + rate * delta, 0.0, 1.0)


## Walking speed multiplier: sodden boots squelch.
static func speed_mult(level: float) -> float:
	return 1.0 - 0.1 * clampf(level, 0.0, 1.0)


## Stamina drains this much faster when soaked (heavy clothes).
static func stamina_mult(level: float) -> float:
	return 1.0 + 0.3 * clampf(level, 0.0, 1.0)


static func is_soggy(level: float) -> bool:
	return level >= SOGGY


## HUD text, empty when dry.
static func label(level: float) -> String:
	if level >= 0.8:
		return "Drenched"
	if level >= SOGGY:
		return "Soggy"
	if level >= 0.1:
		return "Damp"
	return ""


## Seconds between drips off your hat and elbows (shorter when wetter); 0 = no dripping.
static func drip_gap(level: float) -> float:
	if level < 0.15:
		return 0.0
	return lerpf(1.4, 0.25, clampf(level, 0.0, 1.0))


## Dried off beside a fire? Shake like a dog when you cross from soggy to dry.
static func shake_trigger(before: float, after: float) -> bool:
	return before >= SOGGY and after < SOGGY and after < before - 0.0001


static func near_fire(pos: Vector3, fires: Array) -> bool:
	for f in fires:
		if f is Node3D and f.has_method("is_lit") and f.is_lit() and f.global_position.distance_to(pos) <= FIRE_RANGE:
			return true
	return false
