class_name Sawmill
extends Node3D
## Gran's Sawmill: a rusted-up rig you rebuild, then feed with whole felled trunks dragged up its
## ramp. The carriage runs the trunk through a big spinning blade; every metre throws sawdust and
## spits planks out as pick-ups. Lean on the pusher (E) to hurry it along. One workbench upgrade,
## the Big Blade, bolts on where you can see it: faster, and one more plank per metre.

const SPOT := Vector3(-11.0, 0.0, -28.5)
const MOUTH := Vector3(4.0, 0.4, 0.0)      ## top of the ramp, at the +x end
const CAPTURE_RANGE := 1.7
const AXIS_Y := 0.74                        ## height of the trunk's centre on the carriage
const BLADE_Y := 0.66
const BLADE_R := 0.82
const PLAIN_SCALE := 0.88
const START_HEAD := 0.9                     ## where the leading end waits while the blade spins up
const LOAD_TIME := 0.8
const FEED_SPEED := 0.7                     ## metres of trunk per second
const BLADE_FEED_SPEED := 1.05
const SHOVE_BOOST := 1.8
const SHOVE_TIME := 0.7
const PLANKS := 3
const BLADE_PLANKS := 4
const OUTFEED := Vector3(-1.3, 0.95, 0.75)
const PILE_CAP := 24
const REPAIR := {"wood": 6, "stone": 4, "copper_ingot": 1}
const TIMBER := Color(0.62, 0.43, 0.25)
const PAINT := Color(0.24, 0.45, 0.4)
const ROOFING := Color(0.72, 0.3, 0.22)
const IRON := Color(0.3, 0.31, 0.36)
const BRASS := Color(0.86, 0.66, 0.24)
const RUST := Color(0.55, 0.31, 0.17)
const SAWDUST := Color(0.94, 0.78, 0.46)
const BLADE_SHADER := preload("res://scripts/shaders/saw_blade.gdshader")

var game: GameState
var repaired := false
var sawn := 0                ## metres of trunk cut, ever (saved)
var feeding: FelledTrunk
var _length := 0             ## sections on the carriage when it arrived
var _done_sections := 0
var _t := 0.0
var _head := START_HEAD      ## local x of the trunk's leading end
var _shove := 0.0
var _from := Transform3D.IDENTITY
var _spin := 0.0             ## 0..1, how fast the blade is going
var _shudder := 0.0
var _chip_t := 0.0
var _spot: Spot
var _whine: AudioStreamPlayer

var _body: Node3D
var _blade: Node3D
var _blade_plain: MeshInstance3D
var _blade_big: MeshInstance3D
var _blade_mats: Array[ShaderMaterial] = []
var _pulleys: Array[Node3D] = []
var _cradle: Node3D
var _slabs: Array[Node3D] = []
var _pile: Node3D
var _wreck: Node3D
var _dust: CPUParticles3D
var _chips: CPUParticles3D
var _lamp_mat: StandardMaterial3D
var _tag: Label3D


class Spot extends Interactable:
	var mill: Sawmill

	func get_prompt(g: GameState) -> String:
		return mill.prompt(g)

	func interact(g: GameState) -> void:
		mill.use(g)


# ---------------------------------------------------------------- pure rules (tested)

static func planks_per_section(big_blade: bool) -> int:
	return BLADE_PLANKS if big_blade else PLANKS


static func feed_speed(big_blade: bool, shoved: bool) -> float:
	return (BLADE_FEED_SPEED if big_blade else FEED_SPEED) * (SHOVE_BOOST if shoved else 1.0)


## How many whole sections are through the blade when the leading end is at local x `head`.
static func sections_through(head: float, length: int) -> int:
	return clampi(int(floor(-head / FelledTrunk.SECTION + 0.0001)), 0, length)


## True if either end of a trunk is at the top of the ramp (mill-local positions).
static func in_mouth(a: Vector3, b: Vector3) -> bool:
	for p: Vector3 in [a, b]:
		if Vector2(p.x - MOUTH.x, p.z - MOUTH.z).length() <= CAPTURE_RANGE and p.y < 2.2:
			return true
	return false


