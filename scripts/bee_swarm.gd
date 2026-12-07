class_name BeeSwarm
extends Node3D
## The tenants of a fallen beehive. They are quicker than your walk and slower than your sprint.
## Lose them in the pond, in campfire smoke, in the rain, indoors, or by just running away.

const BEES := 34
const SPEED := 6.1
const ANGER := 14.0
const STING_RANGE := 0.85
const STING_GAP := 2.4
const MAX_STINGS := 3
const BODY_SHADER := preload("res://scripts/shaders/bee.gdshader")
const WING_SHADER := preload("res://scripts/shaders/bee_wing.gdshader")

var game: GameState
var anger := ANGER
var stings := 0
var leaving := 0.0
var _cd := 1.0
var _t := 0.0
var _buzz := 0.0
var _body: MultiMesh
var _wing: MultiMesh


## Pure (tested): how much temper is left after `delta` seconds.
static func cool(have: float, dist: float, in_water: bool, in_smoke: bool, raining: bool, indoors: bool, delta: float) -> float:
	if indoors:
		return 0.0
	var rate := 1.0
	if in_water:
		rate = 30.0
	elif in_smoke:
		rate = 7.0
	if dist > 14.0:
		rate = maxf(rate, 5.0)
	if raining:
		rate *= 2.0
	return maxf(0.0, have - delta * rate)


## Pure (tested): why they gave up, for the message.
static func excuse(in_water: bool, in_smoke: bool, raining: bool, indoors: bool, dist: float, stung: int) -> String:
	if stung >= MAX_STINGS:
		return "The bees feel they've made their point and go home."
	if indoors:
		return "SLAM. The bees do not know how doors work."
	if in_water:
		return "SPLOSH! The bees hover, look at the water, and give up."
	if in_smoke:
		return "Campfire smoke makes the bees sleepy. Off they bumble."
	if dist > 14.0:
		return "You out-ran a swarm of bees. Tell everyone."
	if raining:
		return "Too wet for bees. They go home to complain."
	return "The bees lose interest."


func _ready() -> void:
	add_to_group("bees")
	_body = _make(SphereMesh.new(), BODY_SHADER)
	var sm := _body.mesh as SphereMesh
	sm.radius = 0.045
	sm.height = 0.075
	sm.radial_segments = 8
	sm.rings = 5
	var q := QuadMesh.new()
	q.size = Vector2(0.17, 0.07)
	q.orientation = PlaneMesh.FACE_Y
	q.subdivide_width = 2
	_wing = _make(q, WING_SHADER)


func _make(mesh: Mesh, shader: Shader) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = BEES
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = shader
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	add_child(mi)
	return mm


func _process(delta: float) -> void:
	_t += delta
	_swirl()
	if leaving > 0.0:
		leaving -= delta
		global_position += Vector3(0, 2.5 * delta, 0)
		scale = Vector3.ONE * (1.0 + (1.6 - leaving))
		if leaving <= 0.0:
			queue_free()
		return
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = 0.22
		Sfx.play_on(self, "buzz", randf_range(0.9, 1.15))
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null or game == null:
		return
	var head := pl.global_position + Vector3(0, 1.3, 0)
	var to := head - global_position
	var dist := to.length()
	var indoors := pl.global_position.x > 300.0 or pl.get("vehicle") != null or game.in_closet
	if not indoors:
		global_position += to.limit_length(SPEED * delta)
	var water := Terrain.is_water(pl.global_position.x, pl.global_position.z)
	var smoke := false
	for f in get_tree().get_nodes_in_group("warm_fires"):
		if f is CampfireSpot and f.is_lit() and f.global_position.distance_to(pl.global_position) < 3.2:
			smoke = true
	var raining := Weather.is_wet(game.weather())
	anger = cool(anger, dist, water, smoke, raining, indoors, delta)
	_cd -= delta
	if dist < STING_RANGE and _cd <= 0.0 and anger > 0.0 and not water and not smoke:
		_cd = STING_GAP
		stings += 1
		if pl.has_method("bee_sting"):
			pl.call("bee_sting", global_position)
		game.say(["YOWCH! Bee. Right on the nose.", "OW! That one was personal.", "AAH! In the SOCK?!"][mini(stings - 1, 2)])
	if anger <= 0.0 or stings >= MAX_STINGS or dist > 60.0:
		leaving = 1.6
		game.say(excuse(water, smoke, raining, indoors, dist, stings))


func _swirl() -> void:
	for i in BEES:
		var k := float(i)
		var r := 0.22 + 0.4 * fposmod(k * 0.618, 1.0)
		var w := 3.0 + 3.5 * fposmod(k * 0.377, 1.0)
		var a := _t * w * (1.0 if i % 2 == 0 else -1.0) + k * 2.4
		var at := Vector3(cos(a) * r, sin(_t * (w * 0.8) + k) * 0.32, sin(a) * r)
		var fwd := Vector3(-sin(a), 0, cos(a)) * (1.0 if i % 2 == 0 else -1.0)
		var b := Basis(Vector3.UP, atan2(fwd.x, fwd.z))
		_body.set_instance_transform(i, Transform3D(b, at))
		_wing.set_instance_transform(i, Transform3D(b, at + Vector3(0, 0.045, 0)))
