class_name TowLine
extends MultiMeshInstance3D
## Run 96: the Tow Chain drawn between the car's hitch and whatever is hooked on (a felled trunk,
## a boulder or the Mayor's strongbox). Forged links that sag when slack and glint when they pull.
## Also the shared scene helpers for hooking a load onto the car.

const LINKS := 22
const SHADER := preload("res://scripts/shaders/forged_chain.gdshader")

var _mat: ShaderMaterial
var _taut := 0.0


func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var link := TorusMesh.new()
	link.inner_radius = 0.045
	link.outer_radius = 0.095
	link.rings = 10
	link.ring_segments = 5
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	link.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link
	mm.instance_count = LINKS
	multimesh = mm
	custom_aabb = AABB(Vector3(-400, -40, -400), Vector3(800, 120, 800))
	visible = false


## Lay the links from `a` (hitch) to `b` (load), sagging to the ground at `floor_y` when slack.
func draw(a: Vector3, b: Vector3, rope: float, floor_y: float, taut: bool, delta: float = 0.016) -> void:
	visible = true
	_taut = move_toward(_taut, 1.0 if taut else 0.0, delta * 6.0)
	_mat.set_shader_parameter("taut", _taut)
	var pts := StrongboxRules.chain_points(a, b, rope, LINKS + 1, floor_y)
	for i in LINKS:
		var p := pts[i]
		var q := pts[i + 1]
		var dir := q - p
		var length := maxf(0.02, dir.length())
		dir = dir / length
		var side := dir.cross(Vector3.UP)
		side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
		var up := side.cross(dir).normalized()
		var basis := Basis(side, up, -dir)
		if i % 2 == 1:
			basis = Basis(up, -side, -dir)   # every other link sits crossways
		basis = basis.scaled_local(Vector3(1.0, 0.45, clampf(length / 0.16, 0.8, 2.2)))
		multimesh.set_instance_transform(i, Transform3D(basis, (p + q) * 0.5))


## The car parked close enough to `at` to hook on, with nothing already on its chain.
static func free_car(from: Node, at: Vector3) -> Car:
	if from == null or not from.is_inside_tree():
		return null
	var c := from.get_tree().get_first_node_in_group("car") as Car
	if c == null or c.towing != null:
		return null
	if Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() > TowRules.HOOK_REACH:
		return null
	return c


## Chain `cargo` (with physics `body`) to `car`.
static func attach(car: Car, cargo: Node, body: PhysicsBody3D, top: float) -> void:
	car.towing = cargo
	car.tow_drag = top
	body.add_collision_exception_with(car)
	car.add_collision_exception_with(body)
	Sfx.play_on(car, "clang", 0.75)


static func detach(car: Car, cargo: Node, body: PhysicsBody3D) -> void:
	if car == null or not is_instance_valid(car):
		return
	if car.towing == cargo:
		car.towing = null
		car.tow_drag = 1.0
	if body != null and is_instance_valid(body):
		body.remove_collision_exception_with(car)
		car.remove_collision_exception_with(body)
