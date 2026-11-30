class_name RockCrusher
extends Node3D
## Gran's Rock Muncher: a broken stone crusher you rebuild, then feed by rolling boulders into its
## funnel. Jaws chomp, the flywheel thunders and ore spits out of the chute as pick-ups.
## Two workbench upgrades bolt on where you can see them: Iron Jaws and the Gem Sieve.

const SPOT := Vector3(13.0, 0.0, -31.0)   ## the funnel opens toward -x (the Rockfall)
const MOUTH := Vector3(-1.6, 0.65, 0.0)
const SEAT := Vector3(-0.2, 1.0, 0.0)
const CHUTE_END := Vector3(-0.35, 0.6, 1.95)
const CAPTURE_RANGE := 0.95
const SEAT_TIME := 0.5
const BITES := 3
const BITE_TIME := 0.75
const JAWS_BITE_TIME := 0.5
const REPAIR := {"plank": 6, "copper_ingot": 2, "stone": 8}
const PAINT := Color(0.72, 0.28, 0.16)
const IRON := Color(0.3, 0.31, 0.36)
const TIMBER := Color(0.66, 0.46, 0.27)
const BRASS := Color(0.86, 0.66, 0.24)

var game: GameState
var repaired := false
var munched := 0             ## boulders eaten, ever (saved)
var feeding: Boulder
var _t := 0.0
var _bites_done := 0
var _from := Vector3.ZERO
var _from_kind := "stone"
var _queue: Array = []       ## ore still to spit out, split over the remaining bites
var _wheel_speed := 0.0
var _snap := 0.0             ## 1 right after a bite, eases back to 0
var _shudder := 0.0
var _spot: Spot

var _body: Node3D
var _wheel: Node3D
var _wheel_back: Node3D
var _jaw: Node3D
var _teeth_plain: Node3D
var _teeth_iron: Node3D
var _sieve: Node3D
var _lamp_mat: StandardMaterial3D
var _steam: CPUParticles3D
var _tag: Label3D
var _wreck: Node3D


class Spot extends Interactable:
	var mill: RockCrusher

	func get_prompt(g: GameState) -> String:
		return mill.prompt(g)

	func interact(g: GameState) -> void:
		mill.use(g)


# ---------------------------------------------------------------- pure rules (tested)

## Splits the haul over the bites so ore comes out with every chomp (later bites never get more).
static func split_haul(items: Array, bites: int) -> Array:
	var out := []
	for i in bites:
		out.append([])
	for i in items.size():
		out[i % bites].append(items[i])
	return out


static func bite_time(jaws: bool) -> float:
	return JAWS_BITE_TIME if jaws else BITE_TIME


## How big the boulder still looks after `done` bites.
static func size_after(done: int) -> float:
	return 1.0 - 0.28 * float(clampi(done, 0, BITES))


static func in_mouth(local: Vector3) -> bool:
	return Vector2(local.x - MOUTH.x, local.z - MOUTH.z).length() <= CAPTURE_RANGE and local.y < 2.2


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


# ---------------------------------------------------------------- behaviour

func has_jaws() -> bool:
	return game != null and game.count("crusher_jaws") > 0


func has_sieve() -> bool:
	return game != null and game.count("crusher_sieve") > 0


func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Rebuild Gran's Rock Muncher (%s)" % repair_text()
		return "Broken Rock Muncher. Needs %s  (still short: %s)" % [repair_text(), miss]
	if feeding != null:
		return "MUNCH. MUNCH. Stand by the chute."
	return "Rock Muncher ready. Roll a boulder into the funnel (%d eaten). Upgrades at the workbench." % munched


func use(g: GameState) -> void:
	if repaired:
		_wheel_speed = maxf(_wheel_speed, 5.0)
		g.say("The Rock Muncher gurgles. It wants a boulder." if feeding == null else "Do not interrupt its lunch.")
		Sfx.play_on(self, "clang", 0.6)
		return
	repair(g)


