class_name BoarTracks
extends Node3D
## The trail to Sir Snortsalot: cloven prints from near the farm out to today's wallow,
## fresher (darker) the closer you get to him, and the mud patch he roots around in.

const PRINT := preload("res://scripts/shaders/hoofprint.gdshader")
const MUD := preload("res://scripts/shaders/mud.gdshader")
const SPACING := 0.95
const TRAIL_FROM := 0.42      ## the trail starts this far along the line from the farm to the lair

var points := PackedVector3Array()
var _mm: MultiMesh
var _wallow: MeshInstance3D


## Pure (tested): print positions (alternating left and right) from near home to `lair`.
static func trail(lair: Vector2, seed_value: int) -> PackedVector2Array:
	var from := lair * TRAIL_FROM
	var d := lair - from
	var length := d.length()
	var dir := d / maxf(length, 0.001)
	var side := Vector2(-dir.y, dir.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bend := rng.randf_range(2.0, 3.6) * (1.0 if rng.randf() < 0.5 else -1.0)
	var out := PackedVector2Array()
	var n := int(maxf(0.0, length - 2.2) / SPACING)
	for i in n:
		var t := float(i) * SPACING / length
		var wander := sin(t * PI) * bend + sin(t * 17.0) * 0.18
		var foot := 0.2 if i % 2 == 0 else -0.2
		out.append(from + dir * (t * length) + side * (wander + foot))
	return out


func _ready() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.46, 0.52)
	var mat := ShaderMaterial.new()
	mat.shader = PRINT
	quad.material = mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = quad
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_wallow = MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(5.2, 4.4)
	_wallow.mesh = disc
	var mm := ShaderMaterial.new()
	mm.shader = MUD
	_wallow.material_override = mm
	_wallow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wallow)


func lay(lair: Vector2, seed_value: int) -> void:
	var flat := trail(lair, seed_value)
	points.clear()
	_mm.instance_count = flat.size()
	for i in flat.size():
		var a := flat[i]
		var ahead: Vector2 = flat[mini(i + 2, flat.size() - 1)] - flat[maxi(i - 2, 0)]
		var yaw := atan2(-ahead.x, -ahead.y)
		var pos := Vector3(a.x, Critter.ground_y(a.x, a.y) + 0.035, a.y)
		points.append(pos)
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), pos))
		_mm.set_instance_custom_data(i, Color(float(i) / maxf(1.0, flat.size() - 1.0), 0, 0, 0))
	_wallow.position = Vector3(lair.x, Critter.ground_y(lair.x, lair.y) + 0.05, lair.y)
	_wallow.rotation.y = fposmod(float(seed_value) * 2.4, TAU)


## Is `who` standing beside the trail?
func near_trail(who: Vector3, reach: float = 1.3) -> bool:
	for p in points:
		if absf(p.x - who.x) < reach and absf(p.z - who.z) < reach:
			return true
	return false
