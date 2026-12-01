class_name RaceRules
extends RefCounted
## Gran's Backfield Derby: the course, the cups, the rival drivers' brains and all the
## scoring. Everything here is pure so it is unit tested without a scene.
## Positions are world x/z as Vector2. Distances along the loop are "s" metres.

const POINTS := [
	Vector2(8, 38.5), Vector2(-8, 38.5), Vector2(-22, 39), Vector2(-30.5, 43), Vector2(-30, 50.5),
	Vector2(-22, 54.5), Vector2(-13, 50.5), Vector2(-4, 45.5), Vector2(5, 48.5), Vector2(14, 54),
	Vector2(26, 53.5), Vector2(33, 47), Vector2(29.5, 40.5), Vector2(20, 38.5),
]
const SAMPLE := 0.5            ## metres between path samples
const HALF_WIDTH := 3.0        ## half the dirt track
const GATE_HALF := 3.7         ## a gate counts this far either side of the middle
const GATES := 8               ## per lap; the last one is the finish line
const LAPS := 2
const PAD_AT := [0.13, 0.52, 0.89]   ## boost pads, as fractions of a lap
const PAD_KICK := 3.6          ## m/s a boost pad adds
const GRID := [Vector2(-1.0, 1.35), Vector2(-1.0, -1.35), Vector2(-3.8, -1.35)]  ## (along, across)

const CUPS := [
	{"name": "Turnip Cup", "medals": [44.0, 49.0, 60.0], "purse": [60, 25, 10],
		"rivals": [
			{"name": "Pip", "model": "Rogue.glb", "build": "pip", "power": 0.88, "line": -0.9},
			{"name": "Bork", "model": "Barbarian.glb", "build": "wagon", "power": 0.82, "line": 0.9},
		]},
	{"name": "Copper Cup", "medals": [35.0, 39.0, 48.0], "purse": [140, 60, 25],
		"rivals": [
			{"name": "Dame Gertrude", "model": "Knight.glb", "build": "tub_motor", "power": 0.9, "line": -0.7},
			{"name": "Bork", "model": "Barbarian.glb", "build": "wagon_motor", "power": 0.86, "line": 0.9},
		]},
	{"name": "Gran's Own Cup", "medals": [29.0, 32.0, 40.0], "purse": [300, 120, 50],
		"rivals": [
			{"name": "Dame Gertrude", "model": "Knight.glb", "build": "flyer", "power": 0.95, "line": -0.7},
			{"name": "Shady Sal", "model": "Rogue_Hooded.glb", "build": "flyer", "power": 0.92, "line": 0.8},
		]},
]
const MEDAL_NAMES := ["none", "bronze", "silver", "gold"]

static var _path := PackedVector2Array()
static var _cum := PackedFloat32Array()
static var _len := 0.0


# ---------------------------------------------------------------- course shape

static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t2 * t)


## The closed centre line, evenly sampled.
static func path() -> PackedVector2Array:
	if not _path.is_empty():
		return _path
	var rough := PackedVector2Array()
	var n := POINTS.size()
	for i in n:
		for k in 24:
			rough.append(_catmull(POINTS[posmod(i - 1, n)], POINTS[i], POINTS[(i + 1) % n], POINTS[(i + 2) % n], k / 24.0))
	var total := 0.0
	for i in rough.size():
		total += rough[i].distance_to(rough[(i + 1) % rough.size()])
	var count := int(total / SAMPLE)
	var step := total / count
	var walked := 0.0
	var next := 0.0
	for i in rough.size():
		var a := rough[i]
		var b := rough[(i + 1) % rough.size()]
		var seg := a.distance_to(b)
		while next < walked + seg and _path.size() < count:
			_path.append(a.lerp(b, (next - walked) / maxf(seg, 0.0001)))
			next += step
		walked += seg
	_len = 0.0
	_cum.clear()
	for i in _path.size():
		_cum.append(_len)
		_len += _path[i].distance_to(_path[(i + 1) % _path.size()])
	return _path


