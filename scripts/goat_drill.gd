class_name GoatDrill
extends Node3D
## Gran's Goat Drill: a man-sized (goat-sized) treadwheel belted to an auger over an old ore vein.
## Run it yourself ([W] to run, Shift to leg it, Space to hop out) or put your tamed goat in and
## walk away. Ore pops out as real pick-ups; far from home it waits in the hopper. Push too hard
## and the wheel takes you round with it. Local +Z is the way the runner faces.

const SPOT := Vector3(-30.0, 0.0, -19.5)
const REPAIR := {"plank": 5, "copper_ingot": 2}
const AXLE_Y := DrillRules.RADIUS + 0.32
const DRILL_AT := Vector3(0.0, 0.0, 3.0)
const HOPPER_AT := Vector3(1.5, 0.0, 2.0)
const AWAY := 18.0                 ## farther than this, finds go to the hopper
const GOAT_REACH := 8.0
const BIT_ID := "gem_bit"
const WOOD := Color(0.6, 0.4, 0.22)
const IRON := Color(0.32, 0.33, 0.38)
const GAUGE_SHADER := preload("res://scripts/shaders/core_gauge.gdshader")

var game: GameState
var repaired := false
var spin := 0.0                ## rad/s
var angle := 0.0
var heat := 0.0
var jam := 0.0
var mined := 0                 ## pieces taken from today's vein (this is also the depth)
var goat_done := 0             ## pieces the goat has ground out today
var progress := 0.0
var hopper := {}
var runner: Node3D = null      ## the farmer, when in the wheel
var goat: Critter = null
var push := 0.0                ## the farmer's input this frame
var sprint := false
var tumble_t := 0.0
var angle_tumble := 0.0

var _wheel: Node3D
var _auger: Node3D
var _carriage: Node3D
var _belt_marks: Array = []
var _gauge_mat: ShaderMaterial
var _bit_mat: StandardMaterial3D
var _wreck: Node3D
var _working: Node3D
var _hopper_pile: Node3D
var _bin_spot: Spot          ## only answers [E] while there is something in the hopper
var _dust: CPUParticles3D
var _sparks: CPUParticles3D
var _steam: CPUParticles3D
var _tag: Label3D
var _slat := 0.0
var _thump := 0.0
var _auger_a := 0.0


class Spot extends Interactable:
	var drill: GoatDrill
	var is_hopper := false

	func get_prompt(g: GameState) -> String:
		return drill.hopper_prompt() if is_hopper else drill.prompt(g)

	func interact(g: GameState) -> void:
		if is_hopper:
			drill.empty_hopper(g)
		else:
			drill.use(g)


static func in_yard(x: float, z: float, margin: float = 0.0) -> bool:
	return x > SPOT.x - 2.2 - margin and x < SPOT.x + 2.8 + margin and z > SPOT.z - 2.2 - margin and z < SPOT.z + 4.4 + margin


static func repair_text() -> String:
	var parts: PackedStringArray = []
	for id in REPAIR:
		parts.append("%d %s" % [REPAIR[id], GameState.ITEMS[id]["name"]])
	return ", ".join(parts)


static func missing_parts(g: GameState) -> String:
	var miss: PackedStringArray = []
	for id in REPAIR:
		var short := int(REPAIR[id]) - g.count_with_stash(id)
		if short > 0:
			miss.append("%d %s" % [short, GameState.ITEMS[id]["name"]])
	return ", ".join(miss)


func _ready() -> void:
	name = "GoatDrill"
	add_to_group("saveable")
	add_to_group("daily")
	position = SPOT
	position.y = Terrain.height_at(SPOT.x, SPOT.z)
	_build()
	var spot := Spot.new()
	spot.drill = self
	spot.interact_radius = 2.1
	spot.position = Vector3(0.7, 0, 0)
	add_child(spot)
	_bin_spot = Spot.new()
	_bin_spot.drill = self
	_bin_spot.is_hopper = true
	_bin_spot.interact_radius = 1.2
	_bin_spot.position = HOPPER_AT
	add_child(_bin_spot)
	_refresh()


func gem_bit() -> bool:
	return game != null and game.count(BIT_ID) > 0


