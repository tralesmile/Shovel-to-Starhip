class_name FelledTrunk
extends Interactable
## The trunk of a felled tree: a heavy rigid body lying along the fall line (Valheim-style).
## It can be shoved and rolled, and the axe "bucks" it one section at a time: each section
## cuts free from the far end as a log you pick up (and can split into planks).
## The Interactable node slides along the trunk to the point nearest the player, so you can
## chop it from anywhere along its length. With any other tool in hand, E grabs the nearer end so
## you can drag the whole thing (it trails behind you and snags on things) to Gran's Sawmill.

const SECTION := 1.0         ## metres of trunk per log
const RADIUS := 0.27
const CUTS_PER_SECTION := 2  ## axe swings to free one log (1 with the Copper Axe)
const STUMP_GAP := 0.55      ## the butt end starts this far from the stump
const HITCH_BACK := 0.72     ## the end you hold sits this far behind you
const HITCH_LIFT := 0.48     ## and this high: the other end drags on the ground
const SNAG_GAP := 1.5        ## stuck this far from where it should be...
const SNAG_TIME := 0.55      ## ...for this long and you lose your grip
const GRAB_GRACE := 0.8      ## seconds to heave it into place first
const BARK_SHADER := preload("res://scripts/shaders/bark.gdshader")

var sections := 3
var cuts := 0
var game: GameState
var body: RigidBody3D
var _shape: CylinderShape3D
var _visual: Node3D
var _crown: Node3D
var _start: Transform3D
var hauler: Node3D = null    ## the farmer dragging it
var grab_sign := 1.0         ## which end he holds (+1 = the old tree top end)
var captured: Node3D = null  ## the sawmill has it
var _snag := 0.0
var _grab_age := 0.0
var _tail := Vector2.ZERO
var _puff := 0.0
var _rut_from := Vector3.INF
var _tracks: SkidMarks
var _scrape: AudioStreamPlayer
var _mats: Array[ShaderMaterial] = []
var tow_car: Car = null      ## run 96: chained to the back of the car
var tow_rider: Node = null   ## run 119: chained to the goat you ride
var _goat_pace := 1.0
var _tow_head := Vector2.ZERO
var _tow_rope := TowRules.ROPE
var _tow_slack := 0.0
var _tow_taut := false
var _tow_line: TowLine
var _dust_t := 0.0            ## run 130: drag dust timer
var _goat_dist := 0.0         ## run 127: metres hauled behind the goat this hook
var _tow_hop := 0.0           ## the chained end leaps up on a yank and settles


# ---------------------------------------------------------------- pure helpers (tested)

static func cuts_needed(upgraded: bool) -> int:
	return CUTS_PER_SECTION - 1 if upgraded else CUTS_PER_SECTION


## Pure: nearest point to `p` on the segment of length `length` centred at `centre` along unit `axis`.
static func closest_on_axis(centre: Vector3, axis: Vector3, length: float, p: Vector3) -> Vector3:
	var t := clampf((p - centre).dot(axis), -length * 0.5, length * 0.5)
	return centre + axis * t


## Pure: where the trunk centre rests for a tree at `base` that fell along `dir`.
static func rest_centre(base: Vector3, dir: Vector3, count: int) -> Vector3:
	return base + dir * (STUMP_GAP + count * SECTION * 0.5) + Vector3(0, RADIUS + 0.12, 0)


## run 130: ground height under the dragged tail end.
func tail_ground_y() -> float:
	return Terrain.height_at(_tail.x, _tail.y) + 0.12


## Pure: the basis whose local +z points along the fall line (towards the old tree top).
static func lie_basis(dir: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(dir.x, dir.z))


## Pure (tested): trailer-style towing. The held end goes to `hitch`; the far end follows,
## staying exactly `length` away on the side it was already on.
static func haul_pose(hitch: Vector2, tail: Vector2, length: float, fallback: Vector2) -> Dictionary:
	var d := tail - hitch
	var dir := d.normalized() if d.length() > 0.05 else fallback.normalized()
	var new_tail := hitch + dir * length
	return {"tail": new_tail, "centre": (hitch + new_tail) * 0.5, "dir": dir}


## Pure (tested): the longer the trunk, the slower you trudge.
static func haul_speed_mult(count: int) -> float:
	return clampf(0.82 - 0.09 * float(count), 0.5, 0.75)


