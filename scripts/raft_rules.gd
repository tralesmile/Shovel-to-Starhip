class_name RaftRules
extends RefCounted
## Pure rules for Gran's River Raft (tested): the Long River's current, paddle strokes, the sail,
## nudging off banks and rocks, the bob on the water and what floats past.
## Positions are Vector2(x, z). Heading h faces (sin h, cos h), the same as rotation.y.

const SPOT := Vector2(-53.6, 6.0)      ## the landing, on dry-ish ground
const MOOR := Vector2(-59.0, 6.0)      ## where the raft ties up
const MOOR_HEADING := PI               ## nose downstream (north, -z)
const Z_LIMIT := 104.0                 ## beyond this the river is all reeds
const DRAFT := 0.22                    ## water needed under the logs (m)
const HULL_R := 1.35                   ## half length, for the probes
const HULL_W := 0.95                   ## half width

const STROKE := 0.8                    ## seconds per paddle stroke
const HARD_STROKE := 0.6
const PULL := 3.6                      ## m/s^2 at the middle of an easy stroke
const HARD_PULL := 5.2
const BACK := 0.6
const TURN_ACC := 2.6
const TURN_DRAG := 2.4
const FWD_DRAG := 0.55
const SIDE_DRAG := 2.6                 ## the logs hate going sideways
const SAIL_ACC := 2.5

const ROCKS := [[-24.0, 3.5, 1.1], [-47.0, -4.0, 1.4], [33.0, -2.5, 1.0], [-73.0, 1.0, 1.6], [58.0, 3.0, 1.2]]  ## [z, off-centre, radius]


static func centre_x(z: float) -> float:
	return Terrain.RIVER_X - sin(z * 0.06) * 5.0


## The river runs north (towards -z), fastest down the middle and lazy by the banks.
static func current_at(p: Vector2) -> Vector2:
	var along := Vector2(0.3 * cos(p.y * 0.06), -1.0).normalized()
	var off := absf(p.x - centre_x(p.y))
	return along * lerpf(1.35, 0.25, clampf((off - 2.0) / 8.0, 0.0, 1.0))


static func floats(p: Vector2) -> bool:
	return absf(p.y) <= Z_LIMIT and Terrain.height_at(p.x, p.y) < Terrain.WATER_LEVEL - DRAFT


static func rock_at(i: int) -> Vector2:
	var r: Array = ROCKS[i]
	return Vector2(centre_x(r[0]) + float(r[1]), r[0])


## Is the water (with room for the camera) under a scenery hill of this footprint?
static func hill_covers_river(at: Vector2, radii: Vector2, yaw: float) -> bool:
	var z := -Z_LIMIT
	while z <= Z_LIMIT:
		for off in [-12.0, -6.0, 0.0, 6.0, 12.0]:
			# Into the hill's own frame (a turn of `yaw` about Y).
			var d := Vector2(centre_x(z) + off, z) - at
			var local := Vector2(d.x * cos(yaw) - d.y * sin(yaw), d.x * sin(yaw) + d.y * cos(yaw))
			if Vector2(local.x / radii.x, local.y / radii.y).length() < 1.0:
				return true
		z += 3.0
	return false


## The scenery hills are only paint, so any that would sit across the river moves further out.
static func hill_clear_radius(ang: float, r: float, radii: Vector2, yaw: float) -> float:
	for i in 30:
		if not hill_covers_river(Vector2.from_angle(ang) * r, radii, yaw):
			break
		r += 4.0
	return r


static func forward(h: float) -> Vector2:
	return Vector2(sin(h), cos(h))


static func stroke_len(hard: bool) -> float:
	return HARD_STROKE if hard else STROKE


## Thrust during a stroke: nothing at the catch, most in the middle, nothing on the recovery.
static func stroke_thrust(t: float, hard: bool) -> float:
	var u := t / stroke_len(hard)
	if u < 0.0 or u > 0.65:
		return 0.0
	return sin(u / 0.65 * PI) * (HARD_PULL if hard else PULL)


## How full the sail is, 0..1. Dead into the wind it only flaps; a beam reach still pulls.
static func sail_fill(heading: float, wind: Vector2) -> float:
	var d := forward(heading).dot(wind.normalized())
	return clampf((d + 0.35) / 1.35, 0.0, 1.0)


static func new_boat(pos: Vector2, heading: float) -> Dictionary:
	return {"pos": pos, "heading": heading, "vel": Vector2.ZERO, "yaw_rate": 0.0, "stroke": -1.0, "hard": false, "dir": 0.0, "side": 1.0}