func left() -> int:
	return maxi(0, DrillRules.vein_size(gem_bit()) - mined)


## The farm's goat, if she is a friend, free and close enough to coax in.
func ready_goat() -> Critter:
	if not is_inside_tree():
		return null
	var cart := get_tree().current_scene.get_node_or_null("GoatCart") as GoatCart if get_tree().current_scene != null else null
	for n in get_tree().get_nodes_in_group("flock_goat"):
		var c := n as Critter
		if c == null or not c.tamed or c.held or c.thrown or c.ridden or c.wheeling:
			continue
		if cart != null and cart.goat == c:
			continue
		if Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length() <= GOAT_REACH:
			return c
	return null


func _goat_quota_left(c: Critter) -> int:
	return DrillRules.goat_quota(game != null and c.fed_day == game.day) - goat_done


func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Goat Drill (%s)" % repair_text()
		return "Broken Goat Drill. Needs %s  (still short: %s)" % [repair_text(), miss]
	if runner != null:
		return ""
	if goat != null:
		return "[E] Let the goat out (%s, %d pieces left in the vein)" % [DrillRules.layer_name(DrillRules.layer_of(mined)), left()]
	if left() == 0:
		return "The vein is spent for today. It settles back overnight."
	var c := ready_goat()
	if c != null and _goat_quota_left(c) > 0:
		return "[E] Put your goat in the wheel (crouch to run it yourself)  vein: %d" % left()
	return "[E] Hop in the treadwheel  (%s, %d pieces left)" % [DrillRules.layer_name(DrillRules.layer_of(mined)), left()]


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	if goat != null:
		release_goat()
		g.say("The goat hops down, deeply satisfied with herself.")
		return
	if runner != null:
		return
	if left() == 0:
		g.say("Nothing left to chew. Try again tomorrow.")
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	var crouched: bool = pl != null and bool(pl.get("crouching"))
	var c := ready_goat()
	if c != null and not crouched:
		if _goat_quota_left(c) > 0:
			put_goat(c)
			return
		g.say("The goat gives you A Look. She has done her shift. Run it yourself!")
	if pl != null and pl.has_method("enter_wheel") and pl.call("enter_wheel", self):
		g.say("[W] to run, [Shift] to leg it, [S] brakes, [Space] hops out. Don't overdo it.")


func repair(g: GameState) -> bool:
	if repaired or missing_parts(g) != "":
		g.say("Needs %s." % repair_text())
		return false
	for id in REPAIR:
		var wanted := int(REPAIR[id])
		var from_pockets := mini(wanted, g.count(id))
		if from_pockets > 0:
			g.remove_item(id, from_pockets)
		if wanted > from_pockets:
			g.stash[id] = int(g.stash.get(id, 0)) - (wanted - from_pockets)
			if int(g.stash[id]) <= 0:
				g.stash.erase(id)
	repaired = true
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, AXLE_Y, 0)), WOOD.lightened(0.3), 24, 0.09, 4.0, -7.0, "box", 140.0)
	g.say("The Goat Drill stands up, creaking. Run in the wheel, or bring a tame goat.")
	_refresh()
	return true


func put_goat(c: Critter) -> bool:
	if not repaired or goat != null or runner != null or left() == 0:
		return false
	goat = c
	c.wheeling = true
	c.global_position = to_global(Vector3(0, AXLE_Y - DrillRules.RADIUS, 0))
	c.rotation = Vector3(0, global_rotation.y, 0)
	if is_inside_tree():
		Sfx.play_on(c, "bleat", 1.15)
	if game != null:
		game.say("In she trots. You can leave her to it: finds wait in the hopper.")
	_refresh()
	return true


func release_goat() -> void:
	if goat == null:
		return
	var c := goat
	goat = null
	if is_instance_valid(c):
		c.wheeling = false
		var out := to_global(Vector3(1.6, 0, -0.6))
		out.y = Critter.ground_y(out.x, out.z)
		c.global_position = out
		c.home = c.position
		if is_inside_tree():
			FX.burst(self, out + Vector3(0, 0.3, 0), Color(0.8, 0.72, 0.55), 8, 0.14, 2.0, -1.0, "sphere", 130.0)
	_refresh()