## Pure (tested): which end is nearer to `p` (+1 or -1 along the axis).
static func nearer_end(centre: Vector3, along: Vector3, p: Vector3) -> float:
	return 1.0 if (p - centre).dot(along) >= 0.0 else -1.0


## Pure (tested): the basis whose local +z points along `along`, pitched up or down to match.
static func tilt_basis(along: Vector3) -> Basis:
	var z := along.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.001 else Vector3.RIGHT
	return Basis(x, z.cross(x), z)


## World position of one end (+1 or -1).
func end_point(sgn: float) -> Vector3:
	var c := body.global_position if body.is_inside_tree() else body.position
	return c + axis() * sgn * sections * SECTION * 0.5


# ---------------------------------------------------------------- dragging

func start_haul(who: Node3D) -> bool:
	if captured != null or hauler != null or sections <= 0:
		return false
	hauler = who
	grab_sign = nearer_end(body.global_position, axis(), who.global_position)
	var far := end_point(-grab_sign)
	_tail = Vector2(far.x, far.z)
	_snag = 0.0
	_grab_age = 0.0
	_rut_from = Vector3.INF
	body.sleeping = false
	body.gravity_scale = 0.0
	if who is PhysicsBody3D:
		body.add_collision_exception_with(who)
	Sfx.play_on(self, "creak", 0.7)
	FX.burst(self, end_point(grab_sign), Color(0.74, 0.64, 0.48), 10, 0.14, 1.6, -1.5, "sphere", 85.0)
	return true


func stop_haul(thud: bool = true) -> void:
	if hauler == null:
		return
	var who := hauler
	hauler = null
	body.gravity_scale = 1.0
	body.linear_velocity *= 0.3
	body.angular_velocity *= 0.3
	_stop_scrape()
	if who is PhysicsBody3D and is_instance_valid(who) and body.is_inside_tree():
		# Give him a moment to step clear before it turns solid to him again.
		var b := body
		get_tree().create_timer(0.7).timeout.connect(func():
			if is_instance_valid(b) and is_instance_valid(who) and hauler == null:
				b.remove_collision_exception_with(who))
	if thud and is_inside_tree():
		Sfx.play_on(self, "thud", 0.6)


func _haul_tick(delta: float) -> void:
	if not is_instance_valid(hauler):
		stop_haul(false)
		return
	_grab_age += delta
	body.sleeping = false
	var facing: float = hauler.get("face_yaw") if hauler.get("face_yaw") != null else hauler.rotation.y
	var fwd := Vector2(sin(facing), cos(facing))
	var me := Vector2(hauler.global_position.x, hauler.global_position.z)
	var hitch := me - fwd * HITCH_BACK
	var length := sections * SECTION
	var pose := haul_pose(hitch, _tail, length, -fwd)
	_tail = pose["tail"]
	var centre: Vector2 = pose["centre"]
	var dir: Vector2 = pose["dir"]
	var head_y := maxf(hauler.global_position.y, Terrain.height_at(hitch.x, hitch.y)) + HITCH_LIFT
	var tail_y := Terrain.height_at(_tail.x, _tail.y) + RADIUS + 0.03
	var want := Vector3(centre.x, (head_y + tail_y) * 0.5, centre.y)
	var along := Vector3(-dir.x * length, head_y - tail_y, -dir.y * length).normalized() * grab_sign
	var gap := _steer_to(want, along)
	# Caught on a tree or a wall?
	var flat_gap := Vector2(gap.x, gap.z).length()
	_snag = _snag + delta if flat_gap > SNAG_GAP and _grab_age > GRAB_GRACE else 0.0
	if _snag > SNAG_TIME or flat_gap > 4.0:
		var who := hauler
		if who.has_method("release_trunk"):
			who.release_trunk()
		else:
			stop_haul()
		if game != null:
			game.say("SNAG! The trunk caught on something. Grab it again and swing wide.")
		return
	_drag_effects(delta)


