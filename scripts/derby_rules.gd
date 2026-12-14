class_name DerbyRules
extends RefCounted
## Pure rules for Gran's Pond Derby (run 102): which days it runs, the rivals' catches,
## best-three scoring, the standings, the prizes and the weighing scale's spring.

const FIRST_DAY := 3
const EVERY := 4               ## days between derbies: 3, 7, 11...
const OPEN := 0.25             ## 6 AM
const CLOSE := 0.83            ## about 8 PM
const LENGTH := 150.0          ## seconds of fishing
const KEEP := 3                ## only your three longest fish count
const PRIZES := [150, 70, 35, 5]
## name, model, seconds between catches, shortest cm, longest cm
const RIVALS := [
	{"name": "Pip", "model": "Rogue.glb", "gap": [16.0, 26.0], "cm": [8, 46]},
	{"name": "Gertrude", "model": "Mage.glb", "gap": [30.0, 44.0], "cm": [26, 56]},
	{"name": "Bork", "model": "Knight.glb", "gap": [42.0, 62.0], "cm": [32, 70]},
]


static func is_derby_day(day: int) -> bool:
	return day >= FIRST_DAY and (day - FIRST_DAY) % EVERY == 0


static func next_derby(day: int) -> int:
	if day <= FIRST_DAY:
		return FIRST_DAY
	var past := (day - FIRST_DAY) % EVERY
	return day if past == 0 else day + EVERY - past


static func open_now(time_of_day: float) -> bool:
	return time_of_day >= OPEN and time_of_day <= CLOSE


## Every catch each rival will make today, fixed when the whistle blows: [[[t, cm], ...], ...]
static func schedule(day: int) -> Array:
	var out := []
	for i in RIVALS.size():
		var r: Dictionary = RIVALS[i]
		var rng := RandomNumberGenerator.new()
		rng.seed = day * 977 + i * 131 + 7
		var list := []
		var t := rng.randf_range(8.0, float(r["gap"][1]))
		while t < LENGTH:
			var k := pow(rng.randf(), 1.4)
			list.append([t, int(round(lerpf(float(r["cm"][0]), float(r["cm"][1]), k)))])
			t += rng.randf_range(float(r["gap"][0]), float(r["gap"][1]))
		out.append(list)
	return out


static func caught_by(list: Array, elapsed: float) -> Array:
	var out: Array = []
	for c in list:
		if float(c[0]) <= elapsed:
			out.append(int(c[1]))
	return out


## Sum of the KEEP longest.
static func score(lengths: Array) -> int:
	var s := lengths.duplicate()
	s.sort()
	s.reverse()
	var n := 0
	for i in mini(KEEP, s.size()):
		n += int(s[i])
	return n


## What a new fish does to your basket: "in" (there was room), "bumps" (it knocks a
## smaller one out) or "small" (not worth a place).
static func verdict(basket: Array, cm: int) -> String:
	if basket.size() < KEEP:
		return "in"
	return "bumps" if score(basket + [cm]) > score(basket) else "small"


## [[name, score], ...] best first. A tie goes to you: Gran is the judge.
static func standings(mine: Array, sched: Array, elapsed: float) -> Array:
	var rows := [["You", score(mine)]]
	for i in sched.size():
		rows.append([str(RIVALS[i]["name"]), score(caught_by(sched[i], elapsed))])
	rows.sort_custom(func(a, b):
		if int(a[1]) != int(b[1]):
			return int(a[1]) > int(b[1])
		return str(a[0]) == "You")
	return rows


static func place(rows: Array) -> int:
	for i in rows.size():
		if str(rows[i][0]) == "You":
			return i + 1
	return rows.size()


static func board_text(rows: Array) -> String:
	var lines := PackedStringArray()
	for i in rows.size():
		lines.append("%d. %s  %d cm" % [i + 1, rows[i][0], int(rows[i][1])])
	return "\n".join(lines)


## One step of the damped spring under the scale pan. Returns [position, velocity].
static func spring(pos: float, vel: float, target: float, delta: float) -> Array:
	var d := minf(delta, 1.0 / 30.0)
	vel += ((target - pos) * 130.0 - vel * 6.5) * d
	return [pos + vel * d, vel]
