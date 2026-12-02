class_name PickleKeg
extends Node3D
## Gran's Pickle Keg, a barrel on a cradle by the workbench. Mend it, tip in tomatoes, carrots or
## turnips and they ferment while a sight glass of fizzy liquid sloshes: tap [E] to ROCK the barrel
## (faster, but shake too hard and the cork pops early). Finished bottles wait inside until you
## uncork them and they fly out as physical pick-ups worth about three times the raw crop.

const SPOT := Vector3(9.2, 0.0, 9.4)
const SLOTS := 4
const FERMENT_SECONDS := 75.0
const SHAKE_GAIN := 3.5
const SHAKE_GAP := 0.3
const FIZZ_PER_SHAKE := 0.28
const REPAIR := {"plank": 5, "copper_ingot": 1}
const BOTTLES := {"tomato": "tomato_juice", "carrot": "pickled_carrot", "turnip": "pickled_turnip"}
const WOOD := Color(0.6, 0.38, 0.2)
const BAND := Color(0.3, 0.31, 0.36)
const LIQUID_SHADER := preload("res://scripts/shaders/liquid_tube.gdshader")
const TUBE_H := 1.0

var game: GameState
var repaired := false
var brewing: Array = []        ## [{"id": crop, "t": seconds}] (saved)
var bottled: Array = []          ## bottle ids waiting inside (saved)
var made := 0                  ## bottles ever uncorked (saved)
var fizz := 0.0                ## 0..1, rises with shaking, settles on its own
var slosh := Vector2.ZERO      ## liquid tilt spring state
var slosh_v := Vector2.ZERO
var _rock := 0.0
var _rock_v := 0.0
var _shake_cd := 0.0
var _pop_t := 0.0
var _spot: Spot
var _barrel: Node3D
var _cork: MeshInstance3D
var _tube: MeshInstance3D
var _mat: ShaderMaterial
var _bubbles: CPUParticles3D
var _tag: Label3D
var _wreck: Node3D
var _working: Node3D


class Spot extends Interactable:
	var keg: PickleKeg

	func get_prompt(g: GameState) -> String:
		return keg.prompt(g)

	func interact(g: GameState) -> void:
		keg.use(g)


# ---------------------------------------------------------------- pure rules (tested)

static func brewable(id: String) -> bool:
	return BOTTLES.has(id)


static func bottle_for(id: String) -> String:
	return str(BOTTLES.get(id, ""))


static func pocket_item(g: GameState) -> String:
	for id in ["tomato", "carrot", "turnip"]:
		if g.count(id) > 0:
			return id
	return ""


## Damped spring for the liquid surface: returns [position, velocity].
static func slosh_step(x: float, v: float, push: float, dt: float) -> Array:
	v += (-70.0 * x - 3.2 * v + push) * dt
	x = clampf(x + v * dt, -0.6, 0.6)
	return [x, v]


## Fizz after a shake or after `seconds` of settling.
static func fizz_after(f: float, shakes: int, seconds: float) -> float:
	return clampf(f + FIZZ_PER_SHAKE * shakes - 0.22 * seconds, 0.0, 1.2)


static func overfizzed(f: float) -> bool:
	return f >= 1.0


## Glass fill 0..1 from brewing + ready items.
static func fill_for(brewing_count: int, ready_count: int) -> float:
	return clampf(float(brewing_count + ready_count) / float(SLOTS), 0.0, 1.0)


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
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 2.6


# ---------------------------------------------------------------- behaviour

func slots_used() -> int:
	return brewing.size() + bottled.size()