## The farmer climbs in or out (called by Player).
func set_runner(r: Node3D) -> void:
	runner = r
	push = 0.0
	sprint = false
	tumble_t = 0.0
	_refresh()


func pace_text() -> String:
	if jam > 0.0:
		return "JAMMED (cooling)"
	return "%s  |  %s: %d left" % [DrillRules.pace(spin), DrillRules.layer_name(DrillRules.layer_of(mined)), left()]


## Where the farmer's feet are, and how far round the wheel they have crept (radians).
func runner_pose() -> Array:
	var a := clampf((spin - 1.8) * 0.16, -0.05, 0.42)
	if tumble_t > 0.0:
		a = angle_tumble
	var r := DrillRules.RADIUS
	return [to_global(Vector3(0, AXLE_Y - r * cos(a), r * sin(a))), a]


## Advance everything one frame. Returns "tumble" once when the wheel runs away with you,
## "fling" when it finally lets go, otherwise "". Tests call this directly.
func step(delta: float) -> String:
	if not repaired:
		return ""
	var out := ""
	jam = maxf(0.0, jam - delta)
	if tumble_t > 0.0:
		tumble_t -= delta
		angle_tumble += spin * 1.25 * delta
		spin = maxf(2.6, spin - 0.8 * delta)
		if tumble_t <= 0.0:
			tumble_t = 0.0
			out = "fling"
	elif goat != null:
		spin = move_toward(spin, DrillRules.GOAT_SPIN, 1.1 * delta)
	elif runner != null:
		spin = DrillRules.spin_step(spin, push, sprint, delta)
		if spin > DrillRules.TUMBLE:
			tumble_t = 1.25
			angle_tumble = 0.4
			out = "tumble"
	else:
		spin = DrillRules.spin_step(spin, 0.0, false, delta)
	angle = fposmod(angle + spin * delta, TAU)
	heat = DrillRules.heat_step(heat, spin, delta)
	if heat >= 1.0 and jam <= 0.0:
		jam = DrillRules.JAM_TIME
		heat = 0.7
		if is_inside_tree():
			Sfx.play_on(self, "sizzle", 0.8)
		if game != null:
			game.say("PSSSHT! The bit's red hot and jams. Ease off.")
	if jam <= 0.0 and left() > 0 and (runner != null or goat != null) and tumble_t <= 0.0:
		progress += DrillRules.bite_rate(spin, gem_bit()) * delta
		if progress >= 1.0:
			progress -= 1.0
			_yield_piece(randf())
	return out


func _yield_piece(roll: float) -> void:
	var layer := DrillRules.layer_of(mined)
	var id := DrillRules.piece(mined, DrillRules.vein_size(gem_bit()), roll)
	mined += 1
	if is_inside_tree():
		_deliver(id)
	else:
		hopper[id] = int(hopper.get(id, 0)) + 1
	var deeper := DrillRules.layer_of(mined)
	if deeper != layer and left() > 0:
		if game != null:
			game.say("CLUNK! The bit breaks into the %s." % DrillRules.layer_name(deeper))
			game.shake.emit(0.3 if runner != null else 0.0)
		if is_inside_tree():
			Sfx.play_on(self, "crunch", 0.8)
			FX.burst(self, to_global(DRILL_AT + Vector3(0, 0.3, 0)), Color(0.95, 0.55, 0.25) if deeper == 1 else Color(0.5, 0.85, 1.0), 26, 0.12, 5.0, -8.0, "box", 70.0, deeper == 2)
	if goat != null:
		goat_done += 1
		if _goat_quota_left(goat) <= 0 or left() == 0:
			if game != null:
				game.say("Your goat has finished her shift. Finds are in the hopper or by the drill.")
			release_goat()
	elif left() == 0 and game != null:
		game.say("The vein's spent! It settles back overnight.")
	_refresh()


