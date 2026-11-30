class_name BoulderYard
extends Node3D
## The Rockfall: where boulders tumble loose. Owns every loose boulder (so they are saved), rolls
## a fresh one down most mornings, and keeps the furrows they leave.

const SPOT := Vector3(1.0, 0.0, -31.0)
const START := [["copper", Vector3(2.2, 0, -31.0)], ["stone", Vector3(-0.2, 0, -32.6)], ["stone", Vector3(-0.6, 0, -29.4)]]
const FRESH_UP_TO := 3     ## mornings top the pile up to this many
const HARD_CAP := 6        ## mining finds stop here
const HEART_CHANCE := 0.3  ## a clean break on a surface rock can free its heart

var game: GameState
var tracks: SkidMarks


static func morning_adds(count: int) -> int:
	return 1 if count < FRESH_UP_TO else 0


static func kind_on_day(day: int, count: int) -> String:
	return Boulder.kind_for(float(posmod(hash("boulder:%d:%d" % [day, count]), 1000)) / 1000.0)


func _ready() -> void:
	name = "BoulderYard"
	add_to_group("saveable")
	add_to_group("daily")
	add_to_group("boulder_yard")
	tracks = SkidMarks.new()
	add_child(tracks)
	_build_scree()
	for row in START:
		add_boulder(row[0], row[1])


func boulders() -> Array:
	return get_children().filter(func(n): return n is Boulder and not n.is_queued_for_deletion())


func loose() -> Array:
	return boulders().filter(func(b): return not b.captured)


## Drops a boulder at `at` (world x/z; y is how far above the ground it starts).
func add_boulder(k: String, at: Vector3) -> Boulder:
	if boulders().size() >= HARD_CAP:
		return null
	var b := Boulder.new()
	b.kind = k if Boulder.KINDS.has(k) else "stone"
	b.game = game
	b.home = SPOT + Vector3(0, Boulder.RADIUS + 0.4, 0)
	b.position = Vector3(at.x, Terrain.height_at(at.x, at.z) + Boulder.RADIUS + maxf(at.y, 0.02), at.z)
	add_child(b)
	return b


func on_new_day(g: GameState) -> void:
	if morning_adds(loose().size()) <= 0:
		return
	var n := loose().size()
	var b := add_boulder(kind_on_day(g.day, n), SPOT + Vector3(-1.4 + 1.4 * n, 2.5, (n % 2) * 1.2 - 0.6))
	if b != null and b.is_inside_tree():
		FX.burst(self, b.global_position, Color(0.72, 0.68, 0.6), 20, 0.24, 2.5, -2.0, "sphere", 90.0)


func to_dict() -> Dictionary:
	var rows := []
	for b in boulders():
		var p: Vector3 = b.position
		if b.captured:   # saved mid-meal: it goes back to the funnel mouth, not inside the jaws
			p = RockCrusher.SPOT + RockCrusher.MOUTH + Vector3(-0.1, 0.02, 0)
		rows.append([b.kind, snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])
	return {"boulders": rows}


func from_dict(d: Dictionary) -> void:
	if not d.has("boulders"):
		return
	for b in boulders():
		remove_child(b)
		b.queue_free()
	for row in d["boulders"]:
		var b := add_boulder(str(row[0]), Vector3(float(row[1]), 0.02, float(row[3])))
		if b != null:
			b.position.y = maxf(float(row[2]), b.position.y - 0.02)


## A bank of broken rock behind the loose boulders, so you can see where they come from.
func _build_scree() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var st := SurfaceTool.new()
	for i in 46:
		var big := i < 9
		var r := rng.randf_range(0.5, 1.15) if big else rng.randf_range(0.08, 0.28)
		var at := Vector3(rng.randf_range(-4.2, 3.2), r * 0.35, rng.randf_range(-4.6, -3.0))
		if not big:
			at.z = rng.randf_range(-4.2, 2.0)
			at.x = rng.randf_range(-3.8, 2.8)
			if i % 2 == 0:
				at.z = rng.randf_range(-3.6, -2.4)
			else:
				at.y = 0.02
				r *= 0.5
		st.append_from(RockMesh.lump_mesh(Vector3(r, r * 0.75, r), at + SPOT, 900 + i, 1 if big else 0, RockMesh.UV_SKIN), 0, Transform3D.IDENTITY)
		if big:
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := SphereShape3D.new()
			sh.radius = r * 0.85
			cs.shape = sh
			body.add_child(cs)
			body.position = at + SPOT
			add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = MineRock.rock_material("", false, true)
	mi.material_override.set_shader_parameter("spot_on", 0.0)
	add_child(mi)
	var sign := Art.label("THE ROCKFALL\nroll 'em to the Rock Muncher", 46, Color(0.96, 0.92, 0.8))
	sign.position = SPOT + Vector3(0, 2.3, -3.2)
	add_child(sign)
