class_name Constellations
extends RefCounted
## Gran's three made-up constellations. Pure data for the sky shader plus the name lookup (tested).

const NAMES := ["The Goat", "The Shovel", "The Rocket"]
const BLURBS := [
	"The Goat! Two horns and an attitude.",
	"The Shovel! Of course there is one.",
	"The Rocket! Somebody up there believes in you.",
]
# Stars as [azimuth deg, elevation deg]; edges as index pairs.
const STARS := [
	[[20, 40], [28, 52], [36, 44], [44, 52], [52, 40], [36, 30]],
	[[100, 30], [100, 45], [100, 60], [94, 68], [106, 68], [100, 74]],
	[[200, 35], [200, 50], [200, 65], [194, 32], [206, 32], [200, 72]],
]
const EDGES := [
	[[0, 1], [1, 2], [2, 3], [3, 4], [2, 5]],
	[[0, 1], [1, 2], [2, 3], [2, 4], [3, 5], [4, 5]],
	[[0, 1], [1, 2], [2, 5], [0, 3], [0, 4]],
]
const MAX_SEGS := 16


static func dir(az_deg: float, el_deg: float) -> Vector3:
	var a := deg_to_rad(az_deg)
	var e := deg_to_rad(el_deg)
	return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)).normalized()


static func star_dir(c: int, i: int) -> Vector3:
	var s: Array = STARS[c][i]
	return dir(float(s[0]), float(s[1]))


## Segment endpoints for the shader, padded to MAX_SEGS. Returns {a, b, n}.
static func segments() -> Dictionary:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for c in STARS.size():
		for e in EDGES[c]:
			a.append(star_dir(c, int(e[0])))
			b.append(star_dir(c, int(e[1])))
	var n := a.size()
	while a.size() < MAX_SEGS:
		a.append(Vector3.UP)
		b.append(Vector3.UP)
	return {"a": a, "b": b, "n": n}


## Index of the constellation whose centre is closest to `look`, or -1 if none is within ~35 degrees.
static func nearest(look: Vector3) -> int:
	var best := -1
	var best_dot := cos(deg_to_rad(35.0))
	var l := look.normalized()
	for c in STARS.size():
		var centre := Vector3.ZERO
		for i in STARS[c].size():
			centre += star_dir(c, i)
		var d := l.dot(centre.normalized())
		if d > best_dot:
			best_dot = d
			best = c
	return best
