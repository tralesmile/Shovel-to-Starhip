class_name StewPot
extends Node3D
## Gran's Stew Pot (Core Keeper style cooking pot). Drop in ANY TWO ingredients: every ingredient has a
## flavour (speed, stamina, spring or nose) and the bowl you get carries BOTH flavours as buffs
## (two of a kind is a double-length dose). Then simmer: every few seconds the broth SURGES (the pot
## rattles, the rim flashes gold). Tap [E] to stir while it surges; miss one and it boils over.
## Stir them all and you get two bowls, miss most and you get Scorched Sludge.

const SPOT := Vector3(-2.6, 0.0, 9.9)
const COOK_SECONDS := 16.0
const SURGE_WINDOW := 1.4
const FIRST_SURGE := 2.4
const BOWL_CAP := 4
const KIND_ORDER := ["speed", "stamina", "spring", "nose"]
const INGREDIENTS := {
	"carrot": "speed", "tomato": "speed",
	"turnip": "stamina", "rabbit_meat": "stamina", "venison": "stamina",
	"egg": "spring", "goat_milk": "spring", "cow_milk": "stamina", "sunmint": "spring",
	"truffle": "nose", "golden_truffle": "nose",
}
const KIND_COLOR := {
	"speed": Color(0.92, 0.4, 0.16), "stamina": Color(0.6, 0.36, 0.2),
	"spring": Color(0.62, 0.82, 0.4), "nose": Color(0.42, 0.28, 0.2),
}
const IRON := Color(0.22, 0.23, 0.27)
const WOOD := Color(0.5, 0.34, 0.2)
const SURFACE_SHADER := preload("res://scripts/shaders/stew_surface.gdshader")

var game: GameState
var slots: Array = []         ## up to two ingredient ids in the pot (saved)
var cooking := false
var elapsed := 0.0
var next_surge := FIRST_SURGE
var surge_left := 0.0         ## > 0 while a surge window is open
var stirred := false
var surges := 0
var hits := 0
var boils := 0
var bowls: Array = []         ## finished stew ids waiting (saved)
var made := 0                 ## bowls ever ladled (saved)
var _stir_cd := 0.0
var _spoon_spin := 0.0
var _shake := 0.0
var _spot: Spot
var _tag: Label3D
var _pot: Node3D
var _surface: MeshInstance3D
var _mat: ShaderMaterial
var _spoon: Node3D
var _fire: CPUParticles3D
var _steam: CPUParticles3D
var _splat: CPUParticles3D
var _light: OmniLight3D
var _lid: Node3D
var _lid_hop := 0.0
var _puff: CPUParticles3D
var _puff_cd := 0.0
var _boil_vis := 0.0


class Spot extends Interactable:
	var pot: StewPot

	func get_prompt(g: GameState) -> String:
		return pot.prompt(g)

	func interact(g: GameState) -> void:
		pot.use(g)


# ---------------------------------------------------------------- pure rules (tested)

static func kind_of(id: String) -> String:
	return str(INGREDIENTS.get(id, ""))


static func is_ingredient(id: String) -> bool:
	return INGREDIENTS.has(id)


## The stew item for two ingredients (order does not matter). "" if either is not an ingredient.
static func stew_for(a: String, b: String) -> String:
	var ka := kind_of(a)
	var kb := kind_of(b)
	if ka == "" or kb == "":
		return ""
	if KIND_ORDER.find(ka) > KIND_ORDER.find(kb):
		var t := ka
		ka = kb
		kb = t
	return "stew_%s_%s" % [ka, kb]


static func all_stews() -> Array:
	var out: Array = []
	for i in KIND_ORDER.size():
		for j in range(i, KIND_ORDER.size()):
			out.append("stew_%s_%s" % [KIND_ORDER[i], KIND_ORDER[j]])
	return out


static func quality(hit_count: int, surge_count: int) -> float:
	if surge_count <= 0:
		return 1.0
	return clampf(float(hit_count) / float(surge_count), 0.0, 1.0)


## Two bowls for a clean stir, one for a decent job, sludge for a neglected pot.
static func bowls_for(a: String, b: String, q: float) -> Array:
	var id := stew_for(a, b)
	if id == "":
		return []
	if q < 0.3:
		return ["stew_sludge"]
	if q >= 0.7:
		return [id, id]
	return [id]


static func surge_gap(roll: float) -> float:
	return 3.0 + 2.0 * clampf(roll, 0.0, 1.0)


