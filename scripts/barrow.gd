class_name Barrow
extends Interactable
## Gran's wheelbarrow: a physical thing you grab, push, load and tip. Loose pick-ups hop into
## the tray, a full load is slow and wide to turn, cornering too hard throws cargo out, and
## tipping it by the sell bin sells the lot. Appears once a Wheelbarrow has been crafted.
##
## Cargo rides as spring-jiggled models rather than stacked rigid bodies (which jitter and
## collapse); the moment something falls or is tipped out it is a real physics pick-up again.

const HOME := Vector3(2.4, 0.0, 7.6)
const HOME_YAW := 0.6
const OFFSET := 1.35          ## player to barrow centre while pushing
const SCOOP_RANGE := 2.3      ## loose pick-ups this close to the tray fly in while you push
const CATCH_RANGE := 0.85     ## anything landing this close to a parked tray stays in it
const TOSS_RANGE := 2.2       ## G next to a parked barrow drops straight into it
const BIN_RANGE := 3.2
const WHEEL_R := 0.27
const WHEEL_Z := 0.72
const SPILL_COOLDOWN := 0.9
const PAINT := Color(0.26, 0.52, 0.34)
const RIM := Color(0.2, 0.2, 0.23)

var cargo: Array = []         ## item ids, oldest first
var pusher: Node3D             ## the player (untyped so tests can load this without the Game autoload)
var heading := HOME_YAW
var speed := 0.0
var tilt := 0.0
var _tilt_vel := 0.0
var _spill_cd := 0.0
var _creak := 0.0
var _puff := 0.0
var _roll := 0.0              ## wheel angle
var _lift := 0.0              ## 0 parked on its legs .. 1 handles raised
var _last_push_pos := Vector3.ZERO
var _rut_from := Vector3.INF

var _rig: Node3D              ## pitches about the axle and rolls with the load
var _wheel: Node3D
var _tray: Node3D
var _cargo_root: Node3D
var _boards: Node3D
var _spring: Node3D
var _body: StaticBody3D
var _body_shape: CollisionShape3D
var _bounce: Array = []       ## per cargo model: [node, height offset, velocity]
var _ruts: SkidMarks
var _shown := false
var _ghosted: Array = []       ## loose pick-ups the walker is currently allowed to roll through


func _ready() -> void:
	add_to_group("barrow")
	add_to_group("saveable")
	add_to_group("daily")
	interact_radius = 1.5
	_build()
	position = HOME
	rotation.y = heading
	var g := _game()
	if g != null:
		g.inventory_changed.connect(refresh_owned.bind(g))
		refresh_owned(g)


func _game() -> GameState:
	return get_node_or_null("/root/Game") as GameState


# ---------------------------------------------------------------- ownership and upgrades

## Shows the barrow once you own one, and bolts on whichever parts you have crafted.
func refresh_owned(game: GameState) -> void:
	var owned := game.count("wheelbarrow") > 0
	var appeared := owned and not _shown and is_inside_tree() and Time.get_ticks_msec() > 4000
	_shown = owned
	visible = owned
	_set_solid(owned and pusher == null)
	if _boards != null:
		var had := _boards.visible
		_boards.visible = game.count("barrow_boards") > 0
		if owned and _boards.visible and not had and is_inside_tree():
			FX.burst(self, global_position + Vector3(0, 0.9, 0), Color(0.9, 0.75, 0.45), 12, 0.07, 3.0, -6.0)
	if _spring != null:
		_spring.visible = game.count("barrow_spring") > 0
	if appeared:
		scale = Vector3.ONE * 0.3
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		FX.burst(self, global_position + Vector3(0, 0.5, 0), Color(0.78, 0.68, 0.5), 18, 0.16, 3.0, -2.0, "sphere", 90.0)
		game.say("Your new wheelbarrow is parked by the workbench. Grab it with [E].")


func has_boards() -> bool:
	return _boards != null and _boards.visible


func has_spring() -> bool:
	return _spring != null and _spring.visible


func load_kg() -> float:
	return BarrowPhysics.load_kg(cargo)


func load_frac() -> float:
	return load_kg() / BarrowPhysics.capacity(has_boards())


func accepts(id: String) -> bool:
	return visible and BarrowPhysics.fits(cargo, id, has_boards())


func tray_pos() -> Vector3:
	return global_transform * Vector3(0, 0.68, 0.05)


