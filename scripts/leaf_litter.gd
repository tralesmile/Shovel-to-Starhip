class_name LeafLitter
extends MultiMeshInstance3D
## Where a felled crown hits the ground it leaves a carpet of leaves behind: a long oval along the
## fall line, thickest where the canopy landed. Walk or sprint through it and the leaves scuff
## aside and flip (shader), with a dry rustle; it browns and thins out over a minute and a half.
## One draw call per felled tree.

const SHADER := preload("res://scripts/shaders/leaf_litter.gdshader")
const LIFE := 90.0
const MAX_PATCHES := 6

var _age := 0.0
var _mat: ShaderMaterial
var _rustle_t := 0.0
var _last_feet := Vector3.ZERO
var _kick := 0.0


## Pure (tested): how many leaves a tree of this size sheds as litter (more for big crowns).
static func leaf_count(size: float) -> int:
	return clampi(int(40.0 + size * 22.0), 40, 160)


## Pure (tested): a spot for leaf `i` of `n` in the patch, in the patch's own frame (z = along the
## fall line). Rolls are 0..1. Leaves bunch toward the far end where the crown landed.
static func scatter(along: float, size: float, roll_a: float, roll_b: float, roll_c: float) -> Vector3:
	var length := 1.0 + size * 1.1
	var width := 0.8 + size * 0.3
	var z := lerpf(length * 0.25, length, sqrt(clampf(along, 0.0, 1.0)))   # crown end is denser
	var spread := width * (0.4 + 0.6 * z / length)                         # fans out toward the crown
	var a := roll_a * TAU
	var r := sqrt(clampf(roll_b, 0.0, 1.0))
	return Vector3(cos(a) * r * spread, 0.02 + roll_c * 0.03, z + sin(a) * r * spread * 0.6)


## Pure (tested): how hard the feet are kicking the leaves (0 standing still, 1 at a sprint).
static func kick_strength(speed: float) -> float:
	return clampf((speed - 0.4) / 6.0, 0.0, 1.0)


## Pure (tested): seconds between rustles while wading through (quicker when faster).
static func rustle_gap(speed: float) -> float:
	return clampf(0.75 - speed * 0.07, 0.22, 0.75)


static func spawn(parent: Node, stump: Vector3, dir: Vector3, size: float) -> LeafLitter:
	if parent == null or not parent.is_inside_tree():
		return null
	var host := parent.get_tree().current_scene if parent.get_tree().current_scene != null else parent
	var old := host.get_tree().get_nodes_in_group("leaf_litter")
	if old.size() >= MAX_PATCHES:   # keep the draw budget small: the oldest patch goes
		(old[0] as Node).queue_free()
	var s := LeafLitter.new()
	s.add_to_group("leaf_litter")
	var n := leaf_count(size)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.3)
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		var at := scatter(float(i) / float(n), size, randf(), randf(), randf())
		var b := Basis(Vector3.UP, randf() * TAU).rotated(Vector3.RIGHT, randf_range(-0.15, 0.15))
		mm.set_instance_transform(i, Transform3D(b, at))
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), 0.0))
	s.multimesh = mm
	s._mat = ShaderMaterial.new()
	s._mat.shader = SHADER
	s._mat.set_shader_parameter("life", LIFE)
	s.material_override = s._mat
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := 3.0 + size * 2.0
	s.custom_aabb = AABB(Vector3(-reach, -0.5, -1.0), Vector3(reach * 2.0, 1.5, reach + 2.0))
	host.add_child(s)
	s.top_level = true
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		flat = Vector3.FORWARD
	s.global_transform = Transform3D(Basis.looking_at(-flat.normalized(), Vector3.UP), stump)
	return s


func _process(delta: float) -> void:
	_age += delta
	_mat.set_shader_parameter("age", _age)
	if _age >= LIFE:
		queue_free()
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return
	var feet := pl.global_position
	var speed := (feet - _last_feet).length() / maxf(delta, 0.001)
	_last_feet = feet
	if speed > 30.0:   # teleport / first frame
		speed = 0.0
	var local := to_local(feet)
	var inside := absf(local.x) < 3.0 + 2.0 and local.z > -0.5 and local.z < 10.0 and absf(local.y) < 1.2
	var k := kick_strength(speed) if inside else 0.0
	_mat.set_shader_parameter("kick_pos", feet)
	_kick = lerpf(_kick, k, 1.0 - exp(-10.0 * delta))
	_mat.set_shader_parameter("kick", _kick)
	if k > 0.0 and _near_leaf(local):
		_rustle_t -= delta
		if _rustle_t <= 0.0:
			_rustle_t = rustle_gap(speed)
			Sfx.play_on(self, "rustle", randf_range(1.2, 1.6))
			if k > 0.5:
				FX.burst(self, feet + Vector3(0, 0.15, 0), Color(0.55, 0.6, 0.28), 4, 0.08, 1.6, -5.0, "box", 120.0)


## Cheap check: is the farmer standing among leaves (inside the patch's oval)?
func _near_leaf(local: Vector3) -> bool:
	var n := multimesh.instance_count
	var step := maxi(1, n / 24)
	for i in range(0, n, step):
		var p := multimesh.get_instance_transform(i).origin
		if Vector2(p.x - local.x, p.z - local.z).length() < 0.7:
			return true
	return false
