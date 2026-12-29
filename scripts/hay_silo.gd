class_name HaySilo
extends Node3D
## Gran's Hay Silo and Feed Trough. Mend the silo, tip hay into it with [E], then fork a portion
## into the trough. Tamed goats and hens within earshot trot over, kneel at the trough and munch:
## a fed animal gains a heart (once a day) and a fed goat gives TWO pails of milk instead of one.

const SPOT := Vector3(-6.4, 0.0, 8.0)
const HAY_CAP := 30
const HAY_PER_PORTION := 3
const PORTION_CAP := 3
const EAT_SECONDS := 4.0
const CALL_RANGE := 22.0
const REPAIR := {"plank": 5, "stone": 2}
const WOOD := Color(0.62, 0.42, 0.24)
const STRAW_SHADER := preload("res://scripts/shaders/silo_straw.gdshader")

var game: GameState
var repaired := false
var hay := 0                  ## hay stored in the silo (saved)
var portions := 0             ## portions in the trough (saved)
var fed_total := 0            ## meals served ever (saved)
var _scan := 0.0
var _wob := 0.0
var _wob_v := 0.0
var _cows_eating := 0        ## cows walking to or eating at the trough
var _eaters: Array = []       ## critters walking to or eating at the trough (slot = index)
var _tag: Label3D
var _wreck: Node3D
var _working: Node3D
var _level: MeshInstance3D
var _mound: MeshInstance3D
var _dust: CPUParticles3D
var _crumbs: CPUParticles3D
var _glow: OmniLight3D
var glow_amount := 0.0       ## 0..1 warm chaff glow at the hatch, fades fast


class Spot extends Interactable:
	var silo: HaySilo
	var trough := false

	func get_prompt(g: GameState) -> String:
		return silo.prompt(g, trough)

	func interact(g: GameState) -> void:
		silo.use(g, trough)


# ---------------------------------------------------------------- pure rules (tested)

## How much of `amount` fits in a silo already holding `stored`.
static func accepted(stored: int, amount: int) -> int:
	return clampi(HAY_CAP - stored, 0, maxi(amount, 0))


## Rustle pitch for a tip: low and hollow when empty, bright when the silo is nearly full.
static func tip_pitch(stored: int) -> float:
	return lerpf(0.8, 1.3, level_frac(stored))


## Squash kick (0..0.06) from tipping `k` hay in; bigger loads thump harder.
static func chaff_count(k: int) -> int:
	return clampi(6 + k * 4, 8, 40)


static func glow_after(g: float, delta: float) -> float:
	return maxf(0.0, g - delta * 1.6)


static func tip_kick(k: int) -> float:
	return clampf(float(k) * 0.008, 0.0, 0.06)


## One step of the damped bounce of the silo body. Returns [scale, velocity].
static func wobble_step(x: float, v: float, dt: float) -> Array:
	v += (-90.0 * x - 7.0 * v) * dt
	return [x + v * dt, v]


static func can_fork(stored: int, ports: int) -> bool:
	return stored >= HAY_PER_PORTION and ports < PORTION_CAP


static func level_frac(stored: int) -> float:
	return clampf(float(stored) / float(HAY_CAP), 0.0, 1.0)


## May this animal be fed today?
static func hungry(fed_day: int, today: int) -> bool:
	return fed_day != today


static func milk_yield(fed_today: bool) -> int:
	return 2 if fed_today else 1


static func hearts_after(h: int, max_h: int) -> int:
	return mini(h + 1, max_h)


## Where the n-th animal stands, in the trough's local space (a row along its front).
static func slot_offset(i: int) -> Vector3:
	return Vector3((i - 1) * 0.75, 0.0, 1.0)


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
	return Vector2(x - SPOT.x - 1.4, z - SPOT.z).length() < 3.0


# ---------------------------------------------------------------- behaviour

func prompt(g: GameState, trough: bool) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Hay Silo (%s)" % repair_text()
		return "Leaning Hay Silo. Needs %s  (still short: %s)" % [repair_text(), miss]
	if trough:
		if portions >= PORTION_CAP:
			return "Feed Trough is full (%d/%d). Animals will come." % [portions, PORTION_CAP]
		if can_fork(hay, portions):
			return "[E] Fork hay into the trough (%d/%d)" % [portions, PORTION_CAP]
		return "Feed Trough (empty). The silo needs %d hay." % HAY_PER_PORTION
	if g.count("hay") > 0 and hay < HAY_CAP:
		return "[E] Tip hay into the silo (%d/%d)" % [hay, HAY_CAP]
	return "Hay Silo (%d/%d). Cut grass with the scythe for hay." % [hay, HAY_CAP]


func use(g: GameState, trough: bool) -> void:
	if not repaired:
		repair(g)
		return
	if trough:
		if not fork_hay():
			g.say("The trough wants %d hay from the silo first." % HAY_PER_PORTION if portions < PORTION_CAP else "The trough is already heaped.")
		return
	var n := accepted(hay, g.count("hay"))
	if n <= 0:
		g.say("No hay to tip in." if g.count("hay") == 0 else "The silo is stuffed to the rafters.")
		return
	g.remove_item("hay", n)
	store(n)