static func stew_color(id: String) -> Color:
	if id == "stew_sludge":
		return Color(0.1, 0.09, 0.08)
	var parts := id.split("_")
	if parts.size() < 3:
		return Color(0.6, 0.4, 0.2)
	var a: Color = KIND_COLOR.get(parts[1], Color(0.6, 0.4, 0.2))
	var b: Color = KIND_COLOR.get(parts[2], Color(0.6, 0.4, 0.2))
	return a.lerp(b, 0.5)


static func mix_color(a: String, b: String) -> Color:
	if a == "":
		return Color(0.35, 0.5, 0.65)   # plain water
	if b == "":
		return KIND_COLOR.get(kind_of(a), Color(0.6, 0.4, 0.2)).lerp(Color(0.35, 0.5, 0.65), 0.5)
	return stew_color(stew_for(a, b))


static func in_yard(x: float, z: float) -> bool:
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 2.2


## Picks the next ingredient from the pockets: the biggest stack of a flavour we do not have yet,
## else the biggest stack of anything.
static func pick_ingredient(counts: Dictionary, have: Array) -> String:
	var have_kinds: Array = []
	for id in have:
		have_kinds.append(kind_of(str(id)))
	var best := ""
	var best_n := 0
	var best_fresh := false
	for id in INGREDIENTS:
		var n := int(counts.get(id, 0))
		if n <= 0:
			continue
		var fresh := not have_kinds.has(INGREDIENTS[id])
		if (fresh and not best_fresh) or (fresh == best_fresh and n > best_n):
			best = id
			best_n = n
			best_fresh = fresh
	return best


# ---------------------------------------------------------------- behaviour

func prompt(g: GameState) -> String:
	if not bowls.is_empty():
		return "[E] Ladle out the stew (%d)" % bowls.size()
	if cooking:
		if surge_left > 0.0:
			return "[E] STIR NOW!! (%d/%d stirred)" % [hits, surges]
		return "Simmering... stir [E] when the broth SURGES (%d/%d)" % [hits, surges]
	if slots.size() >= 2:
		return "[E] Start simmering: %s + %s" % [_nice(slots[0]), _nice(slots[1])]
	var pick := pick_ingredient(_counts(g), slots)
	if pick != "":
		return "[E] Add %s to the pot (%d/2)" % [_nice(pick), slots.size()]
	if slots.size() == 1:
		return "Pot has %s. Needs one more ingredient (veg, meat, egg, milk, sunmint, truffle)." % _nice(slots[0])
	return "Gran's Stew Pot. Bring any two of: veg, meat, egg, milk, sunmint, truffle."


func use(g: GameState) -> void:
	if not bowls.is_empty():
		ladle()
		return
	if cooking:
		stir()
		return
	if slots.size() >= 2:
		start()
		return
	var pick := pick_ingredient(_counts(g), slots)
	if pick != "":
		g.remove_item(pick, 1)
		add_ingredient(pick)
		return
	g.say("The pot gurgles hopefully. It wants two ingredients.")


func _counts(g: GameState) -> Dictionary:
	var out := {}
	for id in INGREDIENTS:
		out[id] = g.count(id)
	return out


func _nice(id: String) -> String:
	return str(GameState.ITEMS[id]["name"]) if GameState.ITEMS.has(id) else id


func add_ingredient(id: String) -> bool:
	if cooking or slots.size() >= 2 or not is_ingredient(id) or bowls.size() >= BOWL_CAP:
		return false
	slots.append(id)
	if is_inside_tree():
		Sfx.play_on(self, "splosh", 1.4)
		FX.burst(self, to_global(Vector3(0, 1.45, 0)), mix_color(id, ""), 8, 0.07, 2.0, -5.0, "sphere", 60.0)
		if game != null and slots.size() == 2:
			game.say("%s: a very promising combination." % _nice(stew_for(slots[0], slots[1])))
	_refresh()
	return true


func start() -> bool:
	if cooking or slots.size() < 2 or bowls.size() >= BOWL_CAP:
		return false
	cooking = true
	elapsed = 0.0
	next_surge = FIRST_SURGE
	surge_left = 0.0
	stirred = false
	surges = 0
	hits = 0
	boils = 0
	if is_inside_tree():
		Sfx.play_on(self, "thud", 1.2)
		if game != null:
			game.say("Simmering! When the rim flashes gold, tap [E] to stir.")
	_refresh()
	return true


