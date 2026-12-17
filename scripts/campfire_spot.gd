class_name CampfireSpot
extends Interactable
## A placed Campfire: flickering flame + smoke, a warm light, and E roasts raw meat (3s sizzle).
## Roasted food pops out as a physics pickup.

var _flame: Flames
var _smoke: CPUParticles3D
var _light: OmniLight3D
var _embers: CPUParticles3D
const FUEL_MAX := 300.0
const FUEL_START := 150.0
const FUEL_ITEMS := {"pinecone": 15.0, "firewood": 75.0, "dry_firewood": 130.0, "hay": 20.0, "wood": 45.0}   ## seconds of burn per item
var fuel := FUEL_START
var indoor_grate := false   ## a Fieldstone Hearth: rakes out charcoal as it burns
var flue_draws := false     ## a chimney is taking the smoke (HearthSmoke sets this)
var char_time := 0.0
const CHAR_EVERY := 70.0    ## seconds of burning per lump of charcoal
var _steam: CPUParticles3D
var sheltered := false   ## cached roof check (ray up), refreshed every 2 s
var _shelter_t := 0.0
var _hiss_t := 0.0
var _pop_t := 1.5
var _t := 0.0
var _cooking: Array = []   ## seconds left per item being roasted (output ids in _out)
var _out: Array = []


## Pure (tested): flame light energy for time t. Layered sines read as flicker; never goes dark.
static func flicker(t: float, base: float = 2.6) -> float:
	return base * (0.82 + 0.1 * sin(t * 13.0) + 0.06 * sin(t * 29.0 + 1.3) + 0.04 * sin(t * 7.1))


## Pure (tested): seconds until the next crackle-pop; shorter when the fire is roasting.
static func pop_gap(roll: float, busy: bool) -> float:
	var g := lerpf(0.9, 3.2, clampf(roll, 0.0, 1.0))
	return g * (0.5 if busy else 1.0)


## Pure (tested): how far the wind leans the ember plume (metres of sideways drift per second).
static func ember_drift(wind: float) -> float:
	return clampf(wind, 0.0, 1.0) * 1.1 + 0.15


## Pure (tested): what a raw item turns into, or "" when it cannot be cooked.
static func cooked_id(raw: String) -> String:
	return GameState.COOKABLE.get(raw, "")


## Pure (tested): first cookable item the player holds, or "".
static func raw_in(inv: Dictionary) -> String:
	for raw in GameState.COOKABLE.keys():
		if int(inv.get(raw, 0)) > 0:
			return raw
	return ""


## Pure (tested): 0 = cold coals, 1 = roaring. Flames shrink over the last 45 s of fuel.
static func burn_scale(f: float) -> float:
	return clampf(f / 45.0, 0.0, 1.0)


## Pure (tested): the fire only cooks while it has fuel.
static func can_cook(f: float) -> bool:
	return f > 0.0


## Pure (tested): best fuel item the player holds (firewood, then hay, then wood), or "".
static func fuel_in(inv: Dictionary) -> String:
	for id in ["pinecone", "firewood", "hay", "wood", "dry_firewood"]:
		if int(inv.get(id, 0)) > 0:
			return id
	return ""


## Pure (tested): fuel after adding one item, capped at FUEL_MAX.
static func add_fuel(f: float, id: String) -> float:
	return minf(FUEL_MAX, f + float(FUEL_ITEMS.get(id, 0.0)))


## Pure (tested): extra fuel drain per second. Rain soaks an open fire (2.5x total burn rate);
## anything solid overhead (roof, awning, tree crown collider) keeps it dry.
static func rain_drain(raining: bool, sheltered: bool) -> float:
	return 1.5 if (raining and not sheltered) else 0.0


## Pure (tested): 0..1 hiss/steam strength: only a living, rained-on fire hisses.
static func hiss_level(raining: bool, sheltered: bool, f: float) -> float:
	if not raining or sheltered or f <= 0.0:
		return 0.0
	return clampf(0.35 + burn_scale(f) * 0.65, 0.0, 1.0)


## Pure (tested): light energy multiplier; coals still glow a little.
static func light_scale(f: float) -> float:
	return lerpf(0.18, 1.0, burn_scale(f))


