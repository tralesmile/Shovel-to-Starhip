class_name NestSpot
extends Interactable
## The Hen Nest Box build piece: a straw-filled box where settled hens lay. Eggs sit there in
## plain sight; [E] pops them out to pick up, or leave a pair overnight and one hatches.

const STRAW := preload("res://scripts/shaders/straw.gdshader")
const EGG := preload("res://scripts/shaders/egg.gdshader")
const SHELL := Color(0.96, 0.87, 0.72)
const WOOD := Color(0.66, 0.45, 0.26)
const SEAT_Y := 0.3                  ## top of the straw: where a laying hen sits
const EGG_SPOTS := [Vector3(-0.17, 0.27, 0.05), Vector3(0.15, 0.27, 0.12), Vector3(0.05, 0.27, -0.15)]

var eggs := 0
var hatching := false
var sitter: Critter = null           ## the hen using the box right now
var show: HatchShow
var _egg_nodes: Array[Node3D] = []
var _squash := 0.0
var _vel := 0.0
var _straw: Node3D


static func egg_mesh(size: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.07 * size
	s.height = 0.19 * size
	s.radial_segments = 16
	s.rings = 9
	mi.mesh = s
	var m := ShaderMaterial.new()
	m.shader = EGG
	m.set_shader_parameter("shell", SHELL)
	m.set_shader_parameter("half_height", s.height * 0.5)
	mi.material_override = m
	return mi


static func straw_material(tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STRAW
	m.set_shader_parameter("straw", tint)
	return m


func _ready() -> void:
	add_to_group("nest")
	# The box: four boards, a taller back with a little shingled awning, corner pegs.
	for b in [[Vector3(0.92, 0.2, 0.07), Vector3(0, 0.13, 0.4)], [Vector3(0.92, 0.56, 0.07), Vector3(0, 0.31, -0.4)],
			[Vector3(0.07, 0.3, 0.87), Vector3(-0.43, 0.18, 0)], [Vector3(0.07, 0.3, 0.87), Vector3(0.43, 0.18, 0)],
			[Vector3(0.84, 0.06, 0.8), Vector3(0, 0.06, 0)]]:
		BuildKit.board(self, b[0], b[1], WOOD)
	for sx in [-0.43, 0.43]:
		BuildKit.board(self, Vector3(0.09, 0.86, 0.09), Vector3(sx, 0.43, -0.4), WOOD.darkened(0.2))
	for k in 3:
		var roof := BuildKit.board(self, Vector3(0.33, 0.05, 0.46), Vector3(-0.32 + k * 0.32, 0.88 + 0.008 * (k % 2), -0.27),
			Color(0.72, 0.3, 0.22), BuildKit.SHINGLE_SURFACE)
		roof.rotation.x = 0.26
	# A fat straw cushion plus a ring of loose stalks.
	_straw = Node3D.new()
	add_child(_straw)
	var bed := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.42
	dome.height = 0.3
	dome.radial_segments = 20
	dome.rings = 8
	bed.mesh = dome
	bed.material_override = straw_material(Color(0.93, 0.74, 0.28))
	bed.position.y = 0.13
	_straw.add_child(bed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var stalk_mats := [Art.mat(Color(0.98, 0.83, 0.34)), Art.mat(Color(0.86, 0.64, 0.2))]
	for k in 46:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.2, 0.4)
		var stalk := Art.cylinder(0.006, 0.009, rng.randf_range(0.2, 0.34), Color.WHITE, 4)
		stalk.material_override = stalk_mats[k % 2]
		stalk.position = Vector3(cos(a) * r, rng.randf_range(0.2, 0.31), sin(a) * r)
		stalk.rotation = Vector3(PI * 0.5 + rng.randf_range(-0.45, 0.45), -a + PI * 0.5 + rng.randf_range(-0.7, 0.7) + PI * 0.5, 0)
		stalk.visibility_range_end = 22.0
		_straw.add_child(stalk)
	for i in HenPen.MAX_EGGS:
		var e := egg_mesh()
		e.position = EGG_SPOTS[i]
		e.rotation = Vector3(0.25 * (i - 1), i * 2.1, 0.5 - 0.35 * i)
		e.visible = false
		add_child(e)
		_egg_nodes.append(e)
	var pc := get_parent() as BuildPiece
	if pc != null:
		_load_from_entry()


# ---------------------------------------------------------------- saved with the house

## The same save the Hen House works with.
func _game() -> GameState:
	if not is_inside_tree():
		return null
	var house := get_tree().get_first_node_in_group("henhouse") as HenHouse
	if house != null and house.game != null:
		return house.game
	return get_node_or_null("/root/Game") as GameState


func entry() -> Dictionary:
	var piece := get_parent() as BuildPiece
	if piece == null or not (piece.get_parent() is BuildWorld):
		return {}
	var g := _game()
	var bw := piece.get_parent() as BuildWorld
	return bw.entry_for(piece, g) if g != null else {}


func _load_from_entry() -> void:
	# The piece joins BuildWorld's list just after it is added, so read on the next idle frame.
	reload.call_deferred()


func reload(g: GameState = null) -> void:
	var piece := get_parent() as BuildPiece
	if piece == null or not (piece.get_parent() is BuildWorld):
		return
	var d := entry() if g == null else (piece.get_parent() as BuildWorld).entry_for(piece, g)
	eggs = clampi(int(d.get("eggs", 0)), 0, HenPen.MAX_EGGS)
	_refresh()
	if bool(d.get("hatch", false)) and show == null:
		hatching = true      # the egg was already set aside when it was saved
		start_hatch(g)


func _store(g: GameState = null) -> void:
	var piece := get_parent() as BuildPiece
	if piece == null or not (piece.get_parent() is BuildWorld):
		return
	var game := g if g != null else _game()
	if game == null:
		return
	var d: Dictionary = (piece.get_parent() as BuildWorld).entry_for(piece, game)
	if not d.is_empty():
		d["eggs"] = eggs
		d["hatch"] = hatching


func _refresh() -> void:
	for i in _egg_nodes.size():
		# The first egg makes room in the middle while it hatches.
		_egg_nodes[i].visible = i < eggs


# ---------------------------------------------------------------- laying and gathering

func has_room() -> bool:
	return eggs + (1 if hatching else 0) < HenPen.MAX_EGGS


## A hen delivers: the egg appears in the straw with a little bounce.
func add_egg(g: GameState = null) -> bool:
	if not has_room():
		return false
	eggs += 1
	_refresh()
	_store(g)
	thump(1.6)
	if is_inside_tree():
		var e := _egg_nodes[eggs - 1]
		e.scale = Vector3.ONE * 0.2
		var tw := e.create_tween()
		tw.tween_property(e, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		FX.burst(self, global_position + Vector3(0, 0.35, 0), Color(0.98, 0.85, 0.35), 8, 0.04, 1.6, -5.0, "box", 90.0)
	return true


## Straw squashes when a hen lands in it, then springs back.
func thump(strength: float) -> void:
	_vel -= strength


func _process(delta: float) -> void:
	if absf(_vel) + absf(_squash) < 0.001:
		return
	var s := AnimalRig.spring(Vector2(_squash, _vel), 0.0, 160.0, 7.0, delta)
	_squash = clampf(s.x, -0.45, 0.35)
	_vel = s.y
	_straw.scale = Vector3(1.0 - _squash * 0.35, 1.0 + _squash, 1.0 - _squash * 0.35)


## Pop every egg out as a physics pick-up.
func gather(g: GameState) -> int:
	var n := eggs
	if n <= 0:
		return 0
	eggs = 0
	_refresh()
	_store(g)
	var host: Node = get_tree().current_scene if is_inside_tree() and get_tree().current_scene != null else null
	if host == null and is_inside_tree():
		host = get_tree().root
	if host != null:
		for i in n:
			spill_egg(host, to_global(EGG_SPOTS[i] + Vector3(0, 0.25, 0)), global_basis.z, i, g)
		Sfx.play_on(self, "blip", 1.5)
	thump(1.2)
	return n


static func spill_egg(host: Node, at: Vector3, toward: Vector3, i: int, g: GameState) -> WoodLog:
	var p := WoodLog.new()
	p.game = g
	p.item_id = "egg"
	p.amount = 1
	p.chunk_color = WoodLog.drop_color("egg")
	host.add_child(p)
	p.global_position = at
	var side := Vector3(toward.z, 0, -toward.x)
	p.linear_velocity = toward * 1.5 + side * (i - 1) * 0.8 + Vector3(0, 3.0 + 0.3 * i, 0)
	return p


# ---------------------------------------------------------------- hatching

## One of the eggs becomes THE egg.
func start_hatch(g: GameState = null) -> bool:
	if show != null:
		return false
	if not hatching:
		if eggs <= 0:
			return false
		eggs -= 1
		hatching = true
	_refresh()
	_store(g)
	show = HatchShow.new()
	show.position = Vector3(0.0, SEAT_Y + 0.04, 0.2)
	add_child(show)
	show.done.connect(_on_hatched)
	return true


func _on_hatched(at: Vector3) -> void:
	hatching = false
	show = null
	_store()
	if is_inside_tree():
		get_tree().call_group("henhouse", "chick_born", at + global_basis.z * 0.75, at)


# ---------------------------------------------------------------- prompt

func prompt_text(pen_tiles: int, hens: int) -> String:
	var pen := "pen: %d tile%s, %d hen%s" % [pen_tiles, "" if pen_tiles == 1 else "s", hens, "" if hens == 1 else "s"]
	if hatching:
		return "Shh! An egg is hatching (%s)" % pen
	if eggs > 0:
		var tip := "  Leave %d overnight to hatch a chick" % HenPen.HATCH_EGGS
		return "[E] Gather %d egg%s (%s)%s" % [eggs, "" if eggs == 1 else "s", pen, tip]
	if pen_tiles <= 0:
		return "Nest Box: fence it all round (a Pen Gate lets you in), then put friendly hens inside"
	if hens <= 0:
		return "Nest Box (%s): carry or throw a friendly hen into the pen" % pen
	return "Nest Box (%s): your hens will lay here" % pen


func get_prompt(_game: GameState) -> String:
	var house := get_tree().get_first_node_in_group("henhouse") as HenHouse
	if house == null:
		return prompt_text(0, 0)
	var cells := house.pen_at(global_position)
	return prompt_text(cells.size(), house.hens_in(cells).size())


func interact(game: GameState) -> void:
	var n := gather(game)
	if n > 0:
		game.say("%d fresh egg%s! Still warm." % [n, "" if n == 1 else "s"])
	else:
		thump(1.5)
		Sfx.play_on(self, "rustle", 1.2)