func forward() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


# ---------------------------------------------------------------- cargo

## Puts one item in the tray. False if it does not belong or there is no room.
func load_item(id: String) -> bool:
	if not accepts(id):
		return false
	cargo.append(id)
	_add_model(id, 0.22)
	_tilt_vel += randf_range(-0.12, 0.12)
	return true


## A physics pick-up hops aboard (with the usual rising "blip" chain).
func load_pickup(p: WoodLog) -> bool:
	if not accepts(p.item_id) or p.is_queued_for_deletion():
		return false
	for i in p.amount:
		if not load_item(p.item_id):
			p.amount -= i
			return i > 0
	var now := Time.get_ticks_msec() / 1000.0
	WoodLog.combo = FX.pickup_combo(WoodLog.combo, now - WoodLog.last_pick)
	WoodLog.last_pick = now
	Sfx.play_on(self, "thud", 1.5 * FX.combo_pitch(WoodLog.combo))
	FX.burst(self, tray_pos(), Color(0.85, 0.72, 0.48), 4, 0.06, 1.6, -5.0)
	p.consume()
	return true


## What one piece of cargo looks like lying in the tray.
static func cargo_model(id: String, index: int) -> Node3D:
	var root := Node3D.new()
	if id == "wood":
		var log_mi := Art.cylinder(0.085, 0.09, 0.56, Art.WOOD)
		log_mi.rotation.x = PI * 0.5
		root.add_child(log_mi)
		for s in [-1.0, 1.0]:
			var cap := Art.cylinder(0.075, 0.075, 0.015, Art.WOOD.lightened(0.42))
			cap.rotation.x = PI * 0.5
			cap.position.z = 0.285 * s
			root.add_child(cap)
	elif id == "plank":
		root.add_child(Art.box(Vector3(0.19, 0.055, 0.6), Art.WOOD.lightened(0.35)))
	elif CropModel.is_crop(id):
		var veg := CropModel.produce(id)
		veg.scale = Vector3.ONE * 0.6
		root.add_child(veg)
	elif WoodLog.is_mineral(id):
		root.add_child(WoodLog.nugget(id, WoodLog.drop_color(id), 0.2))
	elif id == "hay":
		for k in 4:
			var straw := Art.box(Vector3(0.07, 0.05, 0.34 - 0.03 * k), WoodLog.drop_color(id).lightened(0.1 * (k % 3) - 0.06))
			straw.position = Vector3(0.045 * (k - 1.5), 0.02 * (k % 2), 0)
			root.add_child(straw)
		root.add_child(Art.box(Vector3(0.22, 0.09, 0.05), Color(0.78, 0.3, 0.22)))
	elif id == "moon_cheese":
		var wedge := Art.prism(Vector3(0.24, 0.17, 0.2), Color(1.0, 0.84, 0.3))
		root.add_child(wedge)
	elif id == "egg":
		var egg := Art.sphere(0.09, WoodLog.drop_color(id))
		egg.scale = Vector3(1.0, 1.25, 1.0)
		root.add_child(egg)
	else:
		var c := WoodLog.drop_color(id)
		var block := Art.box(Vector3(0.2, 0.11, 0.16), c)
		if id == "copper_ingot":
			block.material_override = Art.mat(c, true)
		root.add_child(block)
	root.rotation.y = sin(index * 3.1) * 0.35
	return root


func _add_model(id: String, drop: float) -> void:
	var m := cargo_model(id, _bounce.size())
	m.position = BarrowPhysics.slot_pos(_bounce.size()) + Vector3(0, drop, 0)
	_cargo_root.add_child(m)
	_bounce.append([m, drop, 0.0])


func _rebuild_cargo() -> void:
	for e in _bounce:
		(e[0] as Node3D).queue_free()
	_bounce.clear()
	for id in cargo:
		_add_model(str(id), 0.0)


## Takes the top item off; returns "" when empty.
func _pop_cargo() -> String:
	if cargo.is_empty():
		return ""
	var id: String = cargo.pop_back()
	var e: Array = _bounce.pop_back()
	(e[0] as Node3D).queue_free()
	return id


