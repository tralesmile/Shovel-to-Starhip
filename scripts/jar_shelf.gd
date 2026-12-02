class_name JarShelf
extends Node3D
## Gran's Preserves Shelf: three jars. Mend it, pack a tomato, carrot or turnip into each and they
## pickle on their own, but the lids slowly BULGE with gas. Press [E] while a lid is swollen to
## burp it (hiss!). Burp two or more with no pops and the jar becomes a Reserve worth about 1.6x.
## Wait too long and the lid pops off with a clatter and the jar is merely ordinary.

const SPOT := Vector3(4.8, 0.0, 9.0)
const SLOTS := 3
const JAR_SECONDS := 60.0
const GAS_PER_SEC := 1.0 / 16.0
const BURP_MIN := 0.55
const REPAIR := {"plank": 4, "stone": 2}
const JARS := {"tomato": ["tomato_jam", "tomato_jam_reserve"], "carrot": ["carrot_chutney", "carrot_chutney_reserve"], "turnip": ["turnip_relish", "turnip_relish_reserve"]}
const WOOD := Color(0.62, 0.42, 0.24)
const LIQUID_SHADER := preload("res://scripts/shaders/liquid_tube.gdshader")

var game: GameState
var repaired := false
var packing: Array = []    ## [{"id": crop, "t": s, "gas": 0..1, "burps": n, "pops": n}] (saved)
var jarred: Array = []     ## finished jar item ids waiting on the shelf (saved)
var made := 0              ## jars ever collected (saved)
var _spot: Spot
var _tag: Label3D
var _wreck: Node3D
var _working: Node3D
var _lids: Array = []
var _mats: Array = []
var _hiss: CPUParticles3D
var _bulge := [0.0, 0.0, 0.0]
var _bulge_v := [0.0, 0.0, 0.0]


class Spot extends Interactable:
	var shelf: JarShelf

	func get_prompt(g: GameState) -> String:
		return shelf.prompt(g)

	func interact(g: GameState) -> void:
		shelf.use(g)


# ---------------------------------------------------------------- pure rules (tested)

static func packable(id: String) -> bool:
	return JARS.has(id)


## The item a finished jar becomes. Reserve needs 2+ burps and no pops.
static func jar_for(crop: String, burps: int, pops: int) -> String:
	if not JARS.has(crop):
		return ""
	return str(JARS[crop][1 if is_reserve(burps, pops) else 0])


static func is_reserve(burps: int, pops: int) -> bool:
	return burps >= 2 and pops == 0


## Gas after `seconds` of ripening.
static func gas_after(gas: float, seconds: float) -> float:
	return clampf(gas + GAS_PER_SEC * seconds, 0.0, 1.0)


static func burpable(gas: float) -> bool:
	return gas >= BURP_MIN


static func pocket_item(g: GameState) -> String:
	for id in ["tomato", "carrot", "turnip"]:
		if g.count(id) > 0:
			return id
	return ""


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
	return packing.size() + jarred.size()


## Index of the jar with the most swollen lid that can be burped, or -1.
func swollen() -> int:
	var best := -1
	var g := 0.0
	for i in packing.size():
		var gas := float(packing[i]["gas"])
		if burpable(gas) and gas > g:
			g = gas
			best = i
	return best


func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Jar Shelf (%s)" % repair_text()
		return "Wobbly Jar Shelf. Needs %s  (still short: %s)" % [repair_text(), miss]
	if swollen() >= 0:
		return "[E] BURP THE LID! (it is swelling)"
	var item := pocket_item(g)
	if item != "" and slots_used() < SLOTS:
		return "[E] Pack a %s into a jar (%d/%d)" % [GameState.ITEMS[item]["name"], slots_used(), SLOTS]
	if not jarred.is_empty():
		return "[E] Take the finished jars (%d)" % jarred.size()
	if not packing.is_empty():
		return "Jars are pickling. Watch the lids!"
	return "Jar Shelf ready. Bring tomatoes, carrots or turnips."


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	if swollen() >= 0:
		burp()
		return
	var item := pocket_item(g)
	if item != "" and slots_used() < SLOTS:
		g.remove_item(item, 1)
		pack(item)
		return
	if not jarred.is_empty():
		collect()
		return
	g.say("The jars rattle hopefully. They would like a vegetable.")


func pack(id: String) -> bool:
	if not repaired or not packable(id) or slots_used() >= SLOTS:
		return false
	packing.append({"id": id, "t": 0.0, "gas": 0.0, "burps": 0, "pops": 0})
	if is_inside_tree():
		Sfx.play_on(self, "thud", 1.5)
		Sfx.play_on(self, "splosh", 1.2)
		_bulge_v[mini(packing.size() - 1, 2)] -= 2.0
	_refresh()
	return true


