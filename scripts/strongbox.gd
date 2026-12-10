class_name Strongbox
extends Node3D
## The Mayor's Strongbox: one score, two ways. QUIET: craft a Stethoscope and crack the
## dial by ear. LOUD: craft a Tow Chain, hook the box to your car and drag it down the road
## (bell ringing, squad car coming) until the knocks burst it open. Either way the coins
## spill out as physical pick-ups.

const SPOT := Vector3(48.0, 0.0, 24.5)  ## the counting shed at the east end of town, open side facing the road
const SQUAD_FUSE := 3.0                 ## seconds of dragging before the squad car is sent
const PLINTH_Y := 0.18
const HOOK_REACH := 6.5
const HITCH_BACK := 2.0
const LINKS := 22
const TOW_TOP := 0.86                   ## the car's top speed while dragging
const SAFE_SHADER := preload("res://scripts/shaders/brass_safe.gdshader")
const DIAL_SHADER := preload("res://scripts/shaders/safe_dial.gdshader")

var game: GameState
var box: CharacterBody3D
var car: Car                  ## the car we are chained to (null = not hooked)
var rope := StrongboxRules.ROPE
var dents := 0.0
var open := false
var cracking := false
var dial := 0.0
var found := 0
var fumbles := 0
var alarmed := false
var squad_in := -1.0           ## counts down to the squad car while you drag (-1 = not counting)
var combo: Array = []

var _spot: Spot
var _tumble: Node3D
var _door: Node3D
var _wheel: Node3D
var _mat: ShaderMaterial
var _dial_mesh: MeshInstance3D
var _dial_mat: ShaderMaterial
var _dial_label: Label3D
var _chain: MultiMeshInstance3D
var _sparks: CPUParticles3D
var _marks: SkidMarks
var _walls: Array = []
var _mark_last = null
var _tick_n := 0
var _bell_t := 0.0
var _bell_n := 0
var _scrape_t := 0.0
var _knock_cd := 0.0
var _lean := Vector2.ZERO
var pouring: Array = []        ## item ids still waiting to tumble out of the open door
var _pour_t := 0.0


class Spot extends Interactable:
	var owner_box: Strongbox

	func get_prompt(g: GameState) -> String:
		return owner_box.prompt(g)

	func interact(g: GameState) -> void:
		owner_box.use(g)


static func in_yard(x: float, z: float, margin: float = 0.0) -> bool:
	return absf(x - SPOT.x) < 2.8 + margin and absf(z - SPOT.z) < 2.6 + margin


static func home() -> Vector3:
	return SPOT + Vector3(0, PLINTH_Y + 0.02, 0.3)


func _ready() -> void:
	name = "Strongbox"
	add_to_group("daily")
	add_to_group("strongbox")
	_build_shed()
	_build_box()
	_build_extras()
	if game != null:
		game.built_loaded.connect(refresh_from_save)
	refresh_from_save()


# ---------------------------------------------------------------- what the player does

func prompt(g: GameState) -> String:
	if open:
		return "The Mayor's Strongbox, thoroughly emptied. He will refill it in a few days."
	if cracking:
		return "[E] when the ring glows GOLD  (number %d of %d, fumbles %d/%d)" % [found + 1, StrongboxRules.NUMBERS, fumbles, StrongboxRules.MAX_FUMBLES]
	if car != null:
		return "[E] Unhook the Tow Chain"
	var near := _near_car()
	if near != null and g.count("tow_chain") > 0:
		return "[E] Hook the Tow Chain to your car (then drive. Fast.)"
	if g.count("stethoscope") > 0:
		return "[E] Press the Stethoscope to the door and listen"
	if g.count("tow_chain") > 0:
		return "The Mayor's Strongbox. Park your car close and chain it up."
	return "The Mayor's Strongbox. Craft a Stethoscope (quiet) or a Tow Chain (loud)."


func use(g: GameState) -> void:
	if open:
		g.say("Nothing left but a note: \"IOU. -The Mayor\".")
		return
	if cracking:
		press(g)
		return
	if car != null:
		unhook()
		g.say("Chain off. The box stays where you left it.")
		return
	var near := _near_car()
	if near != null and g.count("tow_chain") > 0:
		hook(near)
		g.say("Clink. Hooked. Hop in and floor it before you think about it.")
	elif g.count("stethoscope") > 0:
		start_cracking()
	else:
		g.say("It will not budge, and it is not telling you the numbers.")


