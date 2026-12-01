class_name Soapbox
extends RigidBody3D
## The player-built ride: a real rigid body assembled from a SoapDesign.
## Each wheel is its own ray spring with its own grip, rockets and balloons push from
## exactly where you bolted them, and hard crashes knock parts clean off.
## The body origin is the centre of the build grid's bottom middle cell; +z is the nose.

signal jumped(metres: float, new_best: bool)
signal crashed(broken: Array)

const SAG := 0.1                ## how far each spring settles under its share of the weight
const RAY_LIFT := 0.3           ## the wheel ray starts this far above the hub
const GRIP_RATE := 9.0          ## how fast sideways slip is killed (1/s)
const GRIP_MU := 1.25           ## sideways force limit as a share of the wheel's load
const SLIDE_MU := 0.45          ## rear grip while the handbrake is on
const MAX_STEER := 0.55
const REVERSE_TOP := 4.0
const BRAKE_DECEL := 11.0
const HOP_SPEED := 4.2          ## upward speed from one pogo spring
const HOP_COOLDOWN := 0.9
const CRASH_DV := 6.0           ## sudden velocity change (m/s in one tick) that breaks things
const CRASH_COOLDOWN := 0.8
const FUEL_DRAIN := 0.45
const FUEL_REFILL := 0.18
const MIN_JUMP := 2.5

var design: Array = []
var game: GameState
var seat_spot: SoapSeat
var driven := false
## Race hooks: engine strength (rival catch-up), rivals that shed nothing, no seat prompt.
var power_mult := 1.0
var crash_toughness := 0.0   ## added to the speed change needed to break parts
var unbreakable := false
var autopilot := false       ## someone else is on the pedals (tests, screenshots)
var speed := 0.0                ## forward speed, m/s (HUD, engine sound, camera)
var fuel := 1.0
var boosting := false
var grounded_wheels := 0
var air_time := 0.0
var last_jump := 0.0
## Driver input, set each frame by the player (or by tests).
var in_throttle := 0.0
var in_steer := 0.0
var in_handbrake := false
var in_boost := false
var _want_hop := false

var _info: Dictionary = {}
var _wheels: Array = []         ## {pos, radius, node, spin, front, load, grounded, comp}
var _parts_root: Node3D
var _shapes: Array = []
var _balloon_mats: Array = []
var _flames: Array = []
var _coils: Array = []
var _pots: Array = []
var _balloons: Array = []       ## local push points
var _rockets: Array = []        ## [local pos, local dir]
var _smoke: CPUParticles3D
var _dust: CPUParticles3D
var _prev_vel := Vector3.ZERO
var _crash_cd := 1.0            ## also covers the first moments while it settles
var _hop_cd := 0.0
var _big_wheels := 0
var _coil_t := 0.0
var _steer_vis := 0.0
var _jump_from := Vector3.ZERO
var _jumping := false
var _put_t := 0.0
var _t := 0.0
var _wet_contact := Vector3.INF   ## where a wheel last touched water
var _spray_t := 0.0


## Pure (tested): spring stiffness and damping so `wheels` springs hold `mass` at SAG.
static func spring_for(mass_kg: float, wheels: int) -> Vector2:
	var share := mass_kg / maxf(float(wheels), 1.0)
	var k := share * SoapDesign.GRAVITY / SAG
	return Vector2(k, 2.0 * 0.62 * sqrt(k * share))


## Pure (tested): push along the ground from the pedals or motors at this forward speed.
static func drive_push(force: float, top: float, forward_speed: float, throttle: float) -> float:
	if throttle > 0.01:
		return force * throttle * clampf(1.0 - maxf(forward_speed, 0.0) / top, 0.0, 1.0)
	if throttle < -0.01:
		return force * 0.6 * throttle * clampf(1.0 - maxf(-forward_speed, 0.0) / REVERSE_TOP, 0.0, 1.0)
	return 0.0


## Pure (tested): steering lock shrinks with speed so it does not spin like a top.
static func steer_angle(steer: float, spd: float) -> float:
	return -clampf(steer, -1.0, 1.0) * MAX_STEER * lerpf(1.0, 0.35, clampf(absf(spd) / 15.0, 0.0, 1.0))