## Near enough to see: the piece leaps out of the hole. Otherwise it waits in the hopper.
func _deliver(id: String) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var at := to_global(DRILL_AT + Vector3(0, 0.6, 0))
	if pl == null or pl.global_position.distance_to(global_position) > AWAY:
		hopper[id] = int(hopper.get(id, 0)) + 1
		_refresh()
		return
	var side := to_global(Vector3(1, 0, 0)) - global_position
	Boulder.spawn_ore(get_parent(), game, id, at, side * randf_range(1.4, 2.8) + Vector3(0, randf_range(3.6, 5.0), 0) + global_transform.basis.z * randf_range(-1.2, 0.6), 0.35)
	Sfx.play_on(self, "crack", randf_range(0.9, 1.2))
	FX.burst(self, at, Color(0.62, 0.55, 0.45), 8, 0.1, 3.0, -9.0, "box", 60.0)


func hopper_count() -> int:
	var n := 0
	for id in hopper:
		n += int(hopper[id])
	return n


func hopper_prompt() -> String:
	return "[E] Tip out the hopper (%d finds)" % hopper_count()


func empty_hopper(g: GameState) -> int:
	var n := hopper_count()
	if n == 0:
		return 0
	if is_inside_tree():
		var at := to_global(HOPPER_AT + Vector3(0, 0.8, 0))
		var i := 0
		for id in hopper:
			for k in int(hopper[id]):
				var a := float(i) * 2.4
				Boulder.spawn_ore(get_parent(), g, id, at + Vector3(0, 0.05 * i, 0), Vector3(cos(a) * 1.5, 3.5 + 0.1 * (i % 5), sin(a) * 1.5), 0.3 + 0.04 * i)
				i += 1
		Sfx.play_on(self, "clack", 0.8)
		FX.burst(self, at, Color(0.7, 0.6, 0.45), 14, 0.1, 3.0, -8.0, "box", 100.0)
	hopper = {}
	g.say("The hopper coughs up %d finds." % n)
	_refresh()
	return n


func on_new_day(_g: GameState) -> void:
	release_goat()
	mined = 0
	goat_done = 0
	progress = 0.0
	heat = 0.0
	_refresh()


func to_dict() -> Dictionary:
	return {"repaired": repaired, "mined": mined, "goat_done": goat_done, "hopper": hopper.duplicate()}


func from_dict(d: Dictionary) -> void:
	release_goat()
	repaired = bool(d.get("repaired", false))
	mined = clampi(int(d.get("mined", 0)), 0, DrillRules.GEM_VEIN)
	goat_done = maxi(0, int(d.get("goat_done", 0)))
	hopper = {}
	var h: Dictionary = d.get("hopper", {})
	for id in h:
		if GameState.ITEMS.has(id) and int(h[id]) > 0:
			hopper[str(id)] = mini(int(h[id]), 99)
	_refresh()


func _process(delta: float) -> void:
	if not repaired:
		return
	var event := step(delta)
	if runner != null and event != "" and runner.has_method("wheel_event"):
		runner.call("wheel_event", event)
	if goat != null and is_instance_valid(goat) and goat.rig != null:
		goat.rig.animate(delta, spin * DrillRules.RADIUS, {"gallop": false, "happy": true})
	_animate(delta)


