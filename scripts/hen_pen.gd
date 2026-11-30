class_name HenPen
extends RefCounted
## Pure rules for the Hen House (all tested): which tiles a ring of walls, fences and gates
## shuts in, how a hen walks between them without crossing a fence, and what the nest does.

const MAX_CELLS := 36         ## a bigger "pen" is just a field with a fence somewhere
const MAX_EGGS := 3
const HATCH_EGGS := 2         ## leave this many overnight (with a hen about) and one hatches
const MAX_FLOCK := 8          ## hens plus chicks
const GROW_NIGHTS := 3
const MARGIN := 0.55          ## how far a hen keeps from a fence
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The sides of tiles that a ground-floor wall, fence or gate shuts: {"x,z>x,z": true}.
static func walls(items: Dictionary) -> Dictionary:
	var out := {}
	for it in items.values():
		if it["kind"] != "edge" or int(it["l"]) != 0:
			continue
		var cells := BuildGrid.edge_cells(it["x"], it["z"], it["r"])
		if cells.size() == 2:
			out[_side(cells[0], cells[1])] = true
	return out


static func _side(a: Vector2i, b: Vector2i) -> String:
	var first := a if (a.x < b.x or (a.x == b.x and a.y < b.y)) else b
	var second := b if first == a else a
	return "%d,%d>%d,%d" % [first.x, first.y, second.x, second.y]


static func open(shut: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	return not shut.has(_side(a, b))


## Every tile you can reach from `start` without crossing a wall; empty if it leaks out into
## the world (more than MAX_CELLS tiles).
static func enclosure(shut: Dictionary, start: Vector2i) -> Array:
	var seen := {start: true}
	var todo: Array = [start]
	var i := 0
	while i < todo.size():
		var c: Vector2i = todo[i]
		i += 1
		for d in DIRS:
			var n: Vector2i = c + d
			if not seen.has(n) and open(shut, c, n):
				seen[n] = true
				todo.append(n)
				if todo.size() > MAX_CELLS:
					return []
	return todo


## Tiles to walk through from `a` to `b` inside a pen (both ends included), or [] if you cannot.
static func route(shut: Dictionary, cells: Array, a: Vector2i, b: Vector2i) -> Array:
	if not cells.has(a) or not cells.has(b):
		return []
	var came := {a: a}
	var todo: Array = [a]
	var i := 0
	while i < todo.size():
		var c: Vector2i = todo[i]
		i += 1
		if c == b:
			var out: Array = [b]
			while out[0] != a:
				out.push_front(came[out[0]])
			return out
		for d in DIRS:
			var n: Vector2i = c + d
			if cells.has(n) and not came.has(n) and open(shut, c, n):
				came[n] = c
				todo.append(n)
	return []


## Keep a point a hen's width inside the tile it is in.
static func inside_tile(p: Vector2, cell: Vector2i) -> Vector2:
	var half := BuildGrid.GRID * 0.5 - MARGIN
	var mid := Vector2(cell) * BuildGrid.GRID
	return Vector2(clampf(p.x, mid.x - half, mid.x + half), clampf(p.y, mid.y - half, mid.y + half))


static func cell_centre(c: Vector2i) -> Vector2:
	return Vector2(c) * BuildGrid.GRID


## Settled hens with a home lay a good bit faster than ones trailing round after you.
static func lay_interval(hearts: int) -> float:
	return Critter.egg_interval(hearts) * 0.65


## Does a nest start to hatch overnight? `hens` = hens settled in its pen, `flock` = hens + chicks.
static func will_hatch(eggs: int, hens: int, flock: int) -> bool:
	return eggs >= HATCH_EGGS and hens > 0 and flock < MAX_FLOCK


static func grown(age: int) -> bool:
	return age >= GROW_NIGHTS


## How far the hatching egg rocks `t` seconds into its big moment (radians).
static func egg_wobble(t: float) -> float:
	var k := clampf(t / HatchShow.CRACK_AT, 0.0, 1.0)
	var burst := maxf(0.0, sin(t * 5.2))     # rocks in fits, pauses, rocks harder
	return sin(t * 23.0) * burst * (0.1 + 0.4 * k)


## Where a follower should be: `gap` metres back along the trail its leader walked
## (`trail[0]` is the oldest point, the last one is where the leader is now).
static func trail_point(trail: PackedVector3Array, gap: float) -> Vector3:
	if trail.is_empty():
		return Vector3.ZERO
	var left := gap
	for i in range(trail.size() - 1, 0, -1):
		var seg := trail[i].distance_to(trail[i - 1])
		if seg >= left and seg > 0.0001:
			return trail[i].lerp(trail[i - 1], left / seg)
		left -= seg
	return trail[0]
