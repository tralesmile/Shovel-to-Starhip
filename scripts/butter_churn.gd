class_name ButterChurn
extends Node3D
## Gran's Dash Churn, by the cow paddock. Mend it, pour in two milks, then PLUNGE: the dasher
## springs back up on its own, and a stroke only counts properly if you wait until the handle is
## up (the knob flashes gold). Hammer [E] too early and you just slop cream about. The window in
## the front shows the cream thicken, speckle and clump. When the butter "breaks", the pats and a
## bottle of buttermilk leap out onto the grass.

const SPOT := Vector3(13.6, 0.0, -15.8)
const REPAIR := {"plank": 5, "copper_ingot": 1}
const MILK_NEEDED := 2
const RISE_SECONDS := 0.55        ## how long the dasher takes to spring back up
const READY_AT := 0.85            ## handle height for a full stroke
const HALF_AT := 0.5
const STROKES_NEEDED := 14.0      ## full strokes to make the butter break (before streak bonus)
const SETTLE_SECONDS := 2.0       ## stop this long and the rhythm is lost
const CLEAN_SHARE := 0.75         ## share of full strokes that earns the second pat
const WOOD := Color(0.62, 0.42, 0.23)
const BRASS := Color(0.85, 0.66, 0.25)

var game: GameState
var repaired := false
var milk := 0                 ## milks in the barrel (saved)
var progress := 0.0           ## 0..1 towards butter (saved)
var strokes := 0              ## strokes this load (saved)
var full_strokes := 0         ## good ones among them (saved)
var made := 0                 ## pats ever churned (saved)
var streak := 0
var height := 1.0             ## dasher height, 0 = just plunged
var _idle := 0.0
var _squash := 0.0
var _dash_y := 1.0
var _spot: Spot
var _tag: Label3D
var _wreck: Node3D
var _working: Node3D
var _body: Node3D
var _dasher: Node3D
var _knob_mat: StandardMaterial3D
var _window_mat: ShaderMaterial
var _splash: CPUParticles3D


class Spot extends Interactable:
	var churn: ButterChurn

	func get_prompt(g: GameState) -> String:
		return churn.prompt(g)

	func interact(g: GameState) -> void:
		churn.use(g)


# ---------------------------------------------------------------- pure rules (tested)

static func rise(h: float, seconds: float) -> float:
	return minf(1.0, h + seconds / RISE_SECONDS)


## "full", "half" or "slop" depending on how far the handle had come back up.
static func grade(h: float) -> String:
	if h >= READY_AT:
		return "full"
	return "half" if h >= HALF_AT else "slop"


## How much one stroke moves the butter on. A rhythm of full strokes speeds it up (capped).
static func gain(kind: String, run: int) -> float:
	var base: float = {"full": 1.0, "half": 0.4}.get(kind, 0.0)
	return base * (1.0 + 0.06 * mini(run, 5)) / STROKES_NEEDED


static func pats(good: int, total: int) -> int:
	return 2 if total > 0 and float(good) / float(total) >= CLEAN_SHARE else 1


## What the window shows, for the prompt.
static func stage(p: float) -> String:
	if p < 0.34:
		return "frothy cream"
	if p < 0.67:
		return "thick cream"
	return "butter grains!"


static func milk_in(g: GameState) -> String:
	for id in ["cow_milk", "goat_milk"]:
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
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 1.7


# ---------------------------------------------------------------- behaviour

func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Dash Churn (%s)" % repair_text()
		return "Cracked Dash Churn. Needs %s  (still short: %s)" % [repair_text(), miss]
	if milk >= MILK_NEEDED:
		return "[E] PLUNGE when the handle is up! (%s, %d%%)" % [stage(progress), int(progress * 100.0)]
	if milk_in(g) != "":
		return "[E] Pour in Milk (%d/%d)" % [milk, MILK_NEEDED]
	return "Dash Churn (%d/%d milks). Milk the cows in the north meadow." % [milk, MILK_NEEDED]


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	if milk >= MILK_NEEDED:
		plunge()
		return
	var id := milk_in(g)
	if id != "":
		g.remove_item(id, 1)
		pour()
		return
	g.say("The churn is dry. Cows (and goats) have the answer.")


func pour() -> bool:
	if not repaired or milk >= MILK_NEEDED:
		return false
	milk += 1
	_squash = 0.6
	if is_inside_tree():
		Sfx.play_on(self, "splosh", 1.2 + 0.2 * milk)
		if milk >= MILK_NEEDED and game != null:
			game.say("Now plunge! Wait for the gold knob, then [E]. Find the rhythm.")
	_refresh()
	return true


