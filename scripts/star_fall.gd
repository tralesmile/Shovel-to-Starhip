class_name StarFall
extends Node3D
## Shooting stars on clear nights, and once a night one comes all the way down:
## a fireball, a thud, a smoking scorch mark and star shards to pick up.

const DARK_FROM := 0.82
const DARK_TO := 0.2
const FALL_TIME := 2.4      ## seconds the fireball takes to come down
const STREAK_TIME := 1.1
const CRATER_LIFE := 90.0
const SCORCH := preload("res://scripts/shaders/star_scorch.gdshader")

var sky_mat: ShaderMaterial
var target := Vector3.ZERO
var falling := -1.0          ## seconds into the fall, < 0 none
var _from := Vector3.ZERO
var _ball: Node3D
var _streak := -1.0
var con_glow := 0.0         ## constellation lines through Gran's spyglass, fades out
const CON_TIME := 30.0
var _wait := 4.0
var _crater: MeshInstance3D
var _crater_age := 0.0
var _rng := RandomNumberGenerator.new()


## Pure (tested).
static func is_dark(t: float) -> bool:
	return t >= DARK_FROM or t < DARK_TO


## Pure (tested): the small hours belong to the evening before.
static func night_id(day: int, t: float) -> int:
	return day if t >= 0.5 else day - 1


## Pure (tested): when in the evening this night's star comes down.
static func fall_time(night: int) -> float:
	return 0.85 + float(absi(hash("starfall-%d" % night)) % 100) / 100.0 * 0.11


## Pure (tested): due if it is past the hour, clear, and none has fallen tonight.
static func due(day: int, t: float, weather: String, last_night: int) -> bool:
	if weather != Weather.CLEAR or not is_dark(t):
		return false
	var night := night_id(day, t)
	if night <= last_night:
		return false
	return t < DARK_TO or t >= fall_time(night)


## Pure (tested): 0 full, 0.5 new, a cycle of eight days.
static func moon_phase(day: int) -> float:
	return float(posmod(day - 1, 8)) / 8.0


## Open dry ground 12-22 m from `around` (never on a roof, a tree or in the pond).
func pick_spot(around: Vector3) -> Vector3:
	var space_state := get_world_3d().direct_space_state if is_inside_tree() else null
	for i in 30:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(12.0, 22.0)
		var x := around.x + cos(a) * r
		var z := around.z + sin(a) * r
		if Terrain.is_water(x, z):
			continue
		var y := Terrain.height_at(x, z)
		if space_state != null:
			# Flat and clear all round, so the scorch mark is not cut off by a kerb or a wall.
			var level := true
			for off in [Vector2.ZERO, Vector2(1.6, 0), Vector2(-1.6, 0), Vector2(0, 1.6), Vector2(0, -1.6)]:
				var px: float = x + off.x
				var pz: float = z + off.y
				var gy := Terrain.height_at(px, pz)
				var q := PhysicsRayQueryParameters3D.create(Vector3(px, gy + 30.0, pz), Vector3(px, gy - 2.0, pz))
				var hit := space_state.intersect_ray(q)
				if not hit.is_empty() and absf((hit["position"] as Vector3).y - gy) > 0.1:
					level = false
					break
			if not level:
				continue
		return Vector3(x, y, z)
	return Vector3(around.x, Terrain.height_at(around.x, around.z), around.z)


## Called every frame by the world. `outside` is false indoors, underground or off the planet.
func tick(delta: float, g: GameState, player_pos: Vector3, outside: bool) -> void:
	if sky_mat != null:
		sky_mat.set_shader_parameter("moon_phase", moon_phase(g.day))
	_tick_streak(delta, g)
	_tick_constellations(delta, g)
	_tick_crater(delta)
	if falling >= 0.0:
		_tick_fall(delta, g)
	elif outside and due(g.day, g.time_of_day, g.weather(), g.star_night):
		g.star_night = night_id(g.day, g.time_of_day)
		start_fall(pick_spot(player_pos))
		g.say("Something just fell out of the sky!")


func _tick_streak(delta: float, g: GameState) -> void:
	if sky_mat == null:
		return
	if _streak >= 0.0:
		_streak += delta / STREAK_TIME
		if _streak > 1.0:
			_streak = -1.0
		sky_mat.set_shader_parameter("meteor_p", _streak)
		return
	if not is_dark(g.time_of_day) or g.weather() != Weather.CLEAR:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _rng.randf_range(5.0, 14.0)
		var a := _rng.randf() * TAU
		var from := Vector3(cos(a), _rng.randf_range(0.5, 1.0), sin(a)).normalized()
		var side := from.cross(Vector3.UP).normalized() * (0.55 if _rng.randf() < 0.5 else -0.55)
		var to := (from + side + Vector3(0.0, -0.3, 0.0)).normalized()
		_streak = 0.0
		sky_mat.set_shader_parameter("meteor_from", from)
		sky_mat.set_shader_parameter("meteor_to", to)
		sky_mat.set_shader_parameter("meteor_p", 0.0)


## A wish lantern calls a streak across the sky.
func streak_now() -> void:
	_wait = 0.0
	_streak = -1.0


