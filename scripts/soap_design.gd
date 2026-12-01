class_name SoapDesign
extends RefCounted
## Soapbox Garage rules: what parts exist, where they may bolt on, and how a design will
## handle. Everything here is pure, so it is unit tested without any physics.
##
## A design is an Array of {k, x, y, z, r}. The grid is 5 wide (x), 7 long (z, +z is the
## nose) and 3 tall (y). `r` is the facing in quarter turns (only rockets care).

const MIN_CELL := Vector3i(-2, 0, -3)
const MAX_CELL := Vector3i(2, 2, 3)
const CELL := 0.6              ## metres per grid cell
const FARMER_MASS := 40.0      ## the driver sits one cell above the seat's floor
const GRAVITY := 9.8
const BALLOON_LIFT := 150.0    ## newtons each
const MAX_LIFT_FRACTION := 0.82
const ROCKET_THRUST := 620.0
const PEDAL_FORCE := 360.0
const MOTOR_FORCE := 420.0

const ORDER := ["frame", "wheel", "big_wheel", "seat", "motor", "rocket", "balloon", "spring", "spoiler"]

## solid parts can carry other parts. cost is paid only when you have no spare in the bin.
const PARTS := {
	"frame": {"name": "Crate Deck", "mass": 8.0, "solid": true, "cost": {"plank": 1},
		"line": "The bones. Everything bolts to decks."},
	"wheel": {"name": "Cart Wheel", "mass": 4.0, "solid": false, "cost": {"wood": 2},
		"radius": 0.32, "line": "Bolts to the SIDE of a deck. Front ones steer."},
	"big_wheel": {"name": "Wagon Wheel", "mass": 7.0, "solid": false, "cost": {"wood": 2, "plank": 1},
		"radius": 0.47, "line": "Taller ride, shrugs off bumps, a bit lazier to turn."},
	"seat": {"name": "Bathtub Seat", "mass": 10.0, "solid": true, "cost": {"plank": 1, "hay": 1},
		"line": "Where you sit. A ride needs exactly one."},
	"motor": {"name": "Sputter Motor", "mass": 18.0, "solid": true, "cost": {"copper_ingot": 2, "plank": 1},
		"line": "Much more push than pedals. Heavy! Up to three."},
	"rocket": {"name": "Firework Rocket", "mass": 5.0, "solid": false, "cost": {"copper_ingot": 1, "stone": 1},
		"line": "Hold Shift. Pushes where it points, FROM where it sits. [Q] turns it."},
	"balloon": {"name": "Party Balloon", "mass": 0.6, "solid": false, "cost": {"hay": 2, "wood": 1},
		"line": "Goes on top. Each one carries some weight: floaty jumps."},
	"spring": {"name": "Pogo Spring", "mass": 5.0, "solid": true, "cost": {"copper_ingot": 1, "stone": 2},
		"line": "Space: the whole contraption hops."},
	"spoiler": {"name": "Racing Spoiler", "mass": 3.0, "solid": false, "cost": {"plank": 2, "copper_ingot": 1},
		"line": "Goes on top. The faster you go, the harder it grips."},
}

const LIMITS := {"seat": 1, "motor": 3, "rocket": 4, "balloon": 6, "spring": 2, "spoiler": 2}

## What Gran leaves in the parts bin on your first visit.
const STARTER_STOCK := {"frame": 5, "wheel": 4, "seat": 1, "balloon": 1, "rocket": 1}

## "Gran's Classic": the starter soapbox.
const CLASSIC := [
	["frame", 0, 0, -1], ["seat", 0, 0, 0], ["frame", 0, 0, 1],
	["wheel", -1, 0, -1], ["wheel", 1, 0, -1], ["wheel", -1, 0, 1], ["wheel", 1, 0, 1],
]


static func part(k: String, cell: Vector3i, r: int = 0) -> Dictionary:
	return {"k": k, "x": cell.x, "y": cell.y, "z": cell.z, "r": posmod(r, 4)}


static func cell_of(p: Dictionary) -> Vector3i:
	return Vector3i(int(p["x"]), int(p["y"]), int(p["z"]))


## Cell centre relative to the grid origin (floor level of the middle cell).
static func local_pos(cell: Vector3i) -> Vector3:
	return Vector3(cell.x * CELL, cell.y * CELL, cell.z * CELL)