## Throws an item out as a real physics pick-up that stays put for a moment.
func _eject(id: String, at: Vector3, push: Vector3, hold: float) -> WoodLog:
	var host := get_parent()
	if host == null:
		return null
	var p := WoodLog.new()
	p.item_id = id
	if id != "wood" and id != "plank":
		p.chunk_color = WoodLog.drop_color(id)
	p.game = _game()
	p.age = -hold
	p.barrow_cd = hold + 2.0   # do not hop straight back into the tray
	host.add_child(p)
	p.global_position = at
	p.pop(push)
	return p


## Cornered too hard: the top of the load goes over the side.
func spill(count: int, side: float) -> int:
	var n := 0
	var out := Vector3(cos(heading), 0.0, -sin(heading)) * side
	for i in count:
		var id := _pop_cargo()
		if id == "":
			break
		_eject(id, tray_pos() + out * 0.35 + Vector3(0, 0.15 * i, 0), out * 2.6 + forward() * 1.2, 1.2)
		n += 1
	if n > 0:
		Sfx.play_on(self, "thud", 0.75)
		FX.burst(self, tray_pos(), Color(0.85, 0.72, 0.48), 10, 0.09, 3.0, -6.0)
		var g := _game()
		if g != null:
			g.say(["Cargo overboard!", "Whoa! Corners are not your friend.", "Gravity has made a withdrawal."][randi() % 3])
			g.shake.emit(0.25)
	return n


## Empties the tray: by the sell bin that is a bulk sale, anywhere else it all tumbles out.
## Returns how many pieces left the barrow.
func tip(game: GameState, at_bin: bool) -> int:
	if cargo.is_empty():
		game.say("You tip the empty barrow. Dramatic, but pointless.")
		return 0
	var n := cargo.size()
	var out: Array = cargo.duplicate()
	if at_bin:
		var sale := BarrowPhysics.bulk_sale(cargo)
		if int(sale["total"]) > 0:
			game.earn(int(sale["total"]))
			game.add_reputation(0.5)
			game.say("Bulk delivery! %d item(s) for $%d (barrow bonus included)." % [sale["sold"], sale["total"]])
			game.shake.emit(0.35)
			Sfx.play_on(self, "coin")
			FX.burst(self, tray_pos() + Vector3(0, 0.5, 0), Color(1.0, 0.82, 0.2), mini(60, 12 + n * 2), 0.15, 5.5, -9.0, "sphere", 40.0)
			out = sale["kept"]
		if is_inside_tree():
			FX.hit_stop(get_tree(), 0.35)
	else:
		game.say("Tipped out %d item(s)." % n)
	cargo.clear()
	_rebuild_cargo()
	for i in out.size():
		var spread := Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))
		_eject(str(out[i]), tray_pos() + forward() * 0.35 + Vector3(0, 0.09 * i, 0), forward() * 2.0 + spread, 3.0)
	Sfx.play_on(self, "thud", 0.65)
	FX.burst(self, global_position + forward() * 1.0 + Vector3(0, 0.1, 0), Color(0.75, 0.66, 0.5), 14, 0.16, 2.5, -2.0, "sphere", 85.0)
	_dump_anim()
	return n


