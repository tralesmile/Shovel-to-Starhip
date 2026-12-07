class_name CheesePress
extends Node3D
## Gran's Cheese Press. Pet your tamed goat once a day for a pail of Goat Milk, mend the press,
## pour in two milks and CRANK it: every [E] tap turns the screw and squeezes the curd, but the
## pressure leaks away on its own. Hold the pointer inside the green band for most of the press
## and you get a Prize Goat Wheel; squeeze too hard and the curd SQUIRTS out of the sides (crumbly
## cheese). Wheels pop out as rolling pick-ups.

const SPOT := Vector3(1.2, 0.0, 9.6)
const MILK_NEEDED := 2
const MILK_CAP := 4
const WHEEL_CAP := 3
const PRESS_SECONDS := 14.0
const TAP_GAIN := 0.2
const TAP_GAP := 0.12
const DECAY := 0.2
const BAND_LO := 0.45
const BAND_HI := 0.75
const SQUIRT_AT := 0.95
const REPAIR := {"plank": 4, "copper_ingot": 1, "stone": 2}
const WOOD := Color(0.6, 0.4, 0.22)
const IRON := Color(0.3, 0.31, 0.36)
const CHEESE := Color(0.98, 0.9, 0.55)

var game: GameState
var repaired := false
var milk := 0                 ## milks poured in (saved)
var pressing := false         ## a press is under way (saved)
var pressure := 0.0
var elapsed := 0.0
var good := 0.0               ## seconds spent inside the green band
var squirts := 0
var wheels: Array = []        ## finished cheese ids waiting (saved)
var made := 0                 ## wheels ever collected (saved)
var _tap_cd := 0.0
var _spin := 0.0
var _spot: Spot
var _tag: Label3D
var _wreck: Node3D
var _working: Node3D
var _screw: Node3D
var _plate: MeshInstance3D
var _needle: Node3D
var _drips: CPUParticles3D
var _squirt_fx: CPUParticles3D
var _curd: MeshInstance3D


class Spot extends Interactable:
	var press: CheesePress

	func get_prompt(g: GameState) -> String:
		return press.prompt(g)

	func interact(g: GameState) -> void:
		press.use(g)


# ---------------------------------------------------------------- pure rules (tested)

## A tamed goat gives a pail once per day (hearts >= 1).
## Pure (tested): which milk in your pockets goes in the press ("" for none). Goat first.
static func milk_in(g: GameState) -> String:
	for id in ["goat_milk", "cow_milk"]:
		if g.count(id) > 0:
			return id
	return ""


static func milkable(tamed: bool, hearts: int, milk_day: int, today: int) -> bool:
	return tamed and hearts >= 1 and milk_day != today


static func pressure_after(p: float, seconds: float) -> float:
	return maxf(0.0, p - DECAY * seconds)


static func tap(p: float) -> float:
	return minf(1.2, p + TAP_GAIN)


static func in_band(p: float) -> bool:
	return p >= BAND_LO and p <= BAND_HI


static func quality(good_s: float, elapsed_s: float) -> float:
	if elapsed_s <= 0.0:
		return 0.0
	return clampf(good_s / elapsed_s, 0.0, 1.0)


static func wheel_for(q: float, squirt_count: int) -> String:
	if squirt_count == 0 and q >= 0.6:
		return "prize_wheel"
	if q >= 0.3 and squirt_count <= 1:
		return "goat_cheese"
	return "crumbly_cheese"


static func missing_parts(g: GameState) -> String:
	var miss: PackedStringArray = []
	for id in REPAIR:
		var short := int(REPAIR[id]) - g.count_with_stash(id)
		if short > 0:
			miss.append("%d %s" % [short, GameState.ITEMS[id]["name"]])
	return ", ".join(miss)


static func repair_text() -> String:
	var parts: PackedStringArray = []
	for id in REPAIR:
		parts.append("%d %s" % [REPAIR[id], GameState.ITEMS[id]["name"]])
	return ", ".join(parts)


static func in_yard(x: float, z: float) -> bool:
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 2.3


# ---------------------------------------------------------------- behaviour

func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Cheese Press (%s)" % repair_text()
		return "Seized-up Cheese Press. Needs %s  (still short: %s)" % [repair_text(), miss]
	if pressing:
		return "[E] CRANK! Keep the needle in the green (%d%%)" % int(quality(good, elapsed) * 100.0)
	if not wheels.is_empty():
		return "[E] Take the cheese (%d)" % wheels.size()
	if milk < MILK_NEEDED and milk_in(g) != "" and milk < MILK_CAP:
		return "[E] Pour in Milk (%d/%d)" % [milk, MILK_NEEDED]
	if milk >= MILK_NEEDED:
		return "[E] Start pressing the curd!"
	return "Cheese Press ready. Pet your goat each morning for milk."


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	if pressing:
		crank()
		return
	if not wheels.is_empty():
		collect()
		return
	if milk < MILK_CAP and milk_in(g) != "" and milk < MILK_NEEDED:
		g.remove_item(milk_in(g), 1)
		pour()
		return
	if milk >= MILK_NEEDED:
		start()
		return
	g.say("The press creaks hopefully. It would like some goat milk.")