static func in_bounds(c: Vector3i) -> bool:
	return c.x >= MIN_CELL.x and c.x <= MAX_CELL.x and c.y >= MIN_CELL.y and c.y <= MAX_CELL.y \
		and c.z >= MIN_CELL.z and c.z <= MAX_CELL.z


static func index_at(design: Array, c: Vector3i) -> int:
	for i in design.size():
		if cell_of(design[i]) == c:
			return i
	return -1


static func count_of(design: Array, k: String) -> int:
	var n := 0
	for p in design:
		if p["k"] == k:
			n += 1
	return n


static func is_solid(k: String) -> bool:
	return bool(PARTS.get(k, {}).get("solid", false))


static func is_wheel(k: String) -> bool:
	return k == "wheel" or k == "big_wheel"


## Does the part `child` at cell `c` hang on to the solid part at `n`? (n is a face neighbour)
static func attaches(child: String, c: Vector3i, n: Vector3i) -> bool:
	var d := n - c
	if absi(d.x) + absi(d.y) + absi(d.z) != 1:
		return false
	if is_wheel(child):
		return d.x != 0                 # axles run sideways
	if child == "balloon" or child == "spoiler":
		return d.y == -1                # tied on top of something
	return true


## "" when the part may go there, otherwise a short reason for the player.
static func place_problem(design: Array, k: String, c: Vector3i) -> String:
	if not PARTS.has(k):
		return "No such part"
	if not in_bounds(c):
		return "Outside the build deck"
	if index_at(design, c) >= 0:
		return "Something is already there"
	if LIMITS.has(k) and count_of(design, k) >= int(LIMITS[k]):
		return "Only %d of those fit" % int(LIMITS[k])
	if is_wheel(k) and c.y != 0:
		return "Wheels go on the bottom layer"
	if design.is_empty():
		return "" if is_solid(k) and c.y == 0 else "Start with a deck on the bottom layer"
	for p in design:
		if is_solid(p["k"]) and attaches(k, c, cell_of(p)):
			return ""
	if is_wheel(k):
		return "Bolt wheels to the left or right of a deck"
	if k == "balloon":
		return "Balloons tie on top of something solid"
	if k == "spoiler":
		return "Spoilers bolt on top of something solid"
	return "It has to touch a deck (or another solid part)"


## The parts still joined to the main body. The body grows from the seat, or from the first
## solid part if there is no seat. Returns {kept: Array, dropped: Array}.
static func split_connected(design: Array) -> Dictionary:
	var root := -1
	for i in design.size():
		if design[i]["k"] == "seat":
			root = i
			break
		if root < 0 and is_solid(design[i]["k"]):
			root = i
	var seen := {}
	if root >= 0:
		seen[root] = true
		var queue: Array = [root]
		while not queue.is_empty():
			var at: int = queue.pop_back()
			if not is_solid(design[at]["k"]):
				continue
			var here := cell_of(design[at])
			for j in design.size():
				if not seen.has(j) and attaches(design[j]["k"], cell_of(design[j]), here):
					seen[j] = true
					queue.append(j)
	var kept: Array = []
	var dropped: Array = []
	for i in design.size():
		(kept if seen.has(i) else dropped).append(design[i])
	return {"kept": kept, "dropped": dropped}


## Remove the part at a cell. Anything left hanging in mid-air comes off with it.
## Returns {design, removed: Array of part ids}.
static func remove_at(design: Array, c: Vector3i) -> Dictionary:
	var i := index_at(design, c)
	if i < 0:
		return {"design": design.duplicate(true), "removed": []}
	var rest := design.duplicate(true)
	var gone: Array = [rest[i]["k"]]
	rest.remove_at(i)
	var split := split_connected(rest)
	for p in split["dropped"]:
		gone.append(p["k"])
	return {"design": split["kept"], "removed": gone}


## Drops junk from a loaded save: unknown parts, doubled cells, floating bits, extra seats.
static func sanitize(raw) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for p in raw:
		if typeof(p) != TYPE_DICTIONARY or not PARTS.has(p.get("k", "")):
			continue
		var c := Vector3i(int(p.get("x", 99)), int(p.get("y", 99)), int(p.get("z", 99)))
		if not in_bounds(c) or index_at(out, c) >= 0:
			continue
		if LIMITS.has(p["k"]) and count_of(out, p["k"]) >= int(LIMITS[p["k"]]):
			continue
		out.append(part(p["k"], c, int(p.get("r", 0))))
	return split_connected(out)["kept"]


static func classic() -> Array:
	var out: Array = []
	for row in CLASSIC:
		out.append(part(row[0], Vector3i(row[1], row[2], row[3])))
	return out