## The ground the sawmill needs kept clear (world x/z).
static func in_yard(x: float, z: float) -> bool:
	return x > SPOT.x - 4.2 and x < SPOT.x + 6.0 and z > SPOT.z - 2.6 and z < SPOT.z + 3.0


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


## A flat toothed disc in the XY plane, both faces, for the saw blade.
static func blade_mesh(radius: float, teeth: int, thickness: float) -> ArrayMesh:
	var rim := PackedVector2Array()
	for i in teeth:
		var a := TAU * float(i) / float(teeth)
		var step := TAU / float(teeth)
		rim.append(Vector2(cos(a), sin(a)) * radius * 0.88)
		rim.append(Vector2(cos(a + step * 0.78), sin(a + step * 0.78)) * radius)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := thickness * 0.5
	for i in rim.size():
		var p: Vector2 = rim[i]
		var q: Vector2 = rim[(i + 1) % rim.size()]
		for face: float in [1.0, -1.0]:
			var tri := [Vector3(0, 0, h * face), Vector3(p.x, p.y, h * face), Vector3(q.x, q.y, h * face)]
			if face > 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				st.set_normal(Vector3(0, 0, face))
				st.add_vertex(v)
		# The thin edge round the teeth.
		var n := Vector3(q.y - p.y, p.x - q.x, 0).normalized()
		var quad := [Vector3(p.x, p.y, h), Vector3(q.x, q.y, h), Vector3(q.x, q.y, -h), Vector3(p.x, p.y, h), Vector3(q.x, q.y, -h), Vector3(p.x, p.y, -h)]
		for v in quad:
			st.set_normal(n)
			st.add_vertex(v)
	return st.commit()


## A seamless loop of a circular saw: a hard buzzy tone at the tooth rate plus hiss.
static func make_whine() -> AudioStreamWAV:
	var n := int(Sfx.RATE * 0.5)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in n:
		var t := float(i) / float(n)
		var ph := TAU * 130.0 * t   # whole cycles over the loop, so no click
		var buzz := clampf(sin(ph) * 1.6, -1.0, 1.0) * 0.35 + sin(ph * 3.0) * 0.25 + sin(ph * 7.0) * 0.14
		var s := buzz * (0.8 + 0.2 * sin(TAU * 6.0 * t)) + rng.randf_range(-0.2, 0.2)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 18000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = Sfx.RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


# ---------------------------------------------------------------- behaviour

func has_blade() -> bool:
	return game != null and game.count("sawmill_blade") > 0


func cutting() -> bool:
	return feeding != null and _t >= LOAD_TIME and _head < START_HEAD - 0.1


func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Rebuild Gran's Sawmill (%s)" % repair_text()
		return "Rusted-up Sawmill. Needs %s  (still short: %s)" % [repair_text(), miss]
	if feeding != null:
		return "[E] Lean on the pusher!  BZZZZZ  (%d of %d sawn)" % [_done_sections, _length]
	return "Gran's Sawmill ready. Drag a whole felled trunk up the ramp. Big Blade: workbench."


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	if feeding != null:
		shove()
		return
	_spin = maxf(_spin, 0.7)
	g.say("The blade spins hopefully. It would like a trunk, please.")
	Sfx.play_on(self, "grind", 1.9)