func _near_car() -> Car:
	if not is_inside_tree():
		return null
	var c := get_tree().get_first_node_in_group("car") as Car
	if c == null or c.global_position.distance_to(box.global_position) > HOOK_REACH:
		return null
	if c.towing != null and c.towing != self:   # run 96: already towing a trunk or a boulder
		return null
	return c


# ---------------------------------------------------------------- the quiet way

func start_cracking() -> void:
	if open or car != null:
		return
	cracking = true
	found = 0
	fumbles = 0
	dial = 0.0
	_tick_n = 0
	combo = StrongboxRules.combination(game.strongbox_jobs if game != null else 0)
	_show_dial(true)
	Sfx.play_on(self, "clack", 1.4)


func stop_cracking() -> void:
	cracking = false
	_show_dial(false)


## [E] while listening. Returns true if that was a number.
func press(g: GameState) -> bool:
	if not cracking:
		return false
	if StrongboxRules.hits(dial, float(combo[found])):
		found += 1
		Sfx.play_on(self, "clang", 0.9 + 0.2 * found)
		FX.burst(self, box.global_position + Vector3(0, 1.5, 0.55), Color(0.4, 1.0, 0.5), 8, 0.06, 1.8, -3.0, "sphere", 120.0, true)
		if found >= StrongboxRules.NUMBERS:
			stop_cracking()
			burst_open(true)
		return true
	fumbles += 1
	found = 0
	Sfx.play_on(self, "thud", 1.5)
	if g != null:
		g.shake.emit(0.12)
	if fumbles >= StrongboxRules.MAX_FUMBLES:
		stop_cracking()
		_raise_alarm("BRRRING! The box had a bell in it. Who puts a bell in a box?", 2.0)
	elif g != null:
		g.say("CLUNK. The pins drop. Back to the first number.")
	return false