## Pure (tested): how hard a sudden velocity change counts. Landing on your wheels is what
## springs are for, so the upward part is forgiven; Wagon Wheels forgive even more.
static func impact_strength(change: Vector3, upright: bool, big_wheels: int) -> float:
	var c := change
	if upright and c.y > 0.0:
		c.y *= 0.55
	return c.length() - (0.35 * mini(big_wheels, 4) if upright else 0.0)


## Pure (tested): how many parts a hit of this strength knocks off.
static func parts_lost(dv: float) -> int:
	if dv < CRASH_DV:
		return 0
	return clampi(1 + int((dv - CRASH_DV) / 4.0), 1, 3)


## Pure (tested): knock `n` parts off, nearest to where the blow landed first.
## `toward` is the direction of travel into the obstacle, in vehicle space. The seat never
## breaks. Loose bits (wheels, balloons, rockets) go before solid ones.
static func break_off(parts: Array, toward: Vector3, n: int) -> Dictionary:
	var left := parts.duplicate(true)
	var broken: Array = []
	var dir := toward.normalized()
	while broken.size() < n:
		var best := -1
		var best_score := -INF
		for i in left.size():
			var k: String = left[i]["k"]
			if k == "seat":
				continue
			var score := SoapDesign.local_pos(SoapDesign.cell_of(left[i])).dot(dir)
			if not SoapDesign.is_solid(k):
				score += 0.7
			if score > best_score:
				best_score = score
				best = i
		if best < 0:
			break
		var out := SoapDesign.remove_at(left, SoapDesign.cell_of(left[best]))
		var gone: Array = out["removed"]
		var kept: Array = out["design"]
		for p in left:
			if SoapDesign.index_at(kept, SoapDesign.cell_of(p)) < 0:
				broken.append(p)
		left = kept
		if gone.is_empty():
			break
	return {"design": left, "broken": broken}


func _ready() -> void:
	add_to_group("soapbox")
	can_sleep = false
	continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.friction = 0.35
	pm.bounce = 0.15
	physics_material_override = pm
	angular_damp = 0.6
	linear_damp = 0.05
	seat_spot = SoapSeat.new()
	seat_spot.ride = self
	seat_spot.interact_radius = 2.3
	add_child(seat_spot)
	_dust = FX.emitter(self, Color(0.8, 0.72, 0.55), 26, 0.55, 0.13, Vector3(0.5, 0.03, 0.15), Vector3(0, 0.6, 0), false, "sphere")
	_dust.local_coords = false
	_dust.emitting = false
	_smoke = FX.emitter(self, Color(0.88, 0.88, 0.9), 30, 0.8, 0.2, Vector3(0.1, 0.1, 0.1), Vector3(0, 1.2, 0), false, "sphere")
	_smoke.local_coords = false
	_smoke.emitting = false
	rebuild()


func set_design(parts: Array) -> void:
	design = parts.duplicate(true)
	if is_inside_tree():
		rebuild()


