class_name FurnaceSpot
extends Interactable
## A placed Stone Furnace: E feeds ore + wood fuel, 4s later an ingot pops out. Glows and smokes while smelting.

var mouth: MeshInstance3D
var _smoke: CPUParticles3D
var _light: OmniLight3D
var _t := 0.0
var _hot := false   ## last batch burned Firewood: brighter, white-gold glow + chimney sparks
var _sparks: CPUParticles3D
## Fire heat from pumping the bellows, 0..1: smelts faster and glows whiter, dies down on its own.
var heat := 0.0
var bellows: FurnaceBellows
var _queue: Array = []   ## seconds left per batch
var _out: Array = []


## Pure (tested): which fuel to burn: Firewood first (it burns hotter), then wood; "" when short.
static func fuel_pick(inv: Dictionary, need: int) -> String:
	for id in ["dry_firewood", "firewood", "wood"]:
		if int(inv.get(id, 0)) >= need:
			return id
	return ""


## Pure (tested): smelt time; firewood runs a hotter fire (25% faster), seasoned hotter still (40%).
static func smelt_time(fuel_id: String) -> float:
	return GameState.SMELT_TIME * float({"dry_firewood": 0.6, "firewood": 0.75}.get(fuel_id, 1.0))


## Pure (tested): first smeltable ore the player can afford (ore + fuel), or "".
static func smelt_ready(inv: Dictionary) -> String:
	for ore in GameState.SMELTABLE.keys():
		var d: Dictionary = GameState.SMELTABLE[ore]
		if int(inv.get(ore, 0)) >= int(d["ore"]) and fuel_pick(inv, int(d["fuel"])) != "":
			return ore
	return ""


## Pure (tested): mouth glow strength; hot while smelting, dim ember when idle.
static func glow(busy: bool, t: float) -> float:
	return (1.6 + 0.4 * sin(t * 11.0)) if busy else 0.5


const HEAT_FADE := 0.12   ## heat lost per second
const WHITE_HOT := 0.75


## Pure (tested): heat from one pump, by how far the bellows had reopened (0..1). Patience pays.
static func puff(openness: float) -> float:
	if openness >= 0.85:
		return 0.3
	return 0.12 * openness * openness


## Pure (tested): smelting speed at this heat.
static func heat_speed(h: float) -> float:
	return 1.0 + 1.5 * clampf(h, 0.0, 1.0)


## A pump on the bellows: only a fire that is burning takes the air. Returns the heat gained.
func blow(openness: float) -> float:
	if _queue.is_empty():
		return 0.0
	var before := heat
	heat = minf(1.0, heat + puff(openness))
	var power := 0.3 + 0.7 * openness
	FX.burst(self, to_global(Vector3(0, 0.4, 0.55)), Color(1.0, 0.55, 0.15).lerp(Color(1.0, 0.95, 0.7), heat), int(6 + 14 * power), 0.06, 1.5 + 2.5 * power, -3.0, "sphere", 45.0)
	if before < WHITE_HOT and heat >= WHITE_HOT:
		Sfx.play_on(self, "tring", 0.7)
		var game := get_node("/root/Game") as GameState
		game.say("WHITE HOT! The furnace is showing off now.")
		game.shake.emit(0.15)
	return heat - before


func _ready() -> void:
	bellows = FurnaceBellows.new()
	bellows.furnace = self
	bellows.position = Vector3(-0.95, 0.0, 0.15)
	add_child(bellows)
	_smoke = FX.emitter(self, Color(0.5, 0.5, 0.54, 0.5), 10, 2.2, 0.24, Vector3(0.08, 0.02, 0.08), Vector3(0.1, 1.0, 0), false, "sphere")
	_smoke.position = Vector3(0.25, 1.55, -0.2)
	_smoke.emitting = false
	_sparks = FX.emitter(self, Color(1.0, 0.8, 0.35), 12, 1.2, 0.04, Vector3(0.06, 0.02, 0.06), Vector3(0.1, 2.2, 0), true, "sphere")
	_sparks.position = Vector3(0.25, 1.6, -0.2)
	_sparks.spread = 28
	_sparks.emitting = false
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.2)
	_light.omni_range = 5.0
	_light.position = Vector3(0, 0.5, 0.9)
	_light.light_energy = 0.0
	add_child(_light)