## Direction a rocket pushes, in vehicle space. r = 0 pushes forward (+z).
static func thrust_dir(r: int) -> Vector3:
	return [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][posmod(r, 4)]


static func total_mass(design: Array, with_driver: bool = true) -> float:
	var m := 0.0
	for p in design:
		m += float(PARTS[p["k"]]["mass"])
	if with_driver and count_of(design, "seat") > 0:
		m += FARMER_MASS
	return m


## Mass-weighted middle of the contraption (vehicle space, y from the bottom layer's centre).
static func centre_of_mass(design: Array, with_driver: bool = true) -> Vector3:
	var sum := Vector3.ZERO
	var m := 0.0
	for p in design:
		var w := float(PARTS[p["k"]]["mass"])
		sum += local_pos(cell_of(p)) * w
		m += w
		if with_driver and p["k"] == "seat":
			sum += (local_pos(cell_of(p)) + Vector3(0, CELL, 0)) * FARMER_MASS
			m += FARMER_MASS
	return sum / m if m > 0.0 else Vector3.ZERO


static func drive_force(design: Array) -> float:
	return PEDAL_FORCE + MOTOR_FORCE * count_of(design, "motor")


static func top_speed(design: Array) -> float:
	var motors := count_of(design, "motor")
	return 9.0 if motors == 0 else 12.5 + 2.5 * motors


## Fraction of the weight the balloons carry.
static func lift_fraction(design: Array) -> float:
	var weight := total_mass(design) * GRAVITY
	if weight <= 0.0:
		return 0.0
	return minf(MAX_LIFT_FRACTION, count_of(design, "balloon") * BALLOON_LIFT / weight)


## Everything the stats panel and the physics need to know.
## track = widest sideways spread of wheels, base = nose-to-tail spread (metres).
static func stats(design: Array) -> Dictionary:
	var lo := Vector3(99, 99, 99)
	var hi := Vector3(-99, -99, -99)
	var wheels := 0
	var drop := 0.0
	for p in design:
		if is_wheel(p["k"]):
			var at := local_pos(cell_of(p))
			lo = lo.min(at)
			hi = hi.max(at)
			wheels += 1
			drop += float(PARTS[p["k"]]["radius"])
	var com := centre_of_mass(design)
	var radius := drop / wheels if wheels > 0 else 0.3
	var height := com.y + radius            # how high the weight rides above the road
	var track: float = hi.x - lo.x if wheels > 0 else 0.0
	var base: float = hi.z - lo.z if wheels > 0 else 0.0
	# How far the weight is from the nearest edge of the wheel footprint, sideways and fore-aft.
	var side := 0.0
	var fore := 0.0
	if wheels > 0:
		side = maxf(0.0, minf(com.x - lo.x, hi.x - com.x))
		fore = maxf(0.0, minf(com.z - lo.z, hi.z - com.z))
	var tip := rad_to_deg(atan2(side, maxf(height, 0.05)))
	var pitch := rad_to_deg(atan2(fore, maxf(height, 0.05)))
	var mass := total_mass(design)
	return {"mass": mass, "com": com, "wheels": wheels, "track": track, "base": base,
		"tip_deg": tip, "pitch_deg": pitch, "force": drive_force(design), "top": top_speed(design),
		"accel": drive_force(design) / maxf(mass, 1.0), "lift": lift_fraction(design),
		"rockets": count_of(design, "rocket"), "springs": count_of(design, "spring"),
		"wings": count_of(design, "spoiler")}


const SPOILER_GRIP := 0.28     ## extra tyre grip per spoiler at full speed
const SPOILER_FULL_SPEED := 11.0


## How much more the tyres grip at this speed: spoilers only work when the air is moving.
static func grip_mult(wings: int, speed: float) -> float:
	return 1.0 + SPOILER_GRIP * wings * clampf((absf(speed) - 3.0) / (SPOILER_FULL_SPEED - 3.0), 0.0, 1.0)


## Off-centre rocket push as a yaw lever arm in metres (+ = shoves the nose round).
static func rocket_spin(design: Array) -> float:
	var com := centre_of_mass(design)
	var spin := 0.0
	var n := 0
	for p in design:
		if p["k"] == "rocket":
			var at := local_pos(cell_of(p)) - com
			var f := thrust_dir(int(p["r"]))
			spin += at.z * f.x - at.x * f.z
			n += 1
	return spin / n if n > 0 else 0.0


