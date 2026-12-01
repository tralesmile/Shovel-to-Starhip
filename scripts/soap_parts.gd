class_name SoapParts
extends RefCounted
## Code-built models for every Soapbox Garage part. Each is centred on its grid cell.

const BALLOON := preload("res://scripts/shaders/balloon.gdshader")
const FLAME := preload("res://scripts/shaders/rocket_flame.gdshader")
const BALLOON_COLOURS := [Color(0.95, 0.24, 0.3), Color(1.0, 0.8, 0.18), Color(0.25, 0.62, 1.0),
	Color(0.5, 0.9, 0.35), Color(0.78, 0.4, 0.95), Color(1.0, 0.52, 0.16)]
const PLANK_A := Color(0.72, 0.5, 0.28)
const PLANK_B := Color(0.6, 0.4, 0.21)
const IRON := Color(0.28, 0.29, 0.33)


static func _add(root: Node3D, mi: MeshInstance3D, at: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	mi.position = at
	mi.rotation = rot
	root.add_child(mi)
	return mi


static func _cyl(top: float, bottom: float, h: float, col: Color, seg: int = 10) -> MeshInstance3D:
	return Art.cylinder(top, bottom, h, col, seg)


## `side` is -1 or +1 for wheels: which side of the cart they sit on (hub cap faces out).
## Returns a Node3D. Wheels have a child "spin" (rolls about x); rockets a child "flame";
## balloons carry a "mat" metadata entry (their wobble material).
static func build(k: String, cell: Vector3i = Vector3i.ZERO, r: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Part_" + k
	match k:
		"frame":
			_deck(root, cell)
		"wheel":
			_wheel(root, 0.32, signi(cell.x) if cell.x != 0 else 1, false)
		"big_wheel":
			_wheel(root, 0.47, signi(cell.x) if cell.x != 0 else 1, true)
		"seat":
			_seat(root)
		"motor":
			_motor(root)
		"rocket":
			_rocket(root, r)
		"balloon":
			_balloon(root, cell)
		"spring":
			_spring(root)
		"spoiler":
			_spoiler(root)
	return root


## Two iron struts and a tilted red-and-cream wing, sitting on whatever is below it.
static func _spoiler(root: Node3D) -> void:
	for x in [-0.2, 0.2]:
		_add(root, Art.box(Vector3(0.05, 0.34, 0.07), IRON), Vector3(x, -0.15, -0.14), Vector3(-0.25, 0, 0))
	var wing := Node3D.new()
	wing.name = "wing"
	wing.position = Vector3(0, 0.04, -0.2)
	wing.rotation.x = 0.22
	root.add_child(wing)
	for i in 5:
		_add(wing, Art.box(Vector3(0.15, 0.045, 0.3), Color(0.9, 0.25, 0.18) if i % 2 == 0 else Color(0.96, 0.92, 0.8)),
			Vector3((i - 2) * 0.15, 0, 0))
	for x in [-0.39, 0.39]:
		_add(wing, Art.box(Vector3(0.035, 0.17, 0.34), IRON), Vector3(x, 0.03, 0))


static func _deck(root: Node3D, cell: Vector3i) -> void:
	for i in 3:   # three slightly mismatched boards
		var col := PLANK_A if (i + cell.x + cell.z) % 2 == 0 else PLANK_B
		_add(root, Art.box(Vector3(0.185, 0.14, 0.585), col), Vector3((i - 1) * 0.195, 0.05, 0.0))
	for z in [-0.19, 0.19]:
		_add(root, Art.box(Vector3(0.56, 0.1, 0.09), PLANK_B.darkened(0.28)), Vector3(0, -0.06, z))
		for x in [-0.19, 0.0, 0.19]:
			_add(root, Art.sphere(0.022, IRON, 3, 6), Vector3(x, 0.13, z))


static func _wheel(root: Node3D, radius: float, side: int, chunky: bool) -> void:
	# Axle stub reaching back towards the deck.
	_add(root, _cyl(0.04, 0.04, 0.34, IRON, 6), Vector3(-side * 0.14, 0, 0), Vector3(0, 0, PI / 2))
	var spin := Node3D.new()
	spin.name = "spin"
	spin.position.x = side * 0.04
	root.add_child(spin)
	var tyre := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - (0.13 if chunky else 0.075)
	tm.outer_radius = radius
	tm.rings = 20
	tm.ring_segments = 8
	tyre.mesh = tm
	tyre.material_override = Art.mat(Color(0.14, 0.13, 0.14))
	_add(spin, tyre, Vector3.ZERO, Vector3(0, 0, PI / 2))
	var spokes := 6 if chunky else 4
	for i in spokes:
		var a := PI * i / spokes
		_add(spin, Art.box(Vector3(0.05, (radius - 0.06) * 2.0, 0.055), PLANK_A), Vector3.ZERO, Vector3(a, 0, 0))
	_add(spin, _cyl(radius * 0.24, radius * 0.24, 0.16, Color(0.86, 0.24, 0.18)), Vector3.ZERO, Vector3(0, 0, PI / 2))
	_add(spin, Art.sphere(radius * 0.13, Color(1.0, 0.82, 0.25), 4, 8), Vector3(side * 0.09, 0, 0))
	if chunky:
		for i in 12:   # tread blocks
			var a := TAU * i / 12.0
			_add(spin, Art.box(Vector3(0.17, 0.05, 0.09), Color(0.1, 0.1, 0.11)),
				Vector3(0, cos(a), sin(a)) * radius, Vector3(a, 0, 0))


static func _seat(root: Node3D) -> void:
	_deck(root, Vector3i.ZERO)
	var white := Color(0.94, 0.95, 0.92)
	_add(root, Art.box(Vector3(0.52, 0.08, 0.56), white), Vector3(0, 0.15, 0))
	for x in [-0.25, 0.25]:
		_add(root, Art.box(Vector3(0.07, 0.24, 0.56), white), Vector3(x, 0.28, 0))
	_add(root, Art.box(Vector3(0.52, 0.44, 0.08), white), Vector3(0, 0.38, -0.27))
	_add(root, Art.box(Vector3(0.52, 0.2, 0.07), white), Vector3(0, 0.26, 0.27))
	for x in [-0.25, 0.25]:   # rolled gold rim
		_add(root, _cyl(0.045, 0.045, 0.58, Color(0.95, 0.76, 0.25), 8), Vector3(x, 0.41, 0), Vector3(PI / 2, 0, 0))
	# A rubber duck on the rim, because it is a bathtub.
	_add(root, Art.sphere(0.065, Color(1.0, 0.85, 0.15)), Vector3(0.25, 0.51, 0.18))
	_add(root, Art.sphere(0.04, Color(1.0, 0.85, 0.15)), Vector3(0.25, 0.58, 0.21))
	_add(root, Art.box(Vector3(0.035, 0.018, 0.05), Color(1.0, 0.45, 0.1)), Vector3(0.25, 0.575, 0.255))


static func _motor(root: Node3D) -> void:
	_deck(root, Vector3i.ZERO)
	_add(root, Art.box(Vector3(0.4, 0.24, 0.42), Color(0.2, 0.52, 0.45)), Vector3(0, 0.24, 0))
	for i in 4:   # cooling fins
		_add(root, Art.box(Vector3(0.46, 0.03, 0.44), IRON), Vector3(0, 0.37 + i * 0.045, 0))
	var pot := Node3D.new()
	pot.name = "pot"
	pot.position = Vector3(0, 0.58, 0)
	root.add_child(pot)
	_add(pot, _cyl(0.11, 0.09, 0.13, Color(0.82, 0.45, 0.25)), Vector3.ZERO)
	_add(pot, Art.sphere(0.035, IRON), Vector3(0, 0.1, 0))
	for x in [-0.16, 0.16]:
		_add(root, _cyl(0.045, 0.06, 0.3, Color(0.75, 0.77, 0.8)), Vector3(x, 0.4, -0.27), Vector3(-0.7, 0, 0))


static func _rocket(root: Node3D, r: int) -> void:
	var aim := Node3D.new()
	aim.name = "aim"
	aim.rotation.y = atan2(SoapDesign.thrust_dir(r).x, SoapDesign.thrust_dir(r).z)
	root.add_child(aim)
	_add(aim, _cyl(0.13, 0.13, 0.4, Color(0.9, 0.2, 0.22)), Vector3(0, 0.04, 0), Vector3(PI / 2, 0, 0))
	_add(aim, _cyl(0.0, 0.13, 0.17, Color(1.0, 0.85, 0.25)), Vector3(0, 0.04, 0.285), Vector3(PI / 2, 0, 0))
	for z in [-0.08, 0.1]:
		_add(aim, _cyl(0.137, 0.137, 0.05, Color.WHITE), Vector3(0, 0.04, z), Vector3(PI / 2, 0, 0))
	_add(aim, _cyl(0.07, 0.11, 0.09, IRON), Vector3(0, 0.04, -0.24), Vector3(PI / 2, 0, 0))
	for i in 3:
		var a := TAU * i / 3.0
		_add(aim, Art.box(Vector3(0.025, 0.14, 0.16), Color(0.25, 0.35, 0.8)),
			Vector3(sin(a) * 0.16, 0.04 + cos(a) * 0.16, -0.14), Vector3(0, 0, -a))
	var flame := MeshInstance3D.new()
	flame.name = "flame"
	var cm := CylinderMesh.new()   # 1 unit tall, nozzle at +0.5 (see rocket_flame.gdshader)
	cm.top_radius = 0.5
	cm.bottom_radius = 0.03
	cm.height = 1.0
	cm.radial_segments = 16
	cm.rings = 8
	var sm := ShaderMaterial.new()
	sm.shader = FLAME
	cm.material = sm
	flame.mesh = cm
	flame.rotation.x = PI / 2          # local +y (nozzle end) points back at the rocket
	flame.scale = Vector3(0.24, 0.85, 0.24)
	flame.position = Vector3(0, 0.04, -0.7)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.visible = false
	aim.add_child(flame)


static func _balloon(root: Node3D, cell: Vector3i) -> void:
	var idx := posmod(cell.x * 3 + cell.z * 5 + cell.y, BALLOON_COLOURS.size())
	var sm := ShaderMaterial.new()
	sm.shader = BALLOON
	sm.set_shader_parameter("colour", BALLOON_COLOURS[idx])
	sm.set_shader_parameter("phase", float(idx) * 1.7)
	var lean := Vector3((idx % 3 - 1) * 0.07, 0, (idx % 2) * 0.1 - 0.05)
	_add(root, _cyl(0.008, 0.008, 0.78, Color(0.9, 0.9, 0.85), 4), Vector3(0, 0.1, 0) + lean * 0.5,
		Vector3(lean.z, 0, -lean.x))
	var ball := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.31
	sph.height = 0.74
	sph.radial_segments = 20
	sph.rings = 12
	sph.material = sm
	ball.mesh = sph
	_add(root, ball, Vector3(0, 0.84, 0) + lean)
	var knot := _cyl(0.015, 0.055, 0.07, BALLOON_COLOURS[idx], 8)
	_add(root, knot, Vector3(0, 0.46, 0) + lean)
	root.set_meta("mat", sm)


static func _spring(root: Node3D) -> void:
	_deck(root, Vector3i.ZERO)
	var coil := Node3D.new()
	coil.name = "coil"
	coil.position.y = 0.13
	root.add_child(coil)
	for i in 5:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.13
		tm.outer_radius = 0.19
		tm.rings = 16
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = Art.mat(Color(0.95, 0.72, 0.18))
		_add(coil, ring, Vector3(0, 0.03 + i * 0.065, 0), Vector3(0.1 * (1 if i % 2 == 0 else -1), 0, 0))
	_add(coil, _cyl(0.2, 0.2, 0.06, Color(0.86, 0.24, 0.18)), Vector3(0, 0.37, 0))


## Swap every surface under `node` for the hologram ghost material.
static func make_ghost(node: Node3D, mat: ShaderMaterial) -> void:
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name != "flame":
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
