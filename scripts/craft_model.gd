class_name CraftModel
extends RefCounted
## A little 3D model of whatever a recipe makes, for the Pattern Book's turning preview and the
## show at the bench. Build pieces and pick-ups reuse their real models; tools and gadgets are
## put together here from simple shapes.

const IRON := Color(0.42, 0.44, 0.5)
const COPPER := Color(0.92, 0.54, 0.3)
const GEM := Color(0.45, 0.85, 1.0)
const ROPE := Color(0.82, 0.68, 0.42)

## Pure (tested): things that tumble off the bench as real pick-ups when made.
const POPS := ["plank", "copper_ingot", "iron_ingot", "polished_gem", "compost", "rabbit_stew", "butter",
	"buttered_bread", "loaf", "truffle_omelette", "truffle_souffle", "raw_pie", "veggie_pie", "tree_syrup",
	"honey_flapjack", "plunger_arrow"]


static func pops_out(item_id: String) -> bool:
	return item_id in POPS or (BuildWorld.PIECES.has(item_id) and item_id != "bait_pile")


## Pure (tested): which shape family an item uses.
static func family(id: String) -> String:
	if BuildWorld.PIECES.has(id):
		return "piece"
	if PaintRules.is_paint(id):
		return "paint"
	if id in POPS:
		return "pickup"
	if id in ["bicycle", "bike_basket", "bike_card", "bike_wings"]:
		return id
	if id.ends_with("_pickaxe"):
		return "pickaxe"
	if id == "copper_axe":
		return "axe"
	if id == "scythe":
		return "scythe"
	if id in ["springy_rod", "bug_net", "grub_lever"]:
		return "pole"
	if id in ["glint_lens", "prism_lens", "stethoscope"]:
		return "lens"
	if id in ["cowbell", "chime_charm", "goat_whistle"]:
		return "bell"
	if id in ["offroad_wheels", "drift_tyres", "barrow_spring", "wheelbarrow", "water_cart", "goat_cart", "crusher_jaws", "crusher_sieve", "sawmill_blade", "millstone_stone", "gem_bit"]:
		return "wheel"
	if id in ["rope_swing", "tow_chain", "longshot_string", "cart_net", "whisker_wobbler"]:
		return "coil"
	if id in ["umbrella", "raft_sail"]:
		return "canopy"
	if id in ["rocket_plate", "rocket_booster", "turbo_engine", "bull_bar", "spring_hitch", "star_lamps", "cart_spring", "cart_scoop", "cart_rails", "boot_meter", "miner_helmet", "repair_kit"]:
		return "metal"
	return "parcel"


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match family(id):
		"paint":
			var colour := PaintRules.color_of(id)
			_add(root, Art.cylinder(0.26, 0.22, 0.4, Color(0.7, 0.72, 0.76), 14), Vector3.ZERO)
			_add(root, Art.cylinder(0.245, 0.245, 0.04, colour, 14), Vector3(0, 0.2, 0))
			_add(root, Art.box(Vector3(0.09, 0.2, 0.04), colour), Vector3(0.07, 0.12, 0.245))
			_add(root, Art.box(Vector3(0.05, 0.1, 0.04), colour), Vector3(-0.08, 0.17, 0.242))
			_add(root, Art.cylinder(0.03, 0.035, 0.6, Art.WOOD.lightened(0.1), 8), Vector3(0.08, 0.5, 0), Vector3(0, 0, -0.55))
			_add(root, Art.box(Vector3(0.12, 0.1, 0.06), colour), Vector3(-0.09, 0.24, 0), Vector3(0, 0, -0.55))
		"piece":
			var p := BuildPiece.new()
			p.piece_id = id
			p.process_mode = Node.PROCESS_MODE_DISABLED
			p.collision_layer = 0
			p.collision_mask = 0
			root.add_child(p)
		"pickup":
			var w := WoodLog.new()
			w.item_id = id
			if id != "plank":
				w.chunk_color = WoodLog.drop_color(id)
			w.process_mode = Node.PROCESS_MODE_DISABLED
			w.collision_layer = 0
			w.collision_mask = 0
			w.freeze = true
			root.add_child(w)
		"pickaxe":
			var head: Color = COPPER if id == "copper_pickaxe" else (GEM if id == "gem_pickaxe" else IRON)
			_stick(root, 1.1)
			for s in [-1.0, 1.0]:
				var arm := Art.cylinder(0.015, 0.09, 0.5, head, 6)
				arm.position = Vector3(0.22 * s, 0.5, 0)
				arm.rotation.z = -s * 1.85
				root.add_child(arm)
			_add(root, Art.box(Vector3(0.16, 0.16, 0.16), head.darkened(0.2)), Vector3(0, 0.53, 0))
		"axe":
			_stick(root, 1.1)
			_add(root, Art.box(Vector3(0.2, 0.2, 0.12), COPPER.darkened(0.2)), Vector3(0.02, 0.46, 0))
			var bit := Art.prism(Vector3(0.38, 0.26, 0.08), COPPER)
			bit.rotation.z = PI * 0.5
			_add(root, bit, Vector3(-0.2, 0.46, 0))
		"scythe":
			_stick(root, 1.2)
			for k in 6:
				var a := k * 0.22
				var seg := Art.box(Vector3(0.17, 0.09 - k * 0.012, 0.04), IRON.lightened(0.35))
				seg.rotation.z = -a
				_add(root, seg, Vector3(0.06 + k * 0.135, 0.58 - 0.5 * a * a * 0.2, 0))
		"pole":
			var rod := Art.cylinder(0.015, 0.04, 1.35, Art.WOOD.lightened(0.15), 8)
			rod.rotation.z = -0.5
			root.add_child(rod)
			var tip := Vector3(0.32, 0.6, 0)
			if id == "bug_net":
				_add(root, _ring(0.24, 0.025, Art.WOOD), tip)
				var net := Art.cylinder(0.22, 0.02, 0.36, Color(0.92, 0.96, 1.0), 8)
				net.material_override = _glass(Color(0.9, 0.95, 1.0, 0.4))
				_add(root, net, tip + Vector3(0, -0.2, 0))
			else:
				_add(root, Art.cylinder(0.004, 0.004, 0.8, Color.WHITE, 4), tip + Vector3(0, -0.4, 0))
				_add(root, Art.sphere(0.07, Color(0.92, 0.2, 0.18)), tip + Vector3(0, -0.8, 0))
				_add(root, _ring(0.09, 0.03, COPPER), Vector3(-0.18, -0.32, 0.05), Vector3(PI * 0.5, 0, 0))
		"lens":
			var rim: Color = IRON.lightened(0.2) if id == "stethoscope" else COPPER
			_add(root, _ring(0.3, 0.06, rim), Vector3(0, 0.12, 0), Vector3(PI * 0.5, 0, 0))
			var pane := Art.cylinder(0.28, 0.28, 0.03, GEM, 18)
			pane.material_override = _glass(Color(0.55, 0.85, 1.0, 0.55) if id != "prism_lens" else Color(0.9, 0.55, 1.0, 0.6))
			_add(root, pane, Vector3(0, 0.12, 0), Vector3(PI * 0.5, 0, 0))
			_add(root, Art.cylinder(0.05, 0.06, 0.4, Art.WOOD.darkened(0.2)), Vector3(0.22, -0.28, 0), Vector3(0, 0, 0.7))
		"bell":
			var gold := Color(0.98, 0.76, 0.26)
			_add(root, Art.cylinder(0.12, 0.3, 0.42, gold, 14), Vector3(0, 0, 0))
			_add(root, Art.sphere(0.12, gold), Vector3(0, 0.2, 0))
			_add(root, _ring(0.1, 0.025, IRON), Vector3(0, 0.36, 0), Vector3(PI * 0.5, 0, 0))
			_add(root, Art.sphere(0.07, IRON), Vector3(0, -0.26, 0))
		"wheel":
			var rim_c: Color = IRON.darkened(0.35) if id in ["offroad_wheels", "drift_tyres"] else Art.WOOD
			if id == "millstone_stone":
				rim_c = Color(0.66, 0.66, 0.68)
			if id in ["sawmill_blade", "gem_bit", "crusher_jaws"]:
				rim_c = IRON.lightened(0.25)
			var spin := Node3D.new()
			spin.rotation.y = 0.3
			root.add_child(spin)
			_add(spin, _ring(0.4, 0.1, rim_c), Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
			for k in 4:
				_add(spin, Art.box(Vector3(0.72, 0.06, 0.06), rim_c.lightened(0.15)), Vector3.ZERO, Vector3(0, 0, k * PI / 4.0))
			_add(spin, Art.cylinder(0.11, 0.11, 0.16, COPPER), Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
		"coil":
			var c: Color = IRON.lightened(0.15) if id == "tow_chain" else ROPE
			for k in 4:
				_add(root, _ring(0.34 - k * 0.012, 0.045, c.darkened(0.08 * (k % 2))), Vector3(0, -0.15 + k * 0.09, 0), Vector3(0, 0, 0.05 * (k % 3 - 1)))
			if id == "rope_swing":
				_add(root, Art.box(Vector3(0.55, 0.07, 0.2), Art.WOOD.lightened(0.2)), Vector3(0.05, 0.24, 0), Vector3(0, 0.4, 0.1))
			if id == "whisker_wobbler":
				_add(root, Art.sphere(0.14, Color(0.95, 0.25, 0.2)), Vector3(0, 0.3, 0))
				_add(root, Art.sphere(0.04, Color.WHITE), Vector3(0.08, 0.36, 0.1))
		"canopy":
			var cloth: Color = Color(0.9, 0.22, 0.2) if id == "umbrella" else Color(0.95, 0.85, 0.55)
			_stick(root, 1.0)
			if id == "umbrella":
				_add(root, Art.cylinder(0.02, 0.55, 0.28, cloth, 8), Vector3(0, 0.45, 0))
				_add(root, Art.sphere(0.045, Art.WOOD), Vector3(0, 0.62, 0))
			else:
				for k in 9:
					var patch: Color = [cloth, Color(0.85, 0.35, 0.3), Color(0.35, 0.6, 0.75)][(k * 2) % 3]
					_add(root, Art.box(Vector3(0.24, 0.24, 0.03), patch), Vector3(-0.25 + (k % 3) * 0.25, -0.1 + (k / 3) * 0.25, 0.05))
				_add(root, Art.box(Vector3(0.9, 0.05, 0.05), Art.WOOD), Vector3(0, 0.54, 0.04))
		"metal":
			_build_metal(root, id)
		"bicycle":
			var teal := Color(0.1, 0.52, 0.58)
			for x in [-0.34, 0.34]:
				_add(root, _ring(0.26, 0.05, IRON.darkened(0.4)), Vector3(x, -0.12, 0), Vector3(PI * 0.5, 0, 0))
				for k in 3:
					_add(root, Art.box(Vector3(0.46, 0.012, 0.012), IRON.lightened(0.5)), Vector3(x, -0.12, 0), Vector3(0, 0, k * PI / 3.0))
			_add(root, Art.box(Vector3(0.5, 0.05, 0.05), teal), Vector3(-0.02, 0.14, 0))
			_add(root, Art.box(Vector3(0.46, 0.05, 0.05), teal), Vector3(-0.17, 0.0, 0), Vector3(0, 0, -0.72))
			_add(root, Art.box(Vector3(0.44, 0.05, 0.05), teal), Vector3(0.12, 0.01, 0), Vector3(0, 0, 0.72))
			_add(root, Art.box(Vector3(0.05, 0.42, 0.05), teal), Vector3(0.29, 0.06, 0), Vector3(0, 0, 0.22))
			_add(root, Art.box(Vector3(0.18, 0.07, 0.1), Color(0.5, 0.27, 0.13)), Vector3(-0.25, 0.2, 0))
			_add(root, Art.box(Vector3(0.05, 0.05, 0.34), IRON.lightened(0.4)), Vector3(0.23, 0.29, 0))
		"bike_basket":
			var wicker := Color(0.8, 0.6, 0.3)
			for row in 5:
				var col := wicker if row % 2 == 0 else wicker.darkened(0.22)
				var w := 0.5 + row * 0.04
				for z in [-0.2, 0.2]:
					_add(root, Art.box(Vector3(w, 0.07, 0.04), col), Vector3(0, -0.2 + row * 0.08, z))
				for x in [-w * 0.5, w * 0.5]:
					_add(root, Art.box(Vector3(0.04, 0.07, 0.4), col), Vector3(x, -0.2 + row * 0.08, 0))
			_add(root, Art.box(Vector3(0.48, 0.04, 0.4), wicker.darkened(0.3)), Vector3(0, -0.24, 0))
		"bike_card":
			_add(root, Art.box(Vector3(0.46, 0.66, 0.02), Color(0.97, 0.96, 0.9)), Vector3.ZERO, Vector3(0, 0, 0.14))
			_add(root, Art.box(Vector3(0.18, 0.18, 0.03), Color(0.85, 0.15, 0.18)), Vector3.ZERO, Vector3(0, 0, 0.92))
		"bike_wings":
			for s in [-1.0, 1.0]:
				for k in 3:
					_add(root, Art.box(Vector3(0.5 - k * 0.09, 0.09, 0.03), Color(0.72, 0.55, 0.34).lightened(k * 0.08)), Vector3(s * (0.3 - k * 0.04), 0.1 - k * 0.1, 0), Vector3(0, 0, s * 0.22))
				_add(root, Art.cylinder(0.07, 0.07, 0.02, Color(0.86, 0.2, 0.16), 12), Vector3(s * 0.42, 0.21, 0.03), Vector3(PI * 0.5, 0, 0))
		_:
			var paper := Color(0.78, 0.6, 0.4)
			_add(root, Art.box(Vector3(0.62, 0.44, 0.5), paper), Vector3.ZERO)
			_add(root, Art.box(Vector3(0.64, 0.46, 0.07), ROPE.lightened(0.2)), Vector3.ZERO)
			_add(root, Art.box(Vector3(0.07, 0.46, 0.52), ROPE.lightened(0.2)), Vector3.ZERO)
			for s in [-1.0, 1.0]:
				_add(root, _ring(0.09, 0.022, Color(0.85, 0.25, 0.22)), Vector3(0.09 * s, 0.27, 0), Vector3(PI * 0.5, 0, 0.4 * s))
	return root


static func _build_metal(root: Node3D, id: String) -> void:
	match id:
		"rocket_plate":
			_add(root, Art.box(Vector3(0.7, 0.55, 0.08), IRON.lightened(0.35)), Vector3.ZERO, Vector3(0, 0, 0.08))
			for x in [-0.27, 0.27]:
				for y in [-0.2, 0.2]:
					_add(root, Art.sphere(0.04, COPPER), Vector3(x, y, 0.05))
		"miner_helmet":
			var dome := Art.sphere(0.34, Color(0.98, 0.76, 0.2), 8, 14)
			dome.scale.y = 0.72
			_add(root, dome, Vector3.ZERO)
			_add(root, Art.cylinder(0.42, 0.42, 0.05, Color(0.9, 0.66, 0.14), 16), Vector3(0, -0.12, 0))
			var lamp := Art.sphere(0.11, Color(1.0, 0.97, 0.7))
			lamp.material_override = Art.mat(Color(1.0, 0.97, 0.7), true)
			_add(root, lamp, Vector3(0, 0.06, 0.32))
		"repair_kit":
			_add(root, Art.box(Vector3(0.7, 0.34, 0.36), Color(0.88, 0.22, 0.18)), Vector3.ZERO)
			_add(root, Art.box(Vector3(0.72, 0.04, 0.38), IRON), Vector3(0, 0.1, 0))
			_add(root, _ring(0.14, 0.03, IRON), Vector3(0, 0.19, 0), Vector3(PI * 0.5, 0, 0))
		"rocket_booster":
			_add(root, Art.cylinder(0.22, 0.22, 0.6, Color(0.92, 0.93, 0.96), 14), Vector3.ZERO)
			_add(root, Art.cylinder(0.01, 0.22, 0.26, Color(0.9, 0.2, 0.18), 14), Vector3(0, 0.43, 0))
			_add(root, Art.cylinder(0.14, 0.2, 0.16, IRON, 12), Vector3(0, -0.38, 0))
		"bull_bar", "cart_rails":
			var c: Color = IRON.lightened(0.25) if id == "bull_bar" else Art.WOOD
			for x in [-0.38, 0.0, 0.38]:
				_add(root, Art.cylinder(0.045, 0.045, 0.5, c), Vector3(x, 0, 0))
			for y in [-0.16, 0.18]:
				_add(root, Art.cylinder(0.05, 0.05, 0.9, c), Vector3(0, y, 0), Vector3(0, 0, PI * 0.5))
		"star_lamps":
			for x in [-0.3, 0.3]:
				_add(root, Art.cylinder(0.2, 0.26, 0.2, IRON.lightened(0.2), 14), Vector3(x, 0, 0), Vector3(PI * 0.5, 0, 0))
				var lens := Art.sphere(0.17, Color(0.8, 0.92, 1.0))
				lens.material_override = Art.mat(Color(0.8, 0.92, 1.0), true)
				_add(root, lens, Vector3(x, 0, 0.14))
		"spring_hitch":
			_add(root, Art.box(Vector3(0.14, 0.12, 0.8), IRON.darkened(0.3)), Vector3(0, -0.05, -0.1))
			for k in 5:
				_add(root, _ring(0.13, 0.03, Color(0.86, 0.3, 0.16)), Vector3(0, 0.0, 0.05 + k * 0.07), Vector3(PI * 0.5 + 0.12 * (1 if k % 2 == 0 else -1), 0, 0))
			_add(root, Art.cylinder(0.09, 0.09, 0.14, IRON.lightened(0.2), 12), Vector3(0, 0.1, 0.42))
		"cart_spring":
			for k in 6:
				_add(root, _ring(0.22, 0.035, IRON.lightened(0.3)), Vector3(0, -0.26 + k * 0.1, 0), Vector3(0, 0, 0.08 * (1 if k % 2 == 0 else -1)))
		"boot_meter":
			_add(root, Art.cylinder(0.34, 0.34, 0.1, COPPER, 18), Vector3(0, 0.05, 0), Vector3(PI * 0.5, 0, 0))
			_add(root, Art.cylinder(0.28, 0.28, 0.11, Color(0.97, 0.95, 0.88), 18), Vector3(0, 0.05, 0), Vector3(PI * 0.5, 0, 0))
			_add(root, Art.box(Vector3(0.035, 0.24, 0.02), Color(0.9, 0.2, 0.18)), Vector3(0.07, 0.12, 0.07), Vector3(0, 0, -0.6))
		_:
			_add(root, Art.box(Vector3(0.56, 0.34, 0.4), IRON), Vector3.ZERO)
			for k in 3:
				_add(root, Art.cylinder(0.075, 0.075, 0.22, COPPER, 10), Vector3(-0.18 + k * 0.18, 0.26, 0))
			_add(root, _ring(0.14, 0.04, IRON.lightened(0.3)), Vector3(0, 0, 0.22), Vector3(PI * 0.5, 0, 0))


static func _stick(root: Node3D, length: float) -> void:
	_add(root, Art.cylinder(0.038, 0.046, length, Art.WOOD, 8), Vector3.ZERO)


static func _add(parent: Node3D, n: Node3D, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	n.position = pos
	n.rotation = rot
	parent.add_child(n)


static func _ring(radius: float, thick: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	t.rings = 20
	t.ring_segments = 8
	mi.mesh = t
	mi.material_override = Art.mat(color)
	return mi


static func _glass(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Every mesh under `root`, so the preview can fit the camera or swap in the hologram.
static func meshes(root: Node) -> Array:
	var out: Array = []
	for c in root.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out.append_array(meshes(c))
	return out


## Bounding box of a model in `root`'s space (it need not be inside the tree).
static func bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in meshes(root):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.top_level or not m.visible:
			continue
		var xf := m.transform
		var up: Node = m.get_parent()
		while up != null and up != root:
			if up is Node3D:
				xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var b := xf * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