func start_fall(at: Vector3) -> void:
	_clear_crater()
	target = at
	falling = 0.0
	var a := _rng.randf() * TAU
	_from = at + Vector3(cos(a) * 28.0, 34.0, sin(a) * 28.0)
	_ball = Node3D.new()
	var core := Art.sphere(0.35, Color(1.0, 0.92, 0.65))
	core.material_override = _glow_mat(Color(1.0, 0.92, 0.65))
	_ball.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.45)
	light.light_energy = 6.0
	light.omni_range = 18.0
	_ball.add_child(light)
	add_child(_ball)
	_ball.global_position = _from
	var tail := FX.emitter(_ball, Color(1.0, 0.7, 0.25), 70, 0.7, 0.22, Vector3(0.15, 0.15, 0.15), Vector3.ZERO, true, "sphere")
	tail.emitting = true


func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _tick_fall(delta: float, g: GameState) -> void:
	falling += delta
	var k := clampf(falling / FALL_TIME, 0.0, 1.0)
	_ball.global_position = _from.lerp(target, pow(k, 1.6))
	if k >= 1.0:
		land(g)


## The star arrives: scorch mark, sparks, a thump and the shards pop out to be picked up.
func land(g: GameState) -> Array[WoodLog]:
	falling = -1.0
	if _ball != null:
		_ball.queue_free()
		_ball = null
	_crater = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(4.2, 4.2)
	_crater.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = SCORCH
	m.set_shader_parameter("seed", _rng.randf() * 10.0)
	_crater.material_override = m
	_crater.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crater)
	_crater.global_position = target + Vector3(0.0, 0.05, 0.0)
	_crater_age = 0.0
	var smoke := FX.emitter(_crater, Color(1.0, 0.82, 0.4), 14, 2.4, 0.07, Vector3(0.5, 0.1, 0.5), Vector3(0, 1.1, 0), true, "sphere")
	smoke.name = "Sparkle"
	smoke.emitting = true
	FX.shock_ring(self, target + Vector3(0, 0.1, 0), Color(1.0, 0.85, 0.5), 5.0, 0.7)
	FX.burst(self, target + Vector3(0, 0.3, 0), Color(1.0, 0.75, 0.3), 30, 0.1, 8.0, -12.0, "sphere", 70.0, true)
	FX.burst(self, target + Vector3(0, 0.2, 0), Color(0.3, 0.22, 0.16), 22, 0.18, 5.0, -14.0, "box", 55.0)
	g.shake.emit(0.45)
	var out: Array[WoodLog] = []
	var n := 2 + (1 if moon_phase(g.day) == 0.0 else 0)
	for i in n:
		var c := WoodLog.new()
		c.game = g
		c.item_id = "star_shard"
		c.chunk_color = WoodLog.drop_color("star_shard")
		add_child(c)
		var a := TAU * float(i) / float(n) + _rng.randf()
		c.global_position = target + Vector3(cos(a) * 0.4, 0.5, sin(a) * 0.4)
		c.linear_velocity = Vector3(cos(a) * 2.0, 4.0, sin(a) * 2.0)
		out.append(c)
	return out


func _tick_crater(delta: float) -> void:
	if _crater == null:
		return
	_crater_age += delta
	var m := _crater.material_override as ShaderMaterial
	m.set_shader_parameter("heat", clampf(1.0 - _crater_age / 45.0, 0.0, 1.0))
	m.set_shader_parameter("fade", clampf((CRATER_LIFE - _crater_age) / 10.0, 0.0, 1.0))
	if _crater_age > 25.0:
		var sparkle := _crater.get_node_or_null("Sparkle") as CPUParticles3D
		if sparkle != null:
			sparkle.emitting = false
	if _crater_age > CRATER_LIFE:
		_clear_crater()


func _clear_crater() -> void:
	if _crater != null:
		_crater.queue_free()
		_crater = null


## Pure (tested): the spyglass can pick out constellations only on a clear, dark night.
static func can_see_constellations(t: float, weather: String) -> bool:
	return is_dark(t) and weather == Weather.CLEAR


## Gran's spyglass at night: the lines appear for half a minute. Returns the line to say.
func look_through(g: GameState, look: Vector3) -> String:
	if not can_see_constellations(g.time_of_day, g.weather()):
		return ""
	con_glow = 1.0
	if sky_mat != null:
		var seg := Constellations.segments()
		sky_mat.set_shader_parameter("con_a", seg["a"])
		sky_mat.set_shader_parameter("con_b", seg["b"])
		sky_mat.set_shader_parameter("con_n", seg["n"])
	var c := Constellations.nearest(look)
	if c < 0:
		return "Gran's chalk lines glow across the sky. Look around: a goat, a shovel, a rocket!"
	return Constellations.BLURBS[c]


func _tick_constellations(delta: float, g: GameState) -> void:
	if con_glow <= 0.0:
		return
	if not can_see_constellations(g.time_of_day, g.weather()):
		con_glow = 0.0
	else:
		con_glow = maxf(con_glow - delta / CON_TIME, 0.0)
	if sky_mat != null:
		sky_mat.set_shader_parameter("con_glow", minf(con_glow * 4.0, 1.0))