## One stroke of the dasher. Returns its grade, or "" when there is nothing to churn.
func plunge() -> String:
	if not repaired or milk < MILK_NEEDED:
		return ""
	var kind := grade(height)
	strokes += 1
	if kind == "full":
		full_strokes += 1
		streak += 1
	else:
		streak = 0
	progress = minf(1.0, progress + gain(kind, streak))
	height = 0.0
	_idle = 0.0
	_squash = 1.0 if kind == "full" else 0.45
	if is_inside_tree():
		if kind == "full":
			Sfx.play_on(self, "thud", 1.1 + 0.07 * mini(streak, 8))
			Sfx.play_on(self, "splosh", 0.8 + 0.4 * progress)
			if game != null:
				game.shake.emit(0.08)
		elif kind == "half":
			Sfx.play_on(self, "splosh", 1.5)
		else:
			Sfx.play_on(self, "squeak", 0.7)
			if _splash != null:
				_splash.restart()
				_splash.emitting = true
	if progress >= 0.999:
		_finish()
	return kind


func _finish() -> void:
	var n := pats(full_strokes, strokes)
	made += n
	milk = 0
	progress = 0.0
	strokes = 0
	full_strokes = 0
	streak = 0
	var host: Node = get_parent()
	if host != null and game != null and is_inside_tree():
		var drops: Array = ["buttermilk"]
		for i in n:
			drops.append("butter")
		for id in drops:
			var vel := global_basis * Vector3(randf_range(-1.2, 1.2), randf_range(3.2, 4.4), randf_range(1.2, 2.4))
			Boulder.spawn_ore(host, game, str(id), to_global(Vector3(randf_range(-0.15, 0.15), 1.5, 0.3)), vel, 0.7)
		Sfx.play_on(self, "fanfare", 1.15)
		FX.burst(self, to_global(Vector3(0, 1.4, 0)), Color(1.0, 0.86, 0.32), 24, 0.09, 3.4, -7.0, "sphere", 70.0)
		game.say("BUTTER! %d pat%s and a bottle of buttermilk leap out." % [n, "" if n == 1 else "s"])
	_refresh()


func advance(seconds: float) -> void:
	height = rise(height, seconds)
	_idle += seconds
	if _idle > SETTLE_SECONDS:
		streak = 0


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
	g.say("The Dash Churn is whole again. Two milks make butter.")
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, 1.0, 0)), Color(0.95, 0.9, 0.7), 20, 0.12, 3.0, -1.0, "sphere", 90.0)
	_refresh()
	return true


func _refresh() -> void:
	if _working == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	_tag.text = "GRAN'S DASH CHURN\n%s" % ("%d pats churned" % made if repaired else "(cracked: %s)" % repair_text())


func _physics_process(delta: float) -> void:
	if repaired:
		advance(delta)


func _process(delta: float) -> void:
	if _dasher == null:
		return
	var loaded := milk >= MILK_NEEDED
	# Fast down, springy back up.
	var want := height if loaded else 1.0
	_dash_y = lerpf(_dash_y, want, 1.0 - exp(-(28.0 if want < _dash_y else 18.0) * delta))
	_dasher.position.y = 1.18 + 0.5 * _dash_y
	_squash = maxf(0.0, _squash - delta * 4.0)
	var s := _squash * _squash
	_body.scale = Vector3(1.0 + 0.07 * s, 1.0 - 0.09 * s, 1.0 + 0.07 * s)
	var ready := loaded and height >= READY_AT
	_knob_mat.emission_energy_multiplier = lerpf(_knob_mat.emission_energy_multiplier, 2.2 if ready else 0.0, 1.0 - exp(-20.0 * delta))
	_window_mat.set_shader_parameter("level", float(milk) / MILK_NEEDED)
	_window_mat.set_shader_parameter("progress", progress)
	_window_mat.set_shader_parameter("slosh", _squash)


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "milk": milk, "progress": progress, "strokes": strokes, "full": full_strokes, "made": made}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	milk = clampi(int(d.get("milk", 0)), 0, MILK_NEEDED)
	progress = clampf(float(d.get("progress", 0.0)), 0.0, 0.95)
	strokes = maxi(0, int(d.get("strokes", 0)))
	full_strokes = clampi(int(d.get("full", 0)), 0, strokes)
	made = maxi(0, int(d.get("made", 0)))
	streak = 0
	height = 1.0
	_refresh()


func _ready() -> void:
	name = "ButterChurn"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	_spot = Spot.new()
	_spot.churn = self
	_spot.interact_radius = 1.9
	_spot.position = Vector3(0.0, 0, 0.9)
	add_child(_spot)
	if game != null:
		game.inventory_changed.connect(_refresh)
	_refresh()


# ---------------------------------------------------------------- model

func _put(parent: Node3D, mi: MeshInstance3D, at: Vector3) -> MeshInstance3D:
	mi.position = at
	parent.add_child(mi)
	return mi


