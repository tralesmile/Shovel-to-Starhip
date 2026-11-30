class_name Chick
extends Interactable
## A fluffy yellow chick. It marches after its mum in a line (each one following the one in
## front), hops, peeps, and after a few nights turns into a hen of your own.

const GAP := 0.42
const HOP_RATE := 7.0

var age := 0
var mum: Critter
var order := 0             ## place in the line behind mum
var _rig: AnimalRig
var _trail := PackedVector3Array()
var _t := 0.0
var _peep := 2.0
var _hop_h := 0.0
var _idle_to := Vector3.INF
var _happy := 0.0

const LEAP_TIME := 0.65
var _leap_from := Vector3.ZERO
var _leap_t := -1.0        ## >= 0 while tumbling out of the nest
var _leap_to := Vector3.ZERO


func _ready() -> void:
	add_to_group("chick")
	add_to_group("grass_bender")
	interact_radius = 0.8
	_rig = AnimalRig.make("chick")
	add_child(_rig)
	add_child(Critter.blob_shadow(0.15))
	_t = randf() * 6.0
	_peep = randf_range(1.0, 5.0)
	scale = Vector3.ONE * size_for(age)


## Pure (tested): they visibly grow each night.
static func size_for(nights: int) -> float:
	return 1.0 + 0.22 * clampi(nights, 0, HenPen.GROW_NIGHTS)


func get_prompt(_game: GameState) -> String:
	var left := maxi(1, HenPen.GROW_NIGHTS - age)
	return "[E] Pat the chick (a hen in %d night%s)" % [left, "" if left == 1 else "s"]


func interact(_game: GameState) -> void:
	_happy = 1.4
	_hop_h = 0.0
	Sfx.play_on(self, "peep", randf_range(0.95, 1.2))
	FX.burst(self, global_position + Vector3(0, 0.45, 0), Color(1, 0.35, 0.5), 5, 0.07, 1.3, -1.0, "sphere", 40.0)


func _process(delta: float) -> void:
	step(delta)


## Follow the leader along the path it actually walked, so the line never cuts a corner
## through a fence. Also used by tests.
func step(delta: float) -> void:
	_t += delta
	if _leap_t >= 0.0:
		_leap_step(delta)
		return
	_happy = maxf(0.0, _happy - delta)
	var before := position
	var lead: Critter = mum if mum != null and is_instance_valid(mum) and mum.penned and not mum.held and not mum.thrown else null
	if lead != null:
		var head := lead.global_position
		head.y = global_position.y
		if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(head) > 0.06:
			_trail.append(head)
			if _trail.size() > 90:
				_trail.remove_at(0)
		var want := HenPen.trail_point(_trail, GAP * (order + 1))
		var to := want - global_position
		to.y = 0
		if to.length() > 0.04 and lead.global_position.distance_to(global_position) > 0.3:
			global_position += to.normalized() * minf(2.6 * delta, to.length())
	else:
		_trail.clear()   # no mum about: potter on the spot
		if _idle_to == Vector3.INF or fmod(_t, 3.5) < delta:
			var c := BuildGrid.cell_of(position.x, position.z)
			var p := HenPen.inside_tile(Vector2(position.x, position.z) + Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)), c)
			_idle_to = Vector3(p.x, position.y, p.y)
		var to2 := _idle_to - position
		to2.y = 0
		if to2.length() > 0.05:
			position += to2.normalized() * minf(0.5 * delta, to2.length())
	var moved := Vector2(position.x - before.x, position.z - before.z)
	var speed := moved.length() / maxf(delta, 0.001)
	if speed > 0.08:
		rotation.y = lerp_angle(rotation.y, atan2(moved.x, moved.y), minf(1.0, 12.0 * delta))
		_hop_h += delta * HOP_RATE
	else:
		_hop_h = 0.0
	if position.x < 300.0:
		position.y = Critter.ground_y(position.x, position.z)
	# Bouncy little hops (higher when delighted).
	var hop := absf(sin(_hop_h * 1.8)) * 0.07 if speed > 0.08 else 0.0
	if _happy > 0.0:
		hop = absf(sin(_happy * 11.0)) * 0.22
	_rig.position.y = hop
	_rig.animate(delta, speed * 2.0, {"happy": _happy > 0.0, "flap": 0.7 if hop > 0.1 else 0.0,
		"graze": speed < 0.08 and fmod(_t, 4.0) < 1.2, "call": _peep < 0.18})
	_peep -= delta
	if _peep <= 0.0:
		_peep = randf_range(3.0, 8.0)
		var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
		if pl != null and pl.global_position.distance_to(global_position) < 7.0:
			Sfx.play_on(self, "peep", randf_range(0.9, 1.25))


## Spring out of the shell: a high little arc from the nest to the ground, flapping madly.
func leap_from(from: Vector3) -> void:
	_leap_from = from
	_leap_to = position
	_leap_t = 0.0
	position = from


func leaping() -> bool:
	return _leap_t >= 0.0


func _leap_step(delta: float) -> void:
	_leap_t += delta
	var k := _leap_t / LEAP_TIME
	position = Critter.hop_arc(_leap_from, _leap_to, k, 0.55)
	rotation.z = sin(k * TAU * 2.0) * 0.3
	_rig.animate(delta, 0.0, {"flap": 1.0, "air": true, "call": true, "happy": true})
	if k >= 1.0:
		_leap_t = -1.0
		rotation.z = 0.0
		position = _leap_to
		_happy = 1.2
		if is_inside_tree():
			FX.burst(self, global_position + Vector3(0, 0.08, 0), Color(0.85, 0.76, 0.5), 7, 0.05, 1.1, -2.0, "sphere", 85.0)
			Sfx.play_on(self, "peep", 1.1)
