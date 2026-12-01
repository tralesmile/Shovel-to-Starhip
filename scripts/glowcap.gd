class_name Glowcap
extends Node3D
## GLOWCAP HOLLOW, the first biome beyond the meadow: Old Boingo, a toadstool as tall as a house
## (you can see it from the farm), a stair of bouncy caps up to the golden spore on top, toadstools to
## chop, puffballs to burst, mossy glowing ground and drifting spores that light up at night.

const BOINGO_AT := Vector2(0.0, -4.0)   ## offsets from Terrain.HOLLOW_CENTER
const BOINGO_TOP := 9.0
const BOINGO_R := 4.2
## The bounce stair: [offset, top height, cap radius, colour]
const STEPS := [
	[Vector2(7.6, 5.0), 0.85, 1.8, "teal"],
	[Vector2(9.0, -0.4), 3.2, 1.65, "violet"],
	[Vector2(6.8, -5.4), 5.9, 1.55, "orange"],
]
## Harvestable toadstools: [offset, stem height, cap radius, colour]
const SHROOMS := [
	[Vector2(-7.5, 5.5), 2.2, 1.1, "violet"], [Vector2(-10.5, 0.5), 2.8, 1.25, "teal"], [Vector2(-8.0, -5.0), 1.9, 1.0, "orange"],
	[Vector2(-3.0, 8.5), 1.7, 0.9, "teal"], [Vector2(2.8, 5.0), 2.4, 1.15, "violet"], [Vector2(12.0, 6.0), 2.0, 1.0, "orange"],
	[Vector2(-4.5, -11.0), 2.6, 1.2, "violet"], [Vector2(7.5, -10.5), 2.1, 1.05, "teal"],
]
## Tall scenery toadstools round the rim: [offset, top height, cap radius, colour]
const RIM := [
	[Vector2(-13.5, -8.0), 5.2, 2.4, "red"], [Vector2(-14.8, 8.0), 3.8, 1.8, "violet"], [Vector2(14.0, -7.5), 4.4, 2.1, "red"],
	[Vector2(-1.0, -15.0), 4.8, 2.2, "teal"], [Vector2(14.8, 2.5), 3.3, 1.5, "violet"],
]
const PUFFS := 18
const SPRIGS := 190
const PRIZE_DAYS := 3
const LIGHTS := [[Vector2(0.0, -1.0), 4.5, Color(0.35, 1.0, 0.85)], [Vector2(-8.0, 1.0), 2.2, Color(0.65, 0.45, 1.0)],
	[Vector2(7.5, 3.0), 2.4, Color(0.4, 0.95, 1.0)], [Vector2(-2.0, -10.0), 2.2, Color(0.8, 1.0, 0.4)]]

var game: GameState
var puffs: Array[Puffball] = []
var shrooms: Array[TallShroom] = []
var boingo: BounceCap
var prize_taken_day := -1000     ## day the golden spore was last picked
var popped_day := -1             ## the day the `popped` puffballs belong to
var visited := false

var _prize: Node3D
var _lights: Array[OmniLight3D] = []
var _motes: CPUParticles3D
var _ground: ShaderMaterial
var _dark := 0.0
var _t := 0.0
var _tip_given := false


static func center() -> Vector2:
	return Terrain.HOLLOW_CENTER


## Pure (tested): is (x, z) inside the hollow (plus `margin` metres)?
static func contains(x: float, z: float, margin: float = 0.0) -> bool:
	return Vector2(x, z).distance_to(Terrain.HOLLOW_CENTER) < Terrain.HOLLOW_RADIUS + margin


static func at(offset: Vector2, y: float = 0.0) -> Vector3:
	var p := Terrain.HOLLOW_CENTER + offset
	return Vector3(p.x, Terrain.height_at(p.x, p.y) + y, p.y)


## Pure (tested): has the golden spore grown back?
static func prize_ready(today: int, taken_day: int) -> bool:
	return today - taken_day >= PRIZE_DAYS


## Pure (tested): is a spot clear of every toadstool foot (for small ground clutter)?
static func clear_of_stems(offset: Vector2, gap: float) -> bool:
	if offset.distance_to(BOINGO_AT) < 1.9 + gap:
		return false
	for list in [STEPS, SHROOMS, RIM]:
		for s in list:
			if offset.distance_to(s[0]) < 0.6 + gap:
				return false
	return true