func _hoop(parent: Node3D, y: float, r: float) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.022
	tm.outer_radius = r + 0.022
	tm.rings = 24
	tm.ring_segments = 6
	var h := MeshInstance3D.new()
	h.mesh = tm
	h.material_override = Art.mat(BRASS)
	h.position.y = y
	parent.add_child(h)


func _build() -> void:
	_wreck = Node3D.new()
	_working = Node3D.new()
	add_child(_wreck)
	add_child(_working)
	# Flagstone and a milking stool.
	_put(self, Art.cylinder(0.95, 1.0, 0.1, Color(0.6, 0.58, 0.55), 10), Vector3(0, 0.03, 0))
	_put(self, Art.cylinder(0.24, 0.24, 0.07, WOOD.lightened(0.1), 12), Vector3(-0.9, 0.42, 0.25))
	for k in 3:
		var a := k * TAU / 3.0
		_put(self, Art.cylinder(0.035, 0.045, 0.4, WOOD.darkened(0.2), 6), Vector3(-0.9 + 0.14 * cos(a), 0.2, 0.25 + 0.14 * sin(a)))
	# The tapering barrel, in vertical staves with two tones.
	_body = Node3D.new()
	_body.position.y = 0.08
	add_child(_body)
	_put(_body, Art.cylinder(0.33, 0.45, 1.05, WOOD, 14), Vector3(0, 0.55, 0))
	for k in 7:
		var a := k * TAU / 7.0 + 0.45
		var stave := _put(_body, Art.box(Vector3(0.1, 1.04, 0.025), WOOD.darkened(0.16)), Vector3(sin(a) * 0.385, 0.55, cos(a) * 0.385))
		stave.basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.113)
	_hoop(_body, 0.12, 0.45)
	_hoop(_body, 0.92, 0.365)
	_put(_body, Art.cylinder(0.35, 0.35, 0.08, WOOD.darkened(0.25), 14), Vector3(0, 1.11, 0))
	# The window: a brass-framed pane showing what the cream is up to.
	var frame := _put(_working, Art.box(Vector3(0.38, 0.46, 0.05), BRASS), Vector3(0, 0.64, 0.4))
	frame.rotation.x = -0.113
	var quad := QuadMesh.new()
	quad.size = Vector2(0.31, 0.39)
	_window_mat = ShaderMaterial.new()
	_window_mat.shader = load("res://scripts/shaders/churn_window.gdshader")
	quad.material = _window_mat
	var pane := MeshInstance3D.new()
	pane.mesh = quad
	pane.position = Vector3(0, 0.64, 0.43)
	pane.rotation.x = -0.113
	_working.add_child(pane)
	# The dasher: pole, cross handle and the knob that flashes when it is time.
	_dasher = Node3D.new()
	_dasher.position.y = 1.68
	_working.add_child(_dasher)
	_put(_dasher, Art.cylinder(0.035, 0.035, 0.9, WOOD.lightened(0.2), 8), Vector3(0, -0.3, 0))
	_put(_dasher, Art.box(Vector3(0.52, 0.06, 0.06), WOOD.lightened(0.15)), Vector3(0, 0.16, 0))
	var knob := _put(_dasher, Art.sphere(0.085, BRASS, 8, 12), Vector3(0, 0.24, 0))
	_knob_mat = StandardMaterial3D.new()
	_knob_mat.albedo_color = BRASS
	_knob_mat.roughness = 0.35
	_knob_mat.emission_enabled = true
	_knob_mat.emission = Color(1.0, 0.8, 0.25)
	_knob_mat.emission_energy_multiplier = 0.0
	knob.material_override = _knob_mat
	_splash = FX.emitter(self, Color(1, 0.98, 0.9, 0.95), 18, 0.6, 0.06, Vector3(0.12, 0.02, 0.12), Vector3(0, -7.0, 0), true, "sphere")
	_splash.position = Vector3(0, 1.25, 0)
	_splash.initial_velocity_min = 1.2
	_splash.initial_velocity_max = 2.4
	_splash.spread = 60.0
	_splash.one_shot = true
	_splash.explosiveness = 0.9
	_splash.emitting = false
	# Wreck: the dasher snapped and lying on the stones.
	_put(_wreck, Art.cylinder(0.035, 0.035, 0.9, WOOD.lightened(0.2), 8), Vector3(0.55, 0.12, 0.45)).rotation = Vector3(0.0, 0.7, PI * 0.5)
	_put(_wreck, Art.box(Vector3(0.52, 0.06, 0.06), WOOD.darkened(0.2)), Vector3(0.2, 0.12, 0.75)).rotation.y = -0.4
	_tag = Art.label("DASH CHURN", 44, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 2.35, 0)
	add_child(_tag)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.45
	cyl.height = 1.2
	cs.shape = cyl
	body.add_child(cs)
	body.position = Vector3(0, 0.68, 0)
	add_child(body)