## One step. `helm` is (turn, drive), both -1..1; turn > 0 swings the nose to starboard.
## `vel` is speed through the water; the current is added on top. Returns what happened:
## {"stroke": bool (a paddle just went in), "bump": speed of the knock, "kick": Vector2 away from it}.
static func step(b: Dictionary, helm: Vector2, hard: bool, sail: float, wind: Vector2, delta: float) -> Dictionary:
	var ev := {"stroke": false, "bump": 0.0, "kick": Vector2.ZERO}
	var h: float = b["heading"]
	var vel: Vector2 = b["vel"]
	var t: float = b["stroke"]
	if t >= 0.0:
		t += delta
		if t >= stroke_len(b["hard"]):
			t = -1.0
	if t < 0.0 and helm.length() > 0.2:
		t = 0.0
		b["hard"] = hard
		b["dir"] = signf(helm.y) if absf(helm.y) > 0.2 else 0.0
		# Pull on the side opposite the turn; going straight, swap sides.
		b["side"] = signf(helm.x) * -1.0 if absf(helm.x) > 0.2 else -float(b["side"])
		ev["stroke"] = true
	b["stroke"] = t
	if t >= 0.0:
		var push := stroke_thrust(t, b["hard"]) * float(b["dir"])
		if push < 0.0:
			push *= BACK
		vel += forward(h) * push * delta
	var yaw_rate: float = b["yaw_rate"]
	yaw_rate -= helm.x * TURN_ACC * delta
	yaw_rate *= exp(-TURN_DRAG * delta)
	h = wrapf(h + yaw_rate * delta, -PI, PI)
	if sail > 0.0:
		vel += forward(h) * SAIL_ACC * sail_fill(h, wind) * sail * delta
	var fwd := forward(h)
	var side := Vector2(fwd.y, -fwd.x)
	var vf := vel.dot(fwd) * exp(-FWD_DRAG * delta)
	var vs := vel.dot(side) * exp(-SIDE_DRAG * delta)
	vel = fwd * vf + side * vs
	var pos: Vector2 = b["pos"]
	var cur := current_at(pos)
	var ground := vel + cur
	# Banks: probe the bow, stern and both sides; anything aground shoves us back off.
	var away := Vector2.ZERO
	for o in [fwd * HULL_R, -fwd * HULL_R, side * HULL_W, -side * HULL_W]:
		if not floats(pos + o):
			away -= (o as Vector2).normalized()
	for i in ROCKS.size():
		var off := pos - rock_at(i)
		if off.length() < float(ROCKS[i][2]) + HULL_W:
			away += off.normalized()
	if away.length() > 0.01:
		var n := away.normalized()
		var into := -ground.dot(n)
		if into > 0.0:
			ground += n * into * 1.35
			vel = ground - cur
			if into > 0.9:
				ev["bump"] = into
				ev["kick"] = n
		pos += n * 1.2 * delta      # ease free, never stick
	var next := pos + ground * delta
	if floats(next):
		pos = next
	b["pos"] = pos
	b["heading"] = h
	b["vel"] = vel
	b["yaw_rate"] = yaw_rate
	return ev


## The same swell the water shader draws.
static func wave_height(p: Vector2, t: float) -> float:
	return sin(p.x * 0.5 + t * 1.3) * 0.04 + cos(p.y * 0.4 + t) * 0.04


## A damped wobble towards `target`. Returns Vector2(angle, speed).
static func wobble(angle: float, speed: float, target: float, delta: float) -> Vector2:
	var steps := maxi(1, int(ceil(delta / 0.02)))
	var dt := delta / steps
	for i in steps:
		speed += ((target - angle) * 26.0 - speed * 3.2) * dt
		angle += speed * dt
	return Vector2(angle, speed)


## What the river brings. {kind, item ("" = coins), n}
static func flotsam(roll: float) -> Dictionary:
	if roll < 0.32:
		return {"kind": "driftwood", "item": "wood", "n": 2}
	if roll < 0.52:
		return {"kind": "crate", "item": "plank", "n": 3}
	if roll < 0.68:
		return {"kind": "apples", "item": "apple", "n": 2}
	if roll < 0.82:
		return {"kind": "hay", "item": "hay", "n": 3}
	if roll < 0.93:
		return {"kind": "bottle", "item": "", "n": 15 + int((roll - 0.82) * 270.0)}
	if roll < 0.98:
		return {"kind": "duck", "item": "whittled_duck", "n": 1}
	return {"kind": "boot", "item": "gem", "n": 1}