static func length() -> float:
	path()
	return _len


static func point_at(s: float) -> Vector2:
	var p := path()
	var u := fposmod(s, _len) / (_len / p.size())
	var i := int(u) % p.size()
	return p[i].lerp(p[(i + 1) % p.size()], u - floorf(u))


static func tangent_at(s: float) -> Vector2:
	return (point_at(s + 0.6) - point_at(s - 0.6)).normalized()


## Heading in the world's yaw convention (0 = +z).
static func yaw_at(s: float) -> float:
	var t := tangent_at(s)
	return atan2(t.x, t.y)


## Closest spot on the loop: {s, dist}. With a hint it only searches nearby, so a cart can
## never "teleport" to another part of the track.
static func nearest(at: Vector2, hint: float = -1.0, window: float = 12.0) -> Dictionary:
	var p := path()
	var spacing := _len / p.size()
	var from := 0
	var count := p.size()
	if hint >= 0.0:
		from = int(fposmod(hint - window, _len) / spacing)
		count = int(window * 2.0 / spacing) + 2
	var best := INF
	var best_i := 0
	for k in count:
		var i := (from + k) % p.size()
		var d := p[i].distance_squared_to(at)
		if d < best:
			best = d
			best_i = i
	return {"s": _cum[best_i], "dist": sqrt(best)}


## Is this ground part of the track (used to keep trees and grass off it)?
static func on_track(x: float, z: float, margin: float = 0.0) -> bool:
	var reach := HALF_WIDTH + margin
	if x < -34.0 - reach or x > 37.0 + reach or z < 38.0 - reach or z > 56.0 + reach:
		return false
	return float(nearest(Vector2(x, z))["dist"]) < reach


## Signed change in s from a to b, taking the short way round the loop.
static func step_s(a: float, b: float) -> float:
	var d := fposmod(b - a, length())
	return d if d <= _len * 0.5 else d - _len


# ---------------------------------------------------------------- gates and pads

## Gate i (0-based, any lap) stands here. Gate GATES-1 is the finish line at s = 0.
static func gate_s(i: int) -> float:
	return fposmod((posmod(i, GATES) + 1) * length() / GATES, length())


## Did the move from `prev` to `cur` go forwards through gate `i`?
static func crossed_gate(prev: Vector2, cur: Vector2, i: int) -> bool:
	var s := gate_s(i)
	var at := point_at(s)
	var t := tangent_at(s)
	var a := (prev - at).dot(t)
	var b := (cur - at).dot(t)
	if a >= 0.0 or b < 0.0:
		return false
	var hit := prev.lerp(cur, a / (a - b))
	return hit.distance_to(at) <= GATE_HALF


static func pad_s(i: int) -> float:
	return float(PAD_AT[i]) * length()


## Is a cart at `at` on boost pad i (2.6 m wide, 2.4 m long)?
static func on_pad(at: Vector2, i: int) -> bool:
	var s := pad_s(i)
	var rel := at - point_at(s)
	var t := tangent_at(s)
	return absf(rel.dot(t)) < 1.2 and absf(rel.dot(t.orthogonal())) < 1.3


## Starting slot k: world position and yaw. Slot 0 is the player's.
static func grid_slot(k: int) -> Dictionary:
	var g: Vector2 = GRID[k]
	var s := fposmod(g.x, length())
	var t := tangent_at(s)
	return {"pos": point_at(s) + t.orthogonal() * g.y, "yaw": yaw_at(s), "s": s, "back": -g.x}


# ---------------------------------------------------------------- rival drivers

static func design_for(build: String) -> Array:
	var d: Array = SoapDesign.classic()
	match build:
		"pip":
			d.append(SoapDesign.part("balloon", Vector3i(0, 1, -1)))
		"wagon", "wagon_motor":
			for p in d:
				if p["k"] == "wheel":
					p["k"] = "big_wheel"
	if build == "wagon_motor" or build == "tub_motor" or build == "flyer":
		d.append(SoapDesign.part("motor", Vector3i(0, 0, -2)))
	if build == "flyer":
		d.append(SoapDesign.part("motor", Vector3i(0, 0, 2)))
		d.append(SoapDesign.part("spoiler", Vector3i(0, 1, -1)))
		d.append(SoapDesign.part("spoiler", Vector3i(0, 1, 1)))
	return d


