class_name Deer
extends Node3D
## One meadow deer. It grazes with its head down, looks up to check, and notices you by sight,
## sound and smell. Spook it and the herd bounds away, white tails flashing. A calm deer drops
## to one suction-cup arrow; a nervous one needs two. Nobody is hurt: it flops over seeing
## stars, leaves its picnic behind and trots home tomorrow.

const FLEE_SPEED := 10.5
const FLEE_TIME := 3.6
const BOUND_RATE := 1.55          ## bounds per second
const BOUND_HEIGHT := 0.75
const WALK := 1.15
const BAIT_RANGE := 26.0          ## how far off a deer can smell a bait pile
const BAIT_STAND := 1.05
const BITE_EVERY := 4.5
const GRIT := 2
const FLOP_TIME := 2.8
const HIT_RADIUS := 0.62

var herd: DeerHerd
var game: GameState
var index := 0
var stag := false
var rig: AnimalRig
var state := "graze"             ## graze, flee, flop, gone
var t := 0.0
var grit := GRIT
var heading := 0.0
var awareness := 0.0
var why := ""
var head_down := true
var eating: Node3D = null        ## the bait pile we are munching
var flee_dir := Vector3.FORWARD
var _head_t := 2.0
var _wait := 1.0
var _target := Vector3.ZERO
var _bound := 0.0
var _flag := 0.0
var _flinch := 0.0
var _bite_t := BITE_EVERY
var _mark: Label3D
var _shadow: Node3D
var _stars: Node3D
var _roll := 1.0


## Pure (tested): grit knocked off. An unsuspecting deer goes down in one.
static func grit_cost(s: String, aware: float) -> int:
	if s == "flop" or s == "gone":
		return 0
	if s == "graze" and aware < DeerSenses.PERK_AT:
		return GRIT
	return 1


## Pure (tested): what a flopped deer leaves behind.
static func drops(is_stag: bool, clean: bool, roll: float) -> Array:
	var d: Array = [{"item": "venison", "amount": 2 if clean else 1}, {"item": "deer_hide", "amount": 1}]
	if is_stag:
		d.append({"item": "antler", "amount": 2 if roll < 0.3 else 1})
	return d


## Pure (tested): height of a bound at `phase` strides. A short touch-down, then a long float.
static func bound_height(phase: float) -> float:
	var f := fposmod(phase, 1.0)
	if f < 0.18:
		return 0.0
	return sin((f - 0.18) / 0.82 * PI) * BOUND_HEIGHT


## Pure (tested): may a deer set foot here?
static func walkable(x: float, z: float) -> bool:
	return not Terrain.is_water(x, z) and Vector2(x, z).length() < Terrain.FLAT_RADIUS + 6.0 \
		and not Glowcap.contains(x, z, -1.5) \
		and not (z > -11.0 and absf(x) < 34.0) and not (z > 11.0 and x > -50.0)   # not the farm, not the town


func _ready() -> void:
	add_to_group("deer")
	rig = AnimalRig.make("stag" if stag else "deer", index)
	add_child(rig)
	if not stag:
		rig.scale = Vector3.ONE * (0.9 if index % 2 == 0 else 0.82)
	_shadow = Critter.blob_shadow(0.6)
	add_child(_shadow)
	_mark = Art.label("", 110, Color(1.0, 0.85, 0.2))
	_mark.position.y = 2.35 if stag else 1.95
	add_child(_mark)
	_stars = Node3D.new()
	_stars.position = Vector3(0, 1.25, 0.2)
	add_child(_stars)
	for i in 4:
		_stars.add_child(Art.label("*", 150, Color(1.0, 0.88, 0.2) if i % 2 == 0 else Color.WHITE))
	_stars.visible = false


## A fresh morning (or a New Game): stand at `at`, calm.
func reset(at: Vector3, face: float) -> void:
	position = Vector3(at.x, Critter.ground_y(at.x, at.z), at.z)
	heading = face
	rotation.y = face
	grit = GRIT
	awareness = 0.0
	why = ""
	eating = null
	head_down = true
	_head_t = randf_range(1.5, 4.5)
	_wait = randf_range(0.5, 2.5)
	_target = position
	scale = Vector3.ONE
	if rig != null:
		rig.position = Vector3.ZERO
		rig.rotation = Vector3.ZERO
	_set_state("graze")


func hide_away() -> void:
	_set_state("gone")