func _animate(delta: float) -> void:
	_wheel.rotation.x = -angle   # the floor of the wheel slides backwards under the runner
	var biting := jam <= 0.0 and spin >= DrillRules.BITE_MIN and left() > 0 and (runner != null or goat != null)
	if jam <= 0.0:
		_auger_a = fposmod(_auger_a + spin * 3.5 * delta, TAU)
	_auger.rotation.y = _auger_a
	var depth := float(mined) / float(DrillRules.vein_size(gem_bit()))
	_thump += delta * spin * 5.0
	_carriage.position.y = -0.75 * depth + (absf(sin(_thump)) * 0.07 if biting else 0.0)
	for i in _belt_marks.size():   # knots running along the belt
		var u := fposmod(angle * DrillRules.RADIUS * 0.25 + float(i) / _belt_marks.size(), 1.0)
		(_belt_marks[i] as Node3D).position = Vector3(-0.62, AXLE_Y, 0).lerp(Vector3(-0.62, 2.95, DRILL_AT.z), u)
	_gauge_mat.set_shader_parameter("depth", clampf((float(mined) + progress) / float(DrillRules.vein_size(gem_bit())), 0.02, 1.0))
	_gauge_mat.set_shader_parameter("heat", heat)
	var hot := Color(1.0, 0.25, 0.05)
	_bit_mat.albedo_color = (Color(0.45, 0.85, 1.0) if gem_bit() else Color(0.72, 0.74, 0.8)).lerp(hot, heat)
	_bit_mat.emission_enabled = heat > 0.05 or gem_bit()
	_bit_mat.emission = hot if heat > 0.05 else Color(0.2, 0.6, 0.9)
	_bit_mat.emission_energy_multiplier = heat * 2.2 if heat > 0.05 else 0.35
	_dust.emitting = biting
	_sparks.emitting = biting and spin > 2.7
	_steam.emitting = jam > 0.0 or heat > 0.75
	# Slats knock round: a clack each, quicker and higher with speed.
	_slat += spin * delta
	if _slat >= 0.62 and spin > 0.5 and is_inside_tree():
		_slat = 0.0
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl != null and pl.global_position.distance_to(global_position) < 14.0:
			Sfx.play_on(self, "tick", 0.55 + spin * 0.16)
			if biting and runner != null and spin > 2.5 and game != null:
				game.shake.emit(0.035)


func _refresh() -> void:
	if _wreck == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	_bin_spot.visible = repaired and hopper_count() > 0
	for c in _hopper_pile.get_children():
		_hopper_pile.remove_child(c)
		c.queue_free()
	var i := 0
	for id in hopper:
		for k in int(hopper[id]):
			if i >= 14:
				break
			var col: Color = {"copper_ore": MineRock.ORE_COLOR, "gem": MineRock.GEM_COLOR, "thunder_egg": Color(0.48, 0.38, 0.3)}.get(id, MineRock.STONE_COLOR)
			var lump := Art.sphere(0.11, col, 3, 5)
			lump.position = Vector3(-0.22 + 0.22 * (i % 3), 0.5 + 0.1 * (i / 6), -0.2 + 0.2 * ((i / 3) % 3))
			_hopper_pile.add_child(lump)
			i += 1


func _put(parent: Node, n: Node3D, at: Vector3) -> Node3D:
	n.position = at
	parent.add_child(n)
	return n


## A beam from a to b, `t` thick.
func _beam(parent: Node, a: Vector3, b: Vector3, t: float, col: Color) -> MeshInstance3D:
	var d := b - a
	var m := Art.box(Vector3(t, t, d.length()), col)
	var up := Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT
	m.transform = Transform3D(Basis.looking_at(d.normalized(), up), (a + b) * 0.5)
	parent.add_child(m)
	return m


