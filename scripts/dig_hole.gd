class_name DigHole
extends Node3D
## One hole in the ground: the fake-depth disc, a ragged rim of turned soil and a spoil heap that
## grows with every strike. Cosmetic only; holes fill themselves in overnight.

const RADIUS := 0.62
const SOIL := Color(0.33, 0.22, 0.13)
const SHADER := preload("res://scripts/shaders/dig_hole.gdshader")

var strikes := 0
var heap_dir := Vector3(1, 0, 0)   ## which side the spoil is thrown (set before adding)
var _mat: ShaderMaterial
var _heap: Node3D
var _rim: Node3D


## Pure (tested): hole depth in metres after `n` strikes.
static func depth_for(n: int) -> float:
	return clampf(0.14 + 0.22 * float(n), 0.14, 0.8)


static func radius_for(n: int) -> float:
	return RADIUS * clampf(0.7 + 0.15 * float(n), 0.7, 1.15)


func _ready() -> void:
	add_to_group("dig_hole")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2(global_position.x, global_position.z))
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * RADIUS * 2.8
	disc.mesh = pm
	disc.position.y = 0.016
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("seed", rng.randf() * 40.0)
	disc.material_override = _mat
	add_child(disc)
	_rim = Node3D.new()
	add_child(_rim)
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf_range(-0.15, 0.15)
		var lump := Art.sphere(rng.randf_range(0.07, 0.13), SOIL.lightened(rng.randf_range(-0.08, 0.14)), 3, 5)
		lump.position = Vector3(cos(a), 0, sin(a)) * RADIUS * 1.04
		lump.position.y = 0.015
		lump.scale.y = 0.45
		lump.rotation.y = rng.randf() * TAU
		_rim.add_child(lump)
	_heap = Node3D.new()
	_heap.position = heap_dir.normalized() * (RADIUS + 0.42)
	add_child(_heap)
	for i in 7:
		var r := rng.randf_range(0.08, 0.17) if i > 0 else 0.3
		var lump := Art.sphere(r, SOIL.lightened(rng.randf_range(-0.05, 0.1)), 3, 6)
		lump.position = Vector3(rng.randf_range(-0.25, 0.25), r * 0.25, rng.randf_range(-0.25, 0.25)) if i > 0 else Vector3(0, 0.07, 0)
		lump.scale.y = 0.6 if i > 0 else 0.45
		lump.rotation.y = rng.randf() * TAU
		_heap.add_child(lump)
	_apply()


## One more bite out of the ground.
func deepen() -> void:
	strikes += 1
	_apply()
	if _heap != null and is_inside_tree():
		var want := _heap.scale
		_heap.scale = want * Vector3(1.25, 0.65, 1.25)
		create_tween().tween_property(_heap, "scale", want, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _apply() -> void:
	if _mat == null:
		return
	var r := radius_for(strikes)
	_mat.set_shader_parameter("radius", r)
	_mat.set_shader_parameter("deep", depth_for(strikes))
	_rim.scale = Vector3(r / RADIUS, 1.0, r / RADIUS)
	_heap.scale = Vector3.ONE * clampf(0.35 + 0.28 * strikes, 0.35, 1.25)
