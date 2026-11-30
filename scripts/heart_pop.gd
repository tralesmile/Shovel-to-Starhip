class_name HeartPop
extends MeshInstance3D
## A heart that springs out of someone, wobbles upward and fades (or a broken grey one that sinks).

const LIFE := 1.5

var velocity := Vector3.ZERO
var broken := false
var _age := 0.0
var _size := 0.4
var _mat: ShaderMaterial
var _phase := 0.0
static var _shader: Shader


static func burst(parent: Node, at: Vector3, count: int, is_broken: bool = false) -> Array:
	var out: Array = []
	if parent == null:
		return out
	for i in count:
		var h := HeartPop.new()
		h.broken = is_broken
		var a := TAU * float(i) / float(maxi(1, count))
		var spread := 0.0 if count == 1 else 0.85
		h.velocity = Vector3(cos(a) * spread, 1.0 + 0.5 * float(i % 3), sin(a) * spread * 0.5)
		h._size = 0.34 + 0.08 * float(i % 3)
		h._phase = a
		parent.add_child(h)
		h.global_position = at
		out.append(h)
	return out


func _ready() -> void:
	if _shader == null:
		_shader = load("res://scripts/shaders/heart.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("broken", 1.0 if broken else 0.0)
	_mat.set_shader_parameter("beat", 0.0 if broken else 1.0)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * 0.01


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	velocity.x = lerpf(velocity.x, 0.0, delta * 2.5)
	velocity.z = lerpf(velocity.z, 0.0, delta * 2.5)
	velocity.y = lerpf(velocity.y, -0.7 if broken else 0.45, delta * 2.2)
	position += (velocity + Vector3(sin(_age * 6.0 + _phase) * 0.18, 0, 0)) * delta
	scale = Vector3.ONE * maxf(0.01, _size * TalkBox.spring(_age * 3.5))
	# Shrinks away at the end (cut-out hearts cannot cross-fade).
	var left := (LIFE - _age) / 0.35
	if left < 1.0:
		scale *= clampf(left, 0.05, 1.0)