func _collider(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	body.add_child(cs)
	body.position = at
	add_child(body)


func _build() -> void:
	# The vein: a ring of broken rock round the bore hole, flecked with what is below.
	for i in 11:
		var a := TAU * i / 11.0
		var stone := MeshInstance3D.new()
		stone.mesh = RockMesh.lump_mesh(Vector3(0.2 + 0.06 * (i % 3), 0.14 + 0.05 * (i % 2), 0.2), Vector3.ZERO, 60 + i, 1, RockMesh.UV_SKIN)
		stone.material_override = MineRock.rock_material("", i % 3 == 0, false)
		_put(self, stone, DRILL_AT + Vector3(cos(a) * 0.72, 0.08, sin(a) * 0.72))
	_put(self, Art.cylinder(0.5, 0.55, 0.06, Color(0.12, 0.09, 0.07), 14), DRILL_AT + Vector3(0, 0.02, 0))
	_wreck = Node3D.new()
	_working = Node3D.new()
	add_child(_wreck)
	add_child(_working)
	# Wreck: the wheel lies flat in the grass with a snapped post.
	for i in 14:
		var a := TAU * i / 14.0
		if i % 5 != 3:
			var p := _put(_wreck, Art.box(Vector3(0.62, 0.1, 0.14), WOOD.darkened(0.3)), Vector3(cos(a) * 1.35, 0.1, sin(a) * 1.35))
			p.rotation.y = -a + PI * 0.5
	_put(_wreck, Art.box(Vector3(0.16, 1.5, 0.16), WOOD.darkened(0.25)), Vector3(-0.8, 0.7, 0.2)).rotation.z = 0.2
	_put(_wreck, Art.box(Vector3(0.14, 2.2, 0.14), WOOD.darkened(0.2)), DRILL_AT + Vector3(0.9, 0.12, -0.4)).rotation = Vector3(PI * 0.5, 0.5, 0)
	# The treadwheel: two rims, slats to run on, spokes only on the far side so you can see in.
	_wheel = Node3D.new()
	_wheel.position.y = AXLE_Y
	_working.add_child(_wheel)
	var r := DrillRules.RADIUS
	var n := 22
	for i in n:
		var a := TAU * i / float(n)
		var at := Vector3(0, -cos(a) * (r + 0.05), sin(a) * (r + 0.05))
		var slat := _put(_wheel, Art.box(Vector3(1.0, 0.07, 0.27), WOOD.lightened(0.18) if i % 2 == 0 else WOOD), at)
		slat.rotation.x = -a
		for sx in [-0.54, 0.54]:
			var rim := _put(_wheel, Art.box(Vector3(0.09, 0.14, TAU * (r + 0.14) / n + 0.03), Color(0.82, 0.62, 0.28) if sx > 0.0 else WOOD.darkened(0.15)), Vector3(sx, -cos(a) * (r + 0.13), sin(a) * (r + 0.13)))
			rim.rotation.x = -a
	for i in 6:
		var a := TAU * i / 6.0
		_beam(_wheel, Vector3(-0.54, 0, 0), Vector3(-0.54, -cos(a) * (r + 0.1), sin(a) * (r + 0.1)), 0.09, WOOD.darkened(0.1))
	_put(_wheel, Art.cylinder(0.17, 0.17, 0.14, IRON, 12), Vector3(-0.56, 0, 0)).rotation.z = PI * 0.5
	# Stands: an A-frame behind the wheel carries the axle.
	for sz in [-1.0, 1.0]:
		_beam(_working, Vector3(-0.78, 0.0, sz * 0.9), Vector3(-0.72, AXLE_Y + 0.05, 0), 0.15, WOOD.darkened(0.25))
	_put(_working, Art.cylinder(0.07, 0.07, 0.5, IRON, 8), Vector3(-0.68, AXLE_Y, 0)).rotation.z = PI * 0.5
	# Derrick over the bore: three legs, pulley, belt back to the axle.
	var apex := DRILL_AT + Vector3(0, 3.1, 0)
	for k in 3:
		var a := TAU * k / 3.0 + PI
		_beam(_working, DRILL_AT + Vector3(cos(a) * 1.05, 0.0, sin(a) * 1.05), apex, 0.13, WOOD.darkened(0.1))
	_put(_working, Art.cylinder(0.2, 0.2, 0.1, IRON, 14), Vector3(-0.15, 2.95, DRILL_AT.z)).rotation.z = PI * 0.5
	_beam(_working, Vector3(-0.62, AXLE_Y + 0.15, 0), Vector3(-0.62, 3.12, DRILL_AT.z), 0.05, Color(0.28, 0.2, 0.14))
	_beam(_working, Vector3(-0.62, AXLE_Y - 0.15, 0), Vector3(-0.62, 2.8, DRILL_AT.z), 0.05, Color(0.28, 0.2, 0.14))
	for i in 5:
		var knot := Art.box(Vector3(0.08, 0.09, 0.08), Color(0.92, 0.82, 0.55))
		_working.add_child(knot)
		_belt_marks.append(knot)
	# The auger: shaft, spiral flights and a pointed bit, riding down as the hole deepens.
	_carriage = Node3D.new()
	_working.add_child(_carriage)
	_auger = Node3D.new()
	_auger.position = DRILL_AT
	_carriage.add_child(_auger)
	_bit_mat = StandardMaterial3D.new()
	_bit_mat.metallic = 0.35
	_bit_mat.roughness = 0.35
	_put(_auger, Art.cylinder(0.09, 0.09, 2.3, IRON, 10), Vector3(0, 1.75, 0))
	for i in 18:
		var a := i * 0.75
		var f := Art.box(Vector3(0.42, 0.05, 0.2), Color.WHITE)
		f.material_override = _bit_mat
		_put(_auger, f, Vector3(cos(a) * 0.17, 0.55 + i * 0.075, -sin(a) * 0.17))
		f.rotation = Vector3(0.0, a, 0.28)
	var tip := Art.cylinder(0.2, 0.0, 0.42, Color.WHITE, 8)
	tip.material_override = _bit_mat
	_put(_auger, tip, Vector3(0, 0.34, 0))
	_put(_auger, Art.cylinder(0.26, 0.26, 0.14, Color(0.82, 0.62, 0.28), 12), Vector3(0, 2.65, 0))
	# Core gauge: a slice of the ground on a post, facing the side you watch from.
	var gauge := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(0.1, 1.9, 0.72)
	gauge.mesh = slab
	_gauge_mat = ShaderMaterial.new()
	_gauge_mat.shader = GAUGE_SHADER
	_gauge_mat.set_shader_parameter("seams", Vector2(6.0 / DrillRules.VEIN, 15.0 / DrillRules.VEIN))
	_gauge_mat.set_shader_parameter("half_size", Vector2(0.36, 0.95))
	gauge.material_override = _gauge_mat
	_put(_working, gauge, DRILL_AT + Vector3(0.1, 1.25, 1.45))
	_put(_working, Art.box(Vector3(0.16, 0.12, 0.88), WOOD), DRILL_AT + Vector3(0.1, 2.26, 1.45))
	_put(_working, Art.box(Vector3(0.14, 0.34, 0.14), WOOD.darkened(0.2)), DRILL_AT + Vector3(0.1, 0.15, 1.45))
	# Hopper: a slatted crate where finds wait if you're away.
	var bin := Node3D.new()
	bin.position = HOPPER_AT
	_working.add_child(bin)
	_put(bin, Art.box(Vector3(0.8, 0.08, 0.8), WOOD.darkened(0.2)), Vector3(0, 0.22, 0))
	for k in 4:
		var side := _put(bin, Art.box(Vector3(0.84, 0.3, 0.07), WOOD.lightened(0.1)), Basis(Vector3.UP, PI * 0.5 * k) * Vector3(0, 0.38, 0.4))
		side.rotation.y = PI * 0.5 * k
	for sx in [-0.34, 0.34]:
		for sz in [-0.34, 0.34]:
			_put(bin, Art.box(Vector3(0.1, 0.24, 0.1), WOOD.darkened(0.3)), Vector3(sx, 0.1, sz))
	_hopper_pile = Node3D.new()
	bin.add_child(_hopper_pile)
	_dust = FX.emitter(_working, Color(0.68, 0.58, 0.44), 26, 0.9, 0.12, Vector3(0.4, 0.05, 0.4), Vector3(0, -0.6, 0), false, "sphere")
	_dust.position = DRILL_AT + Vector3(0, 0.18, 0)
	_dust.initial_velocity_max = 1.4
	_sparks = FX.emitter(_working, Color(1.0, 0.75, 0.25), 18, 0.5, 0.05, Vector3(0.15, 0.02, 0.15), Vector3(0, -9.0, 0), true)
	_sparks.position = DRILL_AT + Vector3(0, 0.2, 0)
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 4.5
	_sparks.spread = 65.0
	_steam = FX.emitter(_working, Color(0.95, 0.95, 0.98), 20, 1.4, 0.16, Vector3(0.1, 0.3, 0.1), Vector3(0, 1.1, 0), true, "sphere")
	_steam.position = DRILL_AT + Vector3(0, 0.6, 0)
	for e in [_dust, _sparks, _steam]:
		e.emitting = false
	_tag = Art.label("GOAT DRILL", 40, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, AXLE_Y + DrillRules.RADIUS + 0.75, 0)
	add_child(_tag)
	_collider(Vector3(0.25, 2.2, 2.0), Vector3(-0.78, 1.1, 0))
	_collider(Vector3(0.7, 2.2, 0.7), DRILL_AT + Vector3(0, 1.1, 0))
	_collider(Vector3(0.8, 0.5, 0.8), HOPPER_AT + Vector3(0, 0.25, 0))
