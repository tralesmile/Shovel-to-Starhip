class_name ZipLines
extends Node3D
## Every rope in the world: Gran's fixed line from the windmill, plus one between each pair of
## player-built Zip Posts (see ZipMath.link_posts). Rebuilds itself when the buildings change.

const ROPE_SEGMENTS := 20
const GROUND_END := Vector3(19.0, 0.0, 11.7)   ## where Gran's line lands, by the farm
const GROUND_POST := 2.7
const TOPS := {"zip_tall": 4.8, "zip_short": 2.7}

var game: GameState
var ropes: Array = []        ## [{a, b, fixed}]
var _fixed: Array = []       ## [{a, b}] lines that are part of the scenery
var _revision := -1
var _holder: Node3D
var _rope_mat: ShaderMaterial


func _ready() -> void:
	name = "ZipLines"
	add_to_group("ziplines")
	_rope_mat = ShaderMaterial.new()
	_rope_mat.shader = preload("res://scripts/shaders/rope.gdshader")
	_holder = Node3D.new()
	add_child(_holder)
	rebuild()


func add_fixed(a: Vector3, b: Vector3) -> void:
	_fixed.append({"a": a, "b": b})
	rebuild()


## The rope tops of every Zip Post in a saved building list.
static func posts_from(built: Array) -> Array:
	var out := []
	for d in built:
		var id := str(d.get("id", ""))
		if not TOPS.has(id):
			continue
		var x := float(d.get("x", 0))
		var z := float(d.get("z", 0))
		var y := BuildWorld.world_y(x, z, int(d.get("l", 0))) + float(TOPS[id]) - 0.12
		out.append({"top": Vector3(x, y, z), "tall": id == "zip_tall"})
	return out


func _process(_delta: float) -> void:
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	if bw != null and bw.revision != _revision:
		_revision = bw.revision
		rebuild()


func rebuild() -> void:
	if _holder == null:
		return
	for c in _holder.get_children():
		c.free()
	ropes.clear()
	for f in _fixed:
		_add_rope(f["a"], f["b"], true)
	if game != null:
		var posts := posts_from(game.built)
		for pair in ZipMath.link_posts(posts):
			_add_rope(posts[pair[0]]["top"], posts[pair[1]]["top"], false)


func _add_rope(a: Vector3, b: Vector3, fixed: bool) -> void:
	ropes.append({"a": a, "b": b, "fixed": fixed})
	var rope := MeshInstance3D.new()
	rope.mesh = rope_mesh(a, b, 0.035)
	rope.material_override = _rope_mat
	_holder.add_child(rope)
	# A few ribbons so you can see the line against the sky (they flutter in the shader).
	for k in range(1, 6):
		var rag := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.14, 0.34)
		q.center_offset = Vector3(0, -0.19, 0)
		q.subdivide_depth = 3
		rag.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/shaders/ribbon.gdshader")
		m.set_shader_parameter("tint", [Color(0.9, 0.22, 0.2), Color(1.0, 0.83, 0.2), Color(0.2, 0.62, 0.9)][k % 3])
		rag.material_override = m
		rag.position = ZipMath.point(a, b, k / 6.0)
		var d := b - a
		rag.rotation.y = atan2(d.x, d.z) + PI * 0.5
		_holder.add_child(rag)
	for end_a in [true, false]:
		var e := ZipEnd.new()
		e.lines = self
		e.a = a
		e.b = b
		e.from_a = end_a
		var at := a if end_a else b
		e.position = at - Vector3(0, _drop_below(at), 0)
		_holder.add_child(e)
		var wheel := Art.cylinder(0.12, 0.12, 0.08, Color(0.45, 0.47, 0.52), 10)
		wheel.position = at
		wheel.rotation.z = PI * 0.5
		_holder.add_child(wheel)


## How far below a rope top you stand to take hold: the ground, or the deck under a high end.
static func _drop_below(top: Vector3) -> float:
	if top.y - Terrain.height_at(top.x, top.z) > 9.0:
		return Windmill.ANCHOR_HEIGHT
	return top.y - Terrain.height_at(top.x, top.z)


## A thin six-sided tube along the sagging rope.
static func rope_mesh(a: Vector3, b: Vector3, radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
	var up := side.cross(along).normalized()
	for i in ROPE_SEGMENTS:
		var t0 := float(i) / ROPE_SEGMENTS
		var t1 := float(i + 1) / ROPE_SEGMENTS
		for k in 6:
			var a0 := k * TAU / 6.0
			var a1 := (k + 1) * TAU / 6.0
			var o0 := side * cos(a0) + up * sin(a0)
			var o1 := side * cos(a1) + up * sin(a1)
			var quad := [[t0, o0], [t1, o0], [t1, o1], [t0, o0], [t1, o1], [t0, o1]]
			for q in quad:
				st.set_normal(q[1])
				st.set_uv(Vector2(float(q[0]) * a.distance_to(b), 0.0))
				st.add_vertex(ZipMath.point(a, b, q[0]) + (q[1] as Vector3) * radius)
	return st.commit()


## A wooden post with a crossbar and a pulley hook; `height` is to the rope.
static func post_model(height: float) -> Node3D:
	var n := Node3D.new()
	var pole := Art.cylinder(0.09, 0.15, height, Art.WOOD, 8)
	pole.position.y = height * 0.5
	n.add_child(pole)
	var cap := Art.cylinder(0.02, 0.15, 0.18, Color(0.85, 0.28, 0.22), 8)
	cap.position.y = height + 0.1
	n.add_child(cap)
	var bar := Art.box(Vector3(0.7, 0.09, 0.09), Art.WOOD.darkened(0.2))
	bar.position.y = height - 0.28
	n.add_child(bar)
	for sx in [-1.0, 1.0]:
		var brace := Art.box(Vector3(0.07, 0.75, 0.07), Art.WOOD.darkened(0.15))
		brace.position = Vector3(sx * 0.3, 0.3, 0)
		brace.rotation.z = sx * 0.75
		n.add_child(brace)
	if height > 3.5:
		# Climbing pegs up the tall one.
		for k in int(height / 0.5) - 1:
			var peg := Art.box(Vector3(0.34, 0.05, 0.05), Color(0.5, 0.52, 0.56))
			peg.position = Vector3(0.12 if k % 2 == 0 else -0.12, 0.6 + k * 0.5, 0.0)
			n.add_child(peg)
	return n
