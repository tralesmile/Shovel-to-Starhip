class_name BaitSpot
extends Interactable
## A heap of turnips on a bed of hay. Deer wander over from a long way off and put their heads
## down to eat, and Sir Snortsalot cannot resist it either: put it where you want him.
## Each bite shrinks the heap; when it is gone the build piece goes too.

const BITES := 24

var bites := BITES
var _food: Array[Node3D] = []
var _squash := 0.0
var _heap: Node3D


## Pure (tested): how many of `total` turnips still show with `left` bites remaining.
static func turnips_shown(left: int, total: int) -> int:
	if left <= 0:
		return 0
	return clampi(int(ceil(float(left) / BITES * total)), 1, total)


## The closest pile that still has food, within `reach` of `at`.
static func nearest(tree: SceneTree, at: Vector3, reach: float) -> BaitSpot:
	var best: BaitSpot = null
	var best_d := reach
	for n in tree.get_nodes_in_group("bait"):
		var b := n as BaitSpot
		if b == null or b.bites <= 0 or b.is_queued_for_deletion() or not b.is_inside_tree():
			continue
		var d := Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length()
		if d < best_d:
			best = b
			best_d = d
	return best


func _ready() -> void:
	add_to_group("bait")
	_heap = Node3D.new()
	add_child(_heap)
	var straw_mat := ShaderMaterial.new()
	straw_mat.shader = load("res://scripts/shaders/straw.gdshader")
	var bed := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.46
	bm.bottom_radius = 0.62
	bm.height = 0.1
	bm.radial_segments = 14
	bed.mesh = bm
	bed.material_override = straw_mat
	bed.position.y = 0.05
	_heap.add_child(bed)
	for k in 22:
		var stalk := Art.box(Vector3(0.02, 0.012, 0.3), Color(0.94, 0.78, 0.3).darkened(0.1 * (k % 3)))
		var a := k * 2.39996
		stalk.position = Vector3(cos(a) * 0.55, 0.04 + (k % 3) * 0.012, sin(a) * 0.55)
		stalk.rotation.y = -a + sin(k * 3.1) * 0.7
		_heap.add_child(stalk)
	var spots := [Vector3(0.25, 0.2, 0.08), Vector3(-0.22, 0.2, 0.17), Vector3(-0.05, 0.2, -0.26), Vector3(0.23, 0.2, -0.2),
		Vector3(-0.28, 0.2, -0.08), Vector3(0.06, 0.2, 0.28), Vector3(0.04, 0.36, 0.04), Vector3(-0.1, 0.34, -0.08)]
	for i in spots.size():
		var t := _turnip(i)
		t.position = spots[i]
		_heap.add_child(t)
		_food.append(t)
	_show()


## A little turnip: white bulb, purple shoulders, a tuft of leaves.
func _turnip(i: int) -> Node3D:
	var n := Node3D.new()
	var bulb := Art.sphere(0.15, Color(0.97, 0.94, 0.86), 7, 10)
	bulb.scale.y = 0.85
	n.add_child(bulb)
	var cap := Art.sphere(0.125, Color(0.66, 0.28, 0.62), 6, 10)
	cap.position.y = 0.05
	cap.scale.y = 0.7
	n.add_child(cap)
	for k in 3:
		var leaf := Art.box(Vector3(0.05, 0.17, 0.014), Color(0.3, 0.68, 0.24))
		leaf.position = Vector3((k - 1) * 0.04, 0.17, 0)
		leaf.rotation.z = (1 - k) * 0.5
		n.add_child(leaf)
	n.rotation = Vector3(sin(i * 4.7) * 0.5, i * 2.1, cos(i * 3.3) * 0.5)
	return n


func _show() -> void:
	var count := turnips_shown(bites, _food.size())
	for i in _food.size():
		_food[i].visible = i < count


func set_bites(n: int) -> void:
	bites = clampi(n, 0, BITES)
	_show()


## Something takes a mouthful. The last one clears the heap away.
func bite(g: GameState) -> void:
	if bites <= 0:
		return
	bites -= 1
	_show()
	_squash = 0.25
	if is_inside_tree():
		FX.burst(self, global_position + Vector3(0, 0.35, 0), Color(0.95, 0.9, 0.82), 7, 0.06, 2.0, -7.0, "box", 120.0)
		Sfx.play_on(self, "crunch", 1.8)
	var piece := get_parent() as BuildPiece
	if piece == null:
		return
	var world := piece.get_parent() as BuildWorld
	if world == null or g == null:
		return
	if bites <= 0:
		g.say("The last of the bait has been scoffed.")
		world.consume(piece, g)
	else:
		var d := world.entry_for(piece, g)
		if not d.is_empty():
			d["s"] = bites


func _process(delta: float) -> void:
	if _squash > 0.0:
		_squash = maxf(0.0, _squash - delta)
		var s := sin(_squash / 0.25 * PI) * 0.16
		_heap.scale = Vector3(1.0 + s, 1.0 - s, 1.0 + s)


func get_prompt(_game: GameState) -> String:
	return "Turnip bait (%d bites left). Deer smell it from afar - and so does a certain boar." % bites