func pour() -> bool:
	if not repaired or pressing or milk >= MILK_CAP:
		return false
	milk += 1
	if is_inside_tree():
		Sfx.play_on(self, "splosh", 1.3)
	_refresh()
	return true


func start() -> bool:
	if not repaired or pressing or milk < MILK_NEEDED or wheels.size() >= WHEEL_CAP:
		return false
	milk -= MILK_NEEDED
	pressing = true
	pressure = 0.0
	elapsed = 0.0
	good = 0.0
	squirts = 0
	if is_inside_tree():
		Sfx.play_on(self, "thud", 1.3)
		if game != null:
			game.say("Crank with [E]! Hold the needle in the green.")
	_refresh()
	return true


## One turn of the screw. Returns false when it was too soon after the last one.
func crank() -> bool:
	if not pressing or _tap_cd > 0.0:
		return false
	_tap_cd = TAP_GAP
	pressure = tap(pressure)
	_spin += 0.9
	if is_inside_tree():
		Sfx.play_on(self, "creak", 0.8 + 0.5 * pressure)
		if _drips != null:
			_drips.emitting = pressure > 0.3
	if pressure >= SQUIRT_AT:
		_squirt()
	return true


func _squirt() -> void:
	squirts += 1
	pressure = 0.5
	if is_inside_tree():
		Sfx.play_on(self, "splosh", 1.8)
		Sfx.play_on(self, "squeak", 0.6)
		if _squirt_fx != null:
			_squirt_fx.restart()
			_squirt_fx.emitting = true
		if game != null:
			game.say("SPLOOSH! The curd squirted out the sides.")


## Advances the press. Returns true when a wheel was finished.
func advance(seconds: float) -> bool:
	_tap_cd = maxf(0.0, _tap_cd - seconds)
	if not pressing:
		return false
	elapsed += seconds
	pressure = pressure_after(pressure, seconds)
	if in_band(pressure):
		good += seconds
	if elapsed < PRESS_SECONDS:
		return false
	pressing = false
	var id := wheel_for(quality(good, elapsed), squirts)
	wheels.append(id)
	pressure = 0.0
	if is_inside_tree():
		Sfx.play_on(self, "chime", 1.0 if id == "prize_wheel" else 0.8)
		if game != null:
			game.say("%s is ready! [E] to take it." % GameState.ITEMS[id]["name"])
	_refresh()
	return true


func collect() -> int:
	if not repaired or wheels.is_empty():
		return 0
	var n := wheels.size()
	var host: Node = get_parent()
	if host != null and game != null and is_inside_tree():
		for id in wheels:
			var vel := global_basis * Vector3(randf_range(-1.0, 1.0), randf_range(2.6, 3.6), randf_range(1.6, 2.6))
			Boulder.spawn_ore(host, game, str(id), to_global(Vector3(randf_range(-0.4, 0.4), 1.0, 0.8)), vel, 0.5)
		Sfx.play_on(self, "chime", 1.3)
		game.say("%d cheese%s roll%s off the press." % [n, "" if n == 1 else "s", "s" if n == 1 else ""])
	made += n
	wheels = []
	_refresh()
	return n


func repair(g: GameState) -> bool:
	if repaired or missing_parts(g) != "":
		if not repaired:
			g.say("Still short: %s." % missing_parts(g))
		return false
	for id in REPAIR:
		var need := int(REPAIR[id])
		var from_pockets := mini(need, g.count(id))
		if from_pockets > 0:
			g.remove_item(id, from_pockets)
		if need > from_pockets:
			g.stash[id] = int(g.stash.get(id, 0)) - (need - from_pockets)
			if int(g.stash[id]) <= 0:
				g.stash.erase(id)
	repaired = true
	g.say("The Cheese Press turns again. Bring goat milk (pet your goat each morning).")
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, 1.2, 0)), Color(0.95, 0.9, 0.7), 20, 0.12, 3.0, -1.0, "sphere", 90.0)
	_refresh()
	return true


func _refresh() -> void:
	if _working == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	_curd.visible = pressing or milk > 0
	_tag.text = "GRAN'S CHEESE PRESS\n%s" % ("%d cheeses made" % made if repaired else "(seized: %s)" % repair_text())


func _physics_process(delta: float) -> void:
	if repaired:
		advance(delta)