func _crack_tick(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and pl.global_position.distance_to(box.global_position) > 3.0:
		stop_cracking()
		return
	dial = fposmod(dial + StrongboxRules.DIAL_SPEED * StrongboxRules.dial_dir(found) * delta, 1.0)
	var warm := StrongboxRules.warmth(dial, float(combo[found]))
	_dial_mat.set_shader_parameter("angle", dial)
	_dial_mat.set_shader_parameter("warmth", warm)
	_dial_mat.set_shader_parameter("found", found)
	_wheel.rotation.z = -dial * TAU
	var tick := int(floor(dial * StrongboxRules.TICKS_PER_TURN))
	if tick != _tick_n:
		_tick_n = tick
		Sfx.play_on(self, "tick", 0.7 + warm * 1.1)
	var near := StrongboxRules.hits(dial, float(combo[found]))
	_dial_label.text = "CLICK!" if near else ("tick tick" if warm > 0.5 else "tick")
	_dial_label.modulate = Color(1.0, 0.85, 0.2) if near else Color(0.85, 0.9, 1.0)


# ---------------------------------------------------------------- the loud way

func hook(to: Car) -> void:
	if open or to == null:
		return
	stop_cracking()
	car = to
	car.towing = self
	rope = maxf(StrongboxRules.ROPE, _flat_dist(hitch_pos(), box.global_position))
	car.tow_drag = TOW_TOP
	box.add_collision_exception_with(car)
	car.add_collision_exception_with(box)
	_chain.visible = true
	_mark_last = null
	Sfx.play_on(self, "clang", 0.7)


func unhook() -> void:
	if car != null and is_instance_valid(car):
		car.tow_drag = 1.0
		if car.towing == self:
			car.towing = null
		box.remove_collision_exception_with(car)
		car.remove_collision_exception_with(box)
	car = null
	_chain.visible = false
	_sparks.emitting = false


func hitch_pos() -> Vector3:
	var fwd := Vector3(sin(car.heading), 0, cos(car.heading))
	return car.global_position - fwd * HITCH_BACK + Vector3(0, 0.45, 0)


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _physics_process(delta: float) -> void:
	if box == null:
		return
	_knock_cd = maxf(0.0, _knock_cd - delta)
	var vel := box.velocity
	var taut := false
	if car != null and not is_instance_valid(car):
		unhook()
	if car != null:
		rope = move_toward(rope, StrongboxRules.ROPE, 1.2 * delta)
		var h := hitch_pos()
		var r := StrongboxRules.tow_step(box.global_position, vel, h, car.velocity, rope, delta)
		vel = r["vel"]
		taut = r["taut"]
		var jerk: float = r["jerk"]
		if StrongboxRules.snaps(r["stretch"]):
			unhook()
			Sfx.play_on(self, "boing", 0.6)
			if game != null:
				game.say("PING! The hook flew off. Back up and chain it again.")
		else:
			if jerk > 1.0 and absf(car.speed) > 1.0 and not alarmed:
				_raise_alarm("CLANG! The Mayor's bell goes off. You have a few seconds' head start.", 2.0)
				squad_in = SQUAD_FUSE
				if game != null:
					game.add_reputation(-1.0)
					game.shake.emit(0.5)
			if jerk > StrongboxRules.JERK_FREE and _knock_cd <= 0.0:
				car.yank(jerk)
				vel.y = minf(3.5, jerk * 0.28)
				_knock(StrongboxRules.jerk_damage(jerk), jerk)   # last: this blow may burst it and drop the chain
	else:
		var flat := Vector2(vel.x, vel.z).move_toward(Vector2.ZERO, StrongboxRules.FRICTION * delta)
		vel = Vector3(flat.x, vel.y, flat.y)
	vel.y = vel.y - 18.0 * delta if not box.is_on_floor() or vel.y > 0.0 else -0.5
	var before := Vector2(vel.x, vel.z)
	box.velocity = vel
	box.move_and_slide()
	var after := Vector2(box.velocity.x, box.velocity.z)
	var speed := after.length()
	if car != null:
		var lost := (before - after).length()
		if lost > StrongboxRules.KNOCK_FREE and _knock_cd <= 0.0:
			_knock(StrongboxRules.knock_damage(lost), lost)
			box.velocity.y = 2.8
		if taut and box.is_on_floor():
			add_dents(StrongboxRules.scrape_damage(speed, delta))
	_scrape_fx(delta, speed)
	_squad_tick(delta)
	if box.global_position.y < -8.0:
		reset_home()


## The squad car is sent a few seconds after the bell, and comes up from behind.
func _squad_tick(delta: float) -> void:
	if squad_in < 0.0:
		return
	squad_in -= delta
	if squad_in >= 0.0:
		return
	squad_in = -1.0
	if game != null:
		game.add_heat(GameState.MAX_HEAT)
		game.say("Squad car, behind you! \"That box is MUNICIPAL!\"")
	var chaser := get_node_or_null("../SquadCar") as PoliceCar
	if chaser != null and car != null:
		chaser.behind = Vector3(sin(car.heading), 0, cos(car.heading))
	elif chaser != null:
		var d := Vector3(box.velocity.x, 0, box.velocity.z)
		chaser.behind = d.normalized() if d.length() > 1.0 else Vector3.ZERO


func _knock(damage: float, hard: float) -> void:
	_knock_cd = StrongboxRules.BLOW_GAP
	if is_inside_tree():
		Sfx.play_on(self, "clang", clampf(1.3 - hard * 0.05, 0.5, 1.2))
		FX.burst(self, box.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.3), 14, 0.06, 5.0, -12.0, "box", 80.0, true)
	if game != null:
		game.shake.emit(clampf(hard * 0.03, 0.1, 0.4))
	add_dents(damage)


## Knock the box about. Enough of it and the door comes off. Returns true on that blow.
func add_dents(amount: float) -> bool:
	if open or amount <= 0.0:
		return false
	dents = minf(StrongboxRules.DENT_MAX, dents + amount)
	_mat.set_shader_parameter("dents", dents / StrongboxRules.DENT_MAX)
	if dents >= StrongboxRules.DENT_MAX:
		burst_open(false)
		return true
	return false


func _scrape_fx(delta: float, speed: float) -> void:
	var scraping := speed > 2.5 and box.is_on_floor()
	_sparks.emitting = scraping
	_sparks.global_position = box.global_position + Vector3(0, 0.08, 0)
	if not scraping:
		_mark_last = null
		return
	var here := box.global_position + Vector3(0, 0.03, 0)
	if _mark_last != null and (_mark_last as Vector3).distance_to(here) > 0.45:
		_marks.add_segment(_mark_last, here, Color(0.2, 0.15, 0.1, 0.6))
		_mark_last = here
	elif _mark_last == null:
		_mark_last = here
	_scrape_t -= delta
	if _scrape_t <= 0.0:
		_scrape_t = 0.16
		Sfx.play_on(self, "crunch", 1.5 + randf() * 0.4)


func _raise_alarm(line: String, heat: float) -> void:
	alarmed = true
	_bell_n = 9
	_bell_t = 0.0
	if game != null:
		game.add_heat(heat)
		game.say(line)


