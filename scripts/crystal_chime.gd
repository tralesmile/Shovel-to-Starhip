class_name CrystalChime
extends Node3D
## The Singing Chime build piece: three of your specimens hung on strings from a timber arch.
## Each is a little pendulum: the breeze stirs them, walking (or riding) through sets them
## clacking and ringing, and they glow softly after dark.

const NOTES := [0.5, 0.63, 0.75]
const TINTS := [Color(0.66, 0.36, 0.92), Color(0.3, 0.68, 0.98), Color(1.0, 0.7, 0.16)]
const BAR_Y := 1.95
const SPRING := 11.0
const DAMP := 0.75
const RING_SPEED := 0.55

var sway := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]   ## angle (x forward, y sideways)
var vel := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var rings := 0
var _cool := [0.0, 0.0, 0.0]
var _pivots: Array = []
var _t := 0.0
var _light: OmniLight3D
var _last_pl := Vector3.INF


## Pure (tested): one pendulum step; returns [angle, velocity].
static func swing_step(a: Vector2, v: Vector2, push: Vector2, delta: float) -> Array:
	v += (-a * SPRING + push) * delta
	v *= maxf(0.0, 1.0 - DAMP * delta)
	a = (a + v * delta).limit_length(1.1)
	return [a, v]


## Pure (tested): how loud a knock rings for a speed through the strings (0 = silent).
static func ring_for(speed: float) -> float:
	return clampf((speed - RING_SPEED) / 2.5, 0.0, 1.0)


## Something moving at `speed_v` (local x/z) through string `i` knocks it.
func knock(i: int, speed_v: Vector2) -> void:
	vel[i] += Vector2(speed_v.y, speed_v.x) * 0.9
	_ring(i, speed_v.length() + RING_SPEED)


func _ring(i: int, speed: float) -> void:
	if _cool[i] > 0.0 or ring_for(speed) <= 0.0:
		return
	_cool[i] = 0.35
	rings += 1
	if is_inside_tree():
		Sfx.play_on(self, "chime", NOTES[i])
		FX.burst(self, to_global(Vector3(-0.42 + 0.42 * i, 1.0, 0)), TINTS[i], 4, 0.035, 1.0, -1.0, "sphere", 150.0, true)


func _process(delta: float) -> void:
	_t += delta
	var pl: Node3D = null
	if is_inside_tree():
		pl = get_tree().get_first_node_in_group("player") as Node3D
	var local := Vector3.INF
	var moved := Vector2.ZERO
	if pl != null:
		local = to_local(pl.global_position)
		if _last_pl != Vector3.INF and delta > 0.0:
			moved = Vector2(local.x - _last_pl.x, local.z - _last_pl.z) / delta
		_last_pl = local
	for i in 3:
		_cool[i] = maxf(0.0, _cool[i] - delta)
		var gust := maxf(0.0, sin(_t * 0.31 + global_position.x if is_inside_tree() else _t * 0.31))
		var push := Vector2(sin(_t * 2.3 + i * 1.7), cos(_t * 1.6 + i * 2.9)) * 0.5 * gust * gust
		if pl != null and absf(local.x - (-0.42 + 0.42 * i)) < 0.32 and absf(local.z) < 0.45 and absf(local.y) < 1.5 and moved.length() > 0.8:
			knock(i, moved.limit_length(6.0) * delta * 7.0)
		var r := swing_step(sway[i], vel[i], push, delta)
		sway[i] = r[0]
		vel[i] = r[1]
		if i < _pivots.size():
			(_pivots[i] as Node3D).rotation = Vector3(sway[i].x, 0, sway[i].y)
	# Neighbours that meet clack together.
	for i in 2:
		if sway[i + 1].y - sway[i].y < -0.42:
			var rel: float = absf(vel[i].y - vel[i + 1].y)
			var tmp: float = vel[i].y
			vel[i].y = vel[i + 1].y * 0.8
			vel[i + 1].y = tmp * 0.8
			_ring(i, rel)
	var game := get_node_or_null("/root/Game") as GameState if is_inside_tree() else null
	if _light != null:
		_light.light_energy = 1.3 * (FireflyJar.darkness(game.time_of_day) if game != null else 1.0)


func _ready() -> void:
	var wood := Color(0.55, 0.36, 0.2)
	for sx in [-0.72, 0.72]:
		var post := Art.box(Vector3(0.11, BAR_Y, 0.11), wood)
		post.position = Vector3(sx, BAR_Y * 0.5, 0)
		add_child(post)
		var foot := Art.box(Vector3(0.2, 0.1, 0.44), wood.darkened(0.2))
		foot.position = Vector3(sx, 0.05, 0)
		add_child(foot)
	var bar := Art.box(Vector3(1.7, 0.12, 0.14), wood.darkened(0.12))
	bar.position.y = BAR_Y
	add_child(bar)
	_pivots.clear()
	for i in 3:
		var pivot := Node3D.new()
		pivot.position = Vector3(-0.42 + 0.42 * i, BAR_Y - 0.05, 0)
		add_child(pivot)
		_pivots.append(pivot)
		var length: float = [0.85, 1.05, 0.7][i]
		var string := Art.box(Vector3(0.012, length, 0.012), Color(0.85, 0.78, 0.6))
		string.position.y = -length * 0.5
		pivot.add_child(string)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5 + i
		var gem := MineCave.crystal_cluster(TINTS[i], 1, 0.32, rng)
		gem.position.y = -length
		gem.rotation.x = PI
		pivot.add_child(gem)
		var bead := Art.sphere(0.04, Color(0.88, 0.6, 0.3), 6, 8)
		bead.position.y = -length + 0.02
		pivot.add_child(bead)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.75, 0.65, 1.0)
	_light.omni_range = 4.5
	_light.light_energy = 0.0
	_light.position.y = 1.1
	add_child(_light)
