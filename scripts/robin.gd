class_name Robin
extends Node3D
## Run 94: a cheeky garden robin. Robins famously follow gardeners about and grab the worms
## a spade turns up; here one flits in whenever a Wriggly Worm lies about in the open (or
## when you play Gran's Worm Fiddle, she perches on the stob and waits). She lands, hops
## in little two-footed bounds with her head cocked, pecks, grabs the worm and flies off
## with it dangling. Run at her (or walk right up) and she startles, and drops the worm if
## she had it. Perched on the fiddle she is bold: only a sprint scares her off.
## Spawned and limited by RobinWatch. Plumage: robin.gdshader.

enum State { FLY_IN, PERCH, GROUND, PECK, FLY_OFF }

const SCALE := 1.5              ## a touch bigger than life so you can see her
const HOP_TIME := 0.2
const HOP_LEN := 0.32
const PERCH_SEE := 7.0          ## metres from the stob she spots a worm
const SHADER := preload("res://scripts/shaders/robin.gdshader")

var state := State.FLY_IN
var target: WoodLog = null      ## the worm she's after
var perch: WormFiddleSpot = null
var carrying := false
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _dur := 1.0
var _wait := 0.0
var _hops := 0
var _flap := 0.0
var _away := Vector3.FORWARD
var _body: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
var _beak_worm: MeshInstance3D
var _mats: Array[ShaderMaterial] = []
var _spot_wait := 0.0


## Pure (tested): how close you can get before she flies. Perched on a stob she only minds
## a sprinting farmer; on the ground a walk closer than 2.2 m or a run within 4 m does it.
static func flee_distance(perched: bool, player_speed: float) -> float:
	var running := player_speed > 6.5
	if perched:
		return 2.0 if running else 0.0
	return 4.0 if running else 2.2


## Pure (tested): which worm she goes for: the nearest within `reach` of her that is not
## right under the farmer's nose (>= 2.5 m from you). -1 = none.
static func pick_worm(from: Vector3, worms: Array, player_pos: Vector3, reach: float) -> int:
	var best := -1
	var best_d := reach
	for i in worms.size():
		var w: Vector3 = worms[i]
		if Vector2(w.x - player_pos.x, w.z - player_pos.z).length() < 2.5:
			continue
		var d := Vector2(w.x - from.x, w.z - from.z).length()
		if d <= best_d:
			best_d = d
			best = i
	return best


## Pure (tested): a swooping flight path from a to b with an apex `h` above the straight line.
static func arc(a: Vector3, b: Vector3, h: float, t: float) -> Vector3:
	var tt := clampf(t, 0.0, 1.0)
	var mid := (a + b) * 0.5 + Vector3(0, h, 0)
	return a.lerp(mid, tt).lerp(mid.lerp(b, tt), tt)


func _ready() -> void:
	add_to_group("robin")
	_build()
	scale = Vector3.ONE * SCALE


## Fly in from `start` to land at `land` (on the ground, or on a stob's top).
func fly_in(start: Vector3, land: Vector3, onto: WormFiddleSpot = null) -> void:
	global_position = start
	perch = onto
	_go(start, land, 1.6, 2.5)
	state = State.FLY_IN
	Sfx.play_on(self, "flap", 1.4)


func _go(a: Vector3, b: Vector3, dur: float, h: float) -> void:
	_from = a
	_to = b
	_t = 0.0
	_dur = dur
	_flap_h = h
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	if d.length() > 0.05:
		rotation.y = atan2(d.x, d.z)

var _flap_h := 2.0


func _player() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("player") as CharacterBody3D


func _worm_ok(w: WoodLog) -> bool:
	return w != null and is_instance_valid(w) and not w.is_queued_for_deletion() and not w.carried and w.item_id == "worm"


func _process(delta: float) -> void:
	var p := _player()
	if p != null and state != State.FLY_OFF and state != State.FLY_IN:
		var dist := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if dist < flee_distance(state == State.PERCH, Vector2(p.velocity.x, p.velocity.z).length()):
			startle(p.global_position)
	match state:
		State.FLY_IN:
			_fly(delta, true)
		State.PERCH:
			_perch_tick(delta)
		State.GROUND:
			_ground_tick(delta)
		State.PECK:
			_peck_tick(delta)
		State.FLY_OFF:
			_fly(delta, false)
	_animate(delta)


func _fly(delta: float, landing: bool) -> void:
	_t += delta / _dur
	global_position = arc(_from, _to, _flap_h, _t)
	_flap = 1.0
	if _t < 1.0:
		return
	if not landing:
		queue_free()
		return
	_flap = 0.0
	Sfx.play_on(self, "peep", 1.1 + randf() * 0.2)
	if perch != null and is_instance_valid(perch) and global_position.distance_to(perch_point(perch)) < 0.2:
		state = State.PERCH
		_wait = 1.0
	else:
		state = State.GROUND
		_wait = 0.4


static func perch_point(f: WormFiddleSpot) -> Vector3:
	return f.global_position + Vector3(0, 0.84, 0)