# ---------------------------------------------------------------- the payoff

func burst_open(quiet: bool) -> void:
	if open:
		return
	open = true
	stop_cracking()
	unhook()
	if game != null:
		game.strongbox_empty_day = game.day
		game.strongbox_jobs += 1
		game.add_reputation(-2.0)
	var at := box.global_position + Vector3(0, 0.75, 0)
	if is_inside_tree():
		Sfx.play_on(self, "clang", 0.6)
		Sfx.play_on(self, "coin", 0.8)
		Sfx.play_on(self, "fanfare", 1.1)
		FX.burst(self, at, Color(1.0, 0.82, 0.2), 70 if not quiet else 30, 0.09, 7.0 if not quiet else 3.5, -14.0, "box", 70.0, true)
		FX.burst(self, at, Color(0.9, 0.85, 0.7), 20, 0.25, 2.5, 0.6, "sphere", 150.0)
		if not quiet:
			FX.hit_stop(get_tree(), 0.8)
	_spill(quiet)
	if game != null:
		game.shake.emit(0.2 if quiet else 0.6)
		game.say("The door swings open without a squeak. Professional." if quiet \
			else "KA-BLAMMO! The door is gone and it is raining the Mayor's money!")
	_open_door(quiet)


## The haul tumbles out one piece at a time (all at once they would blow each other apart).
func _spill(quiet: bool) -> void:
	var loot := StrongboxRules.haul(quiet)
	pouring.clear()
	for id in loot:
		for n in int(loot[id]):
			pouring.append(id)
	pouring.shuffle()
	_pour_t = 0.0


func _pour_tick(delta: float) -> void:
	_pour_t -= delta
	if _pour_t > 0.0:
		return
	_pour_t = 0.09
	var front := box.global_transform.basis.z
	var w := WoodLog.new()
	w.item_id = pouring.pop_back()
	w.game = game
	get_parent().add_child(w)
	w.global_position = box.global_position + Vector3(0, 0.8, 0) + front * 0.75
	w.linear_velocity = front.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * randf_range(1.2, 2.8) + Vector3(0, randf_range(2.6, 4.0), 0)
	w.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
	Sfx.play_on(self, "coin", 1.1 + randf() * 0.5)