func _ready() -> void:
	name = "Glowcap"
	ShroomKit.night = 0.0
	add_to_group("glowcap")
	add_to_group("night_glow")
	add_to_group("saveable")
	add_to_group("daily")
	boingo = BounceCap.make("red", BOINGO_R, BOINGO_TOP, 1.15)
	boingo.name = "OldBoingo"
	boingo.position = at(BOINGO_AT, -0.1)
	add_child(boingo)
	for s in STEPS + RIM:
		var c := BounceCap.make(s[3], s[2], s[1], s[2] * 0.22)
		c.position = at(s[0], -0.05)
		add_child(c)
	for i in SHROOMS.size():
		var t := TallShroom.new()
		t.name = "Shroom_%02d" % i
		t.stem_height = SHROOMS[i][1]
		t.cap_radius = SHROOMS[i][2]
		t.kind = SHROOMS[i][3]
		t.position = at(SHROOMS[i][0], -0.05)
		add_child(t)
		shrooms.append(t)
	_build_puffs()
	_build_sprigs()
	_build_prize()
	_build_atmosphere()
	_build_sign()
	refresh_prize()


func _build_puffs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311
	var guard := 0
	while puffs.size() < PUFFS and guard < 600:
		guard += 1
		var a := rng.randf() * TAU
		var off := Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * (Terrain.HOLLOW_RADIUS - 1.0)
		if not clear_of_stems(off, 1.0):
			continue
		var p := Puffball.new()
		p.index = puffs.size()
		p.size = rng.randf_range(0.22, 0.38)
		p.position = at(off)
		add_child(p)
		puffs.append(p)


## Little non-solid toadstools in clumps, drawn as a few MultiMeshes (one per colour + stems).
func _build_sprigs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var kinds := ShroomKit.KIND_ORDER
	var caps := {}
	for k in kinds:
		caps[k] = []
	var stems: Array = []
	var made := 0
	var guard := 0
	while made < SPRIGS and guard < 900:
		guard += 1
		var a := rng.randf() * TAU
		var off := Vector2(cos(a), sin(a)) * rng.randf_range(3.0, Terrain.HOLLOW_RADIUS + 2.5)
		if not clear_of_stems(off, 0.4):
			continue
		var kind: String = kinds[rng.randi() % kinds.size()]
		for j in rng.randi_range(2, 5):
			var o := off + Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7))
			var s := rng.randf_range(0.5, 1.25) * (1.0 if j > 0 else 1.5)
			var tilt := Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22)) * Basis(Vector3.BACK, rng.randf_range(-0.22, 0.22))
			var foot := at(o, -0.02)
			var base := tilt.scaled(Vector3.ONE * s)
			stems.append(Transform3D(base, foot))
			caps[kind].append(Transform3D(base, foot + base * Vector3(0, 0.28, 0)))
			made += 1
	_multi(ShroomKit.stem(0.045, 0.3).mesh, ShroomKit.stem_material(), stems)
	for k in kinds:
		_multi(ShroomKit.cap_mesh(0.17, 0.12, 12), ShroomKit.cap_material(k, 0.17), caps[k], k)


func _multi(mesh: Mesh, mat: Material, xforms: Array, kind: String = "") -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var origin := at(Vector2.ZERO)
	for i in xforms.size():
		var t: Transform3D = xforms[i]
		t.origin -= origin
		mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.position = origin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 75.0
	if kind != "":
		mi.add_to_group("shroom_cap")
	add_child(mi)


func _build_prize() -> void:
	_prize = Node3D.new()
	_prize.position = at(BOINGO_AT, BOINGO_TOP + 0.75)
	add_child(_prize)
	var orb := Art.sphere(0.3, Color(1.0, 0.82, 0.25), 8, 14)
	orb.material_override = Art.mat(Color(1.0, 0.82, 0.25), true)
	_prize.add_child(orb)
	for k in 6:
		var a := TAU * k / 6.0
		var seed_bit := Art.sphere(0.08, Color(1.0, 0.95, 0.65), 4, 7)
		seed_bit.material_override = Art.mat(Color(1.0, 0.95, 0.65), true)
		seed_bit.position = Vector3(cos(a) * 0.52, sin(a * 2.0) * 0.14, sin(a) * 0.52)
		_prize.add_child(seed_bit)
	var halo := FX.emitter(_prize, Color(1.0, 0.9, 0.4), 18, 1.4, 0.07, Vector3(0.45, 0.35, 0.45), Vector3(0, 0.35, 0), true, "sphere")
	halo.emitting = true


func _build_atmosphere() -> void:
	_motes = FX.emitter(self, Color(0.6, 1.0, 0.86), 130, 7.0, 0.075,
		Vector3(Terrain.HOLLOW_RADIUS, 2.6, Terrain.HOLLOW_RADIUS), Vector3(0.05, 0.06, 0.02), true, "sphere")
	_motes.position = at(Vector2.ZERO, 2.6)
	_motes.visibility_aabb = AABB(Vector3(-22, -5, -22), Vector3(44, 14, 44))
	_motes.preprocess = 6.0
	_motes.emitting = true
	for l in LIGHTS:
		var lt := OmniLight3D.new()
		lt.light_color = l[2]
		lt.omni_range = 10.0
		lt.light_energy = 0.0
		lt.visible = false
		lt.position = at(l[0], l[1])
		add_child(lt)
		_lights.append(lt)


