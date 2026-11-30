class_name BowModel
extends Node3D
## Gran's Bonk Bow, built in code: two segmented limbs that really bend as you draw, a string
## that pulls into a V and a nocked arrow that slides back with it. +Z is the way it shoots.

const SEGMENTS := 5
const HALF := 0.62          ## limb length
const PULL := 0.42          ## how far the nock travels at full draw

var _limbs: Array = []      ## [side][segment] meshes
var _string: Array[MeshInstance3D] = []
var _arrow: Node3D
var power := -1.0


## Pure (tested): point `t` (0 grip .. 1 tip) along a limb on `side` (+1 top, -1 bottom) at draw `p`.
static func limb_point(side: float, t: float, p: float) -> Vector3:
	var curve := 0.16 + 0.2 * clampf(p, 0.0, 1.0)
	var y := side * HALF * t * (1.0 - 0.08 * p * t)
	var z := 0.1 - curve * t * t + 0.07 * pow(t, 6.0)   # recurved tips flick forward
	return Vector3(0, y, z)


## Pure (tested): where the middle of the string sits.
static func nock_point(p: float) -> Vector3:
	var tip := limb_point(1.0, 1.0, p)
	return Vector3(0, 0, tip.z - PULL * clampf(p, 0.0, 1.0))


func _init() -> void:
	var wood := AnimalRig.coat(Color(0.62, 0.34, 0.14), Color(0.42, 0.2, 0.08), 0.35, 30.0, 6.0, false)
	for s in 2:
		var segs: Array[MeshInstance3D] = []
		for k in SEGMENTS:
			var m := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.034 - 0.004 * (k + 1)
			cm.bottom_radius = 0.034 - 0.004 * k
			cm.height = 1.0
			cm.radial_segments = 7
			m.mesh = cm
			m.material_override = wood
			add_child(m)
			segs.append(m)
		_limbs.append(segs)
		var st := Art.cylinder(0.006, 0.006, 1.0, Color(0.96, 0.94, 0.86), 4)
		add_child(st)
		_string.append(st)
	var grip := Art.cylinder(0.045, 0.045, 0.18, Color(0.85, 0.22, 0.18), 8)
	grip.position.z = 0.1
	add_child(grip)
	_arrow = PlungerArrow.model()
	_arrow.rotation.y = PI       # the cup leads towards +Z
	add_child(_arrow)
	set_draw(0.0, false)


static func _span(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var y := d.normalized()
	var side := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK
	var z := side.cross(y).normalized()
	var x := y.cross(z).normalized()
	m.transform = Transform3D(Basis(x, y * d.length(), z), (a + b) * 0.5)


func set_draw(p: float, nocked: bool = true) -> void:
	power = p
	var nock := nock_point(p)
	for s in 2:
		var side := 1.0 if s == 0 else -1.0
		for k in SEGMENTS:
			_span(_limbs[s][k], limb_point(side, float(k) / SEGMENTS, p), limb_point(side, float(k + 1) / SEGMENTS, p))
		_span(_string[s], limb_point(side, 1.0, p), nock)
	_arrow.visible = nocked
	_arrow.position = nock + Vector3(0, 0, PlungerArrow.LENGTH)