## Put your weight on the carriage: it feeds faster for a moment.
func shove() -> bool:
	if feeding == null:
		return false
	var fresh := _shove <= 0.15
	_shove = SHOVE_TIME
	_shudder = 0.7
	if fresh and is_inside_tree():
		Sfx.play_on(self, "grind", 1.7)
		FX.burst(self, to_global(Vector3(0.1, 1.15, 0.2)), SAWDUST, 18, 0.07, 4.0, -8.0, "box", 55.0)
		var pl := get_tree().get_first_node_in_group("player")
		if pl != null and pl.has_method("grunt"):
			pl.grunt()
	if game != null:
		game.shake.emit(0.1)
	return true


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
	_spin = 1.0
	g.shake.emit(0.4)
	g.say("The sawmill SHRIEKS awake! Fell a tree, put the axe away, and drag the trunk up the ramp.")
	if is_inside_tree():
		for i in 3:
			get_tree().create_timer(0.16 * i).timeout.connect(func():
				Sfx.play_on(self, "clang", 0.9 + 0.2 * i)
				FX.burst(self, to_global(Vector3(randf_range(-1.5, 1.5), 1.2, randf_range(-0.4, 0.8))), BRASS, 12, 0.07, 3.5, -8.0))
		Sfx.play_on(self, "fanfare", 0.9)
		_body.scale = Vector3(1.08, 0.75, 1.08)
		create_tween().tween_property(_body, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return true


func set_repaired(on: bool) -> void:
	repaired = on
	_refresh()


func _refresh() -> void:
	if _body == null:
		return
	_wreck.visible = not repaired
	_blade.rotation.x = 0.0
	_tag.text = "GRAN'S SAWMILL\ndrag whole trunks up the ramp" if repaired else "SAWMILL\n(rusted: %s)" % repair_text()
	var big := has_blade()
	_blade_big.visible = repaired and big
	_blade_plain.visible = not big or not repaired
	_blade_mats[0].set_shader_parameter("steel", Color(0.74, 0.78, 0.84) if repaired else RUST)
	_blade_mats[0].set_shader_parameter("tooth_tint", Color(0.9, 0.93, 0.98) if repaired else RUST.lightened(0.15))
	# The broken one hangs crooked off its axle.
	_blade.rotation.y = 0.0 if repaired else 0.32
	_blade.position.y = BLADE_Y if repaired else BLADE_Y - 0.14
	_set_lamp()


func _set_lamp() -> void:
	var c := Color(0.35, 0.12, 0.1)
	if repaired:
		c = Color(1.0, 0.62, 0.1) if feeding != null else Color(0.3, 1.0, 0.35)
	_lamp_mat.albedo_color = c
	_lamp_mat.emission = c
	_lamp_mat.emission_energy_multiplier = 1.8 if repaired else 0.0


func refresh_upgrades() -> void:
	var had := _blade_big != null and _blade_big.visible
	_refresh()
	if is_inside_tree() and repaired and has_blade() and not had:
		Sfx.play_on(self, "clang", 1.3)
		FX.burst(self, to_global(Vector3(0, 1.4, 0.3)), BRASS, 18, 0.07, 3.5, -7.0)


## Where a trunk of `count` sections sits if the game is saved mid-cut: flat at the ramp mouth.
func parked_pose(count: int) -> Array:
	var local := MOUTH + Vector3(count * FelledTrunk.SECTION * 0.5 - 0.5, 0.0, 0.0)
	var at := to_global(local) if is_inside_tree() else position + local
	at.y = Terrain.height_at(at.x, at.z) + FelledTrunk.RADIUS + 0.05
	return [at, Vector3.RIGHT]


## Takes a trunk if the mill is rebuilt, idle and one end is at the top of the ramp.
func try_feed(t: FelledTrunk) -> bool:
	if not repaired or feeding != null or t == null or t.captured != null or t.sections <= 0 or t.is_queued_for_deletion():
		return false
	var a := to_local(t.end_point(1.0))
	var b := to_local(t.end_point(-1.0))
	if not in_mouth(a, b):
		return false
	feeding = t
	_length = t.sections
	_done_sections = 0
	_t = 0.0
	_shove = 0.0
	_head = START_HEAD
	_from = global_transform.affine_inverse() * t.body.global_transform
	# Keep whichever end already points along the carriage, so it never flips end over end.
	var points_in := signf(_from.basis.z.x) if absf(_from.basis.z.x) > 0.01 else 1.0
	_to_basis = FelledTrunk.lie_basis(Vector3(points_in, 0, 0))
	t.capture(self)
	t.set_clip(global_basis.x, global_basis.x.dot(global_position))
	_set_lamp()
	if is_inside_tree():
		Sfx.play_on(self, "creak", 0.65)
	if game != null:
		game.say("CLUNK. On the carriage. Stand clear of the planks! [E] at the lever pushes harder.")
	return true


var _to_basis := Basis.IDENTITY


## Advances the cut. Split out so tests can drive it without waiting.
func step(delta: float) -> void:
	if feeding == null:
		return
	if not is_instance_valid(feeding):
		feeding = null
		_end_cut()
		return
	_t += delta
	_shove = maxf(0.0, _shove - delta)
	var length := _length * FelledTrunk.SECTION
	if _t < LOAD_TIME:
		# Hop up onto the carriage and square up.
		var k := clampf(_t / LOAD_TIME, 0.0, 1.0)
		var ease_k := k * k * (3.0 - 2.0 * k)
		var goal := Vector3(START_HEAD + length * 0.5, AXIS_Y, 0.0)
		var at := _from.origin.lerp(goal, ease_k)
		at.y += sin(k * PI) * 0.55
		var turn := _from.basis.orthonormalized().get_rotation_quaternion().slerp(_to_basis.get_rotation_quaternion(), ease_k)
		feeding.body.global_transform = global_transform * Transform3D(Basis(turn), at)
	else:
		_head -= feed_speed(has_blade(), _shove > 0.0) * delta
		_head = maxf(_head, -length)
		feeding.body.global_transform = global_transform * Transform3D(_to_basis, Vector3(_head + length * 0.5, AXIS_Y, 0.0))
		while feeding != null and _done_sections < sections_through(_head, _length):
			_cut_section()
	if feeding != null:
		feeding.global_position = feeding.body.global_position


func _cut_section() -> void:
	_done_sections += 1
	sawn += 1
	feeding.sections = _length - _done_sections
	var host: Node = get_parent()
	var count := planks_per_section(has_blade())
	for i in count:
		var vel := global_basis * Vector3(randf_range(-1.1, 0.4), randf_range(2.2, 3.4), randf_range(1.2, 2.8))
		_spit(host, "plank", to_global(OUTFEED + Vector3(randf_range(-0.2, 0.2), 0.12 * i, 0.0)), vel)
	_shudder = 1.0
	_update_pile()
	if is_inside_tree():
		var at := to_global(Vector3(0.0, 1.0, 0.25))
		FX.burst(self, at, SAWDUST, 30, 0.07, 4.4, -8.0, "box", 75.0)
		FX.burst(self, to_global(OUTFEED), Color(0.9, 0.76, 0.5), 10, 0.1, 1.8, -1.0, "sphere", 80.0)
		Sfx.play_on(self, "chop", 0.7)
		Sfx.play_on(self, "clang", 0.55)
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		var dist := 99.0 if pl == null else pl.global_position.distance_to(global_position)
		if game != null:
			game.shake.emit(clampf(0.3 - dist * 0.025, 0.0, 0.22))
	if _done_sections >= _length:
		_finish()


func _finish() -> void:
	var done := feeding
	feeding = null
	if is_instance_valid(done):
		done.used_up()
		if done.get_parent() != null:
			done.get_parent().remove_child(done)
	# The offcut: one last bit of firewood.
	_spit(get_parent(), "wood", to_global(OUTFEED + Vector3(-0.4, 0.2, 0.1)), global_basis * Vector3(-1.4, 2.8, 1.4))
	_end_cut()
	if is_inside_tree():
		Sfx.play_on(self, "chime", 0.9)
	if game != null:
		game.say("DING! %d planks and an offcut, hot off the saw." % (_length * planks_per_section(has_blade())))


func _end_cut() -> void:
	_set_lamp()
	if _dust != null:
		_dust.emitting = false
		_chips.emitting = false


## A loose board (or the offcut log) flung off the outfeed. No chunk colour, so it keeps its shape.
func _spit(host: Node, id: String, at: Vector3, vel: Vector3) -> void:
	var p := WoodLog.new()
	p.game = game
	p.item_id = id
	p.age = -0.5
	host.add_child(p)
	p.global_position = at
	p.linear_velocity = vel
	p.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-4, 4), randf_range(-3, 3))


