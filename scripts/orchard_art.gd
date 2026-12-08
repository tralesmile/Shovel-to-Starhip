class_name OrchardArt
extends RefCounted
## Code-built looks for home-grown trees: sprouts, saplings, young trees and the round apple tree.

const LEAVES := preload("res://scripts/shaders/orchard_leaves.gdshader")
const BARK := Color(0.46, 0.3, 0.18)

static var _mats: Dictionary = {}


static func leaf_mat(species: String, blossom: float = 0.0, flutter: float = 1.0) -> ShaderMaterial:
	var key := "%s_%s_%s" % [species, blossom, flutter]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = LEAVES
	if species == "pine":
		m.set_shader_parameter("tint", Color(0.13, 0.42, 0.28))
		m.set_shader_parameter("shade_tint", Color(0.05, 0.22, 0.2))
	else:
		m.set_shader_parameter("tint", Color(0.34, 0.62, 0.17))
		m.set_shader_parameter("shade_tint", Color(0.11, 0.35, 0.15))
	m.set_shader_parameter("blossom_amount", blossom)
	m.set_shader_parameter("flutter", flutter)
	_mats[key] = m
	return m


static func _clump(parent: Node3D, at: Vector3, r: float, mat: Material, squash: float = 0.85) -> MeshInstance3D:
	var s := Art.sphere(r, Color.WHITE, 12, 16)
	s.material_override = mat
	s.position = at
	s.scale.y = squash
	parent.add_child(s)
	return s


static func _stem(parent: Node3D, from: Vector3, to: Vector3, r0: float, r1: float) -> void:
	var c := Art.cylinder(r1, r0, from.distance_to(to), BARK, 7)
	var dir := (to - from).normalized()
	c.position = (from + to) * 0.5
	if dir.cross(Vector3.UP).length() > 0.001:
		c.basis = Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP.angle_to(dir))
	parent.add_child(c)


## Stage 1-3 (sprout, sapling, young tree). Stage 0 is just the mound.
static func growing(species: String, stage: int) -> Node3D:
	var n := Node3D.new()
	var mat := leaf_mat(species)
	match stage:
		1:
			_stem(n, Vector3.ZERO, Vector3(0, 0.28, 0), 0.025, 0.018)
			for side in [-1.0, 1.0]:
				var leaf := _clump(n, Vector3(side * 0.11, 0.3, 0), 0.11, mat, 0.35)
				leaf.rotation.z = side * 0.45
			_clump(n, Vector3(0, 0.36, 0), 0.06, mat)
		2:
			_stem(n, Vector3.ZERO, Vector3(0, 0.75, 0), 0.05, 0.025)
			if species == "pine":
				for k in 3:
					var cone := Art.cylinder(0.02, 0.34 - k * 0.07, 0.34, Color.WHITE, 9)
					cone.material_override = mat
					cone.position.y = 0.5 + k * 0.24
					n.add_child(cone)
			else:
				_clump(n, Vector3(0, 0.88, 0), 0.28, mat)
				_clump(n, Vector3(0.18, 0.68, 0.06), 0.15, mat)
				_clump(n, Vector3(-0.17, 0.74, -0.05), 0.14, mat)
		3:
			_stem(n, Vector3.ZERO, Vector3(0, 1.4, 0), 0.11, 0.05)
			if species == "pine":
				for k in 4:
					var cone := Art.cylinder(0.02, 0.8 - k * 0.15, 0.7, Color.WHITE, 11)
					cone.material_override = mat
					cone.position.y = 0.95 + k * 0.42
					n.add_child(cone)
			else:
				_stem(n, Vector3(0, 0.9, 0), Vector3(0.45, 1.45, 0), 0.05, 0.03)
				_stem(n, Vector3(0, 1.0, 0), Vector3(-0.4, 1.5, 0.15), 0.05, 0.03)
				var pink := leaf_mat(species, 0.75)
				_clump(n, Vector3(0, 1.75, 0), 0.55, pink)
				_clump(n, Vector3(0.48, 1.5, 0), 0.36, pink)
				_clump(n, Vector3(-0.42, 1.55, 0.18), 0.34, pink)
	return n


## The grown apple tree, `size` tall-ish like the pine models (size ~4).
static func apple_tree(size: float) -> Node3D:
	var n := Node3D.new()
	var s := size / 4.0
	_stem(n, Vector3.ZERO, Vector3(0, 1.7, 0) * s, 0.27 * s, 0.17 * s)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_stem(n, Vector3(0, 1.35, 0) * s, Vector3(cos(a) * 0.85, 2.3, sin(a) * 0.85) * s, 0.12 * s, 0.05 * s)
		# root flare
		_stem(n, Vector3(cos(a) * 0.44, 0.0, sin(a) * 0.44) * s, Vector3(0, 0.38, 0) * s, 0.04 * s, 0.14 * s)
	var mat := leaf_mat("apple")
	_clump(n, Vector3(0, 2.95, 0) * s, 1.12 * s, mat)
	for k in 5:
		var a := TAU * k / 5.0
		_clump(n, Vector3(cos(a) * 0.85, 2.5 + 0.12 * (k % 2), sin(a) * 0.85) * s, 0.68 * s, mat)
	_clump(n, Vector3(0.2, 3.7, 0.1) * s, 0.62 * s, mat)
	return n


static func stump(size: float) -> Node3D:
	var n := Node3D.new()
	var s := size / 4.0
	var c := Art.cylinder(0.24 * s, 0.3 * s, 0.45 * s, BARK, 10)
	c.position.y = 0.22 * s
	n.add_child(c)
	var top := Art.cylinder(0.2 * s, 0.2 * s, 0.03, Color(0.82, 0.63, 0.38), 10)
	top.position.y = 0.455 * s
	n.add_child(top)
	return n
