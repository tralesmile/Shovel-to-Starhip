class_name FlourMill
extends Node3D
## Gran's Millstone, a lean-to beside the Old Whirligig. The windmill's own sails turn it: calm
## breeze grinds slowly, pump the sails (or tap [E] on the crank) and flour flies. Tip turnips and
## carrots into the hopper (or toss loose ones at it); sacks of flour leap out of the spout as
## pick-ups. Bake flour + an egg into Gran's Crusty Loaf at the workbench for four times the money.

const SPOT := Vector3(44.0, 0.0, -29.0)
const HOPPER := Vector3(0.0, 2.35, 0.0)       ## the mouth you drop things into (local)
const SPOUT := Vector3(0.0, 0.62, 1.5)         ## where sacks pop out (local)
const CAPTURE_R := 0.95
const HOPPER_CAP := 6
const WORK_PER_ITEM := 6.0
const CRANK_WORK := 0.8
const CRANK_GAP := 0.14
const FINE_BOOST := 1.4
const REPAIR := {"plank": 4, "stone": 4, "copper_ingot": 1}
const YIELDS := {"turnip": 3, "carrot": 2}
const TIMBER := Color(0.63, 0.44, 0.26)
const DARK := Color(0.42, 0.28, 0.17)
const ROOFING := Color(0.7, 0.3, 0.24)
const IRON := Color(0.3, 0.31, 0.36)
const BRASS := Color(0.86, 0.66, 0.24)
const FLOUR := Color(0.98, 0.96, 0.92)
const STONE_SHADER := preload("res://scripts/shaders/millstone.gdshader")

var game: GameState
var repaired := false
var ground := 0              ## items ground, ever (saved)
var queue: Array = []        ## item ids waiting in the hopper (saved)
var work := 0.0              ## progress on the item at the front of the queue (saved)
var dust := 0.0              ## flour on the stone, 0..1, grows with use and blows away slowly (saved)
var wind_spin := 0.55        ## the sails' angular speed (set from the Windmill each tick)
var _wheel := 0.0
var _wheel_speed := 0.0
var _crank_cd := 0.0
var _pulse := 0.0
var _spot: Spot
var _runner: MeshInstance3D
var _runner_mat: ShaderMaterial
var _bed_mat: ShaderMaterial
var _gear: Node3D
var _shaft: Node3D
var _shaft_len := 0.0
var _crank: Node3D
var _hopper: Node3D
var _pile: MeshInstance3D
var _wreck: Node3D
var _working: Node3D
var _puff: CPUParticles3D
var _tag: Label3D
var _lamp: OmniLight3D
var _fine: Node3D
var _hum: AudioStreamPlayer3D


class Spot extends Interactable:
	var mill: FlourMill

	func get_prompt(g: GameState) -> String:
		return mill.prompt(g)

	func interact(g: GameState) -> void:
		mill.use(g)


# ---------------------------------------------------------------- pure rules (tested)

static func millable(id: String) -> bool:
	return YIELDS.has(id)


static func yield_for(id: String, fine: bool) -> int:
	return int(YIELDS.get(id, 0)) + (1 if fine and YIELDS.has(id) else 0)


## How hard the sails push the stone: calm = 1, pumped hard = about 2.8, becalmed never stops.
static func speed_factor(spin: float) -> float:
	return clampf(spin / 0.55, 0.35, 3.0)


static func work_rate(spin: float, fine: bool) -> float:
	return speed_factor(spin) * (FINE_BOOST if fine else 1.0)


## Seconds to grind one item at a steady spin.
static func grind_seconds(spin: float, fine: bool) -> float:
	return WORK_PER_ITEM / work_rate(spin, fine)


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
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 4.2


## First millable item in pockets (turnips before carrots), or "".
static func pocket_item(g: GameState) -> String:
	for id in YIELDS:
		if g.count(id) > 0:
			return id
	return ""


## The dust level after grinding `amount` more items or time passing.
static func dust_after(d: float, ground_items: int, seconds: float) -> float:
	return clampf(d + 0.06 * ground_items - 0.004 * seconds, 0.0, 1.0)


# ---------------------------------------------------------------- behaviour

func has_fine() -> bool:
	return game != null and game.count("millstone_stone") > 0


