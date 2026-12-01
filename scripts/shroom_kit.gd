class_name ShroomKit
extends RefCounted
## Code-built mushrooms: a closed dome mesh with gills underneath, a fat tapered stem, and the
## cap material. Used by Glowcap Hollow and by the two things you can craft from it.

const SHADER := preload("res://scripts/shaders/mushroom_cap.gdshader")
const STEM := Color(0.95, 0.9, 0.78)
const STEM_SHADER := preload("res://scripts/shaders/mushroom_stem.gdshader")
static var _stem_mat: ShaderMaterial
static var night := 0.0   ## how dark it is, so caps made after dusk start out glowing
## [cap colour, spot colour, glow colour, self glow]
const KINDS := {
	"red": [Color(0.88, 0.2, 0.24), Color(1.0, 0.94, 0.8), Color(1.0, 0.75, 0.4), 0.0],
	"violet": [Color(0.52, 0.3, 0.86), Color(0.7, 1.0, 0.96), Color(0.35, 1.0, 0.9), 0.35],
	"teal": [Color(0.1, 0.66, 0.68), Color(0.93, 1.0, 0.6), Color(0.8, 1.0, 0.35), 0.35],
	"orange": [Color(0.98, 0.55, 0.14), Color(1.0, 0.95, 0.7), Color(1.0, 0.85, 0.35), 0.0],
}
const KIND_ORDER := ["violet", "teal", "orange", "red"]


static func cap_material(kind: String, radius: float) -> ShaderMaterial:
	var k: Array = KINDS[kind]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("cap_color", k[0])
	m.set_shader_parameter("spot_color", k[1])
	m.set_shader_parameter("glow_color", k[2])
	m.set_shader_parameter("self_glow", k[3])
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("night", night)
	return m


## Pure (tested): the cap's side profile as [distance from the axis, height], from the middle of
## the underside, out to the lip and back over the top. `h` is the height of the dome above the lip.
static func profile(r: float, h: float) -> Array:
	var out: Array = [Vector2(0.0, h * 0.18), Vector2(r * 0.55, h * 0.12), Vector2(r * 0.9, -h * 0.08)]
	out.append(Vector2(r, 0.02 * h))
	out.append(Vector2(r * 0.97, h * 0.34))
	out.append(Vector2(r * 0.82, h * 0.68))
	out.append(Vector2(r * 0.55, h * 0.9))
	out.append(Vector2(r * 0.28, h * 0.98))
	out.append(Vector2(0.0, h))
	return out


## A smooth surface of revolution round the y axis.
static func lathe(points: Array, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for i in n:
		var prev: Vector2 = points[maxi(i - 1, 0)]
		var next: Vector2 = points[mini(i + 1, n - 1)]
		var t := next - prev
		# The profile runs bottom-centre -> lip -> top-centre, so (t.y, -t.x) points outward.
		var nrm2 := Vector2(t.y, -t.x).normalized()
		if i == 0:
			nrm2 = Vector2(0, -1)
		elif i == n - 1:
			nrm2 = Vector2(0, 1)
		for s in segments + 1:
			var a := TAU * s / segments
			var p: Vector2 = points[i]
			st.set_normal(Vector3(cos(a) * nrm2.x, nrm2.y, sin(a) * nrm2.x))
			st.add_vertex(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
	var row := segments + 1
	for i in n - 1:
		for s in segments:
			var a0 := i * row + s
			var b0 := (i + 1) * row + s
			for idx in [a0, a0 + 1, b0, a0 + 1, b0 + 1, b0]:
				st.add_index(idx)
	return st.commit()


static func cap_mesh(r: float, h: float, segments: int = 28) -> ArrayMesh:
	return lathe(profile(r, h), segments)


## A cap you can look at: mesh + its own material (so each one wobbles on its own).
static func cap(kind: String, r: float, h: float, segments: int = 28) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = cap_mesh(r, h, segments)
	mi.material_override = cap_material(kind, r)
	mi.add_to_group("shroom_cap")
	return mi


## One shared flesh material for every stem.
static func stem_material() -> ShaderMaterial:
	if _stem_mat == null:
		_stem_mat = ShaderMaterial.new()
		_stem_mat.shader = STEM_SHADER
	return _stem_mat


## A stem that swells at the foot, from y = 0 to `height`.
static func stem(r: float, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pts: Array = [Vector2(0, 0), Vector2(r * 1.45, 0.0), Vector2(r * 1.25, height * 0.12), Vector2(r * 0.86, height * 0.4),
		Vector2(r * 0.74, height * 0.75), Vector2(r * 0.92, height), Vector2(0, height)]
	mi.mesh = lathe(pts, 14)
	mi.material_override = stem_material()
	return mi


## A soft glow card that only shows after dark (cheap: no extra light needed to read as lit).
static func halo(size: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/shaders/glow_halo.gdshader")
	m.set_shader_parameter("glow_color", color)
	m.set_shader_parameter("strength", night * HALO)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("shroom_halo")
	return mi


const HALO := 0.75


## Convex points for a cap you can stand on (nearly flat on top so you do not slide off).
static func cap_hull(r: float, h: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for s in 14:
		var a := TAU * s / 14.0
		var dir := Vector3(cos(a), 0, sin(a))
		pts.append(dir * r * 0.82)
		pts.append(dir * r * 0.96 + Vector3(0, h * 0.45, 0))
		pts.append(dir * r * 0.78 + Vector3(0, h * 0.82, 0))
		pts.append(dir * r * 0.35 + Vector3(0, h * 0.96, 0))
	pts.append(Vector3(0, h, 0))
	return pts


## Ring the jelly: the shader wobble starts strong and dies away.
static func wobble(cap_node: MeshInstance3D, strength: float) -> void:
	if cap_node == null or not cap_node.is_inside_tree():
		return
	var m := cap_node.material_override as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter("jiggle", clampf(strength, 0.0, 1.0))
	var tw := cap_node.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("jiggle", v), clampf(strength, 0.0, 1.0), 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