## A stir. Counts if a surge window is open and not yet stirred. Returns true on a good stir.
func stir() -> bool:
	if not cooking or _stir_cd > 0.0:
		return false
	_stir_cd = 0.18
	_spoon_spin += 1.6
	var good := surge_left > 0.0 and not stirred
	if good:
		stirred = true
		hits += 1
		surge_left = 0.0
	if is_inside_tree():
		Sfx.play_on(self, "chime" if good else "creak", 1.3 if good else 0.9)
		if good:
			FX.burst(self, to_global(Vector3(0, 1.5, 0)), Color(1.0, 0.95, 0.6), 10, 0.07, 2.5, 1.0, "sphere", 90.0, true)
	return good


func _boil_over() -> void:
	boils += 1
	if is_inside_tree():
		Sfx.play_on(self, "sizzle", 0.8)
		Sfx.play_on(self, "splosh", 1.6)
		_shake = 1.0
		if _splat != null:
			_splat.restart()
			_splat.emitting = true
		if game != null:
			game.say("SPLORCH! It boiled over. The fire sulks.")


## Advances the simmer. Returns true when the bowls are done.
func advance(seconds: float, roll: float = 0.5) -> bool:
	_stir_cd = maxf(0.0, _stir_cd - seconds)
	if not cooking:
		return false
	elapsed += seconds
	if surge_left > 0.0:
		surge_left -= seconds
		if surge_left <= 0.0:
			surge_left = 0.0
			if not stirred:
				_boil_over()
	else:
		next_surge -= seconds
		if next_surge <= 0.0 and elapsed < COOK_SECONDS - 2.0:
			surges += 1
			surge_left = SURGE_WINDOW
			stirred = false
			next_surge = surge_gap(roll)
			if is_inside_tree():
				Sfx.play_on(self, "blip", 0.7)
	if elapsed < COOK_SECONDS or surge_left > 0.0:
		return false
	cooking = false
	bowls = bowls_for(str(slots[0]), str(slots[1]), quality(hits, surges))
	slots = []
	if is_inside_tree():
		Sfx.play_on(self, "chime", 1.0 if bowls.size() > 1 else 0.8)
		if game != null:
			game.say("Done! %s. [E] to ladle." % (_nice(bowls[0]) + (" x2 (perfect stirring)" if bowls.size() > 1 else "")))
	_refresh()
	return true


func ladle() -> int:
	if bowls.is_empty():
		return 0
	var n := bowls.size()
	var host: Node = get_parent()
	if host != null and game != null and is_inside_tree():
		for id in bowls:
			var vel := global_basis * Vector3(randf_range(-1.0, 1.0), randf_range(2.6, 3.4), randf_range(1.8, 2.8))
			Boulder.spawn_ore(host, game, str(id), to_global(Vector3(randf_range(-0.3, 0.3), 1.2, 1.0)), vel, 0.5)
		Sfx.play_on(self, "chime", 1.3)
		game.say("%d bowl%s hop%s out of the pot. Press [Y] to eat." % [n, "" if n == 1 else "s", "s" if n == 1 else ""])
	made += n
	bowls = []
	_refresh()
	return n


func _refresh() -> void:
	if _tag == null:
		return
	_tag.text = "GRAN'S STEW POT\n%d bowls served" % made
	_surface.visible = not slots.is_empty() or cooking or not bowls.is_empty()
	var a := str(slots[0]) if slots.size() > 0 else ""
	var b := str(slots[1]) if slots.size() > 1 else ""
	var col := mix_color(a, b)
	if not bowls.is_empty():
		col = stew_color(str(bowls[0]))
	if _mat != null:
		_mat.set_shader_parameter("broth", Vector3(col.r, col.g, col.b))


func _physics_process(delta: float) -> void:
	advance(delta, randf())


