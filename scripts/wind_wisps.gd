class_name WindWisps
extends Node3D
## The breeze made visible while you stalk: drifting seed fluff around you, and on the grass a
## soft plume showing where your smell is blowing. The plume flushes orange when a nose is in it.

const WISP := preload("res://scripts/shaders/wind_wisp.gdshader")
const PLUME := preload("res://scripts/shaders/scent_plume.gdshader")
const COUNT := 90
const BOX := Vector3(26.0, 3.2, 26.0)
const SHOW_RANGE := 34.0

var game: GameState
var herd: DeerHerd
var shown := 0.0           ## 0..1 fade
var smelt := 0.0           ## 0..1: someone is getting a whiff
var forced := false        ## screenshots
var _air: MultiMeshInstance3D
var _air_mat: ShaderMaterial
var _plume: MeshInstance3D
var _plume_mat: ShaderMaterial


## Pure (tested): is it time to show the breeze? Only when deer are about and you are stalking.
static func wanted(deer_near: bool, tool: int, crouched: bool, driving: bool) -> bool:
	return deer_near and not driving and (crouched or tool == GameState.Tool.BOW or tool == GameState.Tool.SLINGSHOT)


func _ready() -> void:
	top_level = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.subdivide_width = 6
	_air_mat = ShaderMaterial.new()
	_air_mat.shader = WISP
	_air_mat.set_shader_parameter("box_size", BOX)
	quad.material = _air_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in COUNT:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_air = MultiMeshInstance3D.new()
	_air.multimesh = mm
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 60, 800))
	add_child(_air)
	_plume = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(Wind.plume_half_width(Wind.SCENT_REACH) * 2.0, Wind.SCENT_REACH)
	pm.subdivide_depth = 12
	_plume.mesh = pm
	_plume_mat = ShaderMaterial.new()
	_plume_mat.shader = PLUME
	_plume_mat.set_shader_parameter("reach", Wind.SCENT_REACH)
	_plume_mat.set_shader_parameter("base_half", Wind.SCENT_BASE)
	_plume_mat.set_shader_parameter("spread", Wind.SCENT_SPREAD)
	_plume.material_override = _plume_mat
	_plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plume)
	visible = false


func _process(delta: float) -> void:
	if game == null or herd == null:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var want := false
	if pl != null:
		want = forced or wanted(herd.any_near(pl.global_position, SHOW_RANGE), game.current_tool,
			pl.get("crouching") == true, pl.get("vehicle") != null)
	shown = move_toward(shown, 1.0 if want else 0.0, delta * 2.5)
	visible = shown > 0.01
	if not visible or pl == null:
		return
	refresh(pl, delta)


func refresh(pl: Node3D, delta: float) -> void:
	var dir := Wind.dir_for(game.day)
	var muddy := float(pl.get("muddy_time") if pl.get("muddy_time") != null else 0.0) > 0.0
	var mask := Wind.MUD_MASK if muddy else 1.0
	var at := pl.global_position
	var caught := false
	for d in herd.deer:
		if d.can_be_hit() and Wind.scent_at(at, d.global_position, dir, mask) > 0.05:
			caught = true
	smelt = move_toward(smelt, 1.0 if caught else 0.0, delta * 3.0)
	_air_mat.set_shader_parameter("centre", at)
	_air_mat.set_shader_parameter("wind", dir)
	_air_mat.set_shader_parameter("fade", shown)
	var length := Wind.SCENT_REACH * lerpf(0.4, 1.0, mask)
	var fwd := Vector3(dir.x, 0, dir.y)
	var mid := at + fwd * (Wind.SCENT_REACH * 0.5)
	mid.y = Critter.ground_y(at.x, at.z) + 0.09
	# PlaneMesh UV.y grows towards +Z, so +Z points downwind: UV.y = distance along the plume.
	_plume.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), mid)
	_plume_mat.set_shader_parameter("fade", shown)
	_plume_mat.set_shader_parameter("smelt", smelt)
	_plume_mat.set_shader_parameter("cut_off", length / Wind.SCENT_REACH)
	_plume_mat.set_shader_parameter("muddy", 1.0 if muddy else 0.0)