## (Re)makes meshes, colliders, wheels and mass from `design`.
func rebuild() -> void:
	if _parts_root != null:
		_parts_root.free()
	for s in _shapes:
		(s as Node).free()
	_shapes.clear()
	_wheels.clear()
	_balloon_mats.clear()
	_balloons.clear()
	_rockets.clear()
	_flames.clear()
	_coils.clear()
	_pots.clear()
	_parts_root = Node3D.new()
	add_child(_parts_root)
	_info = SoapDesign.stats(design)
	_big_wheels = SoapDesign.count_of(design, "big_wheel")
	for p in design:
		var k: String = p["k"]
		var cell := SoapDesign.cell_of(p)
		var at := SoapDesign.local_pos(cell)
		var node := SoapParts.build(k, cell, int(p["r"]))
		node.position = at
		_parts_root.add_child(node)
		if SoapDesign.is_wheel(k):
			var radius: float = SoapDesign.PARTS[k]["radius"]
			_wheels.append({"pos": at, "radius": radius, "node": node, "spin": node.get_node("spin"),
				"front": at.z > (_info["com"] as Vector3).z + 0.05, "load": 0.0, "grounded": false, "drop": 0.0})
		elif SoapDesign.is_solid(k):
			_add_box(at + Vector3(0, 0.08, 0), Vector3(0.58, 0.38, 0.58))
		match k:
			"seat":
				_add_box(at + Vector3(0, 0.78, -0.05), Vector3(0.4, 0.8, 0.34))   # the farmer
				seat_spot.position = at
			"balloon":
				_balloons.append(at + Vector3(0, 0.84, 0))
				_balloon_mats.append(node.get_meta("mat"))
			"rocket":
				_add_box(at + Vector3(0, 0.05, 0), Vector3(0.28, 0.26, 0.28))
				_rockets.append([at, SoapDesign.thrust_dir(int(p["r"]))])
				_flames.append(node.find_child("flame", true, false))
			"spring":
				_coils.append(node.get_node("coil"))
			"motor":
				_pots.append(node.get_node("pot"))
	if _shapes.is_empty():
		_add_box(Vector3.ZERO, Vector3(0.5, 0.3, 0.5))
	mass = maxf(SoapDesign.total_mass(design, true), 10.0)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = _info["com"]


