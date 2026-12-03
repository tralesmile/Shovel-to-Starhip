class_name MudTracks
extends MultiMeshInstance3D
## Footprints in wet mud. After rain the meadow is soft: boots leave dark, lipped prints that
## dry out and fade, and cars cut ruts. One MultiMesh ring buffer, one draw call. The decision
## logic is pure static code (tested); the node only places quads.

const CAPACITY := 260
const LIFE := 70.0
const MIN_SOFT := 0.12        ## below this the ground is too firm to mark
const PRINT_SIZE := Vector2(0.3, 0.46)
const SHADER := preload("res://scripts/shaders/bootprint.gdshader")

var used := 0
var _next := 0
var _clock := 0.0
var _mat: ShaderMaterial


## How soft the ground is underfoot: 0 firm .. 1 deep mud. Roads and standing water never mark.
static func softness(wet: float, on_road: bool, water_depth: float) -> float:
	if on_road or water_depth > 0.15:
		return 0.0
	return clampf((wet - 0.22) / 0.6, 0.0, 1.0)


## Metres between footprints: longer strides at speed.
static func stride(speed: float) -> float:
	return clampf(0.55 + speed * 0.07, 0.55, 1.1)


## Does a boot at this speed leave a print at all?
static func leaves_print(soft: float, speed: float, airborne: bool) -> bool:
	return soft >= MIN_SOFT and speed > 0.5 and not airborne


## Print size grows a little with speed and softness (a sprint digs in).
static func print_scale(soft: float, speed: float) -> float:
	return 0.9 + 0.25 * soft + clampf(speed / 40.0, 0.0, 0.2)


## Opacity multiplier for a print `age` seconds old on ground that is `dryness` dry.
static func fade_for(age: float, dryness: float) -> float:
	var a := 1.0 - smoothstep(LIFE * 0.45, LIFE, age)
	return a * (1.0 - smoothstep(0.55, 1.0, dryness))


## Should a car cut ruts here (off the road, in soft ground, rolling)?
static func car_rutting(wet: float, road_h: float, speed: float) -> bool:
	return road_h <= 0.0 and wet > 0.4 and absf(speed) > 2.0


## Squelch loudness for a step in mud: deeper mud is louder and lower.
static func squelch(soft: float) -> Dictionary:
	return {"pitch": lerpf(1.1, 0.7, soft), "loud": soft > 0.45}


## The one MudTracks for this scene tree, made on first use.
static func for_tree(tree: SceneTree, parent: Node) -> MudTracks:
	var found := tree.get_first_node_in_group("mud_tracks")
	if found != null:
		return found as MudTracks
	var m := MudTracks.new()
	m.name = "MudTracks"
	parent.add_child(m)
	return m


func _init() -> void:
	add_to_group("mud_tracks")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := PlaneMesh.new()
	quad.size = PRINT_SIZE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	quad.material = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	extra_cull_margin = 4096.0   # prints are scattered all over the map


## Press a boot print into the ground at `at` (world position, ground height) facing `yaw`.
func stamp(at: Vector3, yaw: float, soft: float, speed: float) -> void:
	var s := print_scale(soft, speed)
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3(s, 1.0, s))
	multimesh.set_instance_transform(_next, Transform3D(basis, at + Vector3(0, 0.03, 0)))
	multimesh.set_instance_custom_data(_next, Color(soft, _clock, 0, 0))
	_next = (_next + 1) % CAPACITY
	used = mini(used + 1, CAPACITY)
	multimesh.visible_instance_count = used


func _process(delta: float) -> void:
	_clock += delta
	_mat.set_shader_parameter("now", _clock)
	var g := get_node_or_null("/root/Game")
	if g != null:
		_mat.set_shader_parameter("dryness", 1.0 - clampf(g.ground_wet, 0.0, 1.0))