func _ready() -> void:
	_flame = Flames.make(0.55, 0.85, 0.12)
	_flame.position.y = 0.1
	add_child(_flame)
	_smoke = FX.emitter(self, Color(0.55, 0.55, 0.58, 0.55), 10, 2.4, 0.22, Vector3(0.08, 0.02, 0.08), Vector3(0.1, 0.9, 0), false, "sphere")
	_smoke.position.y = 0.7
	_smoke.spread = 25
	_smoke.emitting = true
	_embers = FX.emitter(self, Color(1.0, 0.55, 0.12), 14, 2.6, 0.045, Vector3(0.15, 0.02, 0.15), Vector3(0.25, 1.1, 0.0), true, "sphere")
	_embers.position.y = 0.4
	_embers.spread = 35
	_embers.initial_velocity_min = 0.4
	_embers.initial_velocity_max = 1.2
	_embers.emitting = true
	_steam = FX.emitter(self, Color(0.92, 0.94, 0.97, 0.5), 18, 1.6, 0.3, Vector3(0.2, 0.02, 0.2), Vector3(0.0, 1.4, 0), false, "sphere")
	_steam.position.y = 0.5
	_steam.spread = 30
	_steam.emitting = false
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.65, 0.3)
	_light.omni_range = 6.5
	_light.position.y = 0.6
	add_child(_light)


func get_prompt(game: GameState) -> String:
	var raw := raw_in(game.inventory)
	var fi := fuel_in(game.inventory)
	if fi != "" and (fuel < 60.0 or raw == ""):
		if fuel < FUEL_MAX - 10.0:
			return "[E] Feed the fire (%s)" % GameState.ITEMS[fi]["name"]
	if not can_cook(fuel):
		return "Cold coals. Bring firewood to relight."
	if hiss_level(Weather.is_wet(game.weather()), sheltered, fuel) > 0.0 and raw == "":
		return "Rain is drowning the fire! Build a roof over it, or keep feeding it."
	if raw != "" and fuel < 60.0:
		return "[E] Roast %s (fire is low!)" % GameState.ITEMS[raw]["name"]
	if raw != "":
		return "[E] Roast %s over the fire" % GameState.ITEMS[raw]["name"]
	if _cooking.size() > 0:
		return "Sizzling... (%d roasting)" % _cooking.size()
	return "Warm fire. Bring raw meat to roast."


func interact(game: GameState) -> void:
	var raw := raw_in(game.inventory)
	var fi := fuel_in(game.inventory)
	if fi != "" and (fuel < 60.0 or raw == "") and fuel < FUEL_MAX - 10.0:
		var was_out := not can_cook(fuel)
		game.remove_item(fi, 1)
		fuel = add_fuel(fuel, fi)
		Sfx.play_on(self, "thud", 0.8)
		FX.burst(self, global_position + Vector3(0, 0.5, 0), Color(1.0, 0.7, 0.2), 16, 0.05, 3.4, -3.0, "sphere", 60.0, true)
		if _light != null:
			_light.light_energy *= 2.0
		if _flame != null:
			_flame.kick()
		game.say("Whoomph! The fire roars back." if was_out else "Crackle! Fed the fire.")
		return
	if not can_cook(fuel):
		game.say("Cold coals. Firewood would fix that.")
		return
	if raw == "":
		game.say("You warm your hands. Toasty.")
		return
	game.remove_item(raw, 1)
	_cooking.append(GameState.COOK_TIME)
	_out.append(cooked_id(raw))
	Sfx.play_on(self, "sizzle")
	FX.burst(self, global_position + Vector3(0, 0.7, 0), Color(1.0, 0.8, 0.3), 6, 0.07, 2.0, -1.0, "sphere", 40.0)
	game.say("Sizzle sizzle...")


## The tongues lean with the breeze (not under a roof) and get tugged along by a passer-by.
func _stir_flame(delta: float, bs: float, g: GameState) -> void:
	var wind := Vector2.ZERO
	if g != null and not sheltered:
		wind = Wind.dir_for(g.day)
	var vel := Vector2.ZERO
	var dist := 99.0
	var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if pl != null:
		vel = Vector2(pl.velocity.x, pl.velocity.z)
		dist = global_position.distance_to(pl.global_position)
	_flame.tick(delta, bs, wind, vel, dist)


## A fire with fuel left dries a soggy player (see Drench).
func is_lit() -> bool:
	return fuel > 3.0