## Drive the body towards a centre and lie-along direction. Returns the gap still to close.
func _steer_to(want: Vector3, along: Vector3) -> Vector3:
	var gap := want - body.global_position
	body.linear_velocity = (gap * 16.0).limit_length(16.0 if tow_car != null else 11.0)
	var q := (tilt_basis(along) * body.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	var angle := q.get_angle()
	if angle > PI:
		angle -= TAU
	body.angular_velocity = (q.get_axis() * angle * 12.0).limit_length(10.0) if absf(angle) > 0.005 else Vector3.ZERO
	return gap


## Furrow, dirt puffs and a scraping rumble from the end on the ground.
func _drag_effects(delta: float) -> void:
	var speed := Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
	var at := end_point(-grab_sign)
	at.y = Terrain.height_at(at.x, at.z) + 0.03
	_puff -= delta
	if speed > 0.8 and _puff <= 0.0:
		_puff = 0.13
		FX.burst(self, at + Vector3(0, 0.05, 0), Color(0.74, 0.64, 0.48), 4, 0.14, 1.2, -0.8, "sphere", 80.0)
	if speed < 0.4:
		_rut_from = Vector3.INF
		_stop_scrape()
		return
	if _scrape == null:
		_scrape = AudioStreamPlayer.new()
		_scrape.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		_scrape.stream = Sfx.make_rumble()
		add_child(_scrape)
	if not _scrape.playing:
		_scrape.play()
	_scrape.volume_db = linear_to_db(clampf(speed / 7.0, 0.05, 0.55))
	_scrape.pitch_scale = 1.35 + clampf(speed / 10.0, 0.0, 0.5)
	if _tracks == null:
		_tracks = SkidMarks.new()
		add_child(_tracks)
	if _rut_from == Vector3.INF:
		_rut_from = at
	elif _rut_from.distance_to(at) >= 0.3:
		_tracks.add_segment(_rut_from, at, Color(0.34, 0.26, 0.14, 0.42))
		_rut_from = at


func _stop_scrape() -> void:
	if _scrape != null and _scrape.playing:
		_scrape.stop()


# ---------------------------------------------------------------- towing (run 96)

## Chain the nearer end to the car's hitch. The trunk skids along on its far end behind it.
func hook_car(c: Car) -> bool:
	if c == null or captured != null or hauler != null or tow_car != null or sections <= 0:
		return false
	tow_car = c
	grab_sign = nearer_end(body.global_position, axis(), c.global_position)
	var near := end_point(grab_sign)
	var far := end_point(-grab_sign)
	_tow_head = Vector2(near.x, near.z)
	_tail = Vector2(far.x, far.z)
	var h := c.hitch_pos()
	_tow_rope = maxf(TowRules.ROPE, Vector2(h.x - near.x, h.z - near.z).length())
	_tow_slack = 1.0
	_tow_taut = false
	_snag = 0.0
	_grab_age = 0.0
	_rut_from = Vector3.INF
	body.sleeping = false
	body.gravity_scale = 0.0
	TowLine.attach(c, self, body, TowRules.tow_top("trunk", sections, c.has_part("spring_hitch")))
	if _tow_line == null:
		_tow_line = TowLine.new()
		add_child(_tow_line)
	if is_inside_tree():
		FX.burst(self, near, Color(0.74, 0.64, 0.48), 8, 0.12, 1.4, -1.5, "sphere", 85.0)
	return true


## The player, if riding a goat within chain reach of this trunk with a Tow Chain and no axe out.
func _goat_rider(g: GameState) -> Node:
	if g.count("tow_chain") <= 0 or captured != null or hauler != null or tow_car != null or tow_rider != null or sections <= 0 or not is_inside_tree():
		return null
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.mount == null or p.mount.kind != Critter.Kind.GOAT:
		return null
	var n := end_point(nearer_end(body.global_position, axis(), p.global_position))
	if Vector2(p.global_position.x - n.x, p.global_position.z - n.z).length() > TowRules.HOOK_REACH:
		return null
	return p


## Run 119: chain the nearer end to the tail of the goat you are riding.
func hook_goat(p: Node) -> bool:
	if p == null or captured != null or hauler != null or tow_car != null or tow_rider != null or sections <= 0:
		return false
	tow_rider = p
	grab_sign = nearer_end(body.global_position, axis(), p.global_position)
	var near := end_point(grab_sign)
	var far := end_point(-grab_sign)
	_tow_head = Vector2(near.x, near.z)
	_tail = Vector2(far.x, far.z)
	var h := _goat_hitch()
	_tow_rope = maxf(TowRules.ROPE, Vector2(h.x - near.x, h.z - near.z).length())
	_tow_slack = 1.0
	_tow_taut = false
	_snag = 0.0
	_grab_age = 0.0
	_rut_from = Vector3.INF
	body.sleeping = false
	body.gravity_scale = 0.0
	if _tow_line == null:
		_tow_line = TowLine.new()
		add_child(_tow_line)
	if is_inside_tree():
		Sfx.play_on(self, "clang", 0.8)
		FX.burst(self, near, Color(0.74, 0.64, 0.48), 8, 0.12, 1.4, -1.5, "sphere", 85.0)
	return true


func _goat_yaw() -> float:
	return tow_rider.mount.rotation.y if tow_rider.mount != null else tow_rider.rotation.y


func _goat_hitch() -> Vector3:
	return TowRules.goat_hitch(tow_rider.global_position, _goat_yaw())


func unhook_goat() -> void:
	_goat_dist = 0.0
	if tow_rider == null:
		return
	if is_instance_valid(tow_rider):
		tow_rider.tow_pace = 1.0
	tow_rider = null
	body.gravity_scale = 1.0
	body.linear_velocity *= 0.35
	body.angular_velocity *= 0.3
	_stop_scrape()
	if _tow_line != null:
		_tow_line.visible = false


func _goat_tick(delta: float) -> void:
	var p = tow_rider
	if not is_instance_valid(p) or p.mount == null:
		unhook_goat()
		return
	_grab_age += delta
	body.sleeping = false
	var h3 := _goat_hitch()
	_tow_rope = move_toward(_tow_rope, TowRules.ROPE, 1.2 * delta)
	var step := TowRules.head_step(_tow_head, Vector2(h3.x, h3.z), _tow_rope)
	_tow_head = step["head"]
	_tow_taut = step["taut"]
	p.tow_pace = move_toward(p.tow_pace, TowRules.goat_trunk_pace(sections) if _tow_taut else 1.0, (1.4 if _tow_taut else 0.9) * delta)
	var j := TowRules.jerk(step["pulled"], delta, _tow_slack)
	_tow_slack = 0.0 if step["pulled"] > 0.0 else _tow_slack + delta
	if j > TowRules.JERK_FREE:
		p.tow_pace = minf(p.tow_pace, 0.3)
		_tow_hop = maxf(_tow_hop, minf(0.55, j * 0.045))
		if is_inside_tree():
			Sfx.play_on(self, "clang", clampf(1.25 - j * 0.03, 0.8, 1.2))
			Sfx.play_on(p.mount, "blip", 0.7)
			FX.burst(self, end_point(grab_sign), Color(0.62, 0.5, 0.34), int(clampf(j * 1.5, 4.0, 14.0)), 0.1, 2.2, -4.0, "box", 110.0)
		if game != null:
			game.shake.emit(clampf(j * 0.025, 0.04, 0.2))
		if p.has_method("tow_rumble"):
			p.tow_rumble(j)
	var length := sections * SECTION
	var fwd := Vector2(sin(_goat_yaw()), cos(_goat_yaw()))
	var pose := haul_pose(_tow_head, _tail, length, -fwd)
	_tail = pose["tail"]
	var centre: Vector2 = pose["centre"]
	var dir: Vector2 = pose["dir"]
	var speed := Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
	_goat_dist += speed * delta
	_dust_t -= delta
	var dgap := TowRules.drag_dust_gap(speed, _tow_taut)
	if dgap > 0.0 and _dust_t <= 0.0 and is_inside_tree():
		_dust_t = dgap
		FX.burst(self, Vector3(_tail.x, tail_ground_y(), _tail.y), Color(0.72, 0.62, 0.46, 0.8), 3, 0.2, 1.1, -0.6, "sphere", 60.0)
	_tow_hop = move_toward(_tow_hop, 0.0, 2.2 * delta)
	var head_y := Terrain.height_at(_tow_head.x, _tow_head.y) + RADIUS + TowRules.head_lift(_tow_taut, speed, Time.get_ticks_msec() * 0.001) + _tow_hop
	var tail_y := Terrain.height_at(_tail.x, _tail.y) + RADIUS + 0.03
	var want := Vector3(centre.x, (head_y + tail_y) * 0.5, centre.y)
	var along := Vector3(-dir.x * length, head_y - tail_y, -dir.y * length).normalized() * grab_sign
	var gap := _steer_to(want, along)
	var flat_gap := Vector2(gap.x, gap.z).length()
	_snag = _snag + delta if flat_gap > TowRules.SNAG_GAP and _grab_age > GRAB_GRACE else 0.0
	if TowRules.goat_trunk_pops(flat_gap, _snag):
		unhook_goat()
		Sfx.play_on(self, "boing", 0.6)
		if game != null:
			game.say("PING! The trunk snagged and the hook flew off the goat.")
			game.shake.emit(0.3)
		return
	_drag_effects(delta)


func unhook_car() -> void:
	if tow_rider != null:
		unhook_goat()
		return
	if tow_car == null:
		return
	TowLine.detach(tow_car, self, body)
	tow_car = null
	body.gravity_scale = 1.0
	body.linear_velocity *= 0.35
	body.angular_velocity *= 0.3
	_stop_scrape()
	if _tow_line != null:
		_tow_line.visible = false


func _tow_tick(delta: float) -> void:
	if not is_instance_valid(tow_car) or tow_car.towing != self:
		if is_instance_valid(tow_car):
			TowLine.detach(tow_car, self, body)
		tow_car = null   # the car went away (or took another load): just drop the chain
		if _tow_line != null:
			_tow_line.visible = false
		body.gravity_scale = 1.0
		_stop_scrape()
		return
	_grab_age += delta
	body.sleeping = false
	var spring := tow_car.has_part("spring_hitch")
	var h3 := tow_car.hitch_pos()
	var hitch := Vector2(h3.x, h3.z)
	_tow_rope = move_toward(_tow_rope, TowRules.ROPE, 1.2 * delta)   # winds in to its proper length
	var step := TowRules.head_step(_tow_head, hitch, _tow_rope)
	_tow_head = step["head"]
	_tow_taut = step["taut"]
	var j := TowRules.jerk(step["pulled"], delta, _tow_slack)
	_tow_slack = 0.0 if step["pulled"] > 0.0 else _tow_slack + delta
	if j > TowRules.JERK_FREE:
		_tow_yank(TowRules.felt(j, spring), j)
	var length := sections * SECTION
	var fwd := Vector2(sin(tow_car.heading), cos(tow_car.heading))
	var pose := haul_pose(_tow_head, _tail, length, -fwd)
	_tail = pose["tail"]
	var centre: Vector2 = pose["centre"]
	var dir: Vector2 = pose["dir"]
	var speed := Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
	_tow_hop = move_toward(_tow_hop, 0.0, 2.2 * delta)
	var head_y := Terrain.height_at(_tow_head.x, _tow_head.y) + RADIUS + TowRules.head_lift(_tow_taut, speed, Time.get_ticks_msec() * 0.001) + _tow_hop
	var tail_y := Terrain.height_at(_tail.x, _tail.y) + RADIUS + 0.03
	var want := Vector3(centre.x, (head_y + tail_y) * 0.5, centre.y)
	var along := Vector3(-dir.x * length, head_y - tail_y, -dir.y * length).normalized() * grab_sign
	var gap := _steer_to(want, along)
	var flat_gap := Vector2(gap.x, gap.z).length()
	_snag = _snag + delta if flat_gap > TowRules.SNAG_GAP and _grab_age > GRAB_GRACE else 0.0
	if _snag > TowRules.snag_limit(spring) or flat_gap > 5.0:
		var c := tow_car
		unhook_car()
		c.yank(8.0 * (0.5 if spring else 1.0))
		Sfx.play_on(self, "boing", 0.6)
		if game != null:
			game.say("PING! The trunk snagged and the hook flew off. Back up and chain it again." + ("" if spring else "  (A Spring Hitch holds on longer.)"))
			game.shake.emit(0.35)
		return
	_drag_effects(delta)


## The chain snapped tight: the trunk lurches, bounces, sheds bark dust; the car dips.
func _tow_yank(felt: float, raw: float) -> void:
	tow_car.yank(felt)
	_tow_hop = maxf(_tow_hop, minf(0.55, raw * 0.045))
	if not is_inside_tree():
		return
	Sfx.play_on(self, "clang", clampf(1.25 - raw * 0.03, 0.8, 1.2))
	if raw > 6.0:
		Sfx.play_on(self, "thud", 0.7)
	FX.burst(self, end_point(grab_sign), Color(0.62, 0.5, 0.34), int(clampf(raw * 1.5, 4.0, 18.0)), 0.1, 2.2, -4.0, "box", 110.0)
	if game != null:
		game.shake.emit(clampf(raw * 0.03, 0.05, 0.3))
	_visual.scale = Vector3(1.08, 0.92, 1.0)
	var tw := _visual.create_tween()
	tw.tween_property(_visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if tow_rider != null and is_instance_valid(tow_rider) and _tow_line != null and body != null:
		var gb := end_point(grab_sign)
		_tow_line.draw(_goat_hitch(), gb, _tow_rope, Terrain.height_at(gb.x, gb.z) + 0.06, _tow_taut, delta)
	if tow_car != null and is_instance_valid(tow_car) and _tow_line != null and body != null:
		var b := end_point(grab_sign)
		_tow_line.draw(tow_car.hitch_pos(), b, _tow_rope, Terrain.height_at(b.x, b.z) + 0.06, _tow_taut, delta)


# ---------------------------------------------------------------- on the sawmill

## The sawmill takes it: no physics, no prompt, no more dragging.
func capture(by: Node3D) -> void:
	var tip := TowRules.goat_trunk_tip(_goat_dist, sections) if tow_rider != null else 0
	var goat = tow_rider.mount if tip > 0 and is_instance_valid(tow_rider) else null
	unhook_car()
	if tip > 0:
		_goat_tip(tip, goat)
	if hauler != null:
		if hauler.has_method("release_trunk"):
			hauler.release_trunk()
		else:
			stop_haul(false)
	captured = by
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	remove_from_group("interactable")
	remove_from_group("trunk")
	if _crown != null:
		if is_inside_tree():
			FX.burst(self, body.global_position + axis() * (sections * SECTION * 0.5 + 0.9), Color(0.16, 0.62, 0.42), 28, 0.13, 3.2, -3.0, "box", 150.0)
			Sfx.play_on(self, "rustle", 0.8)
		_crown.queue_free()
		_crown = null


## Run 127: the goat's tip for hauling a trunk all the way to the sawmill.
func _goat_tip(tip: int, goat) -> void:
	if game != null:
		game.earn(tip)
		game.say("Timber by goat! She earned a $%d tip and wants everyone to know." % tip)
	if is_inside_tree() and goat != null and is_instance_valid(goat):
		Sfx.play_on(goat, "blip", 1.3)
		if goat.has_method("_hearts_burst"):
			goat._hearts_burst(3)
		if goat.has_method("pride"):
			goat.pride()
		if game != null:
			game.shake.emit(0.08)
	_goat_dist = 0.0


## Hide everything on the far side of a world-space plane (the saw blade).
func set_clip(normal: Vector3, d: float) -> void:
	for m in _mats:
		m.set_shader_parameter("clip_plane", Vector4(normal.x, normal.y, normal.z, d))


## The sawmill has cut it all up.
func used_up() -> void:
	sections = 0
	queue_free()


# ---------------------------------------------------------------- build

## Call before adding to the tree.
func setup(base: Vector3, dir: Vector3, count: int, g: GameState) -> void:
	sections = maxi(count, 1)
	game = g
	_start = Transform3D(lie_basis(dir), rest_centre(base, dir, sections))


func _ready() -> void:
	add_to_group("trunk")
	interact_radius = 1.5
	body = RigidBody3D.new()
	body.top_level = true
	body.mass = 45.0
	body.linear_damp = 1.2
	body.angular_damp = 3.5
	var phys := PhysicsMaterial.new()
	phys.friction = 0.9
	phys.bounce = 0.12
	body.physics_material_override = phys
	var cs := CollisionShape3D.new()
	_shape = CylinderShape3D.new()
	_shape.radius = RADIUS
	cs.shape = _shape
	cs.rotation.x = PI * 0.5
	body.add_child(cs)
	add_child(body)
	body.global_transform = _start
	position = _start.origin
	_visual = Node3D.new()
	body.add_child(_visual)
	_rebuild()
	_build_crown()


## Bark, knots and pale cut rings, rebuilt each time a section comes off.
func _rebuild() -> void:
	var length := sections * SECTION
	_shape.height = length
	for c in _visual.get_children():
		c.queue_free()
	var bark := Color(0.45, 0.29, 0.18)
	_mats.clear()
	var trunk := Art.cylinder(RADIUS * 0.94, RADIUS, length, bark, 11)
	trunk.material_override = _bark_material(bark, 0, 1.0)
	(trunk.mesh as CylinderMesh).cap_top = false
	(trunk.mesh as CylinderMesh).cap_bottom = false
	trunk.rotation.x = PI * 0.5
	_visual.add_child(trunk)
	# Darker bark bands mark where each log will come free.
	for k in range(1, sections):
		var band := Art.cylinder(RADIUS * 1.04, RADIUS * 1.04, 0.05, bark.darkened(0.35), 11)
		band.material_override = _bark_material(bark.darkened(0.35), 0, 2.0)
		(band.mesh as CylinderMesh).cap_top = false
		(band.mesh as CylinderMesh).cap_bottom = false
		band.rotation.x = PI * 0.5
		band.position.z = -length * 0.5 + k * SECTION
		_visual.add_child(band)
	for s in [-1.0, 1.0]:
		var r := RADIUS * (0.94 if s > 0.0 else 1.0)
		var cap := Art.cylinder(r, r, 0.02, bark, 11)
		cap.material_override = _bark_material(bark, 1, 3.0 + s)
		cap.rotation.x = PI * 0.5
		cap.position.z = s * (length * 0.5)
		_visual.add_child(cap)
	# A snapped branch stub or two.
	for k in sections:
		var stub := Art.cylinder(0.03, 0.07, 0.28, bark.darkened(0.15), 5)
		var side := 1.0 if k % 2 == 0 else -1.0
		stub.position = Vector3(side * RADIUS * 0.9, RADIUS * 0.5, -length * 0.5 + k * SECTION + 0.55)
		stub.rotation.z = -side * 0.95
		stub.material_override = _bark_material(bark.darkened(0.15), 0, 4.0 + k)
		_visual.add_child(stub)


func _bark_material(c: Color, surface: int, seed_value: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BARK_SHADER
	m.set_shader_parameter("bark_color", c)
	m.set_shader_parameter("surface", surface)
	m.set_shader_parameter("seed", seed_value)
	if Toon.outlines and surface == 1:
		m.next_pass = Toon.outline_material(0.0)
	_mats.append(m)
	return m


## The leafy top lies past the far end until the first log is cut free.
func _build_crown() -> void:
	_crown = Node3D.new()
	body.add_child(_crown)
	var z := sections * SECTION * 0.5
	for k in 3:
		var tier := Art.cylinder(0.0, 0.72 - k * 0.15, 1.15 - k * 0.12, Color(0.09, 0.52, 0.40).lightened(0.07 * k), 8)
		tier.rotation.x = PI * 0.5
		tier.scale = Vector3(1.0, 1.0, 0.62)   # squashed by the landing (local z of the cone is world up)
		tier.position = Vector3(0, 0.12 - k * 0.03, z + 0.35 + k * 0.55)
		_crown.add_child(tier)


## The axis (towards the far end) in world space.
func axis() -> Vector3:
	return body.global_basis.z.normalized() if body.is_inside_tree() else body.basis.z.normalized()


func _physics_process(delta: float) -> void:
	if body == null or captured != null:
		return
	if hauler != null:
		_haul_tick(delta)
	elif tow_car != null:
		_tow_tick(delta)
	elif tow_rider != null:
		_goat_tick(delta)
	var at := body.global_position
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null:
		at = closest_on_axis(body.global_position, axis(), sections * SECTION, pl.global_position)
	global_position = at
	if body.global_position.y < -20.0:   # fell out of the world: don't lose the wood
		body.global_position = at + Vector3(0, 25.0, 0)
		body.linear_velocity = Vector3.ZERO


func get_prompt(g: GameState) -> String:
	if tow_rider != null:
		return "[E] Unhook the Tow Chain from the goat"
	if g.current_tool != GameState.Tool.AXE and hauler == null and tow_car == null and _goat_rider(g) != null:
		return "[E] Chain the trunk to your goat (%d logs long).  She will grumble." % sections
	if tow_car != null:
		return "[E] Unhook the Tow Chain.  Tow it up the ramp of Gran's Sawmill (west of the Rockfall)"
	if g.current_tool != GameState.Tool.AXE and g.count("tow_chain") > 0 and hauler == null and TowLine.free_car(self, body.global_position) != null:
		return "[E] Chain the trunk to your car (%d logs long), then drive.  Park further off to drag it by hand." % sections
	if hauler != null:
		return "[E] Let go.  Drag it to the ramp of Gran's Sawmill (west of the Rockfall)"
	if g.current_tool == GameState.Tool.AXE:
		return "[E] Buck the trunk (%d/%d)  - %d log(s) left  (other tools: drag it whole)" % [cuts, cuts_needed(g.count("copper_axe") > 0), sections]
	return "[E] Grab the trunk and drag it (%d logs long).  The Axe [4] bucks it into logs." % sections


func interact(g: GameState) -> void:
	if sections <= 0:
		return
	game = g
	if tow_car != null or tow_rider != null:
		unhook_car()
		g.say("Chain off. The trunk thumps down where it is.")
		return
	if g.current_tool != GameState.Tool.AXE and hauler == null:
		var gr := _goat_rider(g)
		if gr != null and hook_goat(gr):
			g.say("Clink. Chained to the goat's tail. She has opinions.")
			return
	if g.current_tool != GameState.Tool.AXE and g.count("tow_chain") > 0 and hauler == null:
		var c := TowLine.free_car(self, body.global_position)
		if c != null and hook_car(c):
			g.say("Clink. Chained to the bumper. Drive off gently, or don't.")
			return
	if g.current_tool != GameState.Tool.AXE:
		var pl := get_tree().get_first_node_in_group("player") if is_inside_tree() else null
		if pl != null and pl.has_method("grab_trunk"):
			pl.grab_trunk(self)
		else:
			g.say("You try to pocket the whole tree. Your pockets file a complaint.")
		return
	cuts += 1
	var need := cuts_needed(g.count("copper_axe") > 0)
	Sfx.play_on(self, "chop", 0.9 + 0.12 * cuts)
	FX.chips(self, global_position + Vector3(0, 0.25, 0), Vector3(axis().z, 0, -axis().x), cuts, need)
	FX.hit_stop(get_tree(), 0.25 if cuts < need else 0.55)
	g.shake.emit(0.1)
	_jolt()
	if cuts >= need:
		cuts = 0
		_free_log()


## The whole trunk hops a little with every bite of the axe.
func _jolt() -> void:
	body.sleeping = false
	body.apply_central_impulse(Vector3.UP * 0.7 * body.mass)
	_visual.scale = Vector3(1.14, 0.88, 1.0)
	var tw := _visual.create_tween()
	tw.tween_property(_visual, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Cuts the far section loose as a pick-up-able log; the butt end stays where it is.
func _free_log() -> void:
	var ax := axis()
	var length := sections * SECTION
	var tip := body.global_position + ax * (length * 0.5 - SECTION * 0.5)
	if _crown != null:
		FX.burst(self, tip + ax * 1.0 + Vector3(0, 0.3, 0), Color(0.16, 0.62, 0.42), 28, 0.13, 3.2, -3.0, "box", 150.0)
		Sfx.play_on(self, "rustle", 0.8)
		_crown.queue_free()
		_crown = null
	var lg := WoodLog.new()
	lg.game = game
	var host := get_parent()
	host.add_child(lg)
	var side := ax.cross(Vector3.UP).normalized()
	lg.global_transform = Transform3D(Basis(side, PI * 0.5), tip + Vector3(0, 0.25, 0))   # lies along the trunk
	lg.pop(ax * 1.4)
	FX.float_text(self, tip + Vector3(0, 1.4, 0), "+1 %s" % game.item_name("wood"))
	FX.shock_ring(self, tip, Color(0.62, 0.52, 0.38), 2.2, 0.45)
	FX.burst(self, tip - ax * SECTION * 0.5, Color(0.9, 0.78, 0.5), 16, 0.06, 2.6, -5.0, "sphere", 120.0)
	sections -= 1
	if sections <= 0:
		remove_from_group("interactable")
		remove_from_group("trunk")
		queue_free()
		return
	body.global_position -= ax * SECTION * 0.5
	_rebuild()


# ---------------------------------------------------------------- save

func to_dict() -> Dictionary:
	var p := body.global_position
	var a := axis()
	if captured != null and captured.has_method("parked_pose"):
		var pose: Array = captured.parked_pose(sections)   # saved mid-cut: back on the ramp
		p = pose[0]
		a = pose[1]
	return {"sections": sections, "cuts": cuts, "x": p.x, "y": p.y, "z": p.z, "yaw": atan2(a.x, a.z)}


## Restores a saved trunk (call before adding to the tree).
func restore(d: Dictionary, g: GameState) -> void:
	game = g
	sections = clampi(int(d.get("sections", 3)), 1, 3)
	cuts = int(d.get("cuts", 0))
	_start = Transform3D(Basis(Vector3.UP, float(d.get("yaw", 0.0))),
		Vector3(float(d.get("x", 0.0)), float(d.get("y", 0.5)) + 0.05, float(d.get("z", 0.0))))