func _process(delta: float) -> void:
	if _pot == null:
		return
	var target := 0.12
	if cooking:
		target = 0.45 + (0.55 if surge_left > 0.0 else 0.0)
	elif slots.size() > 0:
		target = 0.2
	_boil_vis = lerpf(_boil_vis, target, 1.0 - exp(-8.0 * delta))
	if _mat != null:
		_mat.set_shader_parameter("boil", _boil_vis)
		_mat.set_shader_parameter("surge", 1.0 if surge_left > 0.0 else 0.0)
	_shake = maxf(0.0, _shake - delta * 2.5)
	_update_lid(delta)
	var rattle := (0.03 if surge_left > 0.0 else 0.0) + 0.05 * _shake
	_pot.position = Vector3(sin(Time.get_ticks_msec() * 0.05) * rattle, 0.0, cos(Time.get_ticks_msec() * 0.043) * rattle)
	_pot.scale = Vector3.ONE * (1.0 + 0.03 * _boil_vis * sin(Time.get_ticks_msec() * 0.012))
	_spoon_spin = lerpf(_spoon_spin, 0.0, 1.0 - exp(-3.0 * delta)) if not cooking else _spoon_spin * (1.0 - 1.5 * delta)
	_spoon.rotation.y += (1.2 + _spoon_spin * 5.0) * delta * (1.0 if cooking or _spoon_spin > 0.05 else 0.0)
	var lit := cooking or not slots.is_empty()
	_fire.emitting = lit
	_fire.amount = 14 if surge_left <= 0.0 else 26
	_steam.emitting = lit
	_light.light_energy = (0.6 + 1.6 * _boil_vis) * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.03)) if lit else 0.15


## The lid sits on the pot and CLATTERS on a spring: a steady tick while it boils, a big hop and a
## steam puff on every surge. Lid height = lid_lift(); pure so tests can run it.
static func lid_lift(boil: float, surging: bool, t: float) -> float:
	var base := 0.015 * boil * absf(sin(t * 17.0))
	return base + (0.11 * absf(sin(t * 23.0)) if surging else 0.0)


func _update_lid(delta: float) -> void:
	if _lid == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var lit := cooking or not slots.is_empty()
	var open := 0.3 if cooking else (1.1 if lit else 0.9)   # radians the lid is propped up
	var lift := lid_lift(_boil_vis, surge_left > 0.0, t)
	_lid_hop = maxf(0.0, _lid_hop - delta * 4.0)
	_lid.rotation = Vector3(0, 0, open + lift * 2.5 + 0.25 * _lid_hop)
	_puff_cd -= delta
	if surge_left > 0.0 and _puff_cd <= 0.0:
		_puff_cd = 0.22
		_lid_hop = 1.0
		_puff.restart()
		_puff.emitting = true


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"slots": slots.duplicate(), "bowls": bowls.duplicate(), "made": made}


func from_dict(d: Dictionary) -> void:
	made = int(d.get("made", 0))
	cooking = false
	slots = []
	for id in d.get("slots", []):
		if is_ingredient(str(id)) and slots.size() < 2:
			slots.append(str(id))
	bowls = []
	var valid := all_stews() + ["stew_sludge"]
	for id in d.get("bowls", []):
		if valid.has(str(id)) and bowls.size() < BOWL_CAP:
			bowls.append(str(id))
	_refresh()


func _ready() -> void:
	name = "StewPot"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	_spot = Spot.new()
	_spot.pot = self
	_spot.interact_radius = 2.2
	_spot.position = Vector3(0.0, 0, 1.2)
	add_child(_spot)
	_refresh()


# ---------------------------------------------------------------- model

func _put(parent: Node3D, mi: MeshInstance3D, at: Vector3) -> MeshInstance3D:
	mi.position = at
	parent.add_child(mi)
	return mi