func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Millstone (%s)" % repair_text()
		return "Cracked Millstone. Needs %s  (still short: %s)" % [repair_text(), miss]
	var item := pocket_item(g)
	if item != "" and queue.size() < HOPPER_CAP:
		return "[E] Tip a %s into the hopper (%d/%d)" % [GameState.ITEMS[item]["name"], queue.size(), HOPPER_CAP]
	if not queue.is_empty():
		return "[E] CRANK it! (%d in the hopper; pumping the windmill sails is faster)" % queue.size()
	return "Millstone ready. Bring turnips or carrots (%d ground). Sails power it; loaf recipe at the workbench." % ground


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	var item := pocket_item(g)
	if item != "" and queue.size() < HOPPER_CAP:
		g.remove_item(item, 1)
		load_item(item)
		return
	if not queue.is_empty():
		crank()
		return
	g.say("The millstone rumbles hopefully. It would like a turnip.")
	_wheel_speed = maxf(_wheel_speed, 4.0)
	Sfx.play_on(self, "grind", 1.2)


func load_item(id: String) -> bool:
	if not repaired or not millable(id) or queue.size() >= HOPPER_CAP:
		return false
	queue.append(id)
	_pulse = 1.0
	if is_inside_tree():
		Sfx.play_on(self, "thud", 1.5)
		Sfx.play_on(self, "rustle", 0.8)
		FX.burst(self, to_global(HOPPER + Vector3(0, 0.1, 0)), FLOUR, 6, 0.1, 1.6, -2.0, "sphere", 70.0)
	_refresh()
	return true


## One turn of the hand crank: lurches the stone round.
func crank() -> bool:
	if not repaired or queue.is_empty() or _crank_cd > 0.0:
		return false
	_crank_cd = CRANK_GAP
	_wheel_speed = minf(_wheel_speed + 5.5, 16.0)
	_pulse = maxf(_pulse, 0.5)
	if is_inside_tree():
		Sfx.play_on(self, "clack", 0.7 + 0.08 * float(queue.size()))
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl != null and pl.has_method("grunt") and randf() < 0.25:
			pl.grunt()
	advance(CRANK_WORK)
	return true


## Adds grinding work and pops sacks when an item is done. Split out so tests can drive it.
func advance(units: float) -> int:
	if not repaired or queue.is_empty():
		return 0
	work += units
	var sacks := 0
	while work >= WORK_PER_ITEM and not queue.is_empty():
		work -= WORK_PER_ITEM
		sacks += _finish_item()
	if queue.is_empty():
		work = 0.0
	return sacks


func _finish_item() -> int:
	var id: String = queue.pop_front()
	ground += 1
	dust = dust_after(dust, 1, 0.0)
	var n := yield_for(id, has_fine())
	var host: Node = get_parent()
	if host != null and game != null:
		for i in n:
			var vel := global_basis * Vector3(randf_range(-0.7, 0.7), randf_range(2.2, 3.4), randf_range(1.5, 2.6))
			Boulder.spawn_ore(host, game, "flour", to_global(SPOUT + Vector3(randf_range(-0.12, 0.12), 0.1 * i, 0)), vel, 0.5)
	if is_inside_tree():
		var spout := to_global(SPOUT)
		FX.burst(self, spout, FLOUR, 18, 0.2, 2.4, -0.8, "sphere", 80.0)
		Sfx.play_on(self, "chime", 1.1)
		Sfx.play_on(self, "thud", 0.9)
		_pulse = 1.0
		if game != null:
			game.say("Fresh flour! %d sack%s from one %s." % [n, "" if n == 1 else "s", GameState.ITEMS[id]["name"].to_lower()])
	_refresh()
	return n


