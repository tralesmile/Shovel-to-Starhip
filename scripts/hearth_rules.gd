class_name HearthRules
extends RefCounted
## Pure rules for fires indoors (all tested). A fire under a roof fills the room with smoke unless
## the room is open enough, or a Stone Chimney stands over the fire. Smoke hangs from the ceiling
## downwards, so you can duck under it.

const FIRE_STYLES := ["campfire", "hearth"]
const MAX_ROOM := 16            ## cells: past this it is a barn, and barns do not fill up
const CEILING := 2.2
const LOWEST_LAYER := 0.75      ## the smoke never quite reaches the floorboards
const STAND_HEAD := 1.55
const CROUCH_HEAD := 0.95
const LEAK_DOOR := 0.45         ## compared with one whole missing wall = 1
const LEAK_WINDOW := 0.2
const LEAK_LOW_WALL := 0.7      ## a fence or half-height stone wall barely holds anything
const SPOTS_FOR_STEP := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## Is there a floor or roof over this cell, above storey `l`?
static func covered(items: Dictionary, cell: Vector2i, l: int) -> bool:
	for it in items.values():
		if (it["kind"] == "roof" or it["kind"] == "floor") and int(it["l"]) > l and BuildGrid.cell_of(it["x"], it["z"]) == cell:
			return true
	return false


## The wall style standing on the shared edge of two neighbouring cells ("" = nothing there).
static func wall_between(items: Dictionary, a: Vector2i, b: Vector2i, l: int) -> String:
	for it in items.values():
		if it["kind"] != "edge" or int(it["l"]) != l:
			continue
		var cells := BuildGrid.edge_cells(it["x"], it["z"], it["r"])
		if cells.has(a) and cells.has(b):
			return str(it["style"])
	return ""


static func leak_of(style: String) -> float:
	match style:
		"plank_wall":
			return 0.0
		"window":
			return LEAK_WINDOW
		"doorway":
			return LEAK_DOOR
		"":
			return 1.0
	return LEAK_LOW_WALL


## Flood the covered cells around a fire. Returns {cells: Array[Vector2i], leak: float}.
## `cells` is empty when the fire is out under the open sky.
static func room_of(items: Dictionary, x: float, z: float, l: int) -> Dictionary:
	var start := BuildGrid.cell_of(x, z)
	if not covered(items, start, l):
		return {"cells": [], "leak": 99.0}
	var cells: Array = [start]
	var leak := 0.0
	var i := 0
	while i < cells.size():
		var c: Vector2i = cells[i]
		i += 1
		for d in SPOTS_FOR_STEP:
			var n: Vector2i = c + d
			var wall := wall_between(items, c, n, l)
			if wall == "plank_wall":
				continue
			if wall == "" and covered(items, n, l):
				if not cells.has(n) and cells.size() < MAX_ROOM:
					cells.append(n)
				continue
			leak += leak_of(wall)
	return {"cells": cells, "leak": leak}


## Is there a Stone Chimney over the fire at (x, z) on storey `l`?
static func flued(items: Dictionary, x: float, z: float, l: int) -> bool:
	var cell := BuildGrid.cell_of(x, z)
	for it in items.values():
		if it["kind"] == "flue" and int(it["l"]) > l and BuildGrid.cell_of(it["x"], it["z"]) == cell:
			return true
	return false


## How thick the room's smoke ends up if the fire keeps burning (0..1).
static func settles_at(burning: bool, has_flue: bool, leak: float, cells: int) -> float:
	if not burning or has_flue or cells <= 0 or cells >= MAX_ROOM:
		return 0.0
	return clampf(1.0 - leak * 0.4, 0.0, 1.0)


## One step towards that thickness: small rooms fill fast, drafts and chimneys clear fast.
static func smoke_step(level: float, target: float, leak: float, has_flue: bool, cells: int, delta: float) -> float:
	var rate := 0.09 / sqrt(maxf(1.0, float(cells)))
	if target < level:
		rate = 0.6 if has_flue else 0.06 + 0.1 * minf(leak, 3.0)
	return move_toward(level, target, rate * delta)


## Height of the underside of the smoke above the floor.
static func layer_height(level: float) -> float:
	return lerpf(CEILING, LOWEST_LAYER, clampf(level, 0.0, 1.0))


## Is a head at this height in the smoke?
static func chokes(level: float, head: float) -> bool:
	return level > 0.2 and head > layer_height(level)


## Seconds between coughs: thicker smoke, more spluttering.
static func cough_gap(level: float) -> float:
	return lerpf(3.2, 1.2, clampf(level, 0.0, 1.0))


## How high the chimney has to poke above its own storey to clear the roof tile it comes through.
static func stack_rise(roof_shape: Array) -> float:
	var count: int = roof_shape[1]
	var ridge := BuildGrid.roof_height((roof_shape[0] + 0.5) * BuildGrid.GRID, count) if count > 0 else 0.0
	return ridge + 0.75


## Is someone standing on the open top of a chimney (so down they go)?
static func over_the_pot(feet: Vector3, pot: Vector3) -> bool:
	return Vector2(feet.x - pot.x, feet.z - pot.z).length() < 0.5 and feet.y > pot.y - 0.25 and feet.y < pot.y + 0.45