func _build() -> void:
	# Tripod of three leaning poles, tied at the top, with a hook.
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		var leg := Art.cylinder(0.05, 0.07, 2.1, WOOD, 6)
		leg.position = Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55)
		leg.rotation = Vector3(sin(a) * 0.27, 0.0, -cos(a) * 0.27)
		add_child(leg)
	_put(self, Art.cylinder(0.09, 0.09, 0.1, Color(0.7, 0.55, 0.3), 8), Vector3(0, 2.0, 0))
	_put(self, Art.cylinder(0.015, 0.015, 0.45, IRON, 5), Vector3(0, 1.75, 0))
	# Hearth ring of stones and logs under the pot.
	for k in 8:
		var a2 := k * TAU / 8.0
		var st := Art.sphere(0.16, Color(0.5, 0.5, 0.52).lerp(Color(0.4, 0.4, 0.45), (k % 3) / 3.0), 4, 6)
		st.scale = Vector3(1.0, 0.65, 1.0)
		st.position = Vector3(cos(a2) * 0.85, 0.08, sin(a2) * 0.85)
		add_child(st)
	for k in 3:
		var lg := Art.cylinder(0.06, 0.06, 0.7, WOOD.darkened(0.3), 6)
		lg.position = Vector3(0, 0.12, 0)
		lg.rotation = Vector3(PI * 0.5, k * 1.05, 0)
		add_child(lg)
	# Pot (rattles as one piece): belly, rim, handles, surface disc.
	_pot = Node3D.new()
	add_child(_pot)
	var belly := Art.sphere(0.62, IRON, 8, 14)
	belly.scale = Vector3(1.0, 0.82, 1.0)
	belly.position = Vector3(0, 1.05, 0)
	_pot.add_child(belly)
	_put(_pot, Art.cylinder(0.5, 0.46, 0.1, IRON.lightened(0.15), 16), Vector3(0, 1.5, 0))
	for sx in [-1.0, 1.0]:
		var h := Art.box(Vector3(0.14, 0.05, 0.05), IRON.lightened(0.1))
		h.position = Vector3(sx * 0.58, 1.45, 0)
		_pot.add_child(h)
	_surface = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.46
	disc.bottom_radius = 0.46
	disc.height = 0.02
	disc.radial_segments = 20
	_surface.mesh = disc
	_mat = ShaderMaterial.new()
	_mat.shader = SURFACE_SHADER
	_surface.material_override = _mat
	_surface.position = Vector3(0, 1.575, 0)
	_pot.add_child(_surface)
	# Stirring spoon: a long paddle that circles the surface.
	_spoon = Node3D.new()
	_spoon.position = Vector3(0, 1.6, 0)
	_pot.add_child(_spoon)
	var shaft := Art.cylinder(0.025, 0.025, 1.1, WOOD.lightened(0.15), 6)
	shaft.position = Vector3(0.28, 0.35, 0)
	shaft.rotation.z = -0.3
	_spoon.add_child(shaft)
	_put(_spoon, Art.box(Vector3(0.12, 0.2, 0.03), WOOD.lightened(0.1)), Vector3(0.18, -0.08, 0))
	# Rattling lid with a knob; steam puffs squeeze out beneath it on each surge.
	_lid = Node3D.new()
	_lid.position = Vector3(-0.5, 1.56, 0)   # hinged on the rim, swings open for stirring
	_pot.add_child(_lid)
	var dome := Art.sphere(0.5, IRON.lightened(0.25), 6, 12)
	dome.scale = Vector3(1.0, 0.22, 1.0)
	dome.position = Vector3(0.5, 0, 0)
	_lid.add_child(dome)
	_put(_lid, Art.sphere(0.07, Color(0.7, 0.55, 0.3), 4, 6), Vector3(0.5, 0.12, 0))
	_puff = FX.emitter(self, Color(1, 1, 1, 0.5), 10, 0.7, 0.09, Vector3(0.45, 0.02, 0.45), Vector3(0, 0.5, 0), true, "sphere")
	_puff.position = Vector3(0, 1.62, 0)
	_puff.one_shot = true
	_puff.explosiveness = 0.9
	_puff.emitting = false
	# Fire, steam, splat, light.
	_fire = FX.emitter(self, Color(1.0, 0.6, 0.15, 0.9), 14, 0.5, 0.08, Vector3(0.28, 0.02, 0.28), Vector3(0, 1.8, 0), true, "sphere")
	_fire.position = Vector3(0, 0.2, 0)
	_steam = FX.emitter(self, Color(1, 1, 1, 0.25), 8, 1.4, 0.07, Vector3(0.25, 0.02, 0.25), Vector3(0, 0.9, 0), true, "sphere")
	_steam.position = Vector3(0, 1.75, 0)
	_splat = FX.emitter(self, Color(0.9, 0.5, 0.2, 0.9), 26, 0.9, 0.09, Vector3(0.3, 0.05, 0.3), Vector3(0, -7.0, 0), true, "sphere")
	_splat.position = Vector3(0, 1.55, 0)
	_splat.one_shot = true
	_splat.explosiveness = 0.95
	_splat.initial_velocity_min = 1.5
	_splat.initial_velocity_max = 3.2
	_splat.emitting = false
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.6, 0.3)
	_light.omni_range = 5.0
	_light.position = Vector3(0, 0.6, 0)
	add_child(_light)
	_tag = Art.label("GRAN'S STEW POT", 30, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 2.7, 0)
	add_child(_tag)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.8
	cyl.height = 1.6
	cs.shape = cyl
	body.add_child(cs)
	body.position = Vector3(0, 0.8, 0)
	add_child(body)