## Pays for the parts (pockets first, then the stash).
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
	set_repaired(true)
	g.shake.emit(0.35)
	g.say("The Millstone settles onto its spindle. Tip in a turnip, then spin the sails or crank!")
	_wheel_speed = 9.0
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, 1.1, 0)), FLOUR, 24, 0.22, 3.0, -1.0, "sphere", 90.0)
		_working.scale = Vector3(1.08, 0.78, 1.08)
		create_tween().tween_property(_working, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return true


func set_repaired(on: bool) -> void:
	repaired = on
	_refresh()


func _refresh() -> void:
	if _working == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	_runner.visible = true
	if not repaired:
		_runner.rotation = Vector3(0.28, 0.4, -0.3)
		_runner.position = Vector3(0.28, 1.14, 0.06)
	else:
		_runner.rotation = Vector3(0, _wheel, 0)
		_runner.position = Vector3(0, 0.98, 0)
	_fine.visible = has_fine()
	_pile.visible = not queue.is_empty()
	if not queue.is_empty():
		var k := float(queue.size()) / float(HOPPER_CAP)
		_pile.position = HOPPER + Vector3(0, -0.28 + 0.2 * k, 0)
		_pile.scale = Vector3.ONE * (0.55 + 0.45 * k)
		(_pile.material_override as StandardMaterial3D).albedo_color = WoodLog.drop_color(str(queue[0]))
	_tag.text = "GRAN'S MILLSTONE\ntip in a turnip, spin the sails" if repaired else "MILLSTONE\n(cracked: %s)" % repair_text()
	_runner_mat.set_shader_parameter("dust", dust if repaired else 0.0)
	_bed_mat.set_shader_parameter("dust", dust if repaired else 0.0)


func _current_spin() -> float:
	var w := get_tree().get_first_node_in_group("windmill") if is_inside_tree() else null
	if w != null and "spin" in w:
		return float(w.spin)
	return wind_spin


func _physics_process(delta: float) -> void:
	_crank_cd = maxf(0.0, _crank_cd - delta)
	if not repaired:
		return
	wind_spin = _current_spin()
	if not queue.is_empty():
		advance(work_rate(wind_spin, has_fine()) * delta)
	dust = dust_after(dust, 0, delta)
	_slurp_loose()


## Loose crops that tumble into the hopper mouth get eaten.
func _slurp_loose() -> void:
	if queue.size() >= HOPPER_CAP or not is_inside_tree():
		return
	var top := to_global(HOPPER)
	for n in get_tree().get_nodes_in_group("pickup"):
		var wl := n as WoodLog
		if wl == null or wl.is_queued_for_deletion() or not millable(wl.item_id):
			continue
		var d := wl.global_position - top
		if Vector2(d.x, d.z).length() < CAPTURE_R and d.y > -1.0 and d.y < 1.4:
			var id := wl.item_id
			FX.burst(self, wl.global_position, WoodLog.drop_color(id), 6, 0.08, 2.0, -3.0, "sphere", 60.0)
			wl.queue_free()
			load_item(id)
			break


func _process(delta: float) -> void:
	_pulse = maxf(0.0, _pulse - delta * 2.6)
	if _runner == null:
		return
	var running := repaired and not queue.is_empty()
	var base := speed_factor(wind_spin) * 1.6 if running else 0.0
	_wheel_speed = move_toward(_wheel_speed, base, delta * (6.0 if _wheel_speed > base else 3.0))
	_wheel += _wheel_speed * delta
	if repaired:
		_runner.rotation.y = _wheel
		_gear.rotation.z = wind_spin * Time.get_ticks_msec() * 0.0035 + _wheel * 0.5
		_shaft.rotation.x = _gear.rotation.z
		_crank.rotation.x = _wheel * 1.4
		var bob := sin(Time.get_ticks_msec() * 0.06) * 0.012 * minf(_wheel_speed / 8.0, 1.0)
		_working.position.y = bob
		# The hopper shoe jiggles; the whole thing hops when you load it.
		_hopper.scale = Vector3.ONE * (1.0 + 0.1 * _pulse * sin(_pulse * 9.0))
		_hopper.rotation.z = sin(Time.get_ticks_msec() * 0.05) * 0.03 * minf(_wheel_speed / 6.0, 1.0)
		_runner_mat.set_shader_parameter("glow", clampf((_wheel_speed - 6.0) / 8.0, 0.0, 1.0))
		_runner_mat.set_shader_parameter("dust", dust)
		_bed_mat.set_shader_parameter("dust", dust)
	_puff.emitting = running and _wheel_speed > 1.0
	_puff.speed_scale = 0.7 + _wheel_speed * 0.12
	if _hum != null:
		_hum.volume_db = -80.0 if not running else -22.0 + clampf(_wheel_speed, 0.0, 14.0) * 0.6
		_hum.pitch_scale = 0.6 + clampf(_wheel_speed / 12.0, 0.0, 1.0) * 0.8
		if running and not _hum.playing:
			_hum.play()
		elif not running and _hum.playing and _wheel_speed < 0.3:
			_hum.stop()
	if game != null:
		var night := game.time_of_day > 0.76 or game.time_of_day < 0.24
		_lamp.light_energy = move_toward(_lamp.light_energy, 1.3 if night and repaired else 0.0, delta)


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "ground": ground, "queue": queue.duplicate(), "work": work, "dust": dust}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	ground = int(d.get("ground", 0))
	queue = []
	for id in d.get("queue", []):
		if millable(str(id)) and queue.size() < HOPPER_CAP:
			queue.append(str(id))
	work = clampf(float(d.get("work", 0.0)), 0.0, WORK_PER_ITEM)
	dust = clampf(float(d.get("dust", 0.0)), 0.0, 1.0)
	_refresh()


