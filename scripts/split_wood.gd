class_name SplitWood
extends RefCounted
## Code-built split logs: a wedge of a round (half or quarter) with bark outside, torn fibres on
## the split faces and growth rings on the ends (split_grain.gdshader). Used by the Chopping Block's
## flying halves and the Woodpile's stacked billets.

const SHADER := preload("res://scripts/shaders/split_grain.gdshader")
const RADIUS := 0.2
const SEGMENTS := 8

static var _mats := {}
static var _meshes := {}


static func mat(surface: int, dry: float, variant: int) -> ShaderMaterial:
	var k := "%d_%d_%d" % [surface, roundi(dry * 10.0), variant]
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("surface", surface)
		m.set_shader_parameter("dry", dry)
		m.set_shader_parameter("seed", 1.7 + variant * 2.31)
		_mats[k] = m
	return _mats[k]


## A wedge along local y, centred on the pith, covering `arc` radians either side of +z.
## Surfaces: 0 ends, 1 split faces, 2 bark.
static func mesh(length: float, arc: float, radius: float = RADIUS) -> ArrayMesh:
	var k := "%.3f_%.3f_%.3f" % [length, arc, radius]
	if _meshes.has(k):
		return _meshes[k]
	var am := ArrayMesh.new()
	var h := length * 0.5
	var rim: Array[Vector3] = []
	var segs := maxi(3, roundi(SEGMENTS * arc / PI))
	for i in segs + 1:
		var a := -arc * 0.5 + arc * i / float(segs)
		rim.append(Vector3(sin(a), 0.0, cos(a)) * radius)
	var up := Vector3(0, h, 0)
	var ends := SurfaceTool.new()
	ends.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		_tri(ends, up, rim[i] + up, rim[i + 1] + up, Vector3.UP)
		_tri(ends, -up, rim[i] - up, rim[i + 1] - up, Vector3.DOWN)
		var n := ((rim[i] + rim[i + 1]) * 0.5).normalized()
		_tri(bark, rim[i] - up, rim[i] + up, rim[i + 1] + up, n)
		_tri(bark, rim[i] - up, rim[i + 1] + up, rim[i + 1] - up, n)
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [0, segs]:
		var p: Vector3 = rim[side]
		var n := Vector3(p.z, 0, -p.x).normalized() * (1.0 if side == segs else -1.0)
		_tri(face, -up, up, p + up, n)
		_tri(face, -up, p + up, p - up, n)
	for st in [ends, face, bark]:
		st.commit(am)
	_meshes[k] = am
	return am


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	# Godot's front faces wind clockwise, so the raw cross product must point away from n.
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


static func piece(length: float, arc: float, dry: float, variant: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(length, arc)
	for s in 3:
		mi.set_surface_override_material(s, mat(s, dry, variant % 3))
	return mi