func _open_door(quiet: bool) -> void:
	if not is_inside_tree():
		_door.visible = quiet
		_door.rotation.y = -1.9 if quiet else 0.0
		return
	var tw := create_tween()
	if quiet:
		tw.tween_property(_door, "rotation:y", -1.9, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	# Blown clean off: it cartwheels away and lands flat.
	var from := _door.position
	tw.tween_method(func(t: float):
		_door.position = from + Vector3(-1.6 * t, 1.8 * 4.0 * t * (1.0 - t) - 0.6 * t, 1.8 * t)
		_door.rotation = Vector3(-PI * 2.5 * t, 0.6 * t, 0), 0.0, 1.0, 0.8)


## Put it back on its plinth, shut and unmarked.
func reset_home() -> void:
	unhook()
	stop_cracking()
	box.global_position = home() if is_inside_tree() else box.global_position
	box.velocity = Vector3.ZERO
	box.rotation.y = PI
	squad_in = -1.0
	dents = 0.0
	alarmed = false
	_bell_n = 0
	_mat.set_shader_parameter("dents", 0.0)


func close_up() -> void:
	open = false
	_door.visible = true
	_door.position = Vector3(-0.42, 0.66, 0.52)
	_door.rotation = Vector3.ZERO
	reset_home()


## The law recovers the box (called on arrest).
func confiscate() -> void:
	if not open and (alarmed or car != null):
		reset_home()


func on_new_day(g: GameState) -> void:
	if g.strongbox_empty_day > 0 and StrongboxRules.restocked(g.day, g.strongbox_empty_day):
		g.strongbox_empty_day = 0
		close_up()
	elif not open:
		reset_home()


func refresh_from_save() -> void:
	if game == null:
		return
	if StrongboxRules.restocked(game.day, game.strongbox_empty_day):
		close_up()
	else:
		reset_home()
		open = true
		_door.rotation.y = -1.9


# ---------------------------------------------------------------- looks

func _process(delta: float) -> void:
	if box == null:
		return
	_spot.global_position = box.global_position
	if cracking:
		_crack_tick(delta)
	if not pouring.is_empty() and is_inside_tree():
		_pour_tick(delta)
	# The box tips into the pull and rocks back when it stops.
	var local := box.global_transform.basis.inverse() * box.velocity
	var want := Vector2(clampf(local.z * 0.025, -0.28, 0.28), clampf(-local.x * 0.025, -0.28, 0.28))
	_lean = _lean.lerp(want, minf(1.0, 9.0 * delta))
	var rattle := sin(Time.get_ticks_msec() * 0.045) * 0.025 if _sparks.emitting else 0.0
	_tumble.rotation = Vector3(_lean.x + rattle, 0, _lean.y)
	if car != null and is_instance_valid(car):
		_draw_chain()
	if _bell_n > 0:
		_bell_t -= delta
		if _bell_t <= 0.0:
			_bell_t = 0.3
			_bell_n -= 1
			Sfx.play_on(self, "chime", 1.5 if _bell_n % 2 == 0 else 1.25)


func _draw_chain() -> void:
	var a := hitch_pos()
	var b := box.global_position + Vector3(0, 0.5, 0)
	var pts := StrongboxRules.chain_points(a, b, rope, LINKS + 1, box.global_position.y + 0.06)
	for i in LINKS:
		var p := pts[i]
		var q := pts[i + 1]
		var dir := q - p
		var length := maxf(0.02, dir.length())
		dir = dir / length
		var side := dir.cross(Vector3.UP)
		side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
		var up := side.cross(dir).normalized()
		var basis := Basis(side, up, -dir)
		if i % 2 == 1:
			basis = Basis(up, -side, -dir)   # every other link sits crossways
		basis = basis.scaled_local(Vector3(1.0, 0.45, clampf(length / 0.16, 0.8, 2.2)))
		_chain.multimesh.set_instance_transform(i, Transform3D(basis, (p + q) * 0.5))


func _show_dial(on: bool) -> void:
	_dial_mesh.visible = on
	_dial_label.visible = on


func _build_shed() -> void:
	var wood := Color(0.52, 0.34, 0.2)
	var y := Terrain.height_at(SPOT.x, SPOT.z) if is_inside_tree() else 0.0
	var shed := Node3D.new()
	shed.position = Vector3(SPOT.x, y, SPOT.z)
	shed.rotation.y = PI
	add_child(shed)
	var floor_pad := Art.box(Vector3(4.4, 0.06, 3.4), Color(0.62, 0.58, 0.55))
	floor_pad.position = Vector3(0, 0.02, 0)
	shed.add_child(floor_pad)
	for sx in [-2.05, 2.05]:
		for sz in [-1.55, 1.55]:
			_walls.append(Art.solid_box(shed, Vector3(sx, 0.0, sz), Vector3(0.22, 2.68 if sz > 0.0 else 3.05, 0.22), wood))
	_walls.append(Art.solid_box(shed, Vector3(0, 0.0, -1.62), Vector3(4.1, 2.2, 0.16), wood.lightened(0.12)))
	for i in 9:
		var stripe := Art.box(Vector3(0.52, 0.12, 4.0), Color(0.55, 0.12, 0.22) if i % 2 == 0 else Color(0.96, 0.9, 0.75))
		stripe.position = Vector3(-2.08 + i * 0.52, 2.86, 0.1)
		stripe.rotation.x = 0.14
		shed.add_child(stripe)
	var sign := Art.label("MAYOR'S COUNTING SHED\nnothing in here, honest", 40, Color(1.0, 0.92, 0.6))
	sign.position = Vector3(0, 3.65, 1.6)
	shed.add_child(sign)
	var portrait := Art.box(Vector3(0.7, 0.9, 0.05), Color(0.9, 0.75, 0.25))
	portrait.position = Vector3(1.2, 1.5, -1.52)
	shed.add_child(portrait)
	var face := Art.sphere(0.2, Color(0.98, 0.72, 0.6))
	face.position = Vector3(1.2, 1.52, -1.47)
	face.scale = Vector3(1.0, 1.2, 0.3)
	shed.add_child(face)
	var tash := Art.box(Vector3(0.3, 0.06, 0.04), Color(0.25, 0.15, 0.1))
	tash.position = Vector3(1.2, 1.44, -1.39)
	shed.add_child(tash)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.45)
	lamp.light_energy = 1.1
	lamp.omni_range = 4.5
	lamp.position = Vector3(0, 2.4, 0.4)
	shed.add_child(lamp)