func _ready() -> void:
	name = "FlourMill"
	add_to_group("saveable")
	var to := Vector2(Windmill.SPOT.x - SPOT.x, Windmill.SPOT.z - SPOT.z)
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	rotation.y = atan2(-to.y, to.x) + PI    # local -x points at the windmill
	_shaft_len = maxf(to.length() - 3.3, 1.0)
	_build()
	_spot = Spot.new()
	_spot.mill = self
	_spot.interact_radius = 2.3
	_spot.position = Vector3(0.0, 0, 1.9)
	add_child(_spot)
	if game != null:
		game.inventory_changed.connect(_refresh)
	_refresh()


# ---------------------------------------------------------------- model

func _put(parent: Node3D, mi: MeshInstance3D, at: Vector3) -> MeshInstance3D:
	mi.position = at
	parent.add_child(mi)
	return mi


func _stone_mat(base: Color, furrows: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE_SHADER
	m.set_shader_parameter("stone_color", base)
	m.set_shader_parameter("furrows", furrows)
	return m


func _build() -> void:
	_wreck = Node3D.new()
	_working = Node3D.new()
	add_child(_wreck)
	add_child(_working)
	# Always there: slab, table, posts, roof.
	_put(self, Art.box(Vector3(3.2, 0.16, 3.0), Color(0.5, 0.5, 0.54)), Vector3(0, 0.08, 0.1))
	_put(self, Art.box(Vector3(2.0, 0.5, 1.9), TIMBER), Vector3(0, 0.41, 0))
	for sx in [-1.35, 1.35]:
		for sz in [-1.1, 1.2]:
			_put(self, Art.box(Vector3(0.14, 2.7, 0.14), DARK), Vector3(sx, 1.5, sz))
	_put(self, Art.box(Vector3(3.0, 0.12, 0.14), DARK), Vector3(0, 2.8, -1.1))
	_put(self, Art.box(Vector3(3.0, 0.12, 0.14), DARK), Vector3(0, 2.8, 1.2))
	var roof := Art.prism(Vector3(3.6, 0.9, 3.2), ROOFING)
	roof.position = Vector3(0, 3.3, 0.05)
	roof.rotation.y = PI * 0.5
	add_child(roof)
	# The bed stone (never moves) and the runner stone on top.
	var bed := Art.cylinder(0.9, 0.9, 0.3, Color.WHITE, 20)
	_bed_mat = _stone_mat(Color(0.55, 0.54, 0.52), 11.0)
	bed.material_override = _bed_mat
	_put(self, bed, Vector3(0, 0.8, 0))
	_runner = Art.cylinder(0.84, 0.84, 0.26, Color.WHITE, 20)
	_runner_mat = _stone_mat(Color(0.64, 0.62, 0.58), 14.0)
	_runner.material_override = _runner_mat
	add_child(_runner)
	var hoop := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.9
	tor.outer_radius = 1.0
	tor.rings = 18
	tor.ring_segments = 6
	hoop.mesh = tor
	hoop.material_override = Art.mat(DARK)
	hoop.scale = Vector3(1, 1.4, 1)
	_put(self, hoop, Vector3(0, 0.93, 0))
	# Spout and a waiting sack stand.
	var spout := Art.box(Vector3(0.34, 0.1, 0.9), IRON)
	spout.rotation.x = 0.35
	_put(self, spout, Vector3(0, 0.78, 1.05))
	_put(self, Art.box(Vector3(0.6, 0.08, 0.5), DARK), Vector3(0, 0.2, 1.62))
	_tag = Art.label("MILLSTONE", 46, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 3.95, 0.2)
	add_child(_tag)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.8, 0.5)
	_lamp.omni_range = 7.0
	_lamp.light_energy = 0.0
	_lamp.position = Vector3(0, 2.4, 1.2)
	add_child(_lamp)
	_puff = FX.emitter(self, Color(0.98, 0.96, 0.92, 0.8), 14, 1.5, 0.1, Vector3(0.7, 0.04, 0.7), Vector3(0, 0.25, 0), false, "sphere")
	_puff.position = Vector3(0, 1.15, 0)
	_puff.emitting = false
	_puff.initial_velocity_min = 0.25
	_puff.initial_velocity_max = 0.9
	_puff.spread = 100.0
	# Working parts: hopper, shoe, pile, drive gear, line shaft, hand crank, fine stone ring.
	_hopper = Node3D.new()
	_working.add_child(_hopper)
	var cone := Art.cylinder(0.62, 0.14, 0.75, TIMBER, 4)
	cone.rotation.y = PI * 0.25
	_put(_hopper, cone, Vector3(0, 1.98, 0))
	var rim := Art.box(Vector3(1.0, 0.07, 1.0), DARK)
	_put(_hopper, rim, Vector3(0, 2.38, 0))
	_put(_hopper, Art.box(Vector3(0.22, 0.07, 0.5), IRON), Vector3(0, 1.45, 0.14))
	_pile = Art.sphere(0.4, Color.WHITE, 5, 8)
	_pile.material_override = StandardMaterial3D.new()
	(_pile.material_override as StandardMaterial3D).albedo_color = Color.WHITE
	_working.add_child(_pile)
	_gear = Node3D.new()
	_gear.position = Vector3(-1.5, 1.75, 0)
	_working.add_child(_gear)
	var disc := Art.cylinder(0.42, 0.42, 0.14, BRASS, 12)
	disc.rotation.x = PI * 0.5
	_gear.add_child(disc)
	for k in 10:
		var a := k * TAU / 10.0
		var tooth := Art.box(Vector3(0.12, 0.12, 0.16), BRASS.darkened(0.15))
		tooth.position = Vector3(cos(a) * 0.46, sin(a) * 0.46, 0)
		tooth.rotation.z = a
		_gear.add_child(tooth)
	_shaft = Node3D.new()
	_shaft.position = Vector3(-1.5, 1.75, 0)
	_working.add_child(_shaft)
	var rod := Art.cylinder(0.07, 0.07, _shaft_len, Color(0.55, 0.38, 0.22), 6)
	rod.rotation.z = PI * 0.5
	rod.position = Vector3(-_shaft_len * 0.5, 0, 0)
	_shaft.add_child(rod)
	var key := Art.box(Vector3(0.4, 0.14, 0.14), DARK)    # a spoke so you can see it turn
	key.position = Vector3(-_shaft_len * 0.5, 0.0, 0.0)
	_shaft.add_child(key)
	_crank = Node3D.new()
	_crank.position = Vector3(1.2, 1.05, 0.7)
	_working.add_child(_crank)
	var arm := Art.box(Vector3(0.1, 0.1, 0.8), IRON)
	arm.rotation.x = 0.0
	_crank.add_child(arm)
	var knob := Art.sphere(0.1, Color(0.8, 0.2, 0.2), 4, 6)
	knob.position = Vector3(0, 0, 0.4)
	_crank.add_child(knob)
	_crank.rotation.z = PI * 0.5
	_fine = Node3D.new()
	_working.add_child(_fine)
	var band := Art.cylinder(0.88, 0.88, 0.05, BRASS, 20)
	_put(_fine, band, Vector3(0, 1.05, 0))
	# Wreck: a snapped spindle and a loose bit of roof.
	_put(_wreck, Art.box(Vector3(0.12, 0.7, 0.12), DARK), Vector3(-0.5, 1.4, 0.4)).rotation = Vector3(0.5, 0, 0.7)
	_put(_wreck, Art.box(Vector3(0.9, 0.08, 0.3), TIMBER), Vector3(1.0, 0.25, 1.5)).rotation.y = 0.5
	_put(_wreck, Art.box(Vector3(0.5, 0.08, 0.3), TIMBER), Vector3(-1.0, 0.2, 1.8)).rotation.y = -0.8
	# Solid bits you can bump into.
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.0, 1.9)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, 0.5, 0)
	add_child(body)
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = Sfx.make_rumble()
	_hum.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	_hum.volume_db = -80.0
	_hum.unit_size = 5.0
	_hum.max_distance = 22.0
	add_child(_hum)