func get_prompt(game: GameState) -> String:
	var ore := smelt_ready(game.inventory)
	if ore != "":
		return "[E] Smelt %s (+1 %s) -> %s" % [GameState.ITEMS[ore]["name"], GameState.ITEMS[fuel_pick(game.inventory, int(GameState.SMELTABLE[ore]["fuel"]))]["name"], GameState.ITEMS[GameState.SMELTABLE[ore]["out"]]["name"]]
	if _queue.size() > 0:
		return "Roaring... (%d smelting)" % _queue.size()
	return "Stone Furnace. Bring Copper or Iron Ore, and Wood or Firewood for fuel."


func interact(game: GameState) -> void:
	var ore := smelt_ready(game.inventory)
	if ore == "":
		game.say("The furnace burps. It wants ore AND wood.")
		return
	var d: Dictionary = GameState.SMELTABLE[ore]
	var fid := fuel_pick(game.inventory, int(d["fuel"]))
	game.remove_item(ore, int(d["ore"]))
	game.remove_item(fid, int(d["fuel"]))
	_queue.append(smelt_time(fid))
	_hot = _hot or fid != "wood"
	_out.append(d["out"])
	Sfx.play_on(self, "sizzle", 0.8)
	FX.burst(self, to_global(Vector3(0, 0.5, 0.6)), Color(1.0, 0.7, 0.2), 10, 0.07, 3.0, -4.0, "sphere", 60.0)
	game.say("Whoosh! The furnace takes it. Smelting...")


func _process(delta: float) -> void:
	_t += delta
	var busy := _queue.size() > 0
	if _smoke != null:
		_smoke.emitting = busy
	if not busy:
		_hot = false
	heat = maxf(0.0, heat - HEAT_FADE * delta) if busy else 0.0
	if _sparks != null:
		_sparks.emitting = busy and _hot
	if _light != null:
		_light.light_energy = glow(busy, _t) * (1.4 if not _hot else 1.9) * (1.0 + 1.6 * heat) if busy else 0.0
	if mouth != null and mouth.material_override is StandardMaterial3D:
		var m := mouth.material_override as StandardMaterial3D
		m.emission_enabled = true
		m.emission = Color(1.0, 0.7, 0.3) if (busy and _hot) else Color(1.0, 0.45, 0.1)
		m.emission = m.emission.lerp(Color(1.0, 0.97, 0.82), heat)
		m.emission_energy_multiplier = glow(busy, _t) * (1.0 + heat)
	for i in range(_queue.size() - 1, -1, -1):
		_queue[i] -= delta * heat_speed(heat)
		if _queue[i] <= 0.0:
			var id: String = _out[i]
			_queue.remove_at(i)
			_out.remove_at(i)
			_done(id)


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
	p.global_position = to_global(Vector3(0, 1.0, 0.8))
	var white := heat >= WHITE_HOT
	p.pop(global_transform.basis.z * 1.2 + Vector3.UP * 2.0 if white else Vector3.ZERO)
	if white:   # a white-hot fire spits its ingot out in a shower of sparks
		FX.burst(self, to_global(Vector3(0, 0.6, 0.7)), Color(1.0, 0.98, 0.8), 30, 0.05, 5.0, -9.0, "sphere", 55.0)
	FX.burst(self, to_global(Vector3(0, 0.5, 0.7)), Color(1.0, 0.9, 0.5), 12, 0.1, 3.0, -2.0, "sphere", 70.0)
	Sfx.play_on(self, "happy")
	p.game.say("Clang! A fresh ingot, still too hot to lick.")
