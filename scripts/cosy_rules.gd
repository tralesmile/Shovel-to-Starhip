class_name CosyRules
extends RefCounted
## Hearthside Cosy (pure rules, tested). Sit near a lit, smoke-free hearth in your own roofed room
## and a Cosy meter fills; when it is full you get the Cosy buff: you get your breath back faster
## and the rain's chill leaves you sooner. Rain outside, a rug, chairs and lanterns all help.
## (Valheim's Rested/comfort idea: the shelter you build is rewarded, not just a shell.)

const REACH := 4.5            ## metres from the hearth you must be to soak up the warmth
const FILL_SECS := 9.0        ## seconds of plain standing to fill the meter
const MAX_COMFORT := 6
const BASE_SECS := 75.0
const PER_COMFORT := 30.0
const REGEN_MULT := 1.6       ## stamina refills this much faster while Cosy
const MAX_SECS := 300.0
const RUG_COMFORT := 2        ## a rug is worth two ordinary comforts


## Comfort of the room: how many different comforting things stand within reach of the fire, and
## the rug counts extra. `styles` is the list of piece styles near the hearth.
static func comfort(styles: Array) -> int:
	var seen := {}
	for s in styles:
		if str(s) in BuildGrid.COMFORT_STYLES:
			seen[str(s)] = true
	var c := seen.size()
	if seen.has("rug"):
		c += RUG_COMFORT - 1
	return mini(c, MAX_COMFORT)


## Can the warmth reach you? Lit fire, thin smoke (or a chimney), close enough, indoors.
static func warm_here(lit: bool, smoke: float, dist: float, indoors: bool) -> bool:
	return lit and indoors and smoke < 0.2 and dist <= REACH


## How fast the Cosy meter fills per second (0..1 per second).
static func fill_rate(comfort_score: int, raining: bool, crouching: bool) -> float:
	var r := 1.0 / FILL_SECS
	r *= 1.0 + 0.12 * clampi(comfort_score, 0, MAX_COMFORT)
	if raining:
		r *= 1.7
	if crouching:
		r *= 1.5
	return r


## One tick of the meter. Leaving the fire lets it cool at half the filling pace.
static func meter_step(meter: float, warm: bool, rate: float, delta: float) -> float:
	if warm:
		return clampf(meter + rate * delta, 0.0, 1.0)
	return clampf(meter - 0.5 * delta / FILL_SECS, 0.0, 1.0)


## Seconds of Cosy a full meter earns.
static func buff_secs(comfort_score: int) -> float:
	return minf(MAX_SECS, BASE_SECS + PER_COMFORT * clampi(comfort_score, 0, MAX_COMFORT))


static func active(buffs: Dictionary) -> bool:
	return float(buffs.get("cosy", 0.0)) > 0.0


## Refill multiplier for stamina while Cosy.
static func regen_mult(buffs: Dictionary) -> float:
	return REGEN_MULT if active(buffs) else 1.0


## After a step of stamina, give the Cosy bonus on any refill (never on a drain).
static func boosted_stamina(before: float, after: float, buffs: Dictionary, cap: float) -> float:
	if after <= before or not active(buffs):
		return after
	return minf(cap, before + (after - before) * REGEN_MULT)


static func line(comfort_score: int, raining: bool) -> String:
	var tag: String = ["Warm", "Snug", "Cosy", "Very cosy", "Properly cosy", "Absurdly cosy", "Gran-level cosy"][clampi(comfort_score, 0, MAX_COMFORT)]
	var head := "Rain drums on the roof and the fire pops." if raining else "The fire pops and your toes thaw."
	return "%s %s You are COSY: stamina comes back %d%% faster." % [head, tag + "!", roundi((REGEN_MULT - 1.0) * 100.0)]


## How much firelight warms a rug `dist` metres from a lit fire (0..1), pulsing with the flames.
static func rug_glow(lit: bool, dist: float, flick: float) -> float:
	if not lit or dist >= REACH + 1.0:
		return 0.0
	return clampf(1.0 - dist / (REACH + 1.0), 0.0, 1.0) * clampf(flick, 0.0, 1.2)