## Ripens every jar and builds up gas. Returns how many jars finished.
func advance(seconds: float) -> int:
	var done := 0
	var rest: Array = []
	for j in packing:
		j["t"] = float(j["t"]) + seconds
		j["gas"] = gas_after(float(j["gas"]), seconds)
		if float(j["gas"]) >= 1.0:
			j["gas"] = 0.4
			j["pops"] = int(j["pops"]) + 1
			_on_pop(packing.find(j))
		if float(j["t"]) >= JAR_SECONDS:
			jarred.append(jar_for(str(j["id"]), int(j["burps"]), int(j["pops"])))
			done += 1
		else:
			rest.append(j)
	packing = rest
	if done > 0:
		_refresh()
		if is_inside_tree():
			Sfx.play_on(self, "chime", 1.1)
			if game != null:
				game.say("A jar has finished pickling. [E] to take it.")
	return done


## Burps the most swollen lid. Returns true when one was vented.
func burp() -> bool:
	var i := swollen()
	if i < 0:
		return false
	packing[i]["gas"] = 0.0
	packing[i]["burps"] = int(packing[i]["burps"]) + 1
	packing[i]["t"] = float(packing[i]["t"]) + 3.0
	if i < 3:
		_bulge_v[i] -= 5.0
	if is_inside_tree():
		Sfx.play_on(self, "squeak", 0.7)
		Sfx.play_on(self, "splosh", 1.6)
		if _hiss != null:
			_hiss.position = Vector3(-0.7 + 0.7 * i, 1.8, 0.15)
			_hiss.restart()
			_hiss.emitting = true
		if game != null and int(packing[i]["burps"]) == 2:
			game.say("Pssshhh! That jar is turning into a Reserve.")
	return true


func _on_pop(i: int) -> void:
	if i >= 0 and i < 3:
		_bulge_v[i] += 9.0
	if is_inside_tree():
		Sfx.play_on(self, "boom", 1.9)
		Sfx.play_on(self, "clack", 1.2)
		FX.burst(self, to_global(Vector3(-0.7 + 0.7 * maxi(i, 0), 1.9, 0.1)), Color(1, 0.95, 0.8), 14, 0.08, 3.2, -4.0, "sphere", 40.0)
		if game != null:
			game.say("PLINK! A lid popped off. That jar is only ordinary now.")


func collect() -> int:
	if not repaired or jarred.is_empty():
		return 0
	var n := jarred.size()
	var host: Node = get_parent()
	if host != null and game != null and is_inside_tree():
		for id in jarred:
			var vel := global_basis * Vector3(randf_range(-1.4, 1.4), randf_range(3.6, 5.0), randf_range(0.8, 2.2))
			Boulder.spawn_ore(host, game, str(id), to_global(Vector3(randf_range(-0.5, 0.5), 1.7, 0.2)), vel, 0.5)
		Sfx.play_on(self, "chime", 1.4)
		FX.burst(self, to_global(Vector3(0, 1.8, 0.2)), Color(1, 1, 0.9), 20, 0.09, 3.6, -3.0, "sphere", 40.0)
		game.say("%d jar%s hop off the shelf." % [n, "" if n == 1 else "s"])
	made += n
	jarred = []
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
	g.say("The Jar Shelf stands straight. Pack a tomato, a carrot or a turnip, then watch the lids.")
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, 1.2, 0)), Color(0.9, 0.95, 0.8), 20, 0.12, 3.0, -1.0, "sphere", 90.0)
	_refresh()
	return true


func _jar_color(i: int) -> Color:
	if i < packing.size():
		return WoodLog.drop_color(str(packing[i]["id"]))
	var k := i - packing.size()
	if k < jarred.size():
		for crop in JARS:
			if jarred[k] in JARS[crop]:
				return WoodLog.drop_color(crop)
	return Color(0, 0, 0, 0)


func _refresh() -> void:
	if _working == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	for i in SLOTS:
		var c := _jar_color(i)
		_mats[i].set_shader_parameter("liquid", Color(c.r, c.g, c.b, 1.0))
		_mats[i].set_shader_parameter("fill", 0.0 if c.a == 0.0 else 0.85)
	_tag.text = "GRAN'S JAR SHELF\n%s" % ("%d jars made" % made if repaired else "(wobbly: %s)" % repair_text())


func _physics_process(delta: float) -> void:
	if repaired and not packing.is_empty():
		advance(delta)