func store(n: int) -> int:
	var k := accepted(hay, n)
	hay += k
	if k > 0 and is_inside_tree():
		Sfx.play_on(self, "rustle", tip_pitch(hay))
		_wob_v -= tip_kick(k) * 30.0
		if _dust != null:
			_dust.amount = chaff_count(k)
			_dust.restart()
			_dust.emitting = true
		glow_amount = clampf(0.4 + 0.12 * k, 0.4, 1.0)
		FX.burst(self, to_global(Vector3(0, 3.4, 0.2)), Color(0.93, 0.78, 0.3), 12, 0.1, 2.2, 1.0, "box", 140.0)
	_refresh()
	return k


func fork_hay() -> bool:
	if not repaired or not can_fork(hay, portions):
		return false
	hay -= HAY_PER_PORTION
	portions += 1
	if is_inside_tree():
		Sfx.play_on(self, "rustle", 1.2)
		FX.burst(self, trough_pos() + Vector3(0, 0.5, 0), Color(0.93, 0.78, 0.3), 10, 0.09, 1.8, 0.8, "box", 100.0)
	_refresh()
	return true


func trough_pos() -> Vector3:
	return to_global(Vector3(2.8, 0.0, 0.0))


func slot_pos(i: int) -> Vector3:
	return to_global(Vector3(2.8, 0.0, 0.0) + slot_offset(i))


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
	g.say("The Hay Silo stands up straight. Tip hay in, fork it into the trough, and call your animals.")
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, 2.0, 0)), Color(0.95, 0.85, 0.4), 20, 0.12, 3.0, -1.0, "sphere", 90.0)
	_refresh()
	return true


## Cows share the trough. Where the n-th cow stands (further out than the small animals).
func cow_pos(i: int) -> Vector3:
	return to_global(Vector3(2.8, 0.0, 0.0) + Vector3((i - 1) * 1.5, 0.0, 2.1))


func cow_can_eat() -> bool:
	return repaired and portions > _eaters.size() + _cows_eating


func cow_begin() -> void:
	_cows_eating += 1


func cow_abort() -> void:
	_cows_eating = maxi(0, _cows_eating - 1)


func cow_done() -> void:
	_cows_eating = maxi(0, _cows_eating - 1)
	if portions > 0:
		portions -= 1
		fed_total += 1
	_refresh()


## Called by an animal that finished its meal at the trough.
func meal_done(c: Node) -> void:
	_eaters.erase(c)
	if portions > 0:
		portions -= 1
		fed_total += 1
	_refresh()


func _scan_animals() -> void:
	if portions <= _eaters.size() + _cows_eating or _eaters.size() >= PORTION_CAP:
		return
	var day := game.day if game != null else 0
	for grp in ["flock_goat", "flock"]:
		for n in get_tree().get_nodes_in_group(grp):
			var c := n as Critter
			if c == null or _eaters.has(c) or portions <= _eaters.size() + _cows_eating or _eaters.size() >= PORTION_CAP:
				continue
			if not c.tamed or c.penned or c.held or c.thrown or c.ridden or not hungry(c.fed_day, day):
				continue
			if c.global_position.distance_to(trough_pos()) > CALL_RANGE:
				continue
			c.go_eat(self, _eaters.size())
			_eaters.append(c)


func _refresh() -> void:
	if _working == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	_level.scale.y = maxf(0.02, level_frac(hay))
	_level.position.y = 0.4 + 1.6 * level_frac(hay)
	_mound.visible = portions > 0
	_mound.scale = Vector3(1.0, 0.4 + 0.6 * portions / float(PORTION_CAP), 1.0)
	_tag.text = "GRAN'S HAY SILO\n%s" % ("hay %d/%d  |  trough %d/%d" % [hay, HAY_CAP, portions, PORTION_CAP] if repaired else "(leaning: %s)" % repair_text())


func _physics_process(delta: float) -> void:
	if not repaired or game == null:
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_eaters = _eaters.filter(func(c): return is_instance_valid(c) and c.feed_target == self)
		_scan_animals()


func _process(_delta: float) -> void:
	if _glow != null:
		glow_amount = glow_after(glow_amount, _delta)
		_glow.light_energy = glow_amount * 1.8
		_glow.visible = glow_amount > 0.0
	if absf(_wob) > 0.0005 or absf(_wob_v) > 0.0005:
		var st := wobble_step(_wob, _wob_v, minf(_delta, 0.033))
		_wob = st[0]
		_wob_v = st[1]
		if _level != null and _level.get_parent() is Node3D:
			(_level.get_parent() as Node3D).scale = Vector3(1.0 - _wob * 0.5, 1.0 + _wob, 1.0 - _wob * 0.5)
	if _crumbs != null:
		var munching := false
		for c in _eaters:
			if is_instance_valid(c) and c.feed_eating > 0.0:
				munching = true
		_crumbs.emitting = munching


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "hay": hay, "portions": portions, "fed": fed_total}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	hay = clampi(int(d.get("hay", 0)), 0, HAY_CAP)
	portions = clampi(int(d.get("portions", 0)), 0, PORTION_CAP)
	fed_total = maxi(0, int(d.get("fed", 0)))
	_refresh()