## A heap of sawdust that grows with everything you have ever sawn.
func _update_pile() -> void:
	if _pile == null:
		return
	var k := clampf(float(sawn) / float(PILE_CAP), 0.0, 1.0)
	_pile.visible = sawn > 0
	_pile.scale = Vector3.ONE * (0.3 + 0.7 * sqrt(k))


func _physics_process(delta: float) -> void:
	step(delta)
	if repaired and feeding == null and is_inside_tree():
		for n in get_tree().get_nodes_in_group("trunk"):
			if try_feed(n as FelledTrunk):
				break


func _process(delta: float) -> void:
	_shudder = maxf(0.0, _shudder - delta * 2.6)
	if _blade == null:
		return
	var want := 0.0
	if repaired:
		want = 1.0 if feeding != null else 0.0
	_spin = move_toward(_spin, want, delta * (1.8 if want > _spin else 0.55))
	_blade.rotate_object_local(Vector3(0, 0, 1), _spin * 17.0 * delta)
	for p in _pulleys:
		p.rotate_object_local(Vector3(0, 0, 1), _spin * 11.0 * delta)
	for m in _blade_mats:
		m.set_shader_parameter("spin", _spin)
	var busy := cutting()
	_dust.emitting = busy
	_chips.emitting = busy
	_dust.speed_scale = 1.6 if _shove > 0.0 else 1.0
	var judder := maxf(_shudder, 0.35 if busy else 0.0)
	_body.position = Vector3(sin(Time.get_ticks_msec() * 0.09) * 0.016 * judder, sin(Time.get_ticks_msec() * 0.123) * 0.008 * judder, 0)
	# The carriage dogs ride along behind the trunk.
	var tail := _head + _length * FelledTrunk.SECTION if feeding != null else 3.4
	_cradle.position.x = move_toward(_cradle.position.x, clampf(tail + 0.12, 0.55, 5.4), delta * (9.0 if feeding != null else 2.5))
	# Split slabs peel off behind the blade.
	var through := clampf(-_head, 0.0, _length * FelledTrunk.SECTION) if feeding != null else 0.0
	for i in _slabs.size():
		var slab := _slabs[i]
		slab.visible = through > 0.05
		if slab.visible:
			var side := float(i - 1)
			var lean := clampf(through, 0.0, 1.0)
			slab.scale = Vector3(through, 1.0, 1.0)
			slab.position = Vector3(-through * 0.5 - 0.02, AXIS_Y - 0.06 - absf(side) * 0.1 * lean, side * (0.15 + 0.14 * lean))
			slab.rotation.x = side * 0.5 * lean
	_update_whine()


