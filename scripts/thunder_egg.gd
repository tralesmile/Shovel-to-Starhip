class_name ThunderEgg
extends RefCounted
## Thunder Eggs: knobbly round stones that tumble out of broken rocks. Cracked under Gran's
## Thunder Hammer they open into one of six specimens (Stardew-style geodes). Data + models.

const ID := "thunder_egg"
const FACE_SHADER := preload("res://scripts/shaders/agate_face.gdshader")
## In collection (shelf) order. "w" = pick weight.
const ORDER := ["plum_quartz", "sky_agate", "honey_calcite", "ember_heart", "fossil_sock", "moon_tear"]
const SPECIMENS := {
	"plum_quartz": {"color": Color(0.66, 0.36, 0.92), "w": 28, "line": "Plum Quartz. Smells of nothing, looks of jam."},
	"sky_agate": {"color": Color(0.3, 0.68, 0.98), "w": 28, "line": "Sky Agate. Somebody folded a whole afternoon into it."},
	"honey_calcite": {"color": Color(1.0, 0.7, 0.16), "w": 22, "line": "Honey Calcite. Not edible. You checked."},
	"ember_heart": {"color": Color(1.0, 0.3, 0.14), "w": 11, "line": "An Ember Heart! Still warm. How is it still warm?"},
	"fossil_sock": {"color": Color(0.8, 0.68, 0.5), "w": 8, "line": "A Fossilised Sock. Gran: 'That's where it went.'"},
	"moon_tear": {"color": Color(0.82, 0.93, 1.0), "w": 3, "line": "A MOON TEAR. Gran goes very quiet, then looks up."},
}


## Pure (tested): which specimen a roll in 0..1 gives.
static func pick(roll: float) -> String:
	var total := 0
	for id in ORDER:
		total += int(SPECIMENS[id]["w"])
	var left := clampf(roll, 0.0, 0.9999) * total
	for id in ORDER:
		left -= int(SPECIMENS[id]["w"])
		if left < 0.0:
			return id
	return ORDER[0]


## Pure (tested): chance a broken rock coughs up an egg. A clean (sweet-spot) break helps a lot.
static func drop_chance(rock_kind: String, clean: bool) -> float:
	if rock_kind == "cheese":
		return 0.0
	var c := 0.45 if rock_kind == "geode" else 0.24
	return minf(0.75, c + (0.3 if clean else 0.0))


static func size_word(size: float) -> String:
	if size < 0.25:
		return "a little egg"
	if size < 0.55:
		return "a middling egg"
	if size < 0.8:
		return "a big egg"
	return "a WHOPPER"


## The lumpy whole egg (for the ground and the hammer block).
static func whole_model(radius: float, seed_value: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = RockMesh.lump_mesh(Vector3(radius, radius * 0.9, radius), Vector3.ZERO, seed_value, 2, RockMesh.UV_SKIN)
	var m := MineRock.rock_material("", false, false)
	m.set_shader_parameter("albedo_color", Color(0.47, 0.38, 0.31))
	mi.material_override = m
	return mi


## One sawn half: domed rind below, banded face on top (+Y), crystals in the pocket.
static func half_model(radius: float, id: String, seed_value: int) -> Node3D:
	var root := Node3D.new()
	var col: Color = SPECIMENS.get(id, SPECIMENS["plum_quartz"])["color"]
	var seg := 18
	var rind := SurfaceTool.new()
	rind.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 4
	for r in rings:
		for s in seg:
			var q := []
			for c in [[r, s], [r + 1, s], [r + 1, s + 1], [r, s + 1]]:
				var el: float = float(c[0]) / rings * PI * 0.5
				var az: float = float(c[1] % seg) / seg * TAU
				var lump := 1.0 + 0.1 * sin(az * 3.0 + seed_value) * sin(el * 4.0)
				q.append(Vector3(cos(az) * cos(el), -sin(el) * 0.85, sin(az) * cos(el)) * radius * lump)
			for i in [0, 2, 1, 0, 3, 2]:
				var v: Vector3 = q[i]
				rind.set_normal(v.normalized())
				rind.add_vertex(v)
	for s in seg:
		var pts := [Vector3.ZERO]
		var uvs := [Vector2.ZERO]
		for k in [s, s + 1]:
			var az: float = float(k % seg) / seg * TAU
			pts.append(Vector3(cos(az), 0.0, sin(az)) * radius)
			uvs.append(Vector2(cos(az), sin(az)))
		for i in [0, 1, 2]:
			face.set_normal(Vector3.UP)
			face.set_uv(uvs[i])
			face.add_vertex(pts[i])
	var rm := MeshInstance3D.new()
	rm.mesh = rind.commit()
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.42, 0.33, 0.27)
	stone.roughness = 1.0
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.material_override = stone
	root.add_child(rm)
	var fm := MeshInstance3D.new()
	fm.mesh = face.commit()
	var sm := ShaderMaterial.new()
	sm.shader = FACE_SHADER
	sm.set_shader_parameter("tint", col)
	sm.set_shader_parameter("seed", float(seed_value % 17))
	fm.material_override = sm
	root.add_child(fm)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tips := MineCave.crystal_cluster(col, 5, radius * 0.42, rng)
	tips.position.y = -radius * 0.04
	root.add_child(tips)
	return root


## What a specimen looks like lying about or on Gran's shelf.
static func specimen_model(id: String, size: float) -> Node3D:
	var root := Node3D.new()
	var col: Color = SPECIMENS.get(id, SPECIMENS["plum_quartz"])["color"]
	if id == "fossil_sock":
		var leg := Art.box(Vector3(0.42, 0.85, 0.36) * size, col)
		leg.position.y = size * 0.15
		root.add_child(leg)
		var foot := Art.box(Vector3(0.44, 0.36, 0.78) * size, col.darkened(0.08))
		foot.position = Vector3(0, -0.2, 0.28) * size
		root.add_child(foot)
		for k in 2:
			var stripe := Art.box(Vector3(0.45, 0.1, 0.39) * size, col.darkened(0.4))
			stripe.position.y = size * (0.34 + 0.17 * k)
			root.add_child(stripe)
		return root
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(id))
	var count := 1 if id == "moon_tear" else (3 if id == "ember_heart" else 4)
	var cluster := MineCave.crystal_cluster(col, count, size * (1.25 if id == "moon_tear" else 1.0), rng)
	cluster.position.y = -size * 0.35
	root.add_child(cluster)
	return root