func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Pickle Keg (%s)" % repair_text()
		return "Leaky Pickle Keg. Needs %s  (still short: %s)" % [repair_text(), miss]
	var item := pocket_item(g)
	if item != "" and slots_used() < SLOTS:
		return "[E] Tip a %s into the keg (%d/%d)" % [GameState.ITEMS[item]["name"], slots_used(), SLOTS]
	if not bottled.is_empty():
		return "[E] UNCORK! (%d bottle%s ready)" % [bottled.size(), "" if bottled.size() == 1 else "s"]
	if not brewing.is_empty():
		return "[E] Rock the barrel (fizzing %d%%, shake gently!)" % int(minf(fizz, 1.0) * 100.0)
	return "Pickle Keg ready. Bring tomatoes, carrots or turnips."


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	var item := pocket_item(g)
	if item != "" and slots_used() < SLOTS:
		g.remove_item(item, 1)
		load_item(item)
		return
	if not bottled.is_empty():
		uncork()
		return
	if not brewing.is_empty():
		shake()
		return
	g.say("The keg burps hopefully. It would like a tomato.")
	_rock_v += 2.0


func load_item(id: String) -> bool:
	if not repaired or not brewable(id) or slots_used() >= SLOTS:
		return false
	brewing.append({"id": id, "t": 0.0})
	_rock_v += 1.5
	slosh_v.x += 2.0
	if is_inside_tree():
		Sfx.play_on(self, "splosh", 1.0)
		Sfx.play_on(self, "thud", 1.4)
		FX.burst(self, to_global(Vector3(0, 1.45, 0)), WoodLog.drop_color(id), 8, 0.09, 1.8, -3.0, "sphere", 60.0)
	_refresh()
	return true


## Adds fermenting time to every item. Returns how many bottles finished.
func advance(seconds: float) -> int:
	var done := 0
	var rest: Array = []
	for b in brewing:
		b["t"] = float(b["t"]) + seconds
		if float(b["t"]) >= FERMENT_SECONDS:
			bottled.append(bottle_for(str(b["id"])))
			done += 1
		else:
			rest.append(b)
	brewing = rest
	if done > 0:
		_refresh()
		if is_inside_tree():
			Sfx.play_on(self, "chime", 0.9)
			_pop_t = 0.6
			FX.burst(self, to_global(Vector3(0, 1.75, 0)), Color(1, 1, 0.9), 10, 0.07, 2.4, -1.0, "sphere", 50.0)
			if game != null:
				game.say("Something in the keg has gone gloriously fizzy. [E] to uncork!")
	return done


## One rock of the barrel: speeds things along, but fizzes it up.
func shake() -> bool:
	if not repaired or brewing.is_empty() or _shake_cd > 0.0:
		return false
	_shake_cd = SHAKE_GAP
	fizz = fizz_after(fizz, 1, 0.0)
	_rock_v += 3.0
	slosh_v += Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0))
	advance(SHAKE_GAIN)
	if is_inside_tree():
		Sfx.play_on(self, "splosh", 0.8 + 0.5 * fizz)
		Sfx.play_on(self, "clack", 0.6)
	if overfizzed(fizz):
		pop_cork()
	return true


## The cork shoots off and fizz sprays, costing a few seconds of progress. Harmless and funny.
func pop_cork() -> void:
	fizz = 0.35
	for b in brewing:
		b["t"] = maxf(0.0, float(b["t"]) - 6.0)
	_pop_t = 1.0
	_rock_v -= 4.0
	if is_inside_tree():
		Sfx.play_on(self, "boom", 1.8)
		Sfx.play_on(self, "squeak", 1.4)
		FX.burst(self, to_global(Vector3(0, 1.8, 0)), Color(0.95, 0.9, 0.7), 26, 0.1, 4.0, -4.0, "sphere", 35.0)
		if game != null:
			game.say("POP! You rocked it too hard and the cork went to the moon (a little).")
			game.shake.emit(0.25)


