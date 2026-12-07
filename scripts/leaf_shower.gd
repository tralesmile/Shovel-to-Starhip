class_name LeafShower
extends MultiMeshInstance3D
## A canopy letting go of its leaves: one draw call, all the motion lives in the shader.

const SHADER := preload("res://scripts/shaders/leaf_fall.gdshader")
const LIFE := 5.0

var _age := 0.0
var _mat: ShaderMaterial


static func spawn(parent: Node, centre: Vector3, count: int, ground_y: float, radius: float = 1.1) -> LeafShower:
	if parent == null or not parent.is_inside_tree():
		return null
	var s := LeafShower.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.17, 0.25)
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		var a := randf() * TAU
		var r := radius * randf_range(0.8, 1.35)
		var at := Vector3(cos(a) * r, randf_range(-0.5, 0.6), sin(a) * r)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), maxf(0.0, centre.y + at.y - ground_y)))
	s.multimesh = mm
	s._mat = ShaderMaterial.new()
	s._mat.shader = SHADER
	s._mat.set_shader_parameter("life", LIFE)
	s.material_override = s._mat
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.custom_aabb = AABB(Vector3(-5, -8, -5), Vector3(10, 10, 10))
	parent.add_child(s)
	s.top_level = true
	s.global_position = centre
	return s


func _process(delta: float) -> void:
	_age += delta
	_mat.set_shader_parameter("age", _age)
	if _age >= LIFE:
		queue_free()