func _loose_worms() -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("pickup"):
		var w := n as WoodLog
		if _worm_ok(w) and w._worm_sink < 0.0 and w.linear_velocity.length() < 1.0:
			out.append(w)
	return out


func _perch_tick(delta: float) -> void:
	if perch == null or not is_instance_valid(perch):
		_leave()
		return
	global_position = perch_point(perch)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	# Sing now and then while waiting; give up if the fiddling stops for good.
	if randf() < 0.12:
		Sfx.play_on(self, "whistle", 1.3 + randf() * 0.4)
		_head.rotation.x = -0.4
	if not perch.fiddling() and randf() < 0.15:
		_leave()
		return
	if target == null or not _worm_ok(target):
		var ws := _loose_worms()
		var pts: Array = []
		for w in ws:
			pts.append(w.global_position)
		var p := _player()
		var i := pick_worm(global_position, pts, p.global_position if p != null else Vector3.INF, PERCH_SEE)
		if i >= 0:
			target = ws[i]
			_spot_wait = 0.9   # head cock... then she goes
			FX.float_text(get_parent(), global_position + Vector3(0, 0.4, 0), "!", Color(0.95, 0.5, 0.2))
	if target != null:
		_spot_wait -= 0.5
		if _spot_wait <= 0.0 and _worm_ok(target):
			var land := _near(target.global_position, 0.55)
			_go(global_position, land, 0.6, 0.8)
			state = State.FLY_IN
			Sfx.play_on(self, "flap", 1.6)


## A spot on the ground `r` metres from `at`, toward where she is now.
func _near(at: Vector3, r: float) -> Vector3:
	var d := Vector3(global_position.x - at.x, 0, global_position.z - at.z)
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	var g := at + d * r
	g.y = Critter.ground_y(g.x, g.z)
	return g


func _ground_tick(delta: float) -> void:
	if not _worm_ok(target):
		# Nothing to eat here (or someone beat her to it): look for another, else go.
		var ws := _loose_worms()
		var pts: Array = []
		for w in ws:
			pts.append(w.global_position)
		var p := _player()
		var i := pick_worm(global_position, pts, p.global_position if p != null else Vector3.INF, 6.0)
		if i < 0:
			if perch != null and is_instance_valid(perch) and perch.fiddling():
				_go(global_position, perch_point(perch), 0.7, 0.9)
				state = State.FLY_IN
			else:
				_leave()
			return
		target = ws[i]
	_wait -= delta
	if _wait > 0.0:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() < 0.28:
		state = State.PECK
		_t = 0.0
		rotation.y = atan2(to.x, to.z)
		return
	# One two-footed hop toward it, then a pause with the head cocked.
	var step := minf(HOP_LEN, to.length() - 0.2)
	var land := global_position + to.normalized() * step
	land.y = Critter.ground_y(land.x, land.z)
	_go(global_position, land, HOP_TIME, 0.12)
	_hops += 1
	state = State.GROUND
	_hop_t = 0.0
	_wait = HOP_TIME + (randf_range(0.35, 0.8) if _hops % 3 == 0 else 0.05)

var _hop_t := 1.0


func _peck_tick(delta: float) -> void:
	_t += delta
	if not _worm_ok(target):
		state = State.GROUND
		_wait = 0.3
		return
	if _t < 0.55:
		return
	# Got it: the worm comes up out of the grass in her beak.
	FX.burst(get_parent(), target.global_position, Color(0.32, 0.22, 0.12), 5, 0.04, 1.2, -6.0, "box", 60.0)
	target.queue_free()
	target = null
	carrying = true
	_beak_worm.visible = true
	var g := get_node_or_null("/root/Game") as GameState
	if g != null:
		g.say(["A robin hops in and pinches your worm. The cheek of it!", "Robin: 1, Farmer: 0. She flies off with your bait.", "Gran always said robins were worse than hens."][randi() % 3])
	_leave()


## Flap off up and away (from the farmer if they're about), then vanish.
func _leave() -> void:
	var p := _player()
	var away := Vector3(randf() - 0.5, 0, randf() - 0.5)
	if p != null:
		away = global_position - p.global_position
		away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	_go(global_position, global_position + away * 16.0 + Vector3(0, 9.0, 0), 2.6, 1.0)
	state = State.FLY_OFF
	Sfx.play_on(self, "flap", 1.3)


## Scared off: wings whirr, a little "tik-tik" alarm, and a worm in the beak falls.
func startle(from: Vector3) -> void:
	if state == State.FLY_OFF:
		return
	if carrying:
		carrying = false
		_beak_worm.visible = false
		var g := get_node_or_null("/root/Game") as GameState
		if g != null:
			Boulder.spawn_ore(get_parent(), g, "worm", global_position + Vector3(0, 0.15, 0), Vector3(0, 1.5, 0), 0.0)
	Sfx.play_on(self, "tick", 1.8)
	FX.burst(get_parent(), global_position + Vector3(0, 0.15, 0), Color(0.55, 0.42, 0.28), 3, 0.03, 1.0, -3.0, "box", 90.0)
	for m in _mats:
		m.set_shader_parameter("alarm", 1.0)
	var away := global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	_go(global_position, global_position + away * 14.0 + Vector3(0, 7.0, 0), 2.0, 1.5)
	state = State.FLY_OFF