func _update_whine() -> void:
	if _spin <= 0.04 or not is_inside_tree():
		if _whine != null and _whine.playing:
			_whine.stop()
		return
	if _whine == null:
		_whine = AudioStreamPlayer.new()
		_whine.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		_whine.stream = make_whine()
		add_child(_whine)
	if not _whine.playing:
		_whine.play()
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var dist := 99.0 if pl == null else pl.global_position.distance_to(global_position)
	var vol := _spin * clampf(1.0 - dist / 24.0, 0.0, 1.0) * (0.5 if cutting() else 0.22)
	_whine.volume_db = linear_to_db(maxf(vol, 0.0001))
	# It sinks under load and squeals back up when you push.
	var load_drop := 0.22 if cutting() else 0.0
	_whine.pitch_scale = 0.5 + _spin * 0.9 - load_drop + (0.25 if _shove > 0.0 else 0.0)


# ---------------------------------------------------------------- state

func _ready() -> void:
	name = "Sawmill"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	_spot = Spot.new()
	_spot.mill = self
	_spot.interact_radius = 1.9
	_spot.position = Vector3(0.9, 0, 1.55)
	add_child(_spot)
	if game != null:
		game.inventory_changed.connect(refresh_upgrades)
	_update_pile()
	_refresh()


func to_dict() -> Dictionary:
	return {"repaired": repaired, "sawn": sawn}


func from_dict(d: Dictionary) -> void:
	feeding = null
	sawn = int(d.get("sawn", 0))
	_update_pile()
	set_repaired(bool(d.get("repaired", false)))


# ---------------------------------------------------------------- model

func _board(parent: Node3D, size: Vector3, at: Vector3, c: Color, surface: int = BuildKit.WOOD_SURFACE) -> MeshInstance3D:
	return BuildKit.board(parent, size, at, c, surface)


