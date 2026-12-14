class_name MapRules
extends RefCounted
## Pure rules for Gran's map (tested): the fog-of-war grid, landmarks, pins and the compass.
## World positions are on the ground plane, Vector2(x, z); north is -z.

const HALF := 80.0         ## the map covers -HALF..HALF on both axes
const CELLS := 64
const CELL := HALF * 2.0 / CELLS
const WALK_REVEAL := 13.0
const FAST_REVEAL := 17.0
const SURVEY_REVEAL := 72.0
const MAX_PINS := 6
const PIN_PICK := 3.5      ## clicking this close to a pin takes it away

## id, name, ground position and the colour of its dot.
const LANDMARKS := [
	{"id": "farm", "name": "Your Farm", "at": Vector2(0, 2), "col": Color(0.55, 0.35, 0.12)},
	{"id": "store", "name": "The Store", "at": Vector2(14, 4), "col": Color(0.82, 0.2, 0.18)},
	{"id": "pond", "name": "Fishing Pond", "at": Vector2(-27, 1), "col": Color(0.12, 0.42, 0.75)},
	{"id": "town", "name": "Bumpkin Bay", "at": Vector2(-4, 27), "col": Color(0.5, 0.22, 0.55)},
	{"id": "derby", "name": "Backfield Derby", "at": Vector2(4, 47), "col": Color(0.1, 0.1, 0.1)},
	{"id": "garage", "name": "Soapbox Garage", "at": Vector2(28, -4), "col": Color(0.15, 0.35, 0.8)},
	{"id": "spaceport", "name": "Spaceport", "at": Vector2(34, -28), "col": Color(0.35, 0.38, 0.45)},
	{"id": "windmill", "name": "Old Whirligig", "at": Vector2(49, -20.5), "col": Color(0.86, 0.5, 0.08)},
	{"id": "glowcap", "name": "Glowcap Hollow", "at": Vector2(1, -57), "col": Color(0.05, 0.6, 0.6)},
	{"id": "muncher", "name": "Rock Muncher", "at": Vector2(13, -31), "col": Color(0.4, 0.4, 0.44)},
	{"id": "sawmill", "name": "Gran's Sawmill", "at": Vector2(-11, -28.5), "col": Color(0.62, 0.36, 0.14)},
	{"id": "mine", "name": "Old Mine", "at": Vector2(-22, -25), "col": Color(0.25, 0.22, 0.2)},
	{"id": "river", "name": "The Long River", "at": Vector2(-62, 6), "col": Color(0.1, 0.35, 0.65)},
	{"id": "jumps", "name": "Paddock Jumps", "at": Vector2(51, -13.5), "col": Color(0.9, 0.3, 0.45)},
	{"id": "strongbox", "name": "Mayor's Counting Shed", "at": Vector2(48, 24.5), "col": Color(0.75, 0.55, 0.05)},
]


static func fresh() -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(CELLS * CELLS)
	return g


static func on_map(at: Vector2) -> bool:
	return absf(at.x) < HALF and absf(at.y) < HALF


static func cell_of(at: Vector2) -> Vector2i:
	return Vector2i(clampi(int((at.x + HALF) / CELL), 0, CELLS - 1), clampi(int((at.y + HALF) / CELL), 0, CELLS - 1))


static func cell_center(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * CELL - HALF, (c.y + 0.5) * CELL - HALF)


static func is_seen(grid: PackedByteArray, at: Vector2) -> bool:
	if grid.size() != CELLS * CELLS or not on_map(at):
		return false
	var c := cell_of(at)
	return grid[c.y * CELLS + c.x] != 0


## Uncover a disc. Returns how many new squares were seen (the grid is changed in place).
static func reveal(grid: PackedByteArray, at: Vector2, radius: float) -> int:
	if grid.size() != CELLS * CELLS:
		return 0
	var fresh_cells := 0
	var lo := cell_of(at - Vector2(radius, radius))
	var hi := cell_of(at + Vector2(radius, radius))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var i := y * CELLS + x
			if grid[i] == 0 and cell_center(Vector2i(x, y)).distance_to(at) <= radius:
				grid[i] = 1
				fresh_cells += 1
	return fresh_cells


static func explored(grid: PackedByteArray) -> float:
	return float(CELLS * CELLS - grid.count(0)) / float(CELLS * CELLS)


## The grid as one bit per square, for the save file.
static func encode(grid: PackedByteArray) -> String:
	var bits := PackedByteArray()
	bits.resize(CELLS * CELLS / 8)
	for i in mini(grid.size(), CELLS * CELLS):
		if grid[i] != 0:
			bits[i >> 3] |= 1 << (i & 7)
	return Marshalls.raw_to_base64(bits)


static func decode(text: String) -> PackedByteArray:
	var g := fresh()
	if text.length() != ((CELLS * CELLS / 8 + 2) / 3) * 4:
		return g
	var bits := Marshalls.base64_to_raw(text)
	if bits.size() != CELLS * CELLS / 8:
		return g
	for i in CELLS * CELLS:
		g[i] = (bits[i >> 3] >> (i & 7)) & 1
	return g


## Landmarks inside a freshly looked-at disc that are not in `found` yet.
static func newly_found(found: Array, at: Vector2, radius: float) -> Array:
	var out := []
	for m in LANDMARKS:
		if not found.has(m["id"]) and (m["at"] as Vector2).distance_to(at) <= radius:
			out.append(m["id"])
	return out


static func landmark(id: String) -> Dictionary:
	for m in LANDMARKS:
		if m["id"] == id:
			return m
	return {}


## Click on the map: take away a pin that is there, otherwise add one (oldest goes if full).
## Returns "added", "removed" or "".
static func toggle_pin(pins: Array, at: Vector2) -> String:
	if not on_map(at):
		return ""
	for i in pins.size():
		if Vector2(pins[i][0], pins[i][1]).distance_to(at) <= PIN_PICK:
			pins.remove_at(i)
			return "removed"
	if pins.size() >= MAX_PINS:
		pins.remove_at(0)
	pins.append([snappedf(at.x, 0.1), snappedf(at.y, 0.1)])
	return "added"


static func to_view(at: Vector2, area: Rect2) -> Vector2:
	return area.position + (at + Vector2(HALF, HALF)) / (HALF * 2.0) * area.size


static func from_view(p: Vector2, area: Rect2) -> Vector2:
	return (p - area.position) / area.size * (HALF * 2.0) - Vector2(HALF, HALF)


## Compass bearing in radians: 0 north, +PI/2 east.
static func bearing(from: Vector2, to: Vector2) -> float:
	var d := to - from
	return atan2(d.x, -d.y)


## Bearing the camera looks along, from the player's orbit yaw.
static func heading_of(yaw: float) -> float:
	return wrapf(-yaw, -PI, PI)


## Where on a compass strip (-1 left edge .. 1 right edge) a bearing sits; clamped to the ends.
static func compass_x(heading: float, to: float, half_span: float = PI * 0.5) -> float:
	return clampf(wrapf(to - heading, -PI, PI) / half_span, -1.0, 1.0)