func _process(delta: float) -> void:
	_t += delta
	if not is_in_group("warm_fires"):
		add_to_group("warm_fires")
	var raining := false
	var g := get_node_or_null("/root/Game") as GameState
	if g != null:
		raining = Weather.is_wet(g.weather())
	_shelter_t -= delta
	if _shelter_t <= 0.0:
		_shelter_t = 2.0
		sheltered = _check_shelter()
	fuel = maxf(0.0, fuel - delta * (1.0 + rain_drain(raining, sheltered)))
	var hiss := hiss_level(raining, sheltered, fuel)
	if _steam != null:
		_steam.emitting = hiss > 0.0
		_steam.scale = Vector3.ONE * (0.6 + hiss)
	if hiss > 0.0:
		_hiss_t -= delta
		if _hiss_t <= 0.0:
			_hiss_t = randf_range(0.5, 1.4)
			Sfx.play_on(self, "sizzle", randf_range(1.5, 2.0))
			FX.burst(self, global_position + Vector3(0, 0.45, 0), Color(0.95, 0.95, 1.0, 0.6), 5, 0.12, 1.2, 0.6, "sphere", 40.0)
	var bs := burn_scale(fuel)
	if _flame != null:
		_stir_flame(delta, bs, g)
	if _smoke != null:
		_smoke.emitting = fuel > 0.0 and not flue_draws
	if indoor_grate and fuel > 0.0:
		char_time += delta
		if char_time >= CHAR_EVERY:
			char_time = 0.0
			_rake_charcoal()
	if _embers != null:
		_embers.emitting = bs > 0.15
	if _light != null:
		_light.light_energy = flicker(_t) * light_scale(fuel)
	if _embers != null:
		var w := 0.5 + 0.5 * sin(_t * 0.37) * sin(_t * 0.91)   # gusty breeze
		_embers.gravity = Vector3(ember_drift(w), 1.1, ember_drift(w) * 0.4)
	_pop_t -= delta
	if _pop_t <= 0.0:
		_pop_t = pop_gap(randf(), _cooking.size() > 0)
		FX.burst(self, global_position + Vector3(0, 0.55, 0), Color(1.0, 0.8, 0.3), 6, 0.04, 3.2, -4.0, "sphere", 70.0, true)
		Sfx.play_on(self, "tick", randf_range(0.8, 1.4))
		if _light != null:
			_light.light_energy *= 1.5
	if not can_cook(fuel):
		return
	for i in range(_cooking.size() - 1, -1, -1):
		_cooking[i] -= delta
		if _cooking[i] <= 0.0:
			var id: String = _out[i]
			_cooking.remove_at(i)
			_out.remove_at(i)
			_done(id)


## A glowing lump rolls out of the grate, to pick up and mix into Soot Black paint.
func _rake_charcoal() -> void:
	var host := get_parent()
	if host == null or not is_inside_tree():
		return
	var lump := WoodLog.new()
	lump.game = get_node_or_null("/root/Game")
	lump.item_id = "charcoal"
	lump.chunk_color = WoodLog.drop_color("charcoal")
	host.get_parent().add_child(lump)
	lump.global_position = global_position + global_basis.z * 0.55 + Vector3(0, 0.25, 0)
	lump.pop(global_basis.z * 0.5)
	Sfx.play_on(self, "clack", 0.7)
	FX.burst(self, lump.global_position, Color(1.0, 0.5, 0.15), 8, 0.04, 1.6, -4.0, "sphere", 60.0, true)


## Ray straight up: a roof, awning or ceiling collider within 7 m keeps the rain off.
func _check_shelter() -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 0.8, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 7.0, 0))
	q.collide_with_areas = false
	return not space.intersect_ray(q).is_empty()


func _done(id: String) -> void:
	var host := get_parent()
	if host == null:
		return
	var p := WoodLog.new()
	p.game = get_node("/root/Game")
	p.item_id = id
	p.amount = 1
	p.chunk_color = WoodLog.drop_color(id)
	host.add_child(p)
	p.global_position = global_position + Vector3(0.3, 0.9, 0.3)
	p.pop()
	FX.burst(self, global_position + Vector3(0, 0.8, 0), Color(1, 1, 1), 8, 0.1, 2.0, -1.0, "sphere", 50.0)
	Sfx.play_on(self, "happy")
	p.game.say("Ding! Perfectly roasted (only slightly on fire).")
