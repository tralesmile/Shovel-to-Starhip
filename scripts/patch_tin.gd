class_name PatchTin
extends Interactable
## Run 109: Great-Gran's biscuit tin, buried under the back patch. It comes up with the last
## stump. Three pries with [E] and the lid flies off; the loot jumps out to be picked up.

const SHADER := preload("res://scripts/shaders/tin_box.gdshader")
const BEAM := preload("res://scripts/shaders/star_beam.gdshader")
const SPOT := Vector3(10.15, 0, 0.4)
const SIZE := Vector3(0.6, 0.22, 0.44)
const PRIES := 3
const COINS := 150
const LOOT := {"gem": 2, "copper_ingot": 2, "star_shard": 1}

var opened := false
var pries := 0

var _box: Node3D
var _lid: MeshInstance3D
var _hop := 1.0          ## 0..1 along the leap out of the crater
var _from := SPOT
var _shake := 0.0


## Pure (tested): where the tin is `f` of the way from the crater to where it lands.
static func hop_at(from: Vector3, to: Vector3, f: float) -> Vector3:
	var k := clampf(f, 0.0, 1.0)
	return from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.6, 0)


func _ready() -> void:
	name = "PatchTin"
	interact_radius = 1.3
	_box = Node3D.new()
	add_child(_box)
	var base := _slab(SIZE, 0.0)
	base.position.y = SIZE.y * 0.5
	_box.add_child(base)
	_lid = _slab(Vector3(SIZE.x + 0.04, 0.07, SIZE.z + 0.04), 1.0)
	_box.add_child(_lid)
	position = hop_at(_from, SPOT, _hop)
	_pose_lid()


func _slab(size: Vector3, lid: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("half_size", size * 0.5)
	m.set_shader_parameter("is_lid", lid)
	mi.material_override = m
	return mi


func _pose_lid() -> void:
	if opened:   # flung back, leaning on the side of the tin
		_lid.position = Vector3(0, 0.17, -SIZE.z * 0.5 - 0.14)
		_lid.rotation = Vector3(deg_to_rad(-118), 0, 0)
		if _box.get_node_or_null("Glint") == null:
			var glint := MeshInstance3D.new()
			glint.name = "Glint"
			var q := PlaneMesh.new()
			q.size = Vector2(SIZE.x - 0.08, SIZE.z - 0.08)
			glint.mesh = q
			glint.material_override = Art.mat(Color(0.82, 0.58, 0.2))
			glint.position.y = SIZE.y + 0.003
			_box.add_child(glint)
	else:
		var up := 0.022 * pries
		_lid.position = Vector3(0, SIZE.y + 0.02 + up, 0)
		_lid.rotation = Vector3(up * 2.2, 0, 0)   # the front edge gives first


## Leap out of the crater at `from` (patch coordinates).
func leap_from(from: Vector3) -> void:
	_from = from
	_hop = 0.0
	position = hop_at(_from, SPOT, 0.0)


func get_prompt(_game: GameState) -> String:
	if opened or _hop < 1.0:
		return ""
	if pries == 0:
		return "[E] A rusty tin, from under the stumps. Pry the lid"
	return "[E] Pry again, it's giving (%d more)" % (PRIES - pries)


func interact(game: GameState) -> void:
	if opened or _hop < 1.0:
		return
	pries += 1
	if pries >= PRIES:
		_open(game)
		return
	_shake = 0.3
	_pose_lid()
	if is_inside_tree():
		Sfx.play_on(self, "creak", 0.9 + 0.25 * pries)
		FX.burst(self, global_position + Vector3(0, SIZE.y, 0), Color(0.34, 0.22, 0.13), 8, 0.05, 1.6, -9.0, "box", 70.0)


func _open(game: GameState) -> void:
	opened = true
	_pose_lid()
	game.earn(COINS)
	game.say("Coins, gems, and a note: \"For whoever finally shifts them stumps. Save up for the rocket. A BIG one. — Great-Gran\"")
	if not is_inside_tree():
		return
	Sfx.play_on(self, "clang", 1.3)
	Sfx.play_on(self, "fanfare")
	var top := global_position + Vector3(0, SIZE.y + 0.1, 0)
	FX.burst(self, top, Color(1.0, 0.82, 0.3), 36, 0.06, 4.0, -10.0, "sphere", 45.0, true)
	FX.shock_ring(self, global_position, Color(1.0, 0.82, 0.4), 2.2, 0.5)
	FX.float_text(self, top + Vector3(0, 1.0, 0), "+%d coins" % COINS)
	game.shake.emit(0.2)
	# The lid arrives at its resting place the long way round.
	var rest := _lid.position
	var lean := _lid.rotation.x
	var tw := create_tween()
	tw.tween_method(func(f: float):
		_lid.position = Vector3(0, SIZE.y, 0).lerp(rest, f) + Vector3(0, sin(f * PI) * 0.9, 0)
		_lid.rotation.x = lerpf(0.0, lean - TAU, f), 0.0, 1.0, 0.55)
	tw.tween_callback(Sfx.play_on.bind(self, "clack", 0.8))
	_glow_shaft()
	var i := 0
	for id in LOOT:
		for n in int(LOOT[id]):
			var w := WoodLog.new()
			w.game = game
			w.item_id = id
			w.chunk_color = WoodLog.drop_color(id)
			get_parent().add_child(w)
			w.global_position = top + Vector3(0, 0.15 + 0.08 * i, 0)
			var a := TAU * i / 5.0
			w.linear_velocity = Vector3(cos(a) * 1.4, 4.2, sin(a) * 1.4)
			i += 1


## A short-lived golden shaft standing out of the open tin.
func _glow_shaft() -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.6
	c.bottom_radius = 0.22
	c.height = 1.5
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = BEAM
	m.set_shader_parameter("tint", Color(1.0, 0.75, 0.3))
	m.set_shader_parameter("strength", 0.9)
	mi.material_override = m
	mi.position.y = SIZE.y + 0.75
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_interval(2.0)
	tw.tween_method(func(v: float): m.set_shader_parameter("strength", v), 0.9, 0.0, 1.5)
	tw.tween_callback(mi.queue_free)


func set_opened(v: bool) -> void:
	opened = v
	pries = PRIES if v else 0
	if _box != null:
		_pose_lid()


func _process(delta: float) -> void:
	if _hop < 1.0:
		_hop = minf(1.0, _hop + delta / 1.1)
		position = hop_at(_from, SPOT, _hop)
		_box.rotation = Vector3(_hop * TAU, 0, 0)
		if _hop >= 1.0:
			_box.rotation = Vector3.ZERO
			if is_inside_tree():
				Sfx.play_on(self, "clang", 0.75)
				FX.burst(self, global_position, Color(0.62, 0.48, 0.32), 14, 0.12, 2.2, -5.0, "sphere", 80.0)
	elif _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		_box.rotation.z = sin(_shake * 55.0) * _shake * 0.35
