class_name FeatherDrift
extends Node3D
## A puff of real-looking feathers that pop out, then see-saw gently down to the ground and
## fade. Each is a flat card whose shader draws the quill and barbs.

const SHADER := preload("res://scripts/shaders/feather.gdshader")
const LIFE := 3.6
const MAX_PUFFS := 10

var age := 0.0
var _bits: Array = []        ## [node, velocity, phase, resting]
var _mat: ShaderMaterial
var floor_y := 0.0


static func puff(host: Node, at: Vector3, tint: Color, count: int = 8, length: float = 0.17) -> FeatherDrift:
	if host == null or not host.is_inside_tree() or host.get_tree().get_nodes_in_group("feathers").size() >= MAX_PUFFS:
		return null
	var f := FeatherDrift.new()
	host.add_child(f)
	f.global_position = at
	f.build(tint, count, length)
	return f


## Pure (tested): a feather's fall: it loses its pop quickly, sways, and never drops fast.
static func fall_step(v: Vector3, phase: float, t: float, delta: float) -> Vector3:
	var keep := maxf(0.0, 1.0 - 3.2 * delta)
	var sway := cos(t * 3.4 + phase) * 1.5 * delta
	return Vector3(v.x * keep + sway * cos(phase), maxf(v.y - 5.0 * delta, -0.32 - 0.12 * sin(t * 6.8 + phase * 2.0)),
		v.z * keep + sway * sin(phase))


func build(tint: Color, count: int, length: float) -> void:
	add_to_group("feathers")
	floor_y = Critter.ground_y(global_position.x, global_position.z) + 0.03 if global_position.x < 300.0 else global_position.y - 1.0
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("tint", tint)
	var quad := QuadMesh.new()
	quad.size = Vector2(length * 0.42, length)
	quad.orientation = PlaneMesh.FACE_Y
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var a := TAU * (i + randf()) / count
		_bits.append([mi, Vector3(cos(a) * randf_range(0.6, 1.9), randf_range(0.8, 2.4), sin(a) * randf_range(0.6, 1.9)), randf() * TAU, false])


func _process(delta: float) -> void:
	age += delta
	if _mat == null:
		return
	_mat.set_shader_parameter("fade", clampf((LIFE - age) / 0.8, 0.0, 1.0))
	for b in _bits:
		if b[3]:
			continue
		var mi: MeshInstance3D = b[0]
		var ph: float = b[2]
		b[1] = fall_step(b[1], ph, age, delta)
		mi.position += (b[1] as Vector3) * delta
		mi.rotation = Vector3(sin(age * 3.4 + ph) * 0.9, ph + age * 1.3, cos(age * 2.7 + ph) * 0.7)
		if global_position.y + mi.position.y <= floor_y:
			mi.position.y = floor_y - global_position.y
			mi.rotation = Vector3(0, mi.rotation.y, 0)
			b[3] = true
	if age >= LIFE:
		queue_free()