## Pure pursuit: aim at a point a little way down the track, and lift off before bends.
## `line` is how far to the side of the middle this driver likes to be.
static func ai_drive(at: Vector2, yaw: float, speed: float, s: float, line: float) -> Dictionary:
	var look := 2.8 + absf(speed) * 0.28
	var aim_t := tangent_at(s + look)
	var aim := point_at(s + look) + aim_t.orthogonal() * line
	var to := aim - at
	var want := atan2(to.x, to.y)
	var off := wrapf(want - yaw, -PI, PI)
	# How sharply the road turns over the next stretch sets a sensible corner speed.
	var bend := absf(tangent_at(s + 1.0).angle_to(tangent_at(s + 4.0 + absf(speed) * 0.7)))
	var limit := lerpf(18.0, 6.2, clampf((bend - 0.25) / 1.1, 0.0, 1.0))
	var throttle := 1.0
	if speed > limit + 2.0:
		throttle = -0.7
	elif speed > limit:
		throttle = 0.0
	return {"steer": clampf(-off * 2.4, -1.0, 1.0), "throttle": throttle}


## Gentle, capped catch-up. `gap` is how many metres the player is ahead of this rival
## (negative: the rival leads, so it eases off a little).
static func catch_up(gap: float) -> float:
	if gap > 4.0:
		return 1.0 + minf((gap - 4.0) / 100.0, 0.14)
	if gap < -8.0:
		return 1.0 - minf((-gap - 8.0) / 150.0, 0.12)
	return 1.0


# ---------------------------------------------------------------- slipstream and start

## Is `me` tucked into the air behind `other`?
static func in_wake(me: Vector2, my_yaw: float, other: Vector2, my_speed: float) -> bool:
	if my_speed < 4.0:
		return false
	var to := other - me
	var d := to.length()
	if d < 1.2 or d > 7.5:
		return false
	return Vector2(sin(my_yaw), cos(my_yaw)).dot(to / d) > 0.9


static func draft_step(charge: float, wake: bool, delta: float) -> float:
	return clampf(charge + (delta / 0.9 if wake else -delta / 0.5), 0.0, 1.0)


## `lead` = how long the throttle had been held when the flag dropped (< 0: not held).
static func start_verdict(lead: float) -> String:
	if lead < 0.0:
		return ""
	if lead <= 0.5:
		return "perfect"
	if lead > 1.6:
		return "flooded"
	return "good"


# ---------------------------------------------------------------- scoring

static func medal_for(time: float, cup: int) -> int:
	var m: Array = CUPS[cup]["medals"]
	if time <= float(m[0]):
		return 3
	if time <= float(m[1]):
		return 2
	if time <= float(m[2]):
		return 1
	return 0


## 1-based finishing place from how many rivals had already finished.
static func place_of(rival_times: Array, time: float) -> int:
	var place := 1
	for t in rival_times:
		if float(t) >= 0.0 and float(t) < time:
			place += 1
	return place


## Full purse for the first paid finish in a cup each day, a quarter of it after that.
static func purse(place: int, cup: int, paid_today: bool) -> int:
	var table: Array = CUPS[cup]["purse"]
	if place < 1 or place > table.size():
		return 0
	var cash := int(table[place - 1])
	return cash / 4 if paid_today else cash


static func format_time(t: float) -> String:
	var tenths := int(round(maxf(t, 0.0) * 10.0))
	if tenths >= 600:
		return "%d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]
	return "%d.%d s" % [tenths / 10, tenths % 10]


static func delta_text(diff: float) -> String:
	return "%s%.1f" % ["+" if diff >= 0.0 else "-", absf(diff)]