## One cheerful sentence about the biggest problem (or virtue) of a design.
static func verdict(design: Array) -> String:
	if count_of(design, "seat") == 0:
		return "Needs a Bathtub Seat. Standing is not a driving position."
	var s := stats(design)
	if s["wheels"] == 0:
		return "No wheels: technically a sledge. It will scrape, bravely."
	if s["wheels"] < 3:
		return "Fewer than three wheels. Expect to meet the ground."
	if s["pitch_deg"] < 8.0:
		return "The weight hangs past the wheels. Wheelies (or nose-dives) ahoy."
	if s["tip_deg"] < 22.0:
		return "TIPPY! Spread the wheels wider or build it lower."
	if absf(rocket_spin(design)) > 0.25 and s["rockets"] > 0:
		return "Rockets are off-centre. Light them and you will pirouette."
	if s["lift"] > 0.5:
		return "Light as a rumour. Huge floaty jumps."
	if s["accel"] > 8.0:
		return "A proper hooligan. Gran would not approve. Gran would borrow it."
	if s["tip_deg"] > 38.0:
		return "Rock steady. Corners like it is on rails."
	return "Roadworthy! In the broadest possible sense."


# ---------------------------------------------------------------- the parts bin

## What you would have to pay for one more `k`: {} when a spare is in the bin.
static func price_of(k: String, stock: Dictionary) -> Dictionary:
	if int(stock.get(k, 0)) > 0:
		return {}
	return (PARTS[k]["cost"] as Dictionary).duplicate()


static func cost_text(cost: Dictionary, names: Dictionary) -> String:
	var bits: PackedStringArray = []
	for id in cost:
		bits.append("%d %s" % [int(cost[id]), names.get(id, {}).get("name", id)])
	return ", ".join(bits)


## Take one part out of the bin, building it from pockets + chest if the bin is empty.
static func take_part(k: String, game: GameState) -> bool:
	if int(game.soap_stock.get(k, 0)) > 0:
		game.soap_stock[k] = int(game.soap_stock[k]) - 1
		return true
	var cost: Dictionary = PARTS[k]["cost"]
	for id in cost:
		if game.count_with_stash(id) < int(cost[id]):
			return false
	for id in cost:
		var need := int(cost[id])
		var pocket := mini(need, game.count(id))
		if pocket > 0:
			game.remove_item(id, pocket)
		if need > pocket:
			game.stash[id] = int(game.stash.get(id, 0)) - (need - pocket)
			if int(game.stash[id]) <= 0:
				game.stash.erase(id)
	return true


## Parts always go back in the bin whole, so pulling a design apart never creates materials.
static func return_part(k: String, game: GameState) -> void:
	game.soap_stock[k] = int(game.soap_stock.get(k, 0)) + 1


## Swap the whole build for `target`. The old parts go back in the bin first and nothing
## changes unless every part of the new one can be had. Returns "" or what is missing.
static func apply_blueprint(target: Array, game: GameState) -> String:
	if target.is_empty():
		return "No blueprint saved yet."
	var bin: Dictionary = game.soap_stock.duplicate()
	for p in game.soap_design:
		bin[p["k"]] = int(bin.get(p["k"], 0)) + 1
	var need := {}
	for p in target:
		var k: String = p["k"]
		if int(bin.get(k, 0)) > 0:
			bin[k] = int(bin[k]) - 1
		else:
			for id in PARTS[k]["cost"]:
				need[id] = int(need.get(id, 0)) + int(PARTS[k]["cost"][id])
	var short := {}
	for id in need:
		if game.count_with_stash(id) < int(need[id]):
			short[id] = int(need[id]) - game.count_with_stash(id)
	if not short.is_empty():
		return "Still need " + cost_text(short, GameState.ITEMS) + "."
	for p in game.soap_design:
		return_part(p["k"], game)
	game.soap_design = []
	for p in target:
		take_part(p["k"], game)
		game.soap_design.append(p.duplicate())
	return ""


# ---------------------------------------------------------------- jumping

const JUMP_PRIZES := [[5.0, 25, "A Respectable Hop"], [9.0, 60, "Airborne Turnip Farmer"], [14.0, 150, "Gran Saw That From The Porch"]]


## Prizes newly earned by improving the best jump from `old` to `new` metres.
static func prizes_between(old: float, new: float) -> Array:
	var out: Array = []
	for p in JUMP_PRIZES:
		if old < float(p[0]) and new >= float(p[0]):
			out.append(p)
	return out