## Pays for the parts (pockets first, then the storage stash) and rebuilds it.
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
	g.shake.emit(0.45)
	g.say("The Rock Muncher COUGHS into life! Roll a boulder from the Rockfall into its funnel.")
	if is_inside_tree():
		for i in 3:
			get_tree().create_timer(0.16 * i).timeout.connect(func():
				Sfx.play_on(self, "clang", 0.8 + 0.18 * i)
				FX.burst(self, to_global(Vector3(randf_range(-0.8, 0.8), 1.5, randf_range(-0.8, 0.8))), BRASS, 12, 0.07, 3.5, -8.0))
		Sfx.play_on(self, "fanfare", 0.9)
		_body.scale = Vector3(1.12, 0.72, 1.12)
		create_tween().tween_property(_body, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_wheel_speed = 12.0
	return true


func set_repaired(on: bool) -> void:
	repaired = on
	_refresh()


func _refresh() -> void:
	if _body == null:
		return
	_wreck.visible = not repaired
	_wheel.visible = repaired
	_jaw.rotation.z = 0.0 if repaired else -0.55
	_steam.emitting = repaired
	_tag.text = "GRAN'S ROCK MUNCHER\nfeed me boulders" if repaired else "ROCK MUNCHER\n(broken: %s)" % repair_text()
	var jaws := has_jaws()
	_teeth_plain.visible = not jaws
	_teeth_iron.visible = jaws
	_sieve.visible = has_sieve()
	_set_lamp()


func _set_lamp() -> void:
	var c := Color(0.35, 0.12, 0.1)
	if repaired:
		c = Color(1.0, 0.62, 0.1) if feeding != null else Color(0.3, 1.0, 0.35)
	_lamp_mat.albedo_color = c
	_lamp_mat.emission = c
	_lamp_mat.emission_energy_multiplier = 1.8 if repaired else 0.0


func refresh_upgrades() -> void:
	var had_jaws := _teeth_iron != null and _teeth_iron.visible
	var had_sieve := _sieve != null and _sieve.visible
	_refresh()
	if is_inside_tree() and ((has_jaws() and not had_jaws) or (has_sieve() and not had_sieve)):
		Sfx.play_on(self, "clang", 1.2)
		FX.burst(self, to_global(Vector3(-0.4, 1.4, 0.8)), BRASS, 18, 0.07, 3.5, -7.0)


## Takes a boulder if it is rebuilt, idle and the boulder is in the funnel mouth.
func try_feed(b: Boulder) -> bool:
	if not repaired or feeding != null or b == null or b.captured:
		return false
	if not in_mouth(to_local(b.global_position)):
		return false
	feeding = b
	_from_kind = b.kind
	_from = to_local(b.global_position)
	_t = 0.0
	_bites_done = 0
	_queue = split_haul(Boulder.haul(b.kind, has_jaws(), has_sieve(), randf(), randf()), BITES)
	b.capture()
	_wheel_speed = maxf(_wheel_speed, 6.0)
	_set_lamp()
	if is_inside_tree():
		Sfx.play_on(self, "creak", 0.6)
	return true


## Advances the meal. Split out so tests can drive it without waiting.
func step(delta: float) -> void:
	if feeding == null:
		return
	if not is_instance_valid(feeding):
		feeding = null
		_set_lamp()
		return
	_t += delta
	var k := clampf(_t / SEAT_TIME, 0.0, 1.0)
	var at := _from.lerp(SEAT, k * k * (3.0 - 2.0 * k))
	at.y += sin(k * PI) * 0.5
	if k >= 1.0:
		at.y -= 0.14 * _bites_done
		at.x += 0.04 * sin(_t * 47.0) * _shudder
	feeding.global_position = to_global(at)
	var due := int(floor((_t - SEAT_TIME) / bite_time(has_jaws())))
	while _bites_done < mini(due, BITES) and feeding != null:
		_bite()


func _bite() -> void:
	_bites_done += 1
	_snap = 1.0
	_shudder = 1.0
	_wheel_speed = 16.0
	feeding.squeeze(size_after(_bites_done))
	var spill: Array = _queue.pop_front() if not _queue.is_empty() else []
	var host: Node = get_parent()
	for i in spill.size():
		var jitter := Vector3(randf_range(-0.22, 0.22), 0.07 * i, randf_range(-0.1, 0.1))
		var vel := global_basis * Vector3(randf_range(-0.9, 0.9), randf_range(1.6, 3.2), randf_range(1.4, 3.2))
		Boulder.spawn_ore(host, game, spill[i], to_global(CHUTE_END + jitter), vel, 0.5)
	if is_inside_tree():
		var top := to_global(SEAT + Vector3(0, 0.45, 0))
		FX.burst(self, top, Color(0.72, 0.7, 0.66, 0.85), 16, 0.22, 2.6, -1.2, "sphere", 85.0)
		FX.stone_chips(self, top, global_basis * Vector3(-0.4, 0.4, 0.6), _bites_done, BITES, Color(0.62, 0.62, 0.66))
		FX.burst(self, to_global(CHUTE_END), Color(1.0, 0.86, 0.4), 7, 0.05, 3.0, -7.0, "sphere", 60.0)
		Sfx.play_on(self, "crunch", 0.75 + 0.12 * _bites_done)
		Sfx.play_on(self, "grind", 0.9 + 0.1 * _bites_done)
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		var dist := 99.0 if pl == null else pl.global_position.distance_to(global_position)
		if game != null:
			game.shake.emit(clampf(0.42 - dist * 0.03, 0.0, 0.32))
		if dist < 7.0:
			FX.hit_stop(get_tree(), 0.25)
	if _bites_done >= BITES:
		_finish()


func _finish() -> void:
	var done := feeding
	feeding = null
	munched += 1
	if is_instance_valid(done):
		done.queue_free()
		if done.get_parent() != null:
			done.get_parent().remove_child(done)
	_set_lamp()
	if is_inside_tree():
		Sfx.play_on(self, "chime", 0.8)
		FX.burst(self, to_global(Vector3(0.6, 2.4, -0.6)), Color(0.95, 0.96, 1.0, 0.8), 18, 0.28, 2.0, 0.6, "sphere", 40.0)
	if game != null:
		game.say("DING! One %s, thoroughly munched." % Boulder.KINDS[_from_kind]["label"])


func _physics_process(delta: float) -> void:
	step(delta)
	if repaired and feeding == null:
		for n in get_tree().get_nodes_in_group("boulder"):
			if try_feed(n as Boulder):
				break


func _process(delta: float) -> void:
	_snap = maxf(0.0, _snap - delta * 3.2)
	_shudder = maxf(0.0, _shudder - delta * 2.5)
	if not repaired or _wheel == null:
		return
	var idle := 3.5 if feeding != null else 0.7
	_wheel_speed = move_toward(_wheel_speed, idle, delta * 9.0)
	_wheel.rotate_z(-_wheel_speed * delta)
	_wheel_back.rotate_z(-_wheel_speed * delta)
	# The jaw opens slowly and slams shut.
	var open := 0.1 + 0.34 * (1.0 - _snap) if feeding != null else 0.12
	_jaw.rotation.z = lerpf(_jaw.rotation.z, -open if _snap < 0.85 else 0.08, minf(1.0, 22.0 * delta))
	_body.position = Vector3(sin(Time.get_ticks_msec() * 0.07) * 0.035 * _shudder, 0, 0)
	_body.rotation.z = sin(Time.get_ticks_msec() * 0.053) * 0.012 * _shudder
	if _sieve.visible:
		_sieve.position.x = sin(Time.get_ticks_msec() * 0.03) * (0.05 if feeding != null else 0.004)
	_steam.speed_scale = 2.4 if feeding != null else 1.0


# ---------------------------------------------------------------- state

func _ready() -> void:
	name = "RockCrusher"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	_spot = Spot.new()
	_spot.mill = self
	_spot.interact_radius = 2.4
	_spot.position = Vector3(-0.3, 0, 1.9)
	add_child(_spot)
	if game != null:
		game.inventory_changed.connect(refresh_upgrades)
	_refresh()


func to_dict() -> Dictionary:
	return {"repaired": repaired, "munched": munched}


func from_dict(d: Dictionary) -> void:
	munched = int(d.get("munched", 0))
	set_repaired(bool(d.get("repaired", false)))


# ---------------------------------------------------------------- model

func _board(parent: Node3D, size: Vector3, at: Vector3, c: Color, surface: int = BuildKit.WOOD_SURFACE) -> MeshInstance3D:
	return BuildKit.board(parent as Node3D, size, at, c, surface)


func _box(parent: Node3D, size: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	var m := Art.box(size, c)
	m.position = at
	parent.add_child(m)
	return m


func _cyl(parent: Node3D, r: float, h: float, at: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, top: float = -1.0) -> MeshInstance3D:
	var m := Art.cylinder(r if top < 0.0 else top, r, h, c, 14)
	m.position = at
	m.rotation = rot
	parent.add_child(m)
	return m


## A solid, invisible wall or block (local space).
func _wall(size: Vector3, at: Vector3, yaw: float = 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	body.add_child(cs)
	body.position = at
	body.rotation.y = yaw
	add_child(body)


## A spoked flywheel lying in the XY plane.
func _flywheel(radius: float, c: Color) -> Node3D:
	var w := Node3D.new()
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.12
	tm.outer_radius = radius
	tm.rings = 24
	tm.ring_segments = 8
	rim.mesh = tm
	rim.material_override = Art.mat(c)
	rim.rotation.x = PI * 0.5
	w.add_child(rim)
	for i in 3:
		var spoke := Art.box(Vector3(radius * 1.8, 0.09, 0.07), c.darkened(0.15))
		spoke.rotation.z = i * PI / 3.0
		w.add_child(spoke)
	_cyl(w, 0.13, 0.2, Vector3.ZERO, BRASS, Vector3(PI * 0.5, 0, 0))
	_cyl(w, 0.07, 0.12, Vector3(radius * 0.62, 0, 0.1), BRASS, Vector3(PI * 0.5, 0, 0))
	return w


func _teeth(parent: Node3D, count: int, c: Color, size: float) -> void:
	for row in 2:
		for i in count:
			var tooth := Art.cylinder(0.0, size * 0.55, size * 1.5, c, 4)
			tooth.position = Vector3(-0.1 - size * 0.3, -0.5 - row * 0.32, -0.5 + (float(i) + 0.5 * row) / float(count) * 1.05)
			tooth.rotation.z = PI * 0.5
			parent.add_child(tooth)


func _build() -> void:
	# A stone footing that does not shake with the machine.
	_box(self, Vector3(3.2, 0.16, 2.5), Vector3(0.1, 0.06, 0), Color(0.55, 0.53, 0.52))
	_body = Node3D.new()
	add_child(_body)
	# Side cheeks: low at the front so you can watch the boulder get eaten.
	for side: float in [-1.0, 1.0]:
		_board(_body, Vector3(1.9, 0.85, 0.28), Vector3(0.05, 0.56, side * 0.88), TIMBER)
		_box(_body, Vector3(1.96, 0.1, 0.34), Vector3(0.05, 1.03, side * 0.88), IRON)
		for x in [-0.85, 0.95]:
			_box(_body, Vector3(0.16, 1.1, 0.36), Vector3(x, 0.6, side * 0.88), IRON)
			for y in [0.32, 0.88]:
				_cyl(_body, 0.045, 0.05, Vector3(x, y, side * 1.07), BRASS, Vector3(PI * 0.5, 0, 0))
	# Back tower with the fixed jaw.
	_board(_body, Vector3(0.42, 1.7, 1.55), Vector3(0.86, 0.93, 0), PAINT)
	_box(_body, Vector3(0.14, 1.1, 1.3), Vector3(0.58, 0.95, 0), IRON)
	for z in [-0.78, 0.78]:
		_box(_body, Vector3(0.2, 2.0, 0.2), Vector3(0.95, 1.08, z), IRON)
	_box(_body, Vector3(0.62, 0.2, 1.9), Vector3(0.82, 2.05, 0), PAINT.darkened(0.2))
	# Hazard stripes along the top beam.
	for i in 9:
		_box(_body, Vector3(0.64, 0.205, 0.1), Vector3(0.82, 2.05, -0.8 + i * 0.2), Color(0.98, 0.78, 0.12) if i % 2 == 0 else Color(0.14, 0.13, 0.15))
	# The swinging jaw hangs from the top, in front of the fixed one.
	_box(_body, Vector3(0.12, 0.12, 1.7), Vector3(0.5, 1.86, 0), BRASS)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0.5, 1.86, 0)
	_body.add_child(_jaw)
	_box(_jaw, Vector3(0.16, 1.05, 1.18), Vector3(-0.08, -0.62, 0), PAINT)
	_teeth_plain = Node3D.new()
	_jaw.add_child(_teeth_plain)
	_teeth(_teeth_plain, 4, Color(0.74, 0.75, 0.8), 0.15)
	_teeth_iron = Node3D.new()
	_jaw.add_child(_teeth_iron)
	_box(_teeth_iron, Vector3(0.08, 0.8, 1.22), Vector3(-0.19, -0.68, 0), Color(0.16, 0.16, 0.2))
	_teeth(_teeth_iron, 5, Color(0.95, 0.62, 0.3), 0.2)
	# Flywheels on the sides, chimney, lamp.
	_wheel = _flywheel(0.72, IRON.darkened(0.25))
	_wheel.position = Vector3(0.7, 1.08, 1.2)
	_body.add_child(_wheel)
	_wheel_back = _flywheel(0.55, IRON.darkened(0.25))
	_wheel_back.position = Vector3(0.7, 1.08, -1.18)
	_body.add_child(_wheel_back)
	_cyl(_body, 0.07, 2.5, Vector3(0.7, 1.08, 0.0), IRON, Vector3(PI * 0.5, 0, 0))
	_cyl(_body, 0.17, 1.3, Vector3(1.18, 2.05, -0.5), IRON)
	_cyl(_body, 0.24, 0.16, Vector3(1.18, 2.74, -0.5), PAINT.darkened(0.3), Vector3.ZERO, 0.28)
	_steam = FX.emitter(_body, Color(0.93, 0.94, 0.98, 0.55), 10, 1.8, 0.2, Vector3(0.06, 0.02, 0.06), Vector3(0.12, 0.65, 0), false, "sphere")
	_steam.position = Vector3(1.18, 2.9, -0.5)
	_cyl(_body, 0.06, 0.4, Vector3(0.7, 2.32, 0.62), IRON)
	var bulb := Art.sphere(0.15, Color.WHITE, 8, 12)
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.emission_enabled = true
	bulb.material_override = _lamp_mat
	bulb.position = Vector3(0.7, 2.6, 0.62)
	_body.add_child(bulb)
	# Output chute on the near side.
	var chute := Node3D.new()
	chute.position = Vector3(-0.35, 0.55, 1.35)
	chute.rotation.x = 0.34
	_body.add_child(chute)
	_box(chute, Vector3(0.72, 0.06, 1.0), Vector3.ZERO, IRON.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		_box(chute, Vector3(0.07, 0.2, 1.0), Vector3(side * 0.37, 0.09, 0), PAINT)
	_sieve = Node3D.new()
	_body.add_child(_sieve)
	var tray := Node3D.new()
	tray.position = Vector3(-0.35, 0.27, 1.9)
	_sieve.add_child(tray)
	for side: float in [-1.0, 1.0]:
		_box(tray, Vector3(0.08, 0.14, 0.62), Vector3(side * 0.44, 0, 0), BRASS)
		_box(tray, Vector3(0.96, 0.14, 0.08), Vector3(0, 0, side * 0.31), BRASS)
	for i in 6:
		_box(tray, Vector3(0.03, 0.04, 0.6), Vector3(-0.34 + i * 0.136, -0.02, 0), Color(0.95, 0.62, 0.3))
	# The funnel: two timber guide walls that steer a boulder into the mouth.
	for side: float in [-1.0, 1.0]:
		var a := Vector3(-0.85, 0, side * 0.9)
		var b := Vector3(-3.5, 0, side * 2.25)
		var mid := (a + b) * 0.5
		var d := b - a
		var yaw := atan2(-d.z, d.x)
		var rail := Node3D.new()
		rail.position = mid
		rail.rotation.y = yaw
		add_child(rail)
		for i in 2:
			_board(rail, Vector3(d.length(), 0.2, 0.14), Vector3(0, 0.2 + i * 0.25, 0), TIMBER.darkened(0.08 * i))
		for i in 4:
			_box(rail, Vector3(0.18, 0.66, 0.2), Vector3(-d.length() * 0.5 + 0.1 + i * (d.length() - 0.2) / 3.0, 0.33, 0), TIMBER.darkened(0.3))
		_wall(Vector3(d.length(), 0.62, 0.2), mid + Vector3(0, 0.31, 0), yaw)
		_wall(Vector3(1.9, 1.0, 0.3), Vector3(0.05, 0.5, side * 0.88))
	_wall(Vector3(0.75, 2.0, 1.6), Vector3(0.9, 1.0, 0))
	# Painted arrows on the ground pointing into the mouth.
	for i in 3:
		var x := -3.9 + i * 0.75
		for side: float in [-1.0, 1.0]:
			var stripe := _box(self, Vector3(0.55, 0.012, 0.13), Vector3(x, 0.02, side * 0.17), Color(0.99, 0.84, 0.2))
			stripe.rotation.y = side * 0.65
	# Bits lying about while it is broken.
	_wreck = Node3D.new()
	add_child(_wreck)
	var fallen := _flywheel(0.72, IRON.lerp(Color(0.55, 0.3, 0.16), 0.55))
	fallen.position = Vector3(1.1, 0.45, 1.65)
	fallen.rotation = Vector3(-1.05, 0.2, 0.3)
	_wreck.add_child(fallen)
	for row in [[Vector3(-1.9, 0.12, 1.5), 0.5], [Vector3(-1.5, 0.1, 1.95), -0.35], [Vector3(2.1, 0.1, -0.9), 1.2]]:
		var plank := _board(_wreck, Vector3(1.1, 0.07, 0.22), row[0], TIMBER.darkened(0.25))
		plank.rotation.y = row[1]
	for i in 6:
		_cyl(_wreck, 0.06, 0.09, Vector3(1.9 - 0.2 * i, 0.07, 1.2 + 0.25 * (i % 3)), Color(0.55, 0.3, 0.16), Vector3(0.4 * i, 0, 1.2))
	_tag = Art.label("", 40, Color(1.0, 0.92, 0.65))
	_tag.position = Vector3(0.2, 3.55, 0)
	add_child(_tag)
	_weld(self)


## Weld each moving group's boards and bolts into one mesh per material (far fewer draw calls).
func _weld(node: Node3D) -> void:
	for c in node.get_children():
		if c is Node3D and not c is MeshInstance3D and not c is Label3D and not c is CPUParticles3D:
			_weld(c as Node3D)
	if node != self:
		MeshBake.bake(node)


## Tested: how many meshes the machine actually draws.
func visible_meshes() -> int:
	return find_children("*", "MeshInstance3D", true, false).filter(func(m): return (m as MeshInstance3D).visible).size()