func _animate(delta: float) -> void:
	_hop_t += delta
	# Wings: a blur of beats in flight, folded at rest with the odd flick.
	var beat := sin(Time.get_ticks_msec() * 0.06) if _flap > 0.0 else 0.0
	for i in _wings.size():
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = side * (0.15 + (0.9 + 0.7 * beat) * _flap)
	# Tilt: nose down to peck, a bob on each hop, body level in flight.
	var tilt := 0.0
	if state == State.PECK:
		tilt = 0.6 * absf(sin(_t * 11.0))
	elif state == State.GROUND and _hop_t < HOP_TIME:
		tilt = -0.2
	_body.rotation.x = lerpf(_body.rotation.x, tilt, minf(1.0, delta * 18.0))
	# The head cocks from side to side, listening for worms.
	if state == State.GROUND or state == State.PERCH:
		var k := floorf(Time.get_ticks_msec() * 0.0013 + float(get_instance_id() % 7))
		_head.rotation.z = lerpf(_head.rotation.z, 0.45 * (fmod(k, 3.0) - 1.0), minf(1.0, delta * 9.0))
		_head.rotation.x = lerpf(_head.rotation.x, 0.0, delta * 2.0)
	# Ground hops move along the short arc.
	if state == State.GROUND and _t < 1.0:
		_t += delta / _dur
		global_position = arc(_from, _to, _flap_h, _t)
	if _beak_worm.visible:
		_beak_worm.rotation.x = 1.3 + sin(Time.get_ticks_msec() * 0.02) * 0.35


func _robin_mat(part: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("part", part)
	m.set_shader_parameter("puff", 0.4)
	_mats.append(m)
	return m


func _build() -> void:
	_body = Node3D.new()
	_body.position.y = 0.075
	add_child(_body)
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	sm.radial_segments = 14
	sm.rings = 8
	body.mesh = sm
	body.material_override = _robin_mat(0.0)
	body.scale = Vector3(1.0, 0.95, 1.25)
	_body.add_child(body)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.055, 0.05)
	_body.add_child(_head)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.04
	hm.height = 0.08
	hm.radial_segments = 12
	hm.rings = 6
	head.mesh = hm
	head.material_override = _robin_mat(1.0)
	_head.add_child(head)
	for sx in [-1.0, 1.0]:
		var eye := Art.sphere(0.008, Color(0.04, 0.03, 0.03), 4, 6)
		eye.position = Vector3(sx * 0.027, 0.012, 0.024)
		_head.add_child(eye)
		var glint := Art.sphere(0.003, Color(1, 1, 1), 3, 4)
		glint.position = Vector3(sx * 0.03, 0.016, 0.029)
		_head.add_child(glint)
	var beak := Art.cylinder(0.0, 0.009, 0.028, Color(0.16, 0.13, 0.1), 6)
	beak.rotation.x = PI * 0.5
	beak.position = Vector3(0, -0.002, 0.048)
	_head.add_child(beak)
	# A worm in the beak, hidden until she grabs one.
	_beak_worm = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008
	cm.bottom_radius = 0.008
	cm.height = 0.12
	cm.rings = 10
	cm.radial_segments = 5
	_beak_worm.mesh = cm
	var wm := ShaderMaterial.new()
	wm.shader = WoodLog.WORM_SHADER
	wm.set_shader_parameter("length_m", 0.12)
	wm.set_shader_parameter("wiggle", 2.0)
	_beak_worm.material_override = wm
	_beak_worm.position = Vector3(0, -0.02, 0.07)
	_beak_worm.visible = false
	_head.add_child(_beak_worm)
	# Tail cocked up, robin-style; wings folded at the sides.
	var tail := Art.box(Vector3(0.04, 0.008, 0.07), Color(0.36, 0.28, 0.17))
	tail.position = Vector3(0, 0.02, -0.085)
	tail.rotation.x = -0.5
	_body.add_child(tail)
	for sx in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(sx * 0.046, 0.025, 0.0)
		_body.add_child(pivot)
		var wing := Art.box(Vector3(0.01, 0.042, 0.085), Color(0.36, 0.28, 0.17))
		wing.position = Vector3(sx * 0.003, -0.016, -0.018)
		wing.rotation.x = 0.25   # tips sweep back and down over the tail
		var tip := Art.box(Vector3(0.011, 0.02, 0.05), Color(0.28, 0.22, 0.14))
		tip.position = Vector3(0, -0.012, -0.05)
		wing.add_child(tip)
		pivot.add_child(wing)
		_wings.append(pivot)
		var leg := Art.cylinder(0.004, 0.004, 0.05, Color(0.35, 0.26, 0.22), 4)
		leg.position = Vector3(sx * 0.02, 0.022, 0.0)
		add_child(leg)
	for m in find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
