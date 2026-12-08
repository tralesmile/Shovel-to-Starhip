class_name CartRun
extends RefCounted
## Pure rules for Gran's Deep Line (tested): the track's shape, how the cart gathers speed,
## leaning through bends, hopping the broken rail, ducking beams and picking iron off the walls
## as you fly past. Distances along the track are `s` in metres.
## Heading h faces (sin h, cos h), the same as rotation.y. A positive turn goes right.

## [length m, turn degrees (+ = right), drop m (+ = downhill)]
const SEGMENTS := [
	[9.0, 0.0, 0.0], [18.0, 0.0, 3.0], [22.0, 90.0, 1.5], [16.0, 0.0, 2.5], [20.0, -90.0, 1.0],
	[14.0, 0.0, -1.2], [18.0, 0.0, 4.0], [24.0, -150.0, 1.0], [14.0, 0.0, 0.6], [22.0, 70.0, 1.5],
	[24.0, 0.0, 1.6], [16.0, 0.0, 0.0],
]
const START_Y := 16.0
const STEP := 0.5

## Iron seams beside the rail: [s, side (+1 = your right), what it holds]
const VEINS := [
	[20.0, 1.0, "iron_ore"], [30.0, -1.0, "iron_ore"], [55.0, 1.0, "iron_ore"], [63.0, -1.0, "iron_ore"],
	[96.0, -1.0, "iron_ore"], [110.0, 1.0, "iron_ore"], [154.0, -1.0, "iron_ore"], [170.0, 1.0, "gem"],
	[187.0, -1.0, "iron_ore"], [196.0, 1.0, "iron_ore"],
]
const BEAMS := [76.0, 180.0]      ## hold crouch or lose some of the load
const GAP := 148.0                ## the broken rail: hop it

const GRAVITY := 17.0               ## Gran greased the axles generously
const ROLLING := 0.22
const DRAG := 0.004
const BRAKE := 4.5
const SHOVE := 2.0
const SHOVE_UNDER := 6.0
const CRAWL := 2.5                ## Gran's chain never lets her stop on a rise
const TOP := 16.0

const TIP_LIMIT := 8.0            ## sideways m/s^2 she holds with you stood in the middle
const LEAN_HELP := 12.0
const SPRING_HELP := 3.5          ## the Sprung Axle
const TIP_RATE := 0.14
const TIP_RECOVER := 1.8

const HOP_TIME := 0.62
const PERFECT := 0.9
const NEAR := 2.4
const SWING_WAIT := 0.35
const WHIFF_WAIT := 0.8

var s := 0.0
var v := 0.0
var lean := 0.0                   ## -1 left .. +1 right, smoothed
var tip := 0.0                    ## 0..1; at 1 she comes off the rail
var hop := 0.0                    ## seconds of air left
var swing_wait := 0.0
var cargo := {}
var taken := {}                   ## vein index -> true, until tomorrow
var spring := false
var scoop := false
var iron_pick := false
var done := false
var spills := 0
var hits := 0

static var _track: Array = []     ## [pos, heading, slope, curvature] every STEP metres


static func length() -> float:
	var l := 0.0
	for seg in SEGMENTS:
		l += float(seg[0])
	return l


static func _build_track() -> void:
	if not _track.is_empty():
		return
	var pos := Vector3(0, START_Y, 0)
	var h := 0.0
	var n := int(round(length() / STEP))
	for i in n + 1:
		var at := i * STEP
		var start := 0.0
		var seg: Array = SEGMENTS[SEGMENTS.size() - 1]
		for cand in SEGMENTS:
			if at < start + float(cand[0]):
				seg = cand
				break
			start += float(cand[0])
		var slope := float(seg[2]) / float(seg[0])
		var curve := deg_to_rad(float(seg[1])) / float(seg[0])
		_track.append([pos, h, slope, curve])
		var mid := h - curve * STEP * 0.5
		pos += Vector3(sin(mid), 0, cos(mid)) * STEP
		pos.y -= slope * STEP
		h -= curve * STEP


## Where the rail is at `at` metres: {"pos", "heading", "slope" (+ = downhill), "curve" (+ = right)}.
static func sample(at: float) -> Dictionary:
	_build_track()
	var f := clampf(at, 0.0, length()) / STEP
	var i := mini(int(f), _track.size() - 2)
	var t := f - float(i)
	var a: Array = _track[i]
	var b: Array = _track[i + 1]
	return {"pos": (a[0] as Vector3).lerp(b[0], t), "heading": lerp_angle(a[1], b[1], t), "slope": a[2], "curve": a[3]}


static func right_of(h: float) -> Vector3:
	return Vector3(-cos(h), 0, sin(h))


static func vein_pos(i: int) -> Vector3:
	var p := sample(VEINS[i][0])
	return (p["pos"] as Vector3) + right_of(p["heading"]) * (float(VEINS[i][1]) * 2.1) + Vector3(0, 0.9, 0)


## Sideways pull in a bend, signed: + means the bend goes right.
static func lateral(speed: float, curve: float) -> float:
	return speed * speed * curve