func uncork() -> int:
	if not repaired or bottled.is_empty():
		return 0
	var n := bottled.size()
	var host: Node = get_parent()
	if host != null and game != null and is_inside_tree():
		for id in bottled:
			var vel := global_basis * Vector3(randf_range(-1.6, 1.6), randf_range(4.0, 5.6), randf_range(0.8, 2.4))
			Boulder.spawn_ore(host, game, str(id), to_global(Vector3(randf_range(-0.2, 0.2), 1.9, randf_range(-0.2, 0.2))), vel, 0.5)
		Sfx.play_on(self, "boom", 1.5)
		Sfx.play_on(self, "chime", 1.3)
		FX.burst(self, to_global(Vector3(0, 1.9, 0)), Color(1, 1, 0.92), 30, 0.1, 4.6, -3.0, "sphere", 30.0)
		game.shake.emit(0.2)
		game.say("POP! %d bottle%s fly out of the keg." % [n, "" if n == 1 else "s"])
	made += n
	bottled = []
	_pop_t = 1.0
	_rock_v -= 3.0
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
	g.say("The Pickle Keg holds water again. Tip in a tomato, a carrot or a turnip.")
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, 1.2, 0)), Color(0.9, 0.95, 0.8), 20, 0.12, 3.0, -1.0, "sphere", 90.0)
	_rock_v += 4.0
	_refresh()
	return true


func _refresh() -> void:
	if _working == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	var tint := Color(0.88, 0.22, 0.16)
	var first := ""
	if not brewing.is_empty():
		first = str(brewing[0]["id"])
	elif not bottled.is_empty():
		for k in BOTTLES:
			if BOTTLES[k] == bottled[0]:
				first = k
	if first != "":
		tint = WoodLog.drop_color(first).lerp(Color(0.9, 0.3, 0.2), 0.0)
	_mat.set_shader_parameter("liquid", tint)
	_mat.set_shader_parameter("fill", fill_for(brewing.size(), bottled.size()))
	_tag.text = "GRAN'S PICKLE KEG\n%s" % ("%d bottles made" % made if repaired else "(leaky: %s)" % repair_text())


func _physics_process(delta: float) -> void:
	_shake_cd = maxf(0.0, _shake_cd - delta)
	if not repaired:
		return
	fizz = fizz_after(fizz, 0, delta)
	if not brewing.is_empty():
		advance(delta)


func _process(delta: float) -> void:
	if _barrel == null:
		return
	_pop_t = maxf(0.0, _pop_t - delta * 1.6)
	var sx := slosh_step(slosh.x, slosh_v.x, _rock * -30.0, delta)
	var sz := slosh_step(slosh.y, slosh_v.y, 0.0, delta)
	slosh = Vector2(sx[0], sz[0])
	slosh_v = Vector2(sx[1], sz[1])
	var r := slosh_step(_rock, _rock_v, 0.0, delta)
	_rock = r[0]
	_rock_v = r[1]
	_barrel.rotation.z = _rock * 0.35
	_barrel.rotation.x = slosh.y * 0.08
	_barrel.position.y = 0.0
	_cork.position.y = 1.62 + 0.9 * _pop_t * (1.0 - _pop_t) * 2.0 * (1.0 if _pop_t > 0.0 else 0.0)
	_cork.rotation.z = _pop_t * 6.0
	if _mat != null:
		_mat.set_shader_parameter("tilt", slosh * 1.2)
		_mat.set_shader_parameter("fizz", clampf(fizz + (0.35 if not brewing.is_empty() else 0.0), 0.0, 1.0))
	_bubbles.emitting = repaired and not brewing.is_empty()
	_bubbles.speed_scale = 0.8 + fizz * 2.0


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "brewing": brewing.duplicate(true), "bottled": bottled.duplicate(), "made": made}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	made = int(d.get("made", 0))
	brewing = []
	for b in d.get("brewing", []):
		if b is Dictionary and brewable(str(b.get("id", ""))) and brewing.size() < SLOTS:
			brewing.append({"id": str(b["id"]), "t": clampf(float(b.get("t", 0.0)), 0.0, FERMENT_SECONDS)})
	bottled = []
	for id in d.get("bottled", []):
		if GameState.ITEMS.has(str(id)) and slots_used() < SLOTS:
			bottled.append(str(id))
	_refresh()