func _set_state(s: String) -> void:
	state = s
	t = 0.0
	visible = s != "gone"
	if _mark != null:
		_mark.text = "!" if s == "flee" else ""
		_mark.modulate = Color(1.0, 0.4, 0.2) if s == "flee" else Color(1.0, 0.85, 0.2)
		_stars.visible = s == "flop"


func can_be_hit() -> bool:
	return state == "graze" or state == "flee"


## Arrow / pebble test against the barrel, neck and head (which dips when grazing).
func hit_by(p: Vector3) -> bool:
	var f := Vector3(sin(heading), 0, cos(heading))
	var lift := rig.position.y if rig != null else 0.0
	var mid := global_position + Vector3(0, 0.92 + lift, 0)
	var head := global_position + f * 0.78 + Vector3(0, (0.45 if head_down else 1.5) + lift, 0)
	return p.distance_to(mid - f * 0.18) < HIT_RADIUS or p.distance_to(mid + f * 0.3) < HIT_RADIUS * 0.85 \
		or p.distance_to(head) < HIT_RADIUS * 0.55


## `kind` is "arrow", "pebble", "swing" or "ram". Returns the grit it knocked off.
func take_hit(g: GameState, kind: String, from_vel: Vector3 = Vector3.ZERO) -> int:
	if not can_be_hit():
		return 0
	var cost := grit_cost(state, awareness)
	if kind == "pebble":
		cost = 1
	var clean := cost >= GRIT
	grit = maxi(0, grit - cost)
	_flinch = 0.3
	FX.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.72, 0.45, 0.24), 12, 0.08, 3.0, -7.0, "box", 150.0)
	_float_text("CLEAN BONK!" if clean else "BONK!", Color(0.5, 1.0, 0.6) if clean else Color.WHITE)
	Sfx.play_on(self, "boing", 0.7)
	var threat := global_position - from_vel
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	if pl != null:
		threat = pl.global_position
	if grit <= 0:
		_flop(g, clean, from_vel)
		if herd != null:
			herd.spook(threat, self)
	elif herd != null:
		g.say("The deer wobbles but stays on its hooves. One more!")
		herd.spook(threat)
	else:
		startle(threat)
	return cost


func _flop(g: GameState, clean: bool, from_vel: Vector3) -> void:
	_set_state("flop")
	eating = null
	var side := signf(from_vel.x * cos(heading) - from_vel.z * sin(heading))
	_roll = side if side != 0.0 else 1.0
	g.say("Down goes the deer, legs pedalling! It leaves its picnic behind." if not clean else "It never saw you. A perfect stalk - and a bigger picnic!")
	g.shake.emit(0.25)
	FX.hit_stop(get_tree(), 0.6)
	var k := 0
	for d in drops(stag, clean, randf()):
		for n in int(d["amount"]):
			var item := WoodLog.new()
			item.game = g
			item.item_id = d["item"]
			item.chunk_color = WoodLog.drop_color(item.item_id)
			(herd.get_parent() if herd != null else get_parent()).add_child(item)
			var a := k * 2.39
			item.global_position = global_position + Vector3(cos(a) * 0.4, 1.0 + 0.12 * k, sin(a) * 0.4)
			item.linear_velocity = Vector3(cos(a) * 1.8, 3.6, sin(a) * 1.8)
			item.angular_velocity = Vector3(sin(a) * 5.0, 3.0, cos(a) * 5.0)
			k += 1
	if herd != null:
		herd.taken(index)


## Bolt! Away from `threat`, with a little scatter so the herd fans out.
func startle(threat: Vector3) -> void:
	if not can_be_hit():
		return
	var away := global_position - threat
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3(sin(heading), 0, cos(heading))
	flee_dir = away.normalized().rotated(Vector3.UP, (index - 1) * 0.28)
	eating = null
	head_down = false
	awareness = 1.0
	_bound = -0.07 * index      # not all in lock-step
	_set_state("flee")