func _box(parent: Node3D, size: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	var m := Art.box(size, c)
	m.position = at
	parent.add_child(m)
	return m


func _cyl(parent: Node3D, r: float, h: float, at: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, top: float = -1.0, sides: int = 12) -> MeshInstance3D:
	var m := Art.cylinder(r if top < 0.0 else top, r, h, c, sides)
	m.position = at
	m.rotation = rot
	parent.add_child(m)
	return m


## A solid, invisible block (local space).
func _wall(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	body.add_child(cs)
	body.position = at
	add_child(body)


func _blade_instance(radius: float, teeth: int, hub: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = blade_mesh(radius, teeth, 0.035)
	var m := ShaderMaterial.new()
	m.shader = BLADE_SHADER
	m.set_shader_parameter("radius", radius)
	_blade_mats.append(m)
	mi.material_override = m
	for side: float in [-1.0, 1.0]:
		_cyl(mi, 0.13, 0.05, Vector3(0, 0, side * 0.035), hub, Vector3(PI * 0.5, 0, 0))
		_cyl(mi, 0.06, 0.07, Vector3(0, 0, side * 0.05), IRON, Vector3(PI * 0.5, 0, 0), -1.0, 6)
	return mi


func _build() -> void:
	# Sawdust floor and two long sleepers.
	_box(self, Vector3(6.8, 0.05, 2.7), Vector3(-0.1, 0.02, 0), Color(0.74, 0.6, 0.38))
	_body = Node3D.new()
	add_child(_body)
	# The bed: two rails on trestles, with rollers between them.
	for side: float in [-1.0, 1.0]:
		_board(_body, Vector3(6.4, 0.16, 0.18), Vector3(0.1, 0.34, side * 0.42), TIMBER)
		_box(_body, Vector3(6.4, 0.04, 0.07), Vector3(0.1, 0.44, side * 0.42), IRON.lightened(0.15))
		for x: float in [-2.8, -1.4, 1.4, 2.8]:
			_board(_body, Vector3(0.2, 0.3, 0.22), Vector3(x, 0.15, side * 0.42), TIMBER.darkened(0.25))
	for i in 9:
		var x := -2.8 + i * 0.72
		if absf(x) > 0.5:
			_cyl(_body, 0.07, 0.68, Vector3(x, 0.39, 0), IRON, Vector3(PI * 0.5, 0, 0), -1.0, 10)
	# The blade on its axle, in the plane the trunk travels along.
	_blade = Node3D.new()
	_blade.position = Vector3(0, BLADE_Y, 0.0)
	_body.add_child(_blade)
	_blade_plain = _blade_instance(BLADE_R * PLAIN_SCALE, 22, BRASS)
	_blade.add_child(_blade_plain)
	_blade_big = _blade_instance(BLADE_R, 30, Color(0.95, 0.35, 0.2))
	_blade.add_child(_blade_big)
	_blade_mats[1].set_shader_parameter("steel", Color(0.66, 0.74, 0.88))
	_blade_mats[1].set_shader_parameter("tooth_tint", Color(1.0, 0.82, 0.3))
	# Back posts, an overhead beam and a little tin roof (all behind the carriage, so you can see).
	for x: float in [-1.7, 1.7]:
		_board(_body, Vector3(0.22, 2.5, 0.22), Vector3(x, 1.25, -1.05), TIMBER.darkened(0.2))
		_board(_body, Vector3(0.12, 0.9, 0.12), Vector3(x * 0.76, 2.1, -1.05), TIMBER.darkened(0.3)).rotation.z = signf(x) * 0.75
	_board(_body, Vector3(3.9, 0.2, 0.26), Vector3(0, 2.52, -1.05), TIMBER)
	var roof := Node3D.new()
	roof.position = Vector3(0, 2.86, -1.2)
	roof.rotation.x = 0.34
	_body.add_child(roof)
	for i in 14:
		_box(roof, Vector3(0.29, 0.06 if i % 2 == 0 else 0.1, 1.35), Vector3(-1.95 + i * 0.3, 0, 0), ROOFING.darkened(0.1 * (i % 2)))
	# Engine box, belt and pulleys driving the axle from behind.
	_board(_body, Vector3(0.95, 0.78, 0.5), Vector3(-0.75, 0.42, -0.98), PAINT)
	_box(_body, Vector3(1.02, 0.09, 0.56), Vector3(-0.75, 0.84, -0.98), IRON)
	_cyl(_body, 0.07, 0.95, Vector3(0, BLADE_Y, -0.5), IRON, Vector3(PI * 0.5, 0, 0))
	for spec in [[Vector3(0, BLADE_Y, -0.68), 0.2], [Vector3(-0.75, 1.18, -0.68), 0.32]]:
		var wheel := Node3D.new()
		wheel.position = spec[0]
		_body.add_child(wheel)
		_cyl(wheel, spec[1], 0.09, Vector3.ZERO, IRON.darkened(0.2), Vector3(PI * 0.5, 0, 0), -1.0, 18)
		for i in 3:
			_box(wheel, Vector3(spec[1] * 1.8, 0.05, 0.11), Vector3.ZERO, BRASS).rotation.z = i * PI / 3.0
		_pulleys.append(wheel)
	var belt_a := Vector3(0, BLADE_Y, -0.68)
	var belt_b := Vector3(-0.75, 1.18, -0.68)
	var run := belt_b - belt_a
	for off: float in [-0.24, 0.24]:
		var belt := _box(_body, Vector3(run.length(), 0.04, 0.07), (belt_a + belt_b) * 0.5 + Vector3(run.y, -run.x, 0).normalized() * off, Color(0.2, 0.14, 0.1))
		belt.rotation.z = atan2(run.y, run.x)
	_cyl(_body, 0.09, 0.8, Vector3(-1.1, 1.2, -1.05), IRON)
	_cyl(_body, 0.14, 0.1, Vector3(-1.1, 1.64, -1.05), PAINT.darkened(0.3))
	# Lamp on the beam.
	_cyl(_body, 0.03, 0.22, Vector3(0.9, 2.3, -0.95), IRON)
	var bulb := Art.sphere(0.13, Color.WHITE, 8, 12)
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.emission_enabled = true
	bulb.material_override = _lamp_mat
	bulb.position = Vector3(0.9, 2.14, -0.95)
	_body.add_child(bulb)
	# The pusher lever you lean on.
	_board(_body, Vector3(0.1, 1.0, 0.1), Vector3(0.9, 0.55, 0.85), TIMBER.darkened(0.15)).rotation.x = 0.2
	_cyl(_body, 0.09, 0.34, Vector3(0.9, 1.06, 0.95), ROOFING, Vector3(0, 0, PI * 0.5))
	# A guard painted in hazard stripes below the blade, on the near side.
	for i in 8:
		_box(_body, Vector3(0.16, 0.2, 0.05), Vector3(-0.56 + i * 0.16, 0.22, 0.56), Color(0.98, 0.78, 0.12) if i % 2 == 0 else Color(0.14, 0.13, 0.15))
	# Carriage dogs that push the tail of the trunk.
	_cradle = Node3D.new()
	_cradle.position.x = 3.4
	add_child(_cradle)
	_box(_cradle, Vector3(0.14, 0.12, 1.05), Vector3(0, 0.5, 0), PAINT)
	for side: float in [-1.0, 1.0]:
		_box(_cradle, Vector3(0.12, 0.52, 0.1), Vector3(0, 0.74, side * 0.42), PAINT)
		_box(_cradle, Vector3(0.16, 0.06, 0.12), Vector3(-0.07, 0.94, side * 0.38), BRASS)
	# The ramp up to the carriage, and painted arrows.
	var ramp := _board(self, Vector3(1.0, 0.08, 0.95), Vector3(3.75, 0.2, 0), TIMBER.darkened(0.1))
	ramp.rotation.z = -0.38
	for i in 3:
		var x := 5.55 - i * 0.5
		for side: float in [-1.0, 1.0]:
			_box(self, Vector3(0.55, 0.012, 0.12), Vector3(x, 0.03, side * 0.17), Color(0.99, 0.84, 0.2)).rotation.y = side * 0.65
	# Half-slabs that appear behind the blade.
	for i in 3:
		var slab := Node3D.new()
		add_child(slab)
		_board(slab, Vector3(1.0, 0.09, 0.12), Vector3.ZERO, Color(0.92, 0.74, 0.47))
		slab.visible = false
		_slabs.append(slab)
	# The sawdust heap, and a stack of finished boards for show.
	_pile = Node3D.new()
	_pile.position = Vector3(-0.2, 0.0, 1.15)
	add_child(_pile)
	for spec in [[0.55, 0.45, Vector3.ZERO], [0.34, 0.28, Vector3(0.52, 0, 0.12)], [0.28, 0.22, Vector3(-0.5, 0, 0.1)]]:
		_cyl(_pile, spec[0], spec[1], (spec[2] as Vector3) + Vector3(0, spec[1] * 0.5, 0), SAWDUST, Vector3.ZERO, 0.02, 11)
	for row in 4:
		for i in 3 - (row / 2):
			_board(self, Vector3(1.5, 0.08, 0.26), Vector3(-2.45 + 0.04 * (row % 2), 0.12 + row * 0.095, -1.45 + i * 0.28), Color(0.9, 0.7, 0.44))
	# Rust and ruin while it is broken.
	_wreck = Node3D.new()
	add_child(_wreck)
	for spec in [[Vector3(-1.6, 0.1, 1.5), 0.45], [Vector3(-1.2, 0.09, 1.95), -0.4], [Vector3(2.0, 0.1, 1.55), 1.25]]:
		_board(_wreck, Vector3(1.2, 0.07, 0.2), spec[0], TIMBER.darkened(0.35)).rotation.y = spec[1]
	for i in 9:
		var weed := _box(_wreck, Vector3(0.05, 0.42, 0.14), Vector3(-2.6 + i * 0.66, 0.22, 0.62 if i % 2 == 0 else -0.66), Color(0.38, 0.62, 0.25))
		weed.rotation = Vector3(0.2 * sin(i * 2.3), i * 1.1, 0.25 * cos(i * 1.7))
	# Sawdust spraying off the teeth while it cuts.
	_dust = FX.emitter(self, SAWDUST, 46, 0.7, 0.06, Vector3(0.05, 0.12, 0.08), Vector3(0, -7.0, 0), false, "box")
	_dust.position = Vector3(-0.05, 1.05, 0.12)
	_dust.direction = Vector3(-0.7, 0.8, 0.45)
	_dust.spread = 28.0
	_dust.initial_velocity_min = 2.0
	_dust.initial_velocity_max = 4.6
	_dust.emitting = false
	_chips = FX.emitter(self, Color(0.86, 0.72, 0.48), 22, 0.9, 0.085, Vector3(0.25, 0.1, 0.2), Vector3(0, 0.25, 0), false, "sphere")
	_chips.position = Vector3(-0.2, 1.0, 0.1)
	_chips.emitting = false
	_tag = Art.label("", 40, Color(1.0, 0.92, 0.65))
	_tag.position = Vector3(0.0, 3.6, -0.9)
	add_child(_tag)
	_wall(Vector3(5.9, 0.46, 1.1), Vector3(0.1, 0.23, 0))
	_wall(Vector3(0.9, 0.9, 0.55), Vector3(-0.75, 0.45, -0.98))
	for x: float in [-1.7, 1.7]:
		_wall(Vector3(0.24, 2.5, 0.24), Vector3(x, 1.25, -1.05))
	_weld(self)


## Weld each still group's boards and bolts into one mesh per material (far fewer draw calls).
## The slabs and anything inside the spinning blade stay as they are.
func _weld(node: Node3D) -> void:
	for c in node.get_children():
		if c is Node3D and not c is MeshInstance3D and not c is Label3D and not c is CPUParticles3D and not _slabs.has(c) and c != _blade:
			_weld(c as Node3D)
	if node != self:
		MeshBake.bake(node)


## Tested: how many meshes the rig actually draws.
func visible_meshes() -> int:
	return find_children("*", "MeshInstance3D", true, false).filter(func(m): return (m as MeshInstance3D).visible).size()
