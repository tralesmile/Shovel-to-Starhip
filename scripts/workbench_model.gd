class_name WorkbenchModel
extends Node3D
## Gran's actual workbench: a thick plank top on stout legs, a vise, a tool board, curls of
## shavings and the hammer that does the work when you make something.

const TOP_Y := 0.86

var hammer: Node3D       ## pivot at the handle end; rotation.z swings it
var body: Node3D         ## everything that jolts when the hammer lands


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	var wood := Art.WOOD
	for k in 4:
		BuildKit.board(body, Vector3(1.7, 0.1, 0.22), Vector3(0, TOP_Y - 0.05, -0.34 + k * 0.227), wood.lightened(0.22 + 0.05 * (k % 2)))
	for x in [-0.72, 0.72]:
		for z in [-0.32, 0.32]:
			BuildKit.board(body, Vector3(0.14, TOP_Y - 0.1, 0.14), Vector3(x, (TOP_Y - 0.1) * 0.5, z), wood.darkened(0.12))
	BuildKit.board(body, Vector3(1.5, 0.07, 0.5), Vector3(0, 0.24, 0), wood.darkened(0.02))
	for k in 3:
		BuildKit.board(body, Vector3(0.62 - k * 0.1, 0.07, 0.14), Vector3(-0.3 + k * 0.1, 0.31 + k * 0.07, 0.02 * k), wood.lightened(0.35))
	# Tool board on the back.
	for x in [-0.78, 0.78]:
		BuildKit.board(body, Vector3(0.09, 0.9, 0.09), Vector3(x, TOP_Y + 0.4, -0.4), wood.darkened(0.15))
	for k in 3:
		BuildKit.board(body, Vector3(1.62, 0.2, 0.05), Vector3(0, TOP_Y + 0.27 + k * 0.21, -0.43), wood.darkened(0.05 * k))
	var iron := Color(0.5, 0.52, 0.58)
	# Hand saw.
	_add(Art.box(Vector3(0.46, 0.14, 0.012), iron.lightened(0.3)), Vector3(-0.4, TOP_Y + 0.55, -0.39), Vector3(0, 0, -0.12))
	_add(Art.box(Vector3(0.14, 0.2, 0.04), Color(0.82, 0.3, 0.2)), Vector3(-0.66, TOP_Y + 0.59, -0.39), Vector3(0, 0, -0.12))
	# Set square and two chisels.
	_add(Art.box(Vector3(0.05, 0.36, 0.02), iron), Vector3(0.12, TOP_Y + 0.5, -0.39))
	_add(Art.box(Vector3(0.26, 0.05, 0.02), iron), Vector3(0.23, TOP_Y + 0.34, -0.39))
	for k in 2:
		_add(Art.cylinder(0.035, 0.035, 0.14, Color(0.9, 0.66, 0.2)), Vector3(0.46 + k * 0.17, TOP_Y + 0.62, -0.38))
		_add(Art.box(Vector3(0.025, 0.2, 0.015), iron.lightened(0.25)), Vector3(0.46 + k * 0.17, TOP_Y + 0.45, -0.38))
	# Vise on the front corner, with its turning bar.
	_add(Art.box(Vector3(0.26, 0.14, 0.12), Color(0.2, 0.45, 0.6)), Vector3(-0.62, TOP_Y - 0.06, 0.48))
	_add(Art.cylinder(0.018, 0.018, 0.32, iron), Vector3(-0.62, TOP_Y - 0.06, 0.57), Vector3(0, 0, 0.7))
	# Shavings.
	for k in 9:
		var curl := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.022
		t.outer_radius = 0.042
		t.rings = 8
		t.ring_segments = 5
		curl.mesh = t
		curl.material_override = Art.mat(Color(0.97, 0.84, 0.56))
		curl.position = Vector3(sin(k * 2.3) * 0.75, 0.025, 0.55 + cos(k * 1.7) * 0.22)
		curl.rotation = Vector3(k * 0.7, k * 1.1, 0)
		add_child(curl)
	# The hammer rests on the right-hand end.
	hammer = Node3D.new()
	hammer.position = Vector3(0.68, TOP_Y + 0.07, 0.12)
	add_child(hammer)
	var handle := Art.cylinder(0.032, 0.038, 0.54, wood.lightened(0.1))
	handle.rotation.z = PI * 0.5
	handle.position.x = -0.27
	hammer.add_child(handle)
	var head := Art.box(Vector3(0.13, 0.15, 0.28), iron.darkened(0.15))
	head.position.x = -0.55
	hammer.add_child(head)


func _add(n: Node3D, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	n.position = pos
	n.rotation = rot
	body.add_child(n)


## The bench jumps a little under a hammer blow.
func jolt() -> void:
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3(1.04, 0.92, 1.04), 0.04)
	tw.tween_property(body, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