func _float_text(text: String, col: Color) -> void:
	var l := Art.label(text, 100, col)
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(0, 1.9, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


## What this deer picks up about the player right now: [rate, sense].
func sense(pl: Node3D) -> Array:
	if pl == null or pl.global_position.x > 200.0:
		return [0.0, ""]
	var to := pl.global_position - global_position
	var dist := Vector2(to.x, to.z).length()
	var speed := 0.0
	if pl is CharacterBody3D:
		speed = Vector2((pl as CharacterBody3D).velocity.x, (pl as CharacterBody3D).velocity.z).length()
	var car = pl.get("vehicle")
	if car != null:
		# An engine is all they hear; a parked car is just furniture.
		return [1.2, "hear"] if dist < 14.0 else [0.0, ""]
	var crouched: bool = pl.get("crouching") == true
	var cover: bool = pl.get("in_cover") == true
	if dist < DeerSenses.STARTLE_RANGE and not (crouched and speed < 2.6):
		return [9.0, "see"]
	var bearing := angle_difference(heading, atan2(to.x, to.z))
	var mask := Wind.MUD_MASK if float(pl.get("muddy_time") if pl.get("muddy_time") != null else 0.0) > 0.0 else 1.0
	var wind := Wind.dir_for(game.day)
	var r := DeerSenses.combine(DeerSenses.sight(dist, bearing, crouched, cover, speed, head_down),
		DeerSenses.hearing(dist, speed, crouched),
		DeerSenses.smell(Wind.scent_at(pl.global_position, global_position, wind, mask)))
	r[0] = DeerSenses.distracted(r[0], eating != null)
	return r


## One tick (also driven directly by tests and the screenshot director).
func step(delta: float, pl: Node3D) -> void:
	if state == "gone":
		return
	t += delta
	_flinch = maxf(0.0, _flinch - delta)
	var pose := {}
	var speed := 0.0
	match state:
		"graze":
			var felt := sense(pl)
			awareness = DeerSenses.step_awareness(awareness, felt[0], delta)
			if felt[1] != "":
				why = felt[1]
			if awareness >= 1.0:
				if herd != null:
					herd.spook(pl.global_position if pl != null else global_position - Vector3(0, 0, 1))
					herd.explain(why)
				else:
					startle(pl.global_position)
				return
			speed = _idle(delta, pose, pl)
			_mark.text = DeerSenses.mark_text(awareness, why)
			_mark.modulate = Color(1.0, 0.92, 0.4).lerp(Color(1.0, 0.45, 0.15), awareness)
		"flee":
			speed = _run(delta, pose)
			if t >= FLEE_TIME:
				awareness = 0.45
				head_down = false
				_head_t = randf_range(2.0, 3.5)
				_target = position
				_wait = 2.0
				rig.position.y = 0.0
				_set_state("graze")
		"flop":
			for i in _stars.get_child_count():
				var a := t * 5.0 + i * TAU / _stars.get_child_count()
				(_stars.get_child(i) as Node3D).position = Vector3(cos(a) * 0.45, sin(a * 2.0) * 0.08, sin(a) * 0.45)
			speed = 4.0 if t < FLOP_TIME * 0.6 else 0.0   # pedalling thin air
			var fade := clampf((FLOP_TIME - t) / 0.5, 0.0, 1.0)
			scale = Vector3.ONE * maxf(fade, 0.05)
			if t >= FLOP_TIME:
				FX.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.55, 0.85, 0.35), 18, 0.12, 2.6, -2.0, "box", 180.0)
				_set_state("gone")
				return
	var want_roll := _roll * PI * 0.5 if state == "flop" else 0.0
	rig.rotation.z = lerp_angle(rig.rotation.z, want_roll, minf(1.0, 9.0 * delta))
	if state == "flop":
		rig.position.y = lerpf(rig.position.y, 0.25, minf(1.0, 8.0 * delta))
	rig.position.x = sin(_flinch * 70.0) * _flinch * 0.22
	rotation.y = heading
	rig.animate(delta, speed, pose)
	# The white flag: up and flashing when alarmed.
	var flag_want := 1.0 if state == "flee" else (0.5 if awareness >= DeerSenses.PERK_AT else 0.0)
	_flag = lerpf(_flag, flag_want, minf(1.0, 9.0 * delta))
	if rig.tail != null:
		rig.tail.rotation.x += _flag * 1.9


## Calm life: wander a step, graze, look up now and then, drift towards food.
func _idle(delta: float, pose: Dictionary, pl: Node3D) -> float:
	if awareness >= DeerSenses.PERK_AT:
		# Frozen, head high, staring. One hoof stamps.
		head_down = false
		pose["alert"] = true
		if pl != null:
			var to := pl.global_position - global_position
			_face(to, delta, 3.0)
		if rig.legs.size() > 1:
			rig.position.y = 0.0
		return 0.0
	_head_t -= delta
	if _head_t <= 0.0:
		head_down = not head_down
		_head_t = randf_range(2.8, 5.5) if head_down else randf_range(1.2, 2.4)
	var bait := _find_bait()
	if bait != null:
		return _go_eat(delta, pose, bait)
	eating = null
	if _wait > 0.0:
		_wait -= delta
		pose["graze"] = head_down
		pose["chew"] = true
		pose["alert"] = not head_down
		return 0.0
	var gap := _target - position
	gap.y = 0.0
	if gap.length() < 0.35:
		_wait = randf_range(2.5, 6.5)
		var home := herd.glade if herd != null else Vector2(position.x, position.z)
		var a := randf() * TAU
		var pick := Vector3(home.x + cos(a) * randf_range(0.6, 5.0), position.y, home.y + sin(a) * randf_range(0.6, 4.0))
		if walkable(pick.x, pick.z):
			_target = pick
		return 0.0
	head_down = false
	var dir := gap.normalized()
	_face(dir, delta, 4.0)
	_move(dir * WALK * delta)
	return WALK