func _ready() -> void:
	name = "HaySilo"
	add_to_group("saveable")
	add_to_group("hay_silo")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	for t in [false, true]:
		var s := Spot.new()
		s.silo = self
		s.trough = t
		s.interact_radius = 1.8
		s.position = Vector3(2.8, 0, -1.0) if t else Vector3(0.0, 0, 1.6)
		add_child(s)
	if game != null:
		game.inventory_changed.connect(_refresh)
	_refresh()


# ---------------------------------------------------------------- model

func _put(parent: Node3D, mi: MeshInstance3D, at: Vector3) -> MeshInstance3D:
	mi.position = at
	parent.add_child(mi)
	return mi


func _straw(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = STRAW_SHADER
	mi.material_override = m
	mi.position = at
	return mi


func _build() -> void:
	_wreck = Node3D.new()
	_working = Node3D.new()
	add_child(_wreck)
	add_child(_working)
	# Tower: a fat barrel of boards with iron hoops, a cone cap and a hay window.
	_put(self, Art.cylinder(1.0, 1.1, 3.4, WOOD, 12), Vector3(0, 1.7, 0))
	for y in [0.6, 1.7, 2.8]:
		_put(self, Art.cylinder(1.04, 1.04, 0.08, Color(0.28, 0.29, 0.34), 12), Vector3(0, y, 0)).scale = Vector3(1.04 + 0.03 * (2.8 - y), 1, 1.04 + 0.03 * (2.8 - y))
	_put(_working, Art.cylinder(0.02, 1.35, 1.1, Color(0.55, 0.22, 0.18), 12), Vector3(0, 3.95, 0))
	# Window slot showing the hay level (a straw column inside a dark frame).
	_put(self, Art.box(Vector3(0.5, 2.0, 0.1), Color(0.12, 0.09, 0.07)), Vector3(0, 1.75, 1.0))
	var col := CylinderMesh.new()
	col.top_radius = 0.2
	col.bottom_radius = 0.2
	col.height = 1.0
	_level = _straw(col, Vector3(0, 0.4, 1.02))
	_level.scale = Vector3(1, 0.02, 0.4)
	_working.add_child(_level)
	# Trough: a long wooden box with a heap of straw.
	_put(self, Art.box(Vector3(2.0, 0.45, 0.6), WOOD.darkened(0.1)), Vector3(2.8, 0.3, 0))
	for sx in [-0.85, 0.85]:
		_put(self, Art.box(Vector3(0.12, 0.35, 0.5), WOOD.darkened(0.3)), Vector3(2.8 + sx, 0.1, 0))
	var heap := SphereMesh.new()
	heap.radius = 0.5
	heap.height = 0.7
	_mound = _straw(heap, Vector3(2.8, 0.6, 0))
	_mound.scale = Vector3(1.6, 0.4, 0.8)
	_working.add_child(_mound)
	_tag = Art.label("HAY SILO", 44, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 5.3, 0)
	add_child(_tag)
	_dust = FX.emitter(self, Color(1, 0.92, 0.6, 0.7), 14, 1.4, 0.05, Vector3(0.4, 0.1, 0.1), Vector3(0, -0.3, 0), true, "sphere")
	_dust.position = Vector3(0, 3.4, 1.0)
	_dust.one_shot = true
	_dust.emitting = false
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.82, 0.4)
	_glow.omni_range = 4.5
	_glow.shadow_enabled = false
	_glow.visible = false
	_glow.position = Vector3(0, 3.6, 1.0)
	add_child(_glow)
	_crumbs = FX.emitter(self, Color(0.95, 0.82, 0.35), 8, 0.7, 0.05, Vector3(0.8, 0.05, 0.1), Vector3(0, -2.0, 0), false, "box")
	_crumbs.position = Vector3(2.8, 0.9, 0.3)
	_crumbs.emitting = false
	# Wreck: a tipped-over barrel body and a bent cap.
	_put(_wreck, Art.cylinder(1.0, 1.1, 1.6, WOOD.darkened(0.25), 12), Vector3(0, 0.9, 0)).rotation = Vector3(0.0, 0.0, 0.25)
	_put(_wreck, Art.cylinder(0.02, 1.35, 1.1, Color(0.55, 0.22, 0.18).darkened(0.2), 12), Vector3(1.6, 0.4, 0.8)).rotation = Vector3(1.2, 0.0, 0.6)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.1
	cyl.height = 3.4
	cs.shape = cyl
	body.add_child(cs)
	body.position = Vector3(0, 1.7, 0)
	add_child(body)
