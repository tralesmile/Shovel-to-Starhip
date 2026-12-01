class_name ZipMath
extends RefCounted
## Pure zipline maths (tested). A rope runs from `a` to `b` and sags in the middle; the rider is
## a bead on it. `t` is 0 at a and 1 at b, `v` is metres per second (positive toward b).

const HANG := 2.0          ## the farmer's feet dangle this far under the rope
const GRAVITY := 9.8
const DRAG := 0.011        ## air drag, per metre
const FRICTION := 0.35     ## pulley friction, m/s per second
const PUSH_ACCEL := 2.0    ## hand-over-hand: enough on the flat, not up a steep line
const PUSH_MAX := 4.5      ## hauling cannot make you faster than this
const BRAKE_ACCEL := 11.0
const KICK := 3.0          ## push-off speed from the post
const FAST_ARRIVAL := 8.0  ## above this the end bumper throws you back
const BUMPER_KEEP := 0.32
const MIN_SPAN := 5.0
const MAX_SPAN := 45.0
const MAX_SLOPE := 0.8


static func sag_for(a: Vector3, b: Vector3) -> float:
	return clampf(a.distance_to(b) * 0.02, 0.05, 1.0)


static func length_of(a: Vector3, b: Vector3) -> float:
	return maxf(a.distance_to(b), 0.01)


static func point(a: Vector3, b: Vector3, t: float) -> Vector3:
	var p := a.lerp(b, t)
	p.y -= sag_for(a, b) * 4.0 * t * (1.0 - t)
	return p


## Rise per metre travelled toward b at t.
static func slope(a: Vector3, b: Vector3, t: float) -> float:
	var l := length_of(a, b)
	return clampf((b.y - a.y - sag_for(a, b) * 4.0 * (1.0 - 2.0 * t)) / l, -0.95, 0.95)


## One tick of the ride. `push` is -1..1 along the direction of travel `facing` (+1 toward b):
## positive hauls, negative brakes. Returns {t, v, end} where end is -1, 0 (still riding) or 1.
static func step(a: Vector3, b: Vector3, t: float, v: float, facing: int, push: float, delta: float) -> Dictionary:
	var l := length_of(a, b)
	v += -GRAVITY * slope(a, b, t) * delta
	v -= v * absf(v) * DRAG * delta
	var f := float(facing)
	if push > 0.0 and v * f < PUSH_MAX:
		v = move_toward(v, PUSH_MAX * f, PUSH_ACCEL * push * delta)
	elif push < 0.0:
		v = move_toward(v, 0.0, BRAKE_ACCEL * -push * delta)
	v = move_toward(v, 0.0, FRICTION * delta)
	t += v * delta / l
	var end := 0
	if t >= 1.0 and v > 0.0:
		end = 1
	elif t <= 0.0 and v < 0.0:
		end = -1
	return {"t": clampf(t, 0.0, 1.0), "v": v, "end": end}


## May these two rope tops be joined?
static func can_link(a: Vector3, b: Vector3) -> bool:
	var flat := Vector2(b.x - a.x, b.z - a.z).length()
	return flat >= MIN_SPAN and flat <= MAX_SPAN and absf(b.y - a.y) <= flat * MAX_SLOPE


## Which posts are roped together. `posts` is [{top: Vector3, tall: bool}] in build order.
## Each tall post, oldest first, takes the nearest free post it can reach. Returns [i, j] pairs.
static func link_posts(posts: Array) -> Array:
	var used := {}
	var out := []
	for i in posts.size():
		if not posts[i]["tall"] or used.has(i):
			continue
		var best := -1
		var best_d := INF
		for j in posts.size():
			if j == i or used.has(j) or not can_link(posts[i]["top"], posts[j]["top"]):
				continue
			var d: float = (posts[i]["top"] as Vector3).distance_to(posts[j]["top"])
			if d < best_d:
				best = j
				best_d = d
		if best >= 0:
			used[i] = true
			used[best] = true
			out.append([i, best])
	return out