func _add_box(at: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = at
	add_child(cs)
	_shapes.append(cs)


## Where the farmer sits, in world space (feet at the bottom of the tub).
func seat_transform() -> Transform3D:
	var i := -1
	for j in design.size():
		if design[j]["k"] == "seat":
			i = j
	var at := SoapDesign.local_pos(SoapDesign.cell_of(design[i])) if i >= 0 else Vector3.ZERO
	return global_transform * Transform3D(Basis.IDENTITY, at + Vector3(0, 0.2, -0.04))


## Height of the origin above flat ground when it rests on its wheels.
func ride_height() -> float:
	var r := 0.0
	var n := 0
	for w in _wheels:
		r += float(w["radius"])
		n += 1
	return r / n if n > 0 else 0.2


## Park it upright at a spot (y = ground height there).
func place_at(ground: Vector3, yaw: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), ground + Vector3(0, ride_height() + 0.03, 0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_vel = Vector3.ZERO
	_crash_cd = 0.6
	_jumping = false
	air_time = 0.0
	reset_physics_interpolation()


func yaw() -> float:
	var f := global_transform.basis.z
	return atan2(f.x, f.z)


## Lying on its side or back and not going anywhere.
func is_flipped() -> bool:
	return global_transform.basis.y.y < 0.35 and linear_velocity.length() < 1.5


## Heave it back onto its wheels where it lies.
func flip_upright() -> void:
	var y := yaw()
	var at := global_position + Vector3(0, 0.7, 0)
	global_transform = Transform3D(Basis(Vector3.UP, y), at)
	linear_velocity = Vector3(0, 1.5, 0)
	angular_velocity = Vector3.ZERO
	_prev_vel = linear_velocity
	_crash_cd = 1.0
	FX.burst(self, at, Color(0.85, 0.75, 0.55), 12, 0.14, 2.5, -2.0, "sphere", 120.0)
	Sfx.play_on(self, "boing", 0.7)


func request_hop() -> void:
	_want_hop = true


func halt_input() -> void:
	in_throttle = 0.0
	in_steer = 0.0
	in_handbrake = false
	in_boost = false
	_want_hop = false


func _physics_process(delta: float) -> void:
	_crash_cd = maxf(0.0, _crash_cd - delta)
	_hop_cd = maxf(0.0, _hop_cd - delta)
	if freeze:   # held on a start grid: forces applied now would pile up and fire at once
		_prev_vel = Vector3.ZERO
		return
	var vel := linear_velocity
	_check_crash(vel, delta)
	if global_position.y < -15.0:   # fell out of the world: back to the garage
		place_at(Vector3(SoapGarage.SPOT.x, 0.0, SoapGarage.SPOT.y), PI / 2.0)
		return
	var xf := global_transform
	var up := xf.basis.y
	var nose := xf.basis.z
	speed = vel.dot(nose)
	_apply_wheels(xf, up)
	_apply_balloons(xf, delta)
	_apply_rockets(xf, delta)
	_apply_hop(up)
	_apply_assists(xf, up)
	_track_jump(delta)
	_prev_vel = linear_velocity


func _check_crash(vel: Vector3, delta: float) -> void:
	if _crash_cd > 0.0 or freeze or unbreakable:
		return
	var change := vel - _prev_vel - Vector3(0, -SoapDesign.GRAVITY * delta, 0)
	var lost := parts_lost(impact_strength(change, global_transform.basis.y.y > 0.75, _big_wheels) - crash_toughness)
	if lost <= 0 or _prev_vel.length() < 4.0:
		return
	_crash_cd = CRASH_COOLDOWN
	smash((global_transform.basis.inverse() * _prev_vel).normalized(), lost, _prev_vel)


## Knock parts off: they become loose bits on the ground that you walk over to gather.
func smash(toward_local: Vector3, n: int, carry: Vector3 = Vector3.ZERO) -> Array:
	var result := break_off(design, toward_local, n)
	var broken: Array = result["broken"]
	var host := get_parent()
	for p in broken:
		var bit := SoapDebris.new()
		bit.kind = p["k"]
		bit.game = game
		var at := global_transform * SoapDesign.local_pos(SoapDesign.cell_of(p))
		host.add_child(bit)
		bit.global_position = at + Vector3(0, 0.35, 0)
		bit.linear_velocity = carry * 0.55 + Vector3(randf_range(-2, 2), randf_range(2.5, 4.5), randf_range(-2, 2))
		bit.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
		if game != null:
			game.soap_loose[p["k"]] = int(game.soap_loose.get(p["k"], 0)) + 1
	if not broken.is_empty():
		design = result["design"]
		if game != null:
			game.soap_design = design.duplicate(true)
		rebuild()
	FX.burst(self, global_position + Vector3(0, 0.4, 0), Color(0.7, 0.5, 0.28), 18, 0.13, 5.0, -10.0)
	Sfx.play_on(self, "crunch", 0.9 + randf() * 0.2)
	if driven and game != null:
		game.shake.emit(0.45)
	crashed.emit(broken)
	return broken


func _apply_wheels(xf: Transform3D, up: Vector3) -> void:
	grounded_wheels = 0
	if _wheels.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var springs := spring_for(mass * (1.0 - float(_info["lift"])), _wheels.size())
	var share := mass / _wheels.size()
	for w in _wheels:
		var radius: float = w["radius"]
		var hub: Vector3 = xf * (w["pos"] as Vector3)
		var from := hub + up * RAY_LIFT
		var reach := RAY_LIFT + radius + SAG
		var q := PhysicsRayQueryParameters3D.create(from, from - up * reach)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		w["grounded"] = false
		w["drop"] = -SAG
		if hit.is_empty() or up.y < 0.2:
			continue
		var comp: float = reach - from.distance_to(hit["position"])
		var normal: Vector3 = hit["normal"]
		var contact: Vector3 = hit["position"]
		var rel := contact - xf.origin
		var point_vel := linear_velocity + angular_velocity.cross(rel - xf.basis * center_of_mass)
		var load := maxf(0.0, springs.x * comp - springs.y * point_vel.dot(up))
		load += springs.x * 3.0 * maxf(0.0, comp - SAG * 1.7)   # rubber bump stop
		load = minf(load, share * SoapDesign.GRAVITY * 6.0)
		w["grounded"] = true
		w["load"] = load
		w["drop"] = clampf(comp - SAG, -SAG, 0.14)
		grounded_wheels += 1
		apply_force(up * load, hub - xf.origin)
		# Along and across this wheel, flat on whatever it is rolling on.
		var steer := steer_angle(in_steer, speed) if (w["front"] and driven) else 0.0
		var roll := (xf.basis * (Basis(Vector3.UP, steer) * Vector3.BACK)).slide(normal).normalized()
		var side := normal.cross(roll).normalized()
		var sliding: bool = in_handbrake and driven and not w["front"]
		var mu := (SLIDE_MU if sliding else GRIP_MU) * SoapDesign.grip_mult(int(_info["wings"]), speed)
		if game != null:   # a wheel in a puddle loses some of its bite
			var wd := game.water_depth(contact)
			if wd > 0.2:
				mu *= Wet.tyre_grip(wd)
				_wet_contact = contact
		var lateral := clampf(-point_vel.dot(side) * share * GRIP_RATE, -mu * maxf(load, share * 4.0), mu * maxf(load, share * 4.0))
		var along := point_vel.dot(roll)
		var push := 0.0
		if not driven:
			push = clampf(-along * share * 8.0, -share * BRAKE_DECEL, share * BRAKE_DECEL)
		elif (in_throttle > 0.01 and along < -0.6) or (in_throttle < -0.01 and along > 0.6):
			push = -signf(along) * share * BRAKE_DECEL
		elif in_handbrake and _coils.is_empty():
			push = clampf(-along * share * 3.0, -share * 5.0, share * 5.0)
		else:
			push = drive_push(float(_info["force"]) * power_mult, float(_info["top"]) * sqrt(power_mult), along, in_throttle) / _wheels.size()
			push -= along * share * 0.05                      # rolling drag
		# Push at hub height rather than the road, which keeps honest builds on their feet
		# while tall narrow ones still go over.
		var grip_at := (contact + up * radius * 0.7) - xf.origin
		apply_force(side * lateral + roll * push, grip_at)


func _apply_balloons(xf: Transform3D, _delta: float) -> void:
	if _balloons.is_empty():
		return
	var lift := mass * SoapDesign.GRAVITY * float(_info["lift"]) / _balloons.size()
	var sink := maxf(0.0, -linear_velocity.y)
	for at in _balloons:
		var push := lift + sink * mass * 0.35 * float(_info["lift"]) / _balloons.size()
		apply_force(Vector3.UP * push, xf.basis * (at as Vector3))


func _apply_rockets(xf: Transform3D, delta: float) -> void:
	boosting = driven and in_boost and not _rockets.is_empty() and fuel > 0.02
	if boosting:
		fuel = maxf(0.0, fuel - FUEL_DRAIN * delta)
		for r in _rockets:
			apply_force(xf.basis * (r[1] as Vector3) * SoapDesign.ROCKET_THRUST, xf.basis * (r[0] as Vector3))
	elif not in_boost:
		fuel = minf(1.0, fuel + FUEL_REFILL * delta)


func _apply_hop(up: Vector3) -> void:
	var want := _want_hop
	_want_hop = false
	if not want or not driven or _coils.is_empty() or _hop_cd > 0.0:
		return
	if grounded_wheels == 0 and not _wheels.is_empty():
		return
	_hop_cd = HOP_COOLDOWN
	_coil_t = 0.35
	var v := HOP_SPEED * sqrt(float(_coils.size()))
	apply_central_impulse((up + Vector3.UP).normalized() * mass * v)
	_crash_cd = maxf(_crash_cd, 0.15)
	Sfx.play_on(self, "boing", 0.85)
	FX.burst(self, global_position, Color(0.9, 0.8, 0.55), 10, 0.12, 2.4, -3.0, "sphere", 110.0)


func _apply_assists(xf: Transform3D, up: Vector3) -> void:
	var airborne := grounded_wheels == 0
	if airborne and driven and not _wheels.is_empty():
		# Air control, plus a gentle urge to land on the wheels.
		apply_torque(xf.basis.x * in_throttle * mass * 1.3)
		apply_torque(Vector3.UP * -in_steer * mass * 1.1)
		apply_torque(up.cross(Vector3.UP) * mass * 3.2 - angular_velocity * mass * 0.55)
	elif not airborne:
		apply_torque(-angular_velocity.project(up) * mass * 0.35)
		if driven and not _wheels.is_empty():
			apply_torque(up.cross(Vector3.UP) * mass * 1.2)   # a farmer leaning the right way


func _track_jump(delta: float) -> void:
	if grounded_wheels == 0 and not _wheels.is_empty():
		air_time += delta
		if not _jumping and air_time > 0.12 and Vector2(linear_velocity.x, linear_velocity.z).length() > 3.0:
			_jumping = true
			_jump_from = global_position - linear_velocity * air_time
		return
	if _jumping and air_time > 0.35 and driven and global_transform.basis.y.y > 0.6:
		var d := Vector2(global_position.x - _jump_from.x, global_position.z - _jump_from.z).length()
		if d >= MIN_JUMP:
			_land_jump(d)
	_jumping = false
	air_time = 0.0


func _land_jump(metres: float) -> void:
	last_jump = metres
	var best := false
	if game != null and metres > game.soap_best_jump + 0.05:
		var old := game.soap_best_jump
		game.soap_best_jump = metres
		best = true
		for prize in SoapDesign.prizes_between(old, metres):
			game.earn(int(prize[1]))
			game.say("%s! The town chips in $%d." % [prize[2], prize[1]])
	_pop_label("%.1f m%s" % [metres, "  BEST!" if best else ""], Color(1.0, 0.85, 0.3) if best else Color.WHITE)
	if best:
		Sfx.play_on(self, "fanfare", 1.15)
		FX.burst(self, global_position + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.25), 36, 0.11, 5.5, -7.0, "box", 150.0, true)
	jumped.emit(metres, best)


func _pop_label(text: String, col: Color) -> void:
	var l := Art.label(text, 150, col)
	l.no_depth_test = true
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(0, 2.4, 0)
	l.scale = Vector3.ONE * 0.2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y + 0.8, 1.3)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