func _find_bait() -> BaitSpot:
	if not is_inside_tree():
		return null
	return BaitSpot.nearest(get_tree(), global_position, BAIT_RANGE)


func _go_eat(delta: float, pose: Dictionary, bait: BaitSpot) -> float:
	# Each deer takes its own side of the pile.
	var spot := bait.global_position + Vector3(sin(index * 2.2), 0, cos(index * 2.2)) * BAIT_STAND
	var gap := spot - global_position
	gap.y = 0.0
	if gap.length() > 0.25:
		eating = null
		head_down = false
		var dir := gap.normalized()
		_face(dir, delta, 4.0)
		_move(dir * WALK * 1.35 * delta)
		return WALK * 1.35
	_face(bait.global_position - global_position, delta, 5.0)
	if eating == null:
		# Just arrived: muzzle straight into the turnips.
		_bite_t = BITE_EVERY * (0.5 + 0.25 * index)
		head_down = true
		_head_t = randf_range(3.5, 6.0)
	eating = bait
	pose["graze"] = head_down
	pose["chew"] = true
	pose["alert"] = not head_down
	pose["happy"] = true
	if head_down:
		_bite_t -= delta
		if _bite_t <= 0.0:
			_bite_t = BITE_EVERY
			bait.bite(game)
	return 0.0


func _run(delta: float, pose: Dictionary) -> float:
	var before := _bound
	_bound += delta * BOUND_RATE
	pose["gallop"] = true
	var h := bound_height(_bound) if _bound > 0.0 else 0.0
	pose["air"] = h > 0.12
	rig.position.y = h
	# Nose up on the way out of a bound, down on the way in.
	rig.rotation.x = lerpf(rig.rotation.x, cos(fposmod(_bound, 1.0) * PI) * -0.22 if h > 0.0 else 0.0, minf(1.0, 12.0 * delta))
	if floorf(_bound) > floorf(before) and _bound > 0.5:
		FX.burst(get_parent(), global_position + Vector3(0, 0.08, 0), Color(0.78, 0.7, 0.5), 7, 0.11, 1.6, -2.0, "sphere", 110.0)
		Sfx.play_on(self, "thud", 1.9)
	var speed := FLEE_SPEED * clampf(t / 0.35, 0.3, 1.0) * clampf((FLEE_TIME - t) / 0.8, 0.25, 1.0)
	flee_dir = _steer(flee_dir)
	_face(flee_dir, delta, 9.0)
	_move(flee_dir * speed * delta)
	if t >= FLEE_TIME - delta:
		rig.rotation.x = 0.0
	return speed


## Turn away from water, the farm, the edge of the meadow and anything solid.
func _steer(dir: Vector3) -> Vector3:
	var turn := 1.0 if index % 2 == 0 else -1.0
	for k in 9:
		var a := (int((k + 1) / 2.0)) * 0.55 * (turn if k % 2 == 1 else -turn)
		var d := dir.rotated(Vector3.UP, a)
		var ahead := position + d * 2.4
		if not walkable(ahead.x, ahead.z) or _blocked(d):
			continue
		return d
	return -dir


func _blocked(d: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var a := global_position + Vector3(0, 0.7, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * 2.2))
	if hit.is_empty():
		return false
	var col: Object = hit["collider"]
	return not (col is Terrain or col is CharacterBody3D or col is RigidBody3D or (hit["normal"] as Vector3).y > 0.6)


func _face(dir: Vector3, delta: float, rate: float) -> void:
	if Vector2(dir.x, dir.z).length() > 0.05:
		heading = lerp_angle(heading, atan2(dir.x, dir.z), minf(1.0, rate * delta))


func _move(step_v: Vector3) -> void:
	var next := position + step_v
	if not walkable(next.x, next.z) and walkable(position.x, position.z):
		return
	position = Vector3(next.x, Critter.ground_y(next.x, next.z), next.z)
