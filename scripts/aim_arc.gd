class_name AimArc
extends Node3D
## The dotted flight preview while the bow is drawn: dots march along the true arc and a
## ring shader marks where it will stick. Turns gold when a creature is in the way.

const RING := preload("res://scripts/shaders/aim_ring.gdshader")
const DOTS := 26

var _mm: MultiMesh
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _dot_mat: StandardMaterial3D
var _flow := 0.0
var on_target := false


func _init() -> void:
	top_level = true
	var dot := SphereMesh.new()
	dot.radius = 0.045
	dot.height = 0.09
	dot.radial_segments = 8
	dot.rings = 4
	_dot_mat = StandardMaterial3D.new()
	_dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dot_mat.albedo_color = Color(1, 1, 1, 0.85)
	dot.material = _dot_mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = dot
	_mm.instance_count = DOTS
	_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_ring = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.1, 1.1)
	_ring.mesh = pm
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = RING
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## Walk the arc through the physics world: [points, end_position, end_normal, creature_hit].
func trace(start: Vector3, v: Vector3, exclude: Array[RID]) -> Array:
	var pts := PackedVector3Array([start])
	var pos := start
	var space := get_world_3d().direct_space_state
	for i in 75:
		var r := PlungerArrow.step_arc(pos, v, 1.0 / 30.0)
		var nxt: Vector3 = r[0]
		v = r[1]
		for n in get_tree().get_nodes_in_group("boar"):
			var boar := n as Boar
			var mid := (pos + nxt) * 0.5
			if boar.can_be_hit() and (boar.hit_by(nxt) or boar.hit_by(mid)):
				pts.append(mid)
				return [pts, mid, Vector3.UP, true]
		for n in get_tree().get_nodes_in_group("huntable"):
			var c := n as Critter
			if c != null and c.visible and (Pebble.hits_target(nxt, c.global_position, 0.6) or Pebble.hits_target((pos + nxt) * 0.5, c.global_position, 0.6)):
				pts.append(nxt)
				return [pts, nxt, Vector3.UP, true]
		var q := PhysicsRayQueryParameters3D.create(pos, nxt)
		q.exclude = exclude
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			pts.append(hit["position"])
			return [pts, hit["position"], hit["normal"], false]
		pos = nxt
		pts.append(pos)
		if pos.y < -4.0:
			break
	return [pts, pos, Vector3.UP, false]


## Pure (tested): evenly spaced samples along a polyline, starting `offset` metres in.
static func resample(pts: PackedVector3Array, spacing: float, offset: float, limit: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var next := offset
	var travelled := 0.0
	for i in range(1, pts.size()):
		var seg := pts[i - 1].distance_to(pts[i])
		while seg > 0.0001 and next <= travelled + seg and out.size() < limit:
			out.append(pts[i - 1].lerp(pts[i], (next - travelled) / seg))
			next += spacing
		travelled += seg
	return out


func show_arc(start: Vector3, v: Vector3, power: float, exclude: Array[RID], delta: float) -> void:
	visible = true
	var t := trace(start, v, exclude)
	on_target = t[3]
	_flow = fposmod(_flow + delta * 1.6, 0.55)
	var dots := resample(t[0], 0.55, 0.7 + _flow, DOTS)
	_mm.visible_instance_count = dots.size()
	for i in dots.size():
		var s := lerpf(1.0, 0.55, float(i) / DOTS) * (0.6 + 0.4 * power)
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), dots[i]))
	var tint := Color(1.0, 0.82, 0.1) if on_target else Color(1, 1, 1).lerp(Color(0.75, 1.0, 0.6), 1.0 if power >= 0.99 else 0.0)
	_dot_mat.albedo_color = Color(tint, 0.85)
	_ring_mat.set_shader_parameter("tint", Color(tint, 0.95))
	var nrm: Vector3 = t[2]
	var up := nrm.normalized()
	var side := Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK
	var z := side.cross(up).normalized()
	_ring.global_transform = Transform3D(Basis(up.cross(z).normalized(), up, z), (t[1] as Vector3) + up * 0.05)
	_ring.scale = Vector3.ONE * (1.35 if on_target else 1.0)


func hide_arc() -> void:
	visible = false