func _build_box() -> void:
	box = CharacterBody3D.new()
	box.name = "Box"
	box.top_level = true
	box.floor_max_angle = deg_to_rad(55.0)
	box.floor_snap_length = 0.2
	add_child(box)
	box.position = home()
	box.rotation.y = PI
	var shape := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.1, 1.24, 1.0)
	shape.shape = s
	shape.position.y = 0.62
	box.add_child(shape)
	for w in _walls:
		box.add_collision_exception_with(w)   # dragged out, it goes straight through the shed
	_tumble = Node3D.new()
	box.add_child(_tumble)
	_mat = ShaderMaterial.new()
	_mat.shader = SAFE_SHADER
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s.size
	body.mesh = bm
	body.material_override = _mat
	body.position.y = 0.66
	_tumble.add_child(body)
	for sx in [-0.4, 0.4]:
		for sz in [-0.36, 0.36]:
			var foot := Art.box(Vector3(0.16, 0.1, 0.16), Color(0.2, 0.18, 0.22))
			foot.position = Vector3(sx, 0.05, sz)
			_tumble.add_child(foot)
	# What you see once the door is off.
	var hollow := Art.box(Vector3(0.8, 0.9, 0.04), Color(0.1, 0.07, 0.05))
	hollow.position = Vector3(0, 0.66, 0.485)
	_tumble.add_child(hollow)
	_door = Node3D.new()
	_door.position = Vector3(-0.42, 0.66, 0.52)
	_tumble.add_child(_door)
	var slab := Art.box(Vector3(0.84, 0.94, 0.09), Color(0.36, 0.28, 0.34))
	slab.position = Vector3(0.42, 0, 0)
	_door.add_child(slab)
	_wheel = Node3D.new()
	_wheel.position = Vector3(0.36, 0.08, 0.07)
	_door.add_child(_wheel)
	var disc := Art.cylinder(0.2, 0.2, 0.07, Color(0.95, 0.9, 0.75), 16)
	disc.rotation.x = PI / 2.0
	_wheel.add_child(disc)
	var notch := Art.box(Vector3(0.04, 0.14, 0.03), Color(0.8, 0.15, 0.1))
	notch.position = Vector3(0, 0.11, 0.045)
	_wheel.add_child(notch)
	var hub := Art.sphere(0.06, Color(0.9, 0.7, 0.25))
	hub.position.z = 0.05
	_wheel.add_child(hub)
	var handle := Art.box(Vector3(0.07, 0.3, 0.07), Color(0.95, 0.75, 0.3))
	handle.position = Vector3(0.7, -0.05, 0.09)
	_door.add_child(handle)


func _build_extras() -> void:
	_spot = Spot.new()
	_spot.owner_box = self
	_spot.interact_radius = 1.9
	add_child(_spot)
	_spot.position = home()
	_dial_mat = ShaderMaterial.new()
	_dial_mat.shader = DIAL_SHADER
	_dial_mat.render_priority = 4
	_dial_mesh = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	_dial_mesh.mesh = q
	_dial_mesh.material_override = _dial_mat
	_dial_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dial_mesh.position = Vector3(0, 2.05, 0.4)
	box.add_child(_dial_mesh)
	_dial_label = Art.label("tick", 40, Color(0.85, 0.9, 1.0))
	_dial_label.position = Vector3(0, 2.78, 0.4)
	_dial_label.no_depth_test = true
	box.add_child(_dial_label)
	_show_dial(false)
	_chain = MultiMeshInstance3D.new()
	_chain.top_level = true
	var link := TorusMesh.new()
	link.inner_radius = 0.045
	link.outer_radius = 0.095
	link.rings = 10
	link.ring_segments = 5
	var lm := ShaderMaterial.new()   # run 96: the same forged links as every Tow Chain
	lm.shader = TowLine.SHADER
	lm.set_shader_parameter("rustiness", 0.3)
	link.material = lm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link
	mm.instance_count = LINKS
	_chain.multimesh = mm
	_chain.custom_aabb = AABB(Vector3(-140, -5, -140), Vector3(280, 30, 280))
	_chain.visible = false
	add_child(_chain)
	_sparks = FX.emitter(self, Color(1.0, 0.65, 0.15), 36, 0.45, 0.06, Vector3(0.45, 0.03, 0.4), Vector3(0, -9.0, 0), true)
	_sparks.top_level = true
	_sparks.local_coords = false
	_sparks.initial_velocity_min = 1.5
	_sparks.initial_velocity_max = 4.0
	_sparks.spread = 70.0
	_sparks.emitting = false
	_marks = SkidMarks.new()
	add_child(_marks)
