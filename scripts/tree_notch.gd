class_name TreeNotch
extends RefCounted
## The axe wound on a standing tree (The Forest style): a V cut that gets wider and deeper with
## every swing, with splinters piling up underneath, so you can see how close TIMBER is.


## Pure (tested): 0 with no hits, towards 1 as the next swing will fell it.
static func progress(hits: int, need: int) -> float:
	return clampf(float(hits) / float(maxi(1, need - 1)), 0.0, 1.0)


## Pure (tested): how far round the trunk the cut reaches (radians) and how tall its mouth is (m).
static func shape(p: float) -> Vector2:
	return Vector2(lerpf(1.5, 3.2, p), lerpf(0.13, 0.30, p))


## Trunk radius and cut height for a tree of this size and model ("A"/"B" pines, "R" round apple),
## measured off the meshes. The cut stays below the lowest branches.
static func radius_for(size: float, variant: String = "A") -> float:
	return size * float({"A": 0.080, "B": 0.093, "R": 0.062}.get(variant, 0.08))


static func height_for(size: float, variant: String = "A") -> float:
	return size * float({"A": 0.13, "B": 0.125, "R": 0.12}.get(variant, 0.12))


static func build(size: float, yaw: float, hits: int, need: int, variant: String = "A") -> Node3D:
	var root := Node3D.new()
	root.rotation.y = yaw
	var p := progress(hits, need)
	var s := shape(p)
	var r := radius_for(size, variant) + 0.012
	var y := height_for(size, variant)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 14
	for i in steps:
		var u0 := float(i) / steps
		var u1 := float(i + 1) / steps
		for side in [1.0, -1.0]:   # upper face and lower face of the V
			var a := _pt(u0, s, r, y, side)
			var b := _pt(u1, s, r, y, side)
			var c := _pt(u1, s, r, y, 0.0)
			var d := _pt(u0, s, r, y, 0.0)
			for tri in [[a, u0, 0.0], [b, u1, 0.0], [c, u1, 1.0], [a, u0, 0.0], [c, u1, 1.0], [d, u0, 1.0]]:
				st.set_uv(Vector2(tri[1], tri[2]))
				st.set_uv2(Vector2(1.0 if side > 0.0 else 0.0, 0.0))
				st.set_normal(Vector3(tri[0].x, side * -0.6 * r, tri[0].z).normalized())
				st.add_vertex(tri[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/shaders/fresh_cut.gdshader")
	m.set_shader_parameter("depth", p)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# Splinters and chips that stay on the ground under the cut.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in hits * 7:
		var chip := Art.box(Vector3(rng.randf_range(0.07, 0.16), 0.025, rng.randf_range(0.04, 0.08)), Color(0.93, 0.76, 0.46).darkened(rng.randf() * 0.22))
		var a := rng.randf_range(-1.1, 1.1)
		var out := r + rng.randf_range(0.08, 0.7)
		chip.position = Vector3(sin(a) * out, 0.04 + rng.randf() * 0.04, cos(a) * out)
		chip.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		root.add_child(chip)
	return root


## A point on the cut: u runs round the trunk, side +1 / -1 are the lips, 0 the deep crease.
static func _pt(u: float, s: Vector2, r: float, y: float, side: float) -> Vector3:
	var a := (u - 0.5) * s.x
	var mouth := sin(u * PI)             # pinched shut at both ends
	var rad := r + 0.02 if side != 0.0 else r + 0.008
	# An axe notch is lopsided: a nearly flat floor and a long sloped roof.
	var lip := s.y * (0.72 if side > 0.0 else -0.28)
	if side == 0.0:
		lip = 0.0
	return Vector3(sin(a) * rad, y + lip * mouth, cos(a) * rad)
