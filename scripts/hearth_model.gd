class_name HearthModel
extends RefCounted
## Code-built masonry: Gran's Fieldstone Hearth (firebox, mantel, hood, her little tin rocket on
## the shelf) and the Stone Chimney that carries its smoke out through the roof.

const STONE := preload("res://scripts/shaders/fieldstone.gdshader")
const HOOD_TOP := 1.5    ## where a chimney stack takes over
const BACK := -0.45      ## hearths and chimneys hug the back wall of their tile

static var _mats := {}


static func masonry(soot: float = 0.0, moss: float = 0.2) -> ShaderMaterial:
	var key := "%.2f_%.2f" % [soot, moss]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = STONE
		m.set_shader_parameter("soot", soot)
		m.set_shader_parameter("moss", moss)
		if Toon.outlines:
			m.next_pass = Toon.outline_material(0.0)
		_mats[key] = m
	return _mats[key]


static func _block(root: Node3D, size: Vector3, pos: Vector3, soot: float = 0.0, moss: float = 0.2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = masonry(soot, moss)
	mi.position = pos
	root.add_child(mi)
	return mi


## The opening faces +Z; the fire sits on the slab inside.
static func hearth(parent: Node3D) -> void:
	var root := Node3D.new()
	root.position.z = BACK
	parent.add_child(root)
	_block(root, Vector3(1.8, 0.16, 1.0), Vector3(0, 0.08, 0.08), 0.0, 0.1)      # hearthstone
	_block(root, Vector3(1.6, 0.95, 0.2), Vector3(0, 0.62, -0.32), 0.75, 0.0)    # sooty back
	for s in [-1.0, 1.0]:
		_block(root, Vector3(0.34, 0.9, 0.66), Vector3(0.66 * s, 0.6, 0.0))      # cheeks
	_block(root, Vector3(1.66, 0.2, 0.72), Vector3(0, 1.1, 0.0))                 # lintel
	BuildKit.board(root, Vector3(1.9, 0.09, 0.86), Vector3(0, 1.24, 0.03), Color(0.56, 0.36, 0.2))   # mantel
	_block(root, Vector3(1.1, 0.22, 0.56), Vector3(0, 1.39, -0.06))              # hood
	# Iron fire dogs and two logs.
	for s2 in [-0.26, 0.26]:
		var dog := Art.box(Vector3(0.05, 0.16, 0.46), BuildKit.IRON)
		dog.position = Vector3(s2, 0.24, 0.04)
		root.add_child(dog)
	for k in 2:
		var lg := Art.cylinder(0.07, 0.07, 0.66, Color(0.4, 0.25, 0.14), 8)
		lg.position = Vector3(0, 0.3 + 0.03 * k, -0.04 + 0.17 * k)
		lg.rotation = Vector3(0, 0.22 - 0.4 * k, PI * 0.5)
		root.add_child(lg)
	# Things on the shelf: a tin rocket, a mug and a candle stub.
	var body := Art.cylinder(0.055, 0.065, 0.2, Color(0.82, 0.22, 0.16), 10)
	body.position = Vector3(-0.68, 1.39, 0.24)
	root.add_child(body)
	var nose := Art.cylinder(0.0, 0.055, 0.1, Color(0.95, 0.92, 0.8), 10)
	nose.position = Vector3(-0.68, 1.54, 0.24)
	root.add_child(nose)
	var mug := Art.cylinder(0.06, 0.055, 0.11, Color(0.3, 0.55, 0.72), 10)
	mug.position = Vector3(0.62, 1.34, 0.26)
	root.add_child(mug)
	var wax := Art.cylinder(0.028, 0.034, 0.1, Color(0.96, 0.93, 0.8), 8)
	wax.position = Vector3(0.76, 1.33, 0.16)
	root.add_child(wax)


## A stack from `drop` below the piece to `rise` above it, with a cap and a clay pot on top.
static func chimney(parent: Node3D, drop: float, rise: float) -> void:
	var root := Node3D.new()
	root.position.z = BACK
	parent.add_child(root)
	var h := drop + rise
	_block(root, Vector3(0.52, h, 0.5), Vector3(0, (rise - drop) * 0.5, -0.06), 0.0, 0.3)
	_block(root, Vector3(0.68, 0.12, 0.66), Vector3(0, rise + 0.05, -0.06), 0.15, 0.45)
	var pot := Art.cylinder(0.13, 0.17, 0.34, Color(0.8, 0.42, 0.24), 12)
	pot.position = Vector3(0, rise + 0.28, -0.06)
	root.add_child(pot)
	var hole := Art.cylinder(0.1, 0.1, 0.02, Color(0.05, 0.04, 0.04), 12)
	hole.position = Vector3(0, rise + 0.455, -0.06)
	root.add_child(hole)


## Height of the open pot above the chimney piece's origin.
static func pot_top(rise: float) -> float:
	return rise + 0.46