func _process(delta: float) -> void:
	_spray_t -= delta
	if _wet_contact != Vector3.INF:
		if absf(speed) > 2.5 and _spray_t <= 0.0:
			_spray_t = 0.09
			SplashFx.sheet(get_parent(), _wet_contact, absf(speed), true)
			SplashFx.soak(get_tree(), game, _wet_contact, 1.6)
		_wet_contact = Vector3.INF
	_t += delta
	_steer_vis = move_toward(_steer_vis, steer_angle(in_steer, speed) if driven else 0.0, 3.0 * delta)
	for w in _wheels:
		var spin := w["spin"] as Node3D
		spin.rotate_x(speed / float(w["radius"]) * delta)
		var node := w["node"] as Node3D
		node.position.y = (w["pos"] as Vector3).y + float(w["drop"])
		node.rotation.y = _steer_vis if w["front"] else 0.0
	for m in _balloon_mats:
		(m as ShaderMaterial).set_shader_parameter("speed", clampf(linear_velocity.length() / 14.0, 0.0, 1.0))
	for f in _flames:
		var flame := f as MeshInstance3D
		flame.visible = boosting
		if boosting:
			flame.scale.y = 0.85 + randf() * 0.3
	_coil_t = maxf(0.0, _coil_t - delta)
	for c in _coils:
		(c as Node3D).scale.y = 1.0 + sin(_coil_t / 0.35 * PI) * 1.3
	var revs := absf(speed) * 0.25 + (1.0 if driven and absf(in_throttle) > 0.1 else 0.0)
	for p in _pots:   # the motor's cooking pot rattles harder with revs
		var pot := p as Node3D
		pot.position.y = 0.58 + (absf(sin(_t * 31.0)) * 0.02 * revs if driven else 0.0)
		pot.rotation.z = sin(_t * 23.0) * 0.06 * revs if driven else 0.0
	_dust.global_position = global_transform * Vector3(0, -0.25, -0.8)
	_dust.emitting = grounded_wheels > 0 and (absf(speed) > 5.5 or (in_handbrake and absf(speed) > 2.0))
	_smoke.emitting = boosting or (driven and not _pots.is_empty() and absf(in_throttle) > 0.1)
	if boosting and not _rockets.is_empty():
		_smoke.global_position = global_transform * ((_rockets[0][0] as Vector3) - (_rockets[0][1] as Vector3) * 0.9)
	else:
		_smoke.global_position = global_transform * Vector3(0, 0.7, -0.7)
	if driven and absf(speed) > 0.6:
		_put_t -= delta
		if _put_t <= 0.0 and _pots.is_empty() and grounded_wheels > 0:
			_put_t = clampf(1.6 / absf(speed), 0.14, 0.7)
			Sfx.play_on(self, "creak" if randf() < 0.12 else "clack", 0.7 + randf() * 0.25)