func _process(delta: float) -> void:
	if _screw == null:
		return
	var p := clampf(pressure, 0.0, 1.0) if pressing else 0.0
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-6.0 * delta)) if not pressing else _spin
	_screw.rotation.y = _spin
	_plate.position.y = 1.35 - 0.3 * p
	_screw.position.y = _plate.position.y + 0.1
	_curd.scale = Vector3(1.0 + 0.1 * p, 1.0 - 0.45 * p, 1.0 + 0.1 * p)
	_curd.position.y = 0.95
	var target := lerpf(-0.9, 0.9, clampf(pressure, 0.0, 1.2) / 1.2)
	_needle.rotation.z = lerpf(_needle.rotation.z, -target, 1.0 - exp(-14.0 * delta))
	if _drips != null and (not pressing or pressure < 0.3):
		_drips.emitting = false


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "milk": milk, "wheels": wheels.duplicate(), "made": made}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	made = int(d.get("made", 0))
	milk = clampi(int(d.get("milk", 0)), 0, MILK_CAP)
	pressing = false
	wheels = []
	for id in d.get("wheels", []):
		if str(id) in ["prize_wheel", "goat_cheese", "crumbly_cheese"] and wheels.size() < WHEEL_CAP:
			wheels.append(str(id))
	_refresh()


func _ready() -> void:
	name = "CheesePress"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	_spot = Spot.new()
	_spot.press = self
	_spot.interact_radius = 2.0
	_spot.position = Vector3(0.0, 0, 1.3)
	add_child(_spot)
	if game != null:
		game.inventory_changed.connect(_refresh)
	_refresh()


# ---------------------------------------------------------------- model

func _put(parent: Node3D, mi: MeshInstance3D, at: Vector3) -> MeshInstance3D:
	mi.position = at
	parent.add_child(mi)
	return mi


func _build() -> void:
	_wreck = Node3D.new()
	_working = Node3D.new()
	add_child(_wreck)
	add_child(_working)
	# Frame: bench, two posts and a cross beam.
	_put(self, Art.box(Vector3(1.4, 0.7, 1.0), WOOD.darkened(0.1)), Vector3(0, 0.35, 0))
	for sx in [-0.6, 0.6]:
		_put(self, Art.box(Vector3(0.14, 1.1, 0.14), WOOD), Vector3(sx, 1.25, -0.35))
	_put(self, Art.box(Vector3(1.4, 0.16, 0.2), WOOD.lightened(0.05)), Vector3(0, 1.85, -0.35))
	# Tub with a curd cheesecloth bundle.
	_put(self, Art.cylinder(0.38, 0.34, 0.36, IRON, 14), Vector3(0, 0.88, 0.1))
	_curd = _put(_working, Art.cylinder(0.3, 0.3, 0.3, CHEESE, 14), Vector3(0, 0.95, 0.1))
	# Screw, plate and crank bar.
	_screw = Node3D.new()
	_screw.position = Vector3(0, 1.45, 0.1)
	_working.add_child(_screw)
	_put(_screw, Art.cylinder(0.05, 0.05, 0.9, IRON.lightened(0.2), 8), Vector3(0, 0.35, 0))
	_put(_screw, Art.box(Vector3(0.8, 0.07, 0.07), WOOD.darkened(0.2)), Vector3(0, 0.55, 0))
	_plate = _put(_working, Art.cylinder(0.33, 0.33, 0.06, WOOD.lightened(0.1), 14), Vector3(0, 1.35, 0.1))
	# Pressure gauge on the front of the bench: a dial with a green band and a needle.
	var dial := _put(_working, Art.cylinder(0.25, 0.25, 0.04, Color(0.95, 0.93, 0.85), 18), Vector3(0, 0.55, 0.52))
	dial.rotation.x = PI * 0.5
	var band := _put(_working, Art.box(Vector3(0.16, 0.05, 0.02), Color(0.2, 0.75, 0.3)), Vector3(0.0, 0.66, 0.55))
	band.rotation.z = 0.0
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 0.55, 0.56)
	_working.add_child(pivot)
	_put(pivot, Art.box(Vector3(0.025, 0.2, 0.02), Color(0.85, 0.15, 0.15)), Vector3(0, 0.09, 0))
	_needle = pivot
	_tag = Art.label("CHEESE PRESS", 44, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 2.6, 0)
	add_child(_tag)
	_drips = FX.emitter(self, Color(1, 0.98, 0.9, 0.85), 10, 0.6, 0.04, Vector3(0.2, 0.02, 0.2), Vector3(0, -6.0, 0), true, "sphere")
	_drips.position = Vector3(0, 0.75, 0.1)
	_drips.emitting = false
	_squirt_fx = FX.emitter(self, Color(1, 0.97, 0.85, 0.9), 22, 0.7, 0.07, Vector3(0.3, 0.05, 0.3), Vector3(0, -5.0, 0), true, "sphere")
	_squirt_fx.position = Vector3(0, 1.0, 0.1)
	_squirt_fx.one_shot = true
	_squirt_fx.explosiveness = 0.95
	_squirt_fx.emitting = false
	# Wreck: a snapped screw lying across the tub.
	_put(_wreck, Art.cylinder(0.05, 0.05, 0.9, IRON, 8), Vector3(0, 1.1, 0.1)).rotation = Vector3(0.0, 0.0, 1.2)
	_put(_wreck, Art.box(Vector3(0.8, 0.07, 0.07), WOOD.darkened(0.3)), Vector3(0.5, 0.1, 1.0)).rotation = Vector3(0, 0.6, 0)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.4, 1.0)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, 0.7, 0)
	add_child(body)