func _build_sign() -> void:
	var post := Art.box(Vector3(0.18, 1.7, 0.18), Art.WOOD.darkened(0.15))
	post.position = at(Vector2(-2.6, 16.5), 0.85)
	add_child(post)
	var text := Art.label("GLOWCAP HOLLOW\nplease bounce responsibly", 54, Color(0.82, 1.0, 0.94))
	text.position = at(Vector2(-2.6, 16.5), 2.15)
	add_child(text)


## The moss and glowing flecks are painted by the ground shader; we just tell it where.
func bind_ground(mat: ShaderMaterial) -> void:
	_ground = mat
	if _ground != null:
		_ground.set_shader_parameter("hollow", Vector3(Terrain.HOLLOW_CENTER.x, Terrain.HOLLOW_CENTER.y, Terrain.HOLLOW_RADIUS))


func set_dark(dark: float) -> void:
	if absf(dark - _dark) < 0.01:
		return
	_dark = clampf(dark, 0.0, 1.0)
	ShroomKit.night = _dark
	if _ground != null:
		_ground.set_shader_parameter("hollow_night", _dark)
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("shroom_cap"):
			var m := (n as GeometryInstance3D).material_override as ShaderMaterial
			if m != null:
				m.set_shader_parameter("night", _dark)
		for n in get_tree().get_nodes_in_group("shroom_halo"):
			((n as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter("strength", _dark * ShroomKit.HALO)
	for lt in _lights:
		lt.visible = _dark > 0.25
		lt.light_energy = 1.1 * _dark


func refresh_prize() -> void:
	if _prize != null:
		_prize.visible = game == null or prize_ready(game.day, prize_taken_day)


## Picks the golden spore if you can reach it. It pops out as a pick-up you catch.
func try_take_prize(who: Vector3) -> bool:
	if game == null or _prize == null or not _prize.visible or not prize_ready(game.day, prize_taken_day):
		return false
	var d := who + Vector3(0, 0.8, 0) - _prize.global_position
	if d.length() > 1.6:
		return false
	prize_taken_day = game.day
	_prize.visible = false
	game.add_item("golden_spore", 1)
	game.say("You grabbed the GOLDEN SPORE off Old Boingo's head! (It grows back in %d days.)" % PRIZE_DAYS)
	game.shake.emit(0.3)
	Sfx.play_on(self, "fanfare")
	FX.burst(self, _prize.global_position, Color(1.0, 0.86, 0.3), 60, 0.12, 5.0, -4.0, "box", 180.0, true)
	return true


func _physics_process(delta: float) -> void:
	_t += delta
	if _prize != null and _prize.visible:
		_prize.rotation.y += delta * 1.5
		_prize.position.y = at(BOINGO_AT).y + BOINGO_TOP + 0.75 + sin(_t * 2.2) * 0.14
	if not is_inside_tree():
		return
	var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if pl == null or not contains(pl.global_position.x, pl.global_position.z, 4.0):
		return
	if not visited and game != null and contains(pl.global_position.x, pl.global_position.z):
		visited = true
		if not _tip_given:
			_tip_given = true
			game.say("GLOWCAP HOLLOW. Bounce on the caps - hold Jump to fly higher, crouch to stand still.")
	try_take_prize(pl.global_position)
	var movers: Array = [pl]
	movers.append_array(get_tree().get_nodes_in_group("pickup"))
	movers.append_array(get_tree().get_nodes_in_group("shroom_cap_body"))
	for m in movers:
		var body := m as Node3D
		if body == null:
			continue
		var v: Vector3 = body.velocity if body is CharacterBody3D else (body as RigidBody3D).linear_velocity
		var speed := v.length()
		if speed <= 2.6:
			continue
		for p in puffs:
			if p.popped:
				continue
			var d := body.global_position - p.global_position
			# A spore never sets off its own parent while popping up out of it.
			if body is WoodLog and (body as WoodLog).age < 1.0:
				continue
			if Puffball.triggers(Vector2(d.x, d.z).length(), d.y, speed, p.size):
				p.poof(game)


func on_new_day(g: GameState) -> void:
	for p in puffs:
		p.set_popped(false)
	if _prize != null:
		_prize.visible = prize_ready(g.day, prize_taken_day)


func to_dict() -> Dictionary:
	var gone: Array = []
	for p in puffs:
		if p.popped:
			gone.append(p.index)
	return {"prize_day": prize_taken_day, "popped": gone, "visited": visited}


func from_dict(d: Dictionary) -> void:
	prize_taken_day = int(d.get("prize_day", -1000))
	visited = bool(d.get("visited", false))
	var gone: Array = []
	for i in d.get("popped", []):
		gone.append(int(i))
	for p in puffs:
		p.set_popped(p.index in gone)
	refresh_prize()
