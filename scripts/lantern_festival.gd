class_name LanternFestival
extends Node3D
## Every seventh evening the villagers let their paper lanterns go from the green by the farm
## gate, a few at first and then a river of them. Release your own that night and the wish
## lasts twice as long. The crowd lanterns are cheap: one shared shader, no lights but a glow.

const EVERY := 7                ## festival day interval
const FROM := 0.78              ## dusk starts it
const TO := 0.98
const MAX_LANTERNS := 28
const LIFE := 38.0
const GREEN := Vector3(-14.0, 0.0, 14.0)  ## where the crowd stands
const SHADER := preload("res://scripts/shaders/paper_lantern.gdshader")
const BONUS_MULT := 2.0

var lanterns: Array = []   ## [{node, age, vel}]
var _clock := 0.0
var _announced_day := -1
var _mat: ShaderMaterial
var _mesh: CylinderMesh


## Pure (tested): is today a festival day?
static func is_festival_day(day: int) -> bool:
	return day > 0 and day % EVERY == 0


## Pure (tested): is the festival lighting up right now?
static func is_on(day: int, t: float) -> bool:
	return is_festival_day(day) and t >= FROM and t < TO


## Pure (tested): seconds between crowd lanterns, shortest at the middle of the evening.
static func gap_for(t: float) -> float:
	var k := clampf((t - FROM) / (TO - FROM), 0.0, 1.0)
	return lerpf(3.2, 0.7, sin(k * PI))


## Pure (tested): the wish lasts longer on festival night.
static func wish_secs(base: float, day: int, t: float) -> float:
	return base * BONUS_MULT if is_on(day, t) else base


func tick(delta: float, game: GameState, farmer: Vector3, outside: bool) -> void:
	var on := outside and is_on(game.day, game.time_of_day)
	if on and _announced_day != game.day:
		_announced_day = game.day
		game.say("Lantern night! The village lets its lanterns go by the gate.")
	if on:
		_clock += delta
		if _clock >= gap_for(game.time_of_day) and lanterns.size() < MAX_LANTERNS:
			_clock = 0.0
			_spawn(game)
	var wind := Wind.dir_for(game.day)
	for i in range(lanterns.size() - 1, -1, -1):
		var l: Dictionary = lanterns[i]
		l["age"] += delta
		var n: MeshInstance3D = l["node"]
		l["vel"].x = move_toward(l["vel"].x, wind.x * 1.3, 0.4 * delta)
		l["vel"].z = move_toward(l["vel"].z, wind.y * 1.3, 0.4 * delta)
		n.position += l["vel"] * delta
		n.rotation.y += delta * 0.3
		n.rotation.z = sin(l["age"] * 1.4 + l["phase"]) * 0.08
		var fade := clampf((LIFE - l["age"]) / 6.0, 0.0, 1.0)
		n.scale = Vector3.ONE * lerpf(0.01, 1.0, fade) if l["age"] > LIFE - 6.0 else Vector3.ONE
		if l["age"] >= LIFE:
			n.queue_free()
			lanterns.remove_at(i)


func _spawn(game: GameState) -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("glow", 1.0)
		_mat.set_shader_parameter("slack", 0.0)
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 0.34
		_mesh.bottom_radius = 0.22
		_mesh.height = 0.62
		_mesh.radial_segments = 12
		_mesh.rings = 3
		_mesh.cap_bottom = false
	var m := MeshInstance3D.new()
	m.mesh = _mesh
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = GREEN + Vector3(randf_range(-3.0, 3.0), 1.0, randf_range(-3.0, 3.0))
	lanterns.append({"node": m, "age": 0.0, "phase": randf() * TAU,
		"vel": Vector3(randf_range(-0.2, 0.2), randf_range(1.1, 1.9), randf_range(-0.2, 0.2))})