func _dump_anim() -> void:
	if not is_inside_tree() or _tray == null:
		return
	var tw := create_tween()
	tw.tween_property(_tray, "rotation:x", 0.85, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_property(_tray, "rotation:x", 0.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func near_bin() -> bool:
	var bin := get_parent().get_node_or_null("SellBin") as Node3D if get_parent() != null else null
	return bin != null and Vector2(bin.global_position.x - global_position.x, bin.global_position.z - global_position.z).length() <= BIN_RANGE


# ---------------------------------------------------------------- pushing

func get_prompt(game: GameState) -> String:
	var kg := "%d/%d kg" % [int(round(load_kg())), int(BarrowPhysics.capacity(has_boards()))]
	if pusher != null:
		var tip_text := "sell the load" if near_bin() and not cargo.is_empty() else "tip out"
		return "Barrow %s   [E] set down   [G] %s" % [kg, tip_text]
	return "[E] Grab the wheelbarrow (%s)%s" % [kg, "" if not cargo.is_empty() else " - loose items hop in as you push"]


func interact(_g: GameState) -> void:
	var pl := get_tree().get_first_node_in_group("player")
	if pl != null:
		pl.call("grab_barrow", self)


## Picked up by the handles: heading starts the way the barrow already points.
func start_push(p: Node3D) -> void:
	pusher = p
	heading = rotation.y
	speed = 0.0
	_rut_from = Vector3.INF
	_set_solid(false)
	_ignore_loose()


## Loose items must never act as walls for the barrow: let the walker roll over them.
func _ignore_loose() -> void:
	var walker := pusher as PhysicsBody3D
	if walker == null or not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("pickup"):
		var p := n as WoodLog
		if p != null and not _ghosted.has(p) and p.global_position.distance_to(global_position) < 3.5:
			walker.add_collision_exception_with(p)
			_ghosted.append(p)
			p.tree_exiting.connect(_unghost.bind(p), CONNECT_ONE_SHOT)


func _unghost(p: WoodLog) -> void:
	var walker := pusher as PhysicsBody3D
	if walker != null and is_instance_valid(walker):
		walker.remove_collision_exception_with(p)
	_ghosted.erase(p)


func _restore_loose() -> void:
	for p in _ghosted.duplicate():
		if not is_instance_valid(p):
			continue
		var cb := _unghost.bind(p)
		if p.tree_exiting.is_connected(cb):
			p.tree_exiting.disconnect(cb)
		_unghost(p)
	_ghosted.clear()


func stop_push() -> void:
	_restore_loose()
	pusher = null
	speed = 0.0
	_rut_from = Vector3.INF
	rotation.y = heading
	_set_solid(visible)


func _set_solid(on: bool) -> void:
	if _body_shape != null:
		_body_shape.set_deferred("disabled", not on)


## One physics step of pushing. Takes the stick/keys as a world-space wish, returns the
## velocity the player should walk with, and runs the balance spring.
func drive(wish: Vector2, sprint: bool, delta: float) -> Vector2:
	var st := BarrowPhysics.steer(heading, speed, wish, load_frac(), sprint, delta)
	heading = st["heading"]
	speed = st["speed"]
	var side: float = speed * float(st["yaw_rate"])
	var bal := BarrowPhysics.balance(tilt, _tilt_vel, side, load_frac(), has_spring(), delta)
	tilt = bal["tilt"]
	_tilt_vel = bal["vel"]
	if bal["over"] and _spill_cd <= 0.0:
		_spill_cd = SPILL_COOLDOWN
		spill(BarrowPhysics.spill_count(tilt, cargo.size()), signf(tilt))
	return Vector2(sin(heading), cos(heading)) * speed


## Called after the player has moved: sit the barrow in front of their hands.
func follow(p_pos: Vector3, real_speed: float, delta: float) -> void:
	# Walls win: if the walker could not move, the wheel stops too.
	speed = minf(speed, real_speed + 1.2)
	global_position = p_pos + forward() * OFFSET
	rotation.y = heading
	_ignore_loose()
	_roll += real_speed / WHEEL_R * delta
	_creak -= delta * real_speed
	if _creak <= 0.0 and real_speed > 0.8:
		_creak = 2.1
		Sfx.play_on(self, "step_wood", randf_range(0.55, 0.7) - 0.12 * load_frac())
		# The wheel finds a pebble: everything in the tray hops.
		for e in _bounce:
			e[2] = float(e[2]) + randf_range(0.15, 0.5) * clampf(real_speed / 5.0, 0.0, 1.2) * (0.5 if has_spring() else 1.0)
	_lay_rut(real_speed, delta)


## Soft ruts in the grass and a puff of dirt behind a heavy wheel.
func _lay_rut(real_speed: float, delta: float) -> void:
	if _ruts == null or real_speed < 0.4:
		return
	var at := global_position + forward() * WHEEL_Z
	at.y = global_position.y + 0.035
	if _rut_from == Vector3.INF:
		_rut_from = at
		return
	if _rut_from.distance_to(at) < 0.28:
		return
	var c := SkidMarks.DIRT
	c.a = lerpf(0.28, 0.7, load_frac())
	_ruts.add_segment(_rut_from, at, c)
	_rut_from = at
	_puff -= delta * 6.0
	if _puff <= 0.0 and load_frac() > 0.45 and real_speed > 2.5:
		_puff = 0.5
		FX.burst(self, at + Vector3(0, 0.05, 0), Color(0.7, 0.58, 0.4), 4, 0.09, 1.2, -1.5, "sphere", 80.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_spill_cd = maxf(0.0, _spill_cd - delta)
	if pusher == null:
		var bal := BarrowPhysics.balance(tilt, _tilt_vel, 0.0, load_frac(), has_spring(), delta)
		tilt = bal["tilt"]
		_tilt_vel = bal["vel"]
		_catch_loose()
	_lift = move_toward(_lift, 1.0 if pusher != null else 0.0, delta * 6.0)
	_pose()
	for i in _bounce.size():
		var e: Array = _bounce[i]
		var y: float = e[1]
		var v: float = e[2]
		if y > 0.0 or v > 0.0:
			v -= 9.0 * delta
			y += v * delta
			if y <= 0.0:
				y = 0.0
				v = -v * 0.35 if v < -0.35 else 0.0
			e[1] = y
			e[2] = v
		var slide := Vector3(-tilt * 0.12 * (1.0 + i / 6), 0, 0)   # the heap leans with the roll
		(e[0] as Node3D).position = BarrowPhysics.slot_pos(i) + Vector3(0, y, 0) + slide


## Parked it rests on its legs; lifting the handles pitches it about the axle.
func _pose() -> void:
	var pitch := 0.14 * _lift
	var axle := Vector3(0, WHEEL_R, WHEEL_Z)
	var b := Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, pitch)
	_rig.transform = Transform3D(b, axle - b * axle)
	_wheel.rotation.x = _roll


## Anything that lands in a parked tray stays there.
func _catch_loose() -> void:
	if not is_inside_tree():
		return
	var t := tray_pos()
	for n in get_tree().get_nodes_in_group("pickup"):
		var p := n as WoodLog
		if p == null or p.carried or p.barrow_cd > 0.0 or p.age < WoodLog.ARM_TIME:
			continue
		var d := p.global_position - t
		if Vector2(d.x, d.z).length() < CATCH_RANGE and absf(d.y) < 0.7:
			load_pickup(p)


# ---------------------------------------------------------------- days and saving

## Gran wheels a far-flung barrow home overnight (cargo and all).
func on_new_day(game: GameState) -> void:
	if pusher != null or not visible:
		return
	if Vector2(position.x - HOME.x, position.z - HOME.z).length() > 28.0 or position.y < -3.0 or position.y > 20.0:
		position = HOME
		heading = HOME_YAW
		rotation.y = heading
		game.say("Gran wheeled your barrow home overnight. She did not look inside.")


func to_dict() -> Dictionary:
	return {"x": position.x, "y": position.y, "z": position.z, "yaw": heading, "cargo": cargo.duplicate()}


func from_dict(d: Dictionary) -> void:
	position = Vector3(float(d.get("x", HOME.x)), float(d.get("y", HOME.y)), float(d.get("z", HOME.z)))
	heading = float(d.get("yaw", HOME_YAW))
	rotation.y = heading
	cargo = []
	for id in d.get("cargo", []):
		if BarrowPhysics.rides(str(id)):
			cargo.append(str(id))
	if _cargo_root != null:
		_rebuild_cargo()


# ---------------------------------------------------------------- model

## Built from timber boards (grain shader) with an iron-tyred spoked wheel. +Z is forward.
func _build() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_tray = Node3D.new()
	_rig.add_child(_tray)
	var wood := Color(0.66, 0.46, 0.27)
	# Tray: planked floor and four flared sides.
	for k in 4:
		BuildKit.board(_tray, Vector3(0.17, 0.05, 0.84), Vector3(-0.255 + 0.17 * k, 0.43, 0.04), PAINT.darkened(0.12 + 0.05 * (k % 2)))
	for s in [-1.0, 1.0]:
		var side := Node3D.new()
		side.position = Vector3(0.38 * s, 0.57, 0.04)
		side.rotation.z = -0.22 * s
		_tray.add_child(side)
		BuildKit.board(side, Vector3(0.05, 0.27, 0.9), Vector3.ZERO, PAINT)
		BuildKit.board(side, Vector3(0.07, 0.045, 0.93), Vector3(0, 0.15, 0), wood)
		for z in [-0.36, 0.36]:
			BuildKit.nail(side, Vector3(0.032 * s, 0.07, z))
	for e in [[0.5, 0.26, 0.28], [-0.43, -0.2, 0.22]]:
		var end := Node3D.new()
		end.position = Vector3(0, 0.45 + float(e[2]) * 0.5, e[0])
		end.rotation.x = e[1]
		_tray.add_child(end)
		BuildKit.board(end, Vector3(0.74, float(e[2]), 0.05), Vector3.ZERO, PAINT.lightened(0.05))
		BuildKit.board(end, Vector3(0.78, 0.045, 0.07), Vector3(0, float(e[2]) * 0.55, 0), wood)
	# Sideboards (crafted): two extra rails on corner posts.
	_boards = Node3D.new()
	_tray.add_child(_boards)
	for s in [-1.0, 1.0]:
		for h in [0.84, 0.99]:
			BuildKit.board(_boards, Vector3(0.045, 0.1, 0.94), Vector3(0.45 * s, h, 0.04), wood.lightened(0.14))
		for z in [-0.4, 0.48]:
			BuildKit.board(_boards, Vector3(0.07, 0.42, 0.07), Vector3(0.44 * s, 0.84, z), wood.darkened(0.2))
	_boards.visible = false
	_cargo_root = Node3D.new()
	_tray.add_child(_cargo_root)
	# Shafts run from the axle back to the handles; legs hang under the rear.
	for s in [-1.0, 1.0]:
		var from := Vector3(0.12 * s, WHEEL_R, WHEEL_Z)
		var to := Vector3(0.37 * s, 0.66, -0.86)
		var d := to - from
		var shaft := BuildKit.board(_rig, Vector3(0.07, 0.07, d.length()), (from + to) * 0.5, wood.darkened(0.15))
		shaft.basis = Basis.looking_at(d.normalized(), Vector3.UP)
		var grip := Art.cylinder(0.047, 0.047, 0.2, RIM)
		grip.position = to + d.normalized() * 0.07
		grip.basis = Basis(Vector3.RIGHT, Vector3.UP.angle_to(d.normalized()))
		_rig.add_child(grip)
		BuildKit.board(_rig, Vector3(0.065, 0.44, 0.065), Vector3(0.3 * s, 0.22, -0.34), RIM.lightened(0.12))
		BuildKit.board(_rig, Vector3(0.1, 0.04, 0.16), Vector3(0.3 * s, 0.02, -0.34), RIM.lightened(0.12))
	var axle := Art.cylinder(0.03, 0.03, 0.34, RIM)
	axle.rotation.z = PI * 0.5
	axle.position = Vector3(0, WHEEL_R, WHEEL_Z)
	_rig.add_child(axle)
	# The wheel: iron tyre, wooden rim, six spokes.
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, WHEEL_R, WHEEL_Z)
	_rig.add_child(_wheel)
	for ring in [[0.195, WHEEL_R, RIM], [0.15, 0.2, wood]]:
		var mi := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = ring[0]
		t.outer_radius = ring[1]
		t.rings = 20
		t.ring_segments = 8
		mi.mesh = t
		mi.material_override = Art.mat(ring[2])
		mi.rotation.z = PI * 0.5
		_wheel.add_child(mi)
	for k in 3:
		var spoke := Art.box(Vector3(0.04, 0.33, 0.045), wood.lightened(0.12))
		spoke.rotation.x = k * PI / 3.0
		_wheel.add_child(spoke)
	var hub := Art.cylinder(0.06, 0.06, 0.12, RIM)
	hub.rotation.z = PI * 0.5
	_wheel.add_child(hub)
	# Sprung Wheel (crafted): a copper coil either side of the axle.
	_spring = Node3D.new()
	_rig.add_child(_spring)
	var copper := Color(0.95, 0.58, 0.28)
	for s in [-1.0, 1.0]:
		for k in 5:
			var coil := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.035
			t.outer_radius = 0.065
			t.rings = 10
			t.ring_segments = 6
			coil.mesh = t
			coil.material_override = Art.mat(copper, true)
			coil.position = Vector3(0.155 * s, WHEEL_R + 0.04 + 0.032 * k, WHEEL_Z - 0.02 * k)
			coil.rotation.x = -0.45
			_spring.add_child(coil)
	_spring.visible = false
	# Solid while parked, so you bump into it instead of walking through.
	_body = StaticBody3D.new()
	add_child(_body)
	_body_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.84, 0.55, 1.25)
	_body_shape.shape = bs
	_body_shape.position = Vector3(0, 0.38, 0.2)
	_body.add_child(_body_shape)
	_ruts = SkidMarks.new()
	add_child(_ruts)


## Gives the walker a matching bumper while pushing, so the barrow cannot pass through walls.
static func bumper() -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.6, 0.45, 0.8)
	cs.shape = bs
	cs.disabled = true
	return cs