# ---------------------------------------------------------------- ghost

const GHOST_STEP := 0.15
const GHOST_MAX := 900   ## frames (about two and a quarter minutes)


## Ghost frames are flat [x, y, z, yaw, ...]. Returns [x, y, z, yaw] at time t, or [].
static func ghost_sample(frames: Array, t: float) -> Array:
	var n := frames.size() / 4
	if n == 0:
		return []
	var u := clampf(t / GHOST_STEP, 0.0, float(n - 1))
	var i := int(u)
	var j := mini(i + 1, n - 1)
	var f := u - i
	return [lerpf(float(frames[i * 4]), float(frames[j * 4]), f),
		lerpf(float(frames[i * 4 + 1]), float(frames[j * 4 + 1]), f),
		lerpf(float(frames[i * 4 + 2]), float(frames[j * 4 + 2]), f),
		lerp_angle(float(frames[i * 4 + 3]), float(frames[j * 4 + 3]), f)]


# ---------------------------------------------------------------- saved record

## Cleans whatever a save file holds into {unlocked, paid, cups: {"0": {...}}}.
static func sanitize_record(raw) -> Dictionary:
	var out := {"unlocked": 0, "wins": 0, "cups": {}}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	out["unlocked"] = clampi(int(raw.get("unlocked", 0)), 0, CUPS.size() - 1)
	out["wins"] = maxi(int(raw.get("wins", 0)), 0)
	var cups = raw.get("cups", {})
	if typeof(cups) != TYPE_DICTIONARY:
		return out
	for key in cups:
		var i := int(str(key))
		var c = cups[key]
		if i < 0 or i >= CUPS.size() or typeof(c) != TYPE_DICTIONARY:
			continue
		var splits: Array = []
		for v in c.get("splits", []):
			splits.append(float(v))
		var ghost: Array = []
		for v in c.get("ghost", []):
			ghost.append(float(v))
		if ghost.size() % 4 != 0 or ghost.size() > GHOST_MAX * 4:
			ghost = []
		out["cups"][str(i)] = {"best": maxf(float(c.get("best", 0.0)), 0.0), "medal": clampi(int(c.get("medal", 0)), 0, 3),
			"paid_day": int(c.get("paid_day", -1)), "splits": splits, "ghost": ghost,
			"design": SoapDesign.sanitize(c.get("design", []))}
	return out


static func cup_entry(record: Dictionary, cup: int) -> Dictionary:
	var key := str(cup)
	if not record["cups"].has(key):
		record["cups"][key] = {"best": 0.0, "medal": 0, "paid_day": -1, "splits": [], "ghost": [], "design": []}
	return record["cups"][key]


## Books a finish into `record`. Returns what happened for the results card:
## {place, medal, cash, new_best, unlocked_cup (index or -1), first_win (bool)}.
static func book_finish(record: Dictionary, cup: int, place: int, time: float, day: int,
		splits: Array, ghost: Array, design: Array) -> Dictionary:
	var e := cup_entry(record, cup)
	var out := {"place": place, "medal": medal_for(time, cup), "cash": purse(place, cup, int(e["paid_day"]) == day),
		"new_best": false, "unlocked_cup": -1, "first_win": false}
	if out["cash"] > 0:
		e["paid_day"] = day
	e["medal"] = maxi(int(e["medal"]), int(out["medal"]))
	if float(e["best"]) <= 0.0 or time < float(e["best"]):
		out["new_best"] = true
		e["best"] = time
		e["splits"] = splits.duplicate()
		e["ghost"] = ghost.duplicate()
		e["design"] = design.duplicate(true)
	if place == 1:
		out["first_win"] = int(record["wins"]) == 0
		record["wins"] = int(record["wins"]) + 1
		if cup == int(record["unlocked"]) and cup + 1 < CUPS.size():
			record["unlocked"] = cup + 1
			out["unlocked_cup"] = cup + 1
	return out