func _ready() -> void:
	name = "PickleKeg"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	rotation.y = 0.0
	_build()
	_spot = Spot.new()
	_spot.keg = self
	_spot.interact_radius = 2.0
	_spot.position = Vector3(0.0, 0, 1.2)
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
	# Cradle: two A-frame feet.
	for sx in [-0.55, 0.55]:
		_put(self, Art.box(Vector3(0.14, 0.5, 1.3), Color(0.42, 0.28, 0.17)), Vector3(sx, 0.25, 0))
	_put(self, Art.box(Vector3(1.4, 0.1, 1.5), Color(0.5, 0.5, 0.54)), Vector3(0, 0.05, 0))
	_barrel = Node3D.new()
	_barrel.position = Vector3(0, 0.0, 0)
	add_child(_barrel)
	var staves := Art.cylinder(0.62, 0.62, 1.2, WOOD, 14)
	_put(_barrel, staves, Vector3(0, 1.05, 0))
	var bulge := Art.cylinder(0.7, 0.7, 0.7, WOOD.lightened(0.05), 14)
	_put(_barrel, bulge, Vector3(0, 1.05, 0))
	for y in [0.6, 0.85, 1.25, 1.5]:
		_put(_barrel, Art.cylinder(0.72 if y > 0.8 and y < 1.3 else 0.64, 0.72 if y > 0.8 and y < 1.3 else 0.64, 0.07, BAND, 14), Vector3(0, y, 0))
	_put(_barrel, Art.cylinder(0.55, 0.55, 0.06, WOOD.darkened(0.2), 14), Vector3(0, 1.66, 0))
	_cork = Art.cylinder(0.12, 0.09, 0.16, Color(0.8, 0.6, 0.38), 8)
	_cork.position = Vector3(0.0, 1.62, 0.15)
	_barrel.add_child(_cork)
	# Sight glass tube on the +z face with liquid shader.
	var frame := Art.box(Vector3(0.3, 1.1, 0.12), BAND)
	_put(_barrel, frame, Vector3(0, 1.05, 0.7))
	_tube = Art.cylinder(0.1, 0.1, TUBE_H, Color.WHITE, 10)
	_mat = ShaderMaterial.new()
	_mat.shader = LIQUID_SHADER
	_tube.material_override = _mat
	_put(_barrel, _tube, Vector3(0, 1.05, 0.78))
	var glass := Art.cylinder(0.115, 0.115, TUBE_H + 0.04, Color(0.8, 0.95, 1.0, 0.18), 10)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.8, 0.95, 1.0, 0.2)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.1
	glass.material_override = gm
	_put(_barrel, glass, Vector3(0, 1.05, 0.78))
	_tag = Art.label("PICKLE KEG", 44, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 2.15, 0)
	add_child(_tag)
	_bubbles = FX.emitter(self, Color(1, 1, 1, 0.8), 10, 1.3, 0.06, Vector3(0.1, 0.02, 0.05), Vector3(0, 0.6, 0), true, "sphere")
	_bubbles.position = Vector3(0, 1.7, 0.15)
	_bubbles.emitting = false
	# Wreck: leaning staves.
	_put(_wreck, Art.box(Vector3(0.12, 0.9, 0.1), WOOD.darkened(0.2)), Vector3(0.9, 0.4, 0.5)).rotation = Vector3(0.3, 0.2, 0.8)
	_put(_wreck, Art.box(Vector3(0.12, 0.8, 0.1), WOOD.darkened(0.2)), Vector3(-0.9, 0.3, 0.6)).rotation = Vector3(0.2, -0.3, -0.9)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.7
	cyl.height = 1.6
	cs.shape = cyl
	body.add_child(cs)
	body.position = Vector3(0, 0.9, 0)
	add_child(body)