## How much pull she can take. Leaning into the bend helps; leaning out hurts.
static func hold_limit(lean_now: float, curve: float, sprung: bool) -> float:
	var lim := TIP_LIMIT + (SPRING_HELP if sprung else 0.0)
	if absf(curve) > 0.001:
		lim += LEAN_HELP * clampf(lean_now * signf(curve), -0.6, 1.0)
	return lim


## 3 = dead on, 1 = a glancing blow, 0 = thin air. The Ore Scoop makes you easier to please.
static func strike_quality(ds: float, wide: bool) -> int:
	var k := 1.5 if wide else 1.0
	if absf(ds) <= PERFECT * k:
		return 3
	return 1 if absf(ds) <= NEAR * k else 0


func start() -> void:
	s = 0.0
	v = 3.0
	lean = 0.0
	tip = 0.0
	hop = 0.0
	swing_wait = 0.0
	cargo = {}
	done = false
	spills = 0
	hits = 0


func load_count() -> int:
	var n := 0
	for k in cargo:
		n += int(cargo[k])
	return n


func refill() -> void:
	taken.clear()


## The nearest untouched seam to where you are, or -1.
func vein_in_reach() -> int:
	var best := -1
	var best_d := INF
	for i in VEINS.size():
		var d := absf(float(VEINS[i][0]) - s)
		if not taken.has(i) and d < best_d and strike_quality(d, scoop) > 0:
			best = i
			best_d = d
	return best


## Swing the pick. Returns {} while still recovering from the last swing, otherwise
## {"vein": index or -1, "quality": 0/1/3, "item": id, "n": count}.
func swing() -> Dictionary:
	if swing_wait > 0.0 or done:
		return {}
	var i := vein_in_reach()
	if i < 0:
		swing_wait = WHIFF_WAIT
		return {"vein": -1, "quality": 0, "item": "", "n": 0}
	swing_wait = SWING_WAIT
	var q := strike_quality(float(VEINS[i][0]) - s, scoop)
	var item: String = VEINS[i][2]
	var n := q
	if item == "gem":
		n = 1 if q == 3 else 0
	elif iron_pick:
		n += 1
	if n <= 0:
		item = "iron_ore"
		n = 1
	taken[i] = true
	hits += 1
	cargo[item] = int(cargo.get(item, 0)) + n
	return {"vein": i, "quality": q, "item": item, "n": n}


## Tips `share` of the load over the side. Returns what was lost.
func spill(share: float) -> Dictionary:
	var lost := {}
	for k in cargo.keys():
		var n := int(ceil(int(cargo[k]) * share))
		if n > 0:
			lost[k] = n
			cargo[k] = int(cargo[k]) - n
			if int(cargo[k]) <= 0:
				cargo.erase(k)
	return lost


## One step. `helm` is (lean, drive): drive > 0 shoves, < 0 brakes. Returns events, each
## {"kind": "hop" | "land" | "beam" | "beam_clear" | "gap" | "gap_clear" | "derail" | "end", ...}.
func step(helm: Vector2, jump: bool, ducking: bool, delta: float) -> Array:
	var out: Array = []
	if done:
		return out
	swing_wait = maxf(0.0, swing_wait - delta)
	lean = move_toward(lean, clampf(helm.x, -1.0, 1.0), 5.0 * delta)
	var here := sample(s)
	var airborne := hop > 0.0
	if jump and not airborne:
		hop = HOP_TIME
		airborne = true
		out.append({"kind": "hop"})
	var acc := GRAVITY * float(here["slope"]) - ROLLING - DRAG * v * v
	if not airborne:
		if helm.y < -0.1:
			acc -= BRAKE
		elif helm.y > 0.1 and v < SHOVE_UNDER:
			acc += SHOVE
	var floor_v := 1.0 if helm.y < -0.1 else CRAWL
	v = clampf(v + acc * delta, floor_v, TOP)
	var from := s
	s = minf(s + v * delta, length())
	if airborne:
		hop -= delta
		if hop <= 0.0:
			hop = 0.0
			out.append({"kind": "land", "speed": v})
	for b in BEAMS:
		if from < b and s >= b:
			if ducking:
				out.append({"kind": "beam_clear"})
			else:
				out.append({"kind": "beam", "lost": spill(0.3)})
				v = minf(v, 5.0)
				spills += 1
	if from < GAP and s >= GAP:
		if airborne:
			out.append({"kind": "gap_clear"})
		else:
			out.append({"kind": "gap", "lost": spill(0.35)})
			v = 3.5
			spills += 1
	# Bends.
	var pull := absf(lateral(v, here["curve"]))
	var over := pull - hold_limit(lean, here["curve"], spring)
	if over > 0.0 and not airborne:
		tip += over * TIP_RATE * delta
	else:
		tip = maxf(0.0, tip - TIP_RECOVER * delta)
	if tip >= 1.0:
		tip = 0.0
		v = 3.0
		spills += 1
		out.append({"kind": "derail", "lost": spill(0.5), "side": -signf(float(here["curve"]))})
	if s >= length():
		done = true
		out.append({"kind": "end"})
	return out
