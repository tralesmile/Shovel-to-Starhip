class_name RugModel
extends RefCounted
## Code-built Hearth Rug: a woven oval on a thin pad, with tassels at both ends. Walkable (no collision).

const SHADER := preload("res://scripts/shaders/rug.gdshader")
const SIZE := Vector2(1.7, 1.2)


static func build(parent: Node3D, warmth: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = SIZE
	mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("warmth", warmth)
	mi.material_override = mat
	mi.position.y = BuildKit.FLOOR_TOP + 0.025
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "RugTop"
	parent.add_child(mi)
	# Tassels along the two short ends.
	for sx in [-1.0, 1.0]:
		for k in 7:
			var z := lerpf(-0.3, 0.3, float(k) / 6.0)
			var t := Art.box(Vector3(0.1, 0.012, 0.025), Color(0.95, 0.9, 0.78))
			t.position = Vector3(sx * (SIZE.x * 0.5 * sqrt(maxf(0.0, 1.0 - pow(z / (SIZE.y * 0.5), 2.0))) + 0.04), BuildKit.FLOOR_TOP + 0.015, z)
			t.rotation.y = sx * z * 0.8
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(t)
	return mi