func _process(delta: float) -> void:
	if _mats.is_empty():
		return
	for i in SLOTS:
		var gas := 0.0
		var ripe := 0.0
		if i < packing.size():
			gas = float(packing[i]["gas"])
			ripe = 1.0
		_bulge_v[i] += (-90.0 * _bulge[i] - 5.0 * _bulge_v[i]) * delta
		_bulge[i] += _bulge_v[i] * delta
		var shake := 0.0
		if gas > 0.8:
			shake = sin(Time.get_ticks_msec() * 0.06 + i) * (gas - 0.8) * 0.05
		var lid: MeshInstance3D = _lids[i]
		lid.position.y = 1.69 + 0.1 * gas * ripe + _bulge[i] * 0.04
		lid.position.x = -0.7 + 0.7 * i + shake
		var s := 1.0 + 0.12 * gas * ripe
		lid.scale = Vector3(s, 1.0 + _bulge[i] * 0.2, s)
		var m: StandardMaterial3D = lid.material_override
		m.emission_enabled = burpable(gas) and ripe > 0.0
		m.emission = Color(1.0, 0.85, 0.3)
		m.emission_energy_multiplier = 0.4 + 0.6 * absf(sin(Time.get_ticks_msec() * 0.008))
		_mats[i].set_shader_parameter("fizz", gas)


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "packing": packing.duplicate(true), "jarred": jarred.duplicate(), "made": made}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	made = int(d.get("made", 0))
	packing = []
	for j in d.get("packing", []):
		if j is Dictionary and packable(str(j.get("id", ""))) and packing.size() < SLOTS:
			packing.append({"id": str(j["id"]), "t": clampf(float(j.get("t", 0.0)), 0.0, JAR_SECONDS),
				"gas": clampf(float(j.get("gas", 0.0)), 0.0, 1.0), "burps": maxi(0, int(j.get("burps", 0))), "pops": maxi(0, int(j.get("pops", 0)))})
	jarred = []
	for id in d.get("jarred", []):
		if GameState.ITEMS.has(str(id)) and slots_used() < SLOTS:
			jarred.append(str(id))
	_refresh()


func _ready() -> void:
	name = "JarShelf"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	_spot = Spot.new()
	_spot.shelf = self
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
	for sx in [-1.1, 1.1]:
		_put(self, Art.box(Vector3(0.12, 1.4, 0.5), WOOD.darkened(0.15)), Vector3(sx, 0.7, 0))
	_put(self, Art.box(Vector3(2.4, 0.1, 0.6), WOOD), Vector3(0, 0.8, 0))
	_put(_working, Art.box(Vector3(2.4, 0.08, 0.6), WOOD.lightened(0.05)), Vector3(0, 1.3 - 0.07, 0))
	_put(_working, Art.box(Vector3(2.4, 0.12, 0.1), WOOD.darkened(0.1)), Vector3(0, 1.95, -0.25))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.95, 1.0, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	for i in SLOTS:
		var x := -0.7 + 0.7 * i
		var body := Art.cylinder(0.24, 0.24, 0.5, Color.WHITE, 12)
		body.material_override = glass
		_put(_working, body, Vector3(x, 1.86 - 0.31, 0.05))
		var liq := Art.cylinder(0.2, 0.2, 0.46, Color.WHITE, 12)
		var m := ShaderMaterial.new()
		m.shader = LIQUID_SHADER
		liq.material_override = m
		_mats.append(m)
		_put(_working, liq, Vector3(x, 1.86 - 0.31, 0.05))
		var lid := Art.cylinder(0.26, 0.26, 0.07, Color(0.85, 0.7, 0.3), 12)
		lid.material_override = StandardMaterial3D.new()
		lid.material_override.albedo_color = Color(0.85, 0.7, 0.3)
		lid.material_override.metallic = 0.6
		lid.material_override.roughness = 0.35
		_put(_working, lid, Vector3(x, 1.69, 0.05))
		_lids.append(lid)
	_tag = Art.label("JAR SHELF", 44, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 2.55, 0)
	add_child(_tag)
	_hiss = FX.emitter(self, Color(1, 1, 1, 0.7), 14, 0.7, 0.07, Vector3(0.05, 0.02, 0.05), Vector3(0, 0.8, 0), true, "sphere")
	_hiss.one_shot = true
	_hiss.explosiveness = 0.9
	_hiss.emitting = false
	# Wreck: a toppled plank and a broken jar.
	_put(_wreck, Art.box(Vector3(1.6, 0.08, 0.4), WOOD.darkened(0.2)), Vector3(0.0, 0.2, 0.9)).rotation = Vector3(0.0, 0.5, 0.15)
	_put(_wreck, Art.cylinder(0.2, 0.2, 0.15, Color(0.7, 0.85, 0.9, 0.5), 8), Vector3(0.9, 0.08, 0.7))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.4, 0.6)
	cs.shape = box
	body.add_child(cs)
	body.position = Vector3(0, 0.7, 0)
	add_child(body)
