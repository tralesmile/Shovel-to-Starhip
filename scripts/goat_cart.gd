class_name GoatCart
extends Interactable
## The Goat Cart: a two-wheeled farm cart you hitch behind your goat. It really trails the
## hitch (cutting corners, swinging back into line), leans onto one wheel when you gallop round
## a bend, hops after the goat on jumps, hoovers loose pick-ups off the ground while you ride,
## and tips its whole load at the sell bin for a bulk bonus. Mud climbs the paint as it rolls.
##
## As in the wheelbarrow, cargo rides as spring-jiggled models; anything that falls or is
## tipped out becomes a real physics pick-up again.

const HOME := Vector3(-14.6, 0.0, 6.4)
const HOME_YAW := 1.1
const SCOOP_RANGE := 2.4       ## from the middle of the bed
const RIDER_REACH := 2.6       ## loose things this near a rider go in the cart, not the pockets
const BIN_RANGE := 4.2
const TOSS_RANGE := 2.4
const BED_Y := 0.62
const SPILL_COOLDOWN := 0.9
const RED := Color(0.78, 0.2, 0.16)
const GREEN := Color(0.2, 0.46, 0.34)
const GOLD := Color(0.98, 0.76, 0.2)
const WOOD := Color(0.66, 0.46, 0.27)
const IRON := Color(0.2, 0.2, 0.23)
const HAY := Color(0.93, 0.78, 0.36)

var cargo: Array = []          ## item ids, oldest first
var goat: Critter              ## who is in the shafts (null = parked)
var heading := HOME_YAW
var axle := Vector2(HOME.x, HOME.z)
var speed := 0.0               ## ground speed of the axle
var tilt := 0.0
var mud := 0.0
var pending_hitch := false     ## loaded from a save: clip on as soon as the goat is ready
var _tilt_vel := 0.0
var _y := 0.0
var _vy := 0.0
var _pitch := 0.0
var _roll := 0.0               ## wheel angle
var dump_angle := 0.0          ## the bed tipping back to unload
var _spill_cd := 0.0
var _creak := 0.0
var _puff := 0.0
var _jingle := 0.0
var _bell_a := 0.0
var _bell_v := 0.0
var _settle := 1.0             ## 0..1 swing-in after hitching
var _mud_shown := -1.0
var _shown := false
var _was_lifted := false

var _walker: PhysicsBody3D     ## the rider who may roll through loose pick-ups
var _ghosted: Array = []

var _rig: Node3D               ## leans onto the outer wheel
var _tray: Node3D              ## sways on the axle and tips back to unload
var _wheels: Array[Node3D] = []
var _shafts: Array[MeshInstance3D] = []
var _bar: MeshInstance3D
var _prop: Node3D
var _cargo_root: Node3D
var _rails: Node3D
var _net: Node3D
var _harness: Node3D
var _bell: Node3D
var _body_shape: CollisionShape3D
var _bounce: Array = []        ## per cargo model: [node, height offset, velocity]
var _paint: Array[ShaderMaterial] = []
var _ruts: SkidMarks
var _rut_from := [Vector3.INF, Vector3.INF]


func _ready() -> void:
	add_to_group("goat_cart")
	add_to_group("saveable")
	add_to_group("daily")
	interact_radius = 1.6
	process_physics_priority = 10   # after the rider has moved the goat
	_build()
	_place_parked(HOME, HOME_YAW)
	var g := _game()
	if g != null:
		g.inventory_changed.connect(refresh_owned.bind(g))
		refresh_owned(g)
	else:
		visible = false


func _game() -> GameState:
	return get_node_or_null("/root/Game") as GameState


# ---------------------------------------------------------------- ownership and upgrades

func refresh_owned(game: GameState) -> void:
	var owned := game.count("goat_cart") > 0
	var appeared := owned and not _shown and is_inside_tree() and Time.get_ticks_msec() > 4000
	_shown = owned
	visible = owned
	if not owned and goat != null:
		unhitch()
	_set_solid(owned and goat == null)
	if _rails != null:
		_rails.visible = game.count("cart_rails") > 0
	if _net != null:
		_net.visible = game.count("cart_net") > 0
		_fit_net()
	if appeared:
		scale = Vector3.ONE * 0.3
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		FX.burst(self, global_position + Vector3(0, 0.6, 0), Color(0.93, 0.8, 0.45), 24, 0.14, 3.5, -3.0, "box", 90.0)
		game.say("Your Goat Cart is parked west of the farm. Bring the goat and press [E] at the cart.")


func has_rails() -> bool:
	return _rails != null and _rails.visible


func has_net() -> bool:
	return _net != null and _net.visible


func load_kg() -> float:
	return BarrowPhysics.load_kg(cargo)


func load_frac() -> float:
	return load_kg() / CartPhysics.capacity(has_rails())


func accepts(id: String) -> bool:
	return visible and CartPhysics.fits(cargo, id, has_rails())


func hitched() -> bool:
	return goat != null


## How much the load slows whoever is pulling it (1.0 for any other goat).
func speed_mult_for(c: Critter) -> float:
	return CartPhysics.speed_mult(load_frac()) if c != null and c == goat else 1.0


func tray_pos() -> Vector3:
	return global_transform * Vector3(0, BED_Y + 0.28, 0)


func forward() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


# ---------------------------------------------------------------- hitching

static func goat_forward(c: Node3D) -> Vector2:
	return CartPhysics.forward(c.rotation.y)


## Where the hitch ring sits behind this goat (ground x, z).
static func hitch_of(c: Node3D) -> Vector2:
	return Vector2(c.position.x, c.position.z) - goat_forward(c) * CartPhysics.HITCH_BACK * c.scale.x


## The farm's goat, if she is a friend and free to pull.
func ready_goat() -> Critter:
	if not is_inside_tree():
		return null
	for n in get_tree().get_nodes_in_group("flock_goat"):
		var c := n as Critter
		if c != null and c.tamed and not c.held and not c.thrown and not c.wheeling and c.position.x < 300.0:
			return c
	return null


func goat_near() -> Critter:
	var c := ready_goat()
	if c != null and Vector2(c.position.x - position.x, c.position.z - position.z).length() <= CartPhysics.HITCH_REACH:
		return c
	return null


## From the saddle: is the hitch ring close enough to clip on?
func in_saddle_reach(c: Critter) -> bool:
	if not visible or goat != null or c == null or not c.tamed:
		return false
	var front := axle + CartPhysics.forward(heading) * CartPhysics.DRAW_LEN
	var h := hitch_of(c)
	return minf(h.distance_to(front), h.distance_to(axle)) <= CartPhysics.SADDLE_REACH


## Puts the goat in the shafts: she steps in just ahead of the cart.
func hitch(c: Critter) -> bool:
	if c == null or goat != null or not visible or not c.tamed:
		return false
	if not c.ridden:
		var f := CartPhysics.forward(heading)
		var at := axle + f * (CartPhysics.DRAW_LEN + CartPhysics.HITCH_BACK * c.scale.x)
		FX.burst(self, c.position + Vector3(0, 0.5, 0), Color(0.85, 0.8, 0.65), 8, 0.14, 2.0, -1.0, "sphere", 120.0)
		c.position = Vector3(at.x, Critter.ground_y(at.x, at.y), at.y)
		c.rotation.y = heading
		c.home = c.position
	_attach(c, false)
	Sfx.play_on(self, "jingle")
	Sfx.play_on(self, "bleat", 1.15)
	return true


func _attach(c: Critter, snap: bool) -> void:
	goat = c
	pending_hitch = false
	_settle = 0.0
	_rut_from = [Vector3.INF, Vector3.INF]
	_set_solid(false)
	if snap:
		_snap_behind()
		_settle = 1.0
	_dress_goat(true)


## Loose goods fly to the cart past the rider, so they must never act as walls or steps.
func ignore_loose(walker: PhysicsBody3D) -> void:
	if walker != _walker:
		restore_loose()
		_walker = walker
	if walker == null or not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("pickup"):
		var p := n as WoodLog
		if p != null and not _ghosted.has(p) and p.global_position.distance_to(walker.global_position) < 6.0:
			walker.add_collision_exception_with(p)
			_ghosted.append(p)
			p.tree_exiting.connect(_unghost.bind(p), CONNECT_ONE_SHOT)


func _unghost(p: WoodLog) -> void:
	if is_instance_valid(_walker):
		_walker.remove_collision_exception_with(p)
	_ghosted.erase(p)


func restore_loose() -> void:
	for p in _ghosted.duplicate():
		if not is_instance_valid(p):
			continue
		var cb := _unghost.bind(p)
		if p.tree_exiting.is_connected(cb):
			p.tree_exiting.disconnect(cb)
		_unghost(p)
	_ghosted.clear()
	_walker = null


func unhitch() -> void:
	if goat == null:
		return
	restore_loose()
	_dress_goat(false)
	goat.home = goat.position
	goat = null
	speed = 0.0
	pending_hitch = false
	_vy = 0.0
	_y = Critter.ground_y(axle.x, axle.y)
	_pitch = 0.0
	_rut_from = [Vector3.INF, Vector3.INF]
	_set_solid(visible)
	_apply_transform()
	Sfx.play_on(self, "thud", 1.2)


## Straight out behind the goat (after a warp or a load).
func _snap_behind() -> void:
	if goat == null:
		return
	heading = goat.rotation.y
	axle = hitch_of(goat) - CartPhysics.forward(heading) * CartPhysics.DRAW_LEN
	_y = goat.position.y
	_vy = 0.0
	speed = 0.0
	tilt = 0.0
	_tilt_vel = 0.0
	_apply_transform()


func _place_parked(at: Vector3, yaw: float) -> void:
	heading = yaw
	axle = Vector2(at.x, at.z)
	_y = at.y
	position = at
	rotation.y = yaw


func _apply_transform() -> void:
	position = Vector3(axle.x, _y, axle.y)
	rotation.y = heading


func _set_solid(on: bool) -> void:
	if _body_shape != null:
		_body_shape.set_deferred("disabled", not on)


# ---------------------------------------------------------------- rolling

func _physics_process(delta: float) -> void:
	if visible:
		step(delta)


## One physics step: trail the goat, hop, lean, and shed cargo if driven like a hooligan.
func step(delta: float) -> void:
	_spill_cd = maxf(0.0, _spill_cd - delta)
	if pending_hitch and goat == null:
		var c := ready_goat()
		if c != null:
			_attach(c, true)
	if goat == null:
		speed = 0.0
		var r0 := CartPhysics.roll(tilt, _tilt_vel, 0.0, load_frac(), has_net(), delta)
		tilt = r0["tilt"]
		_tilt_vel = r0["vel"]
		_catch_loose()
		return
	if not is_instance_valid(goat) or goat.position.x > 300.0 or goat.position.y < -3.0:
		unhitch()   # indoors or off to the Moon: the cart stays where it was
		return
	var hitch_at := hitch_of(goat)
	if hitch_at.distance_to(axle) > CartPhysics.DRAW_LEN + 3.5:
		_snap_behind()   # she warped: bring the cart along
		return
	var was := axle
	var was_heading := heading
	var st := CartPhysics.trail(hitch_at, axle, goat.rotation.y)
	heading = st["heading"]
	axle = st["axle"]
	var moved := axle.distance_to(was)
	var raw := moved / maxf(delta, 0.0001)
	speed = lerpf(speed, minf(raw, 18.0), minf(1.0, 14.0 * delta))
	var rolled := (axle - was).dot(CartPhysics.forward(heading))
	_roll += rolled / CartPhysics.WHEEL_R
	var yaw_rate := wrapf(heading - was_heading, -PI, PI) / maxf(delta, 0.0001)
	var r := CartPhysics.roll(tilt, _tilt_vel, CartPhysics.side_accel(speed, yaw_rate) if _settle >= 1.0 else 0.0, load_frac(), has_net(), delta)
	tilt = r["tilt"]
	_tilt_vel = r["vel"]
	if r["over"] and _spill_cd <= 0.0:
		_spill_cd = SPILL_COOLDOWN
		spill(CartPhysics.spill_count(tilt, cargo.size(), has_net()), signf(tilt))
	var ground := Critter.ground_y(axle.x, axle.y)
	var h := CartPhysics.hop(_y, _vy, goat.position.y, ground, delta)
	_y = h["y"]
	_vy = h["vy"]
	if float(h["impact"]) > 0.0:
		_land(float(h["impact"]))
	_pitch = lerpf(_pitch, clampf((goat.position.y - _y) / CartPhysics.DRAW_LEN, -0.45, 0.45), minf(1.0, 16.0 * delta))
	_settle = minf(1.0, _settle + delta * 2.5)
	_apply_transform()
	var g := _game()
	if g != null:
		mud = CartPhysics.mud_step(mud, moved, g.ground_wet, Weather.is_wet(g.weather()), delta)
	if not goat.ridden:
		restore_loose()
		_catch_loose()
	else:
		ignore_loose(get_tree().get_first_node_in_group("player") as PhysicsBody3D if is_inside_tree() else null)
	_trail_effects(delta, moved)


func _land(impact: float) -> void:
	for e in _bounce:
		e[2] = float(e[2]) + randf_range(0.3, 0.7) * clampf(impact / 5.0, 0.2, 1.6) * (0.35 if has_net() else 1.0)
	if impact < 2.5:
		return
	Sfx.play_on(self, "thud", 0.7)
	for s in [-1.0, 1.0]:
		FX.burst(self, global_transform * Vector3(s * CartPhysics.TRACK * 0.5, 0.06, 0.0), Color(0.76, 0.66, 0.47), 9, 0.15, 2.4, -2.0, "sphere", 80.0)
	var n := CartPhysics.landing_spill(impact, cargo.size(), has_net())
	if n > 0:
		spill(n, 1.0 if randf() < 0.5 else -1.0, 4.5)


## Wheel ruts, dirt spray, the creak of a loaded axle and the jingle of the harness bell.
func _trail_effects(delta: float, moved: float) -> void:
	var lifted := absf(tilt) > CartPhysics.LIFT_ANGLE
	if lifted and not _was_lifted:
		Sfx.play_on(self, "step_wood", 0.5)
	_was_lifted = lifted
	var ground := Critter.ground_y(axle.x, axle.y)
	var grounded := _y - ground < 0.3
	if _ruts != null and speed > 0.4 and grounded:
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			# A lifted wheel leaves no rut.
			if lifted and signf(tilt) == s:
				_rut_from[k] = Vector3.INF
				continue
			var at: Vector3 = global_transform * Vector3(s * CartPhysics.TRACK * 0.5, 0.035, 0.0)
			if _rut_from[k] == Vector3.INF:
				_rut_from[k] = at
			elif (_rut_from[k] as Vector3).distance_to(at) >= 0.3:
				var c := SkidMarks.DIRT
				c.a = lerpf(0.26, 0.7, load_frac())
				_ruts.add_segment(_rut_from[k], at, c)
				_rut_from[k] = at
	_puff -= delta
	if grounded and speed > 5.0 and _puff <= 0.0:
		_puff = 0.11 if lifted else 0.2
		for s in [-1.0, 1.0]:
			if not (lifted and signf(tilt) == s):
				FX.burst(self, global_transform * Vector3(s * CartPhysics.TRACK * 0.5, 0.1, -0.35), Color(0.74, 0.63, 0.45), 4, 0.12, 1.6, -1.5, "sphere", 70.0)
	_creak -= moved
	if _creak <= 0.0 and speed > 0.8:
		_creak = 2.6
		Sfx.play_on(self, "step_wood", randf_range(0.45, 0.62))
		for e in _bounce:
			e[2] = float(e[2]) + randf_range(0.12, 0.45) * clampf(speed / 9.0, 0.1, 1.2) * (0.35 if has_net() else 1.0)
	_jingle -= moved
	if _jingle <= 0.0 and speed > 1.2:
		_jingle = 1.9
		_bell_v += randf_range(3.0, 5.0)
		Sfx.play_on(self, "jingle", randf_range(0.92, 1.1))


# ---------------------------------------------------------------- cargo

func load_item(id: String) -> bool:
	if not accepts(id):
		return false
	cargo.append(id)
	if cargo.size() <= CartPhysics.MAX_MODELS:
		_add_model(cargo.size() - 1, 0.3)
	_tilt_vel += randf_range(-0.1, 0.1)
	_fit_net()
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
	FX.burst(self, tray_pos(), HAY, 5, 0.07, 1.8, -5.0)
	p.consume()
	return true


## While you ride, the cart gets first claim on loose goods near the rider or the bed.
func claims(at: Vector3, rider: Node3D) -> bool:
	if goat == null or not (goat.ridden or speed > 0.8):
		return false
	if at.distance_to(tray_pos()) <= SCOOP_RANGE:
		return true
	return goat.ridden and rider != null and at.distance_to(rider.global_position + Vector3(0, 0.8, 0)) <= RIDER_REACH


## Anything that lands in the bed stays there.
func _catch_loose() -> void:
	if not is_inside_tree():
		return
	var inv := global_transform.affine_inverse()
	for n in get_tree().get_nodes_in_group("pickup"):
		var p := n as WoodLog
		if p == null or p.carried or p.barrow_cd > 0.0 or p.age < WoodLog.ARM_TIME:
			continue
		var d: Vector3 = inv * p.global_position
		if absf(d.x) < 0.68 and absf(d.z) < 0.86 and d.y > 0.4 and d.y < 1.8 + CartPhysics.heap_height(cargo.size()):
			load_pickup(p)


func _add_model(index: int, drop: float) -> void:
	var m := Barrow.cargo_model(str(cargo[index]), index)
	m.position = CartPhysics.slot_pos(index) + Vector3(0, drop, 0)
	_cargo_root.add_child(m)
	_bounce.append([m, drop, 0.0])


func _rebuild_cargo() -> void:
	for e in _bounce:
		(e[0] as Node3D).queue_free()
	_bounce.clear()
	for i in mini(cargo.size(), CartPhysics.MAX_MODELS):
		_add_model(i, 0.0)
	_fit_net()


## Takes the top item off; returns "" when empty.
func _pop_cargo() -> String:
	if cargo.is_empty():
		return ""
	var id: String = cargo.pop_back()
	while _bounce.size() > cargo.size():
		var e: Array = _bounce.pop_back()
		(e[0] as Node3D).queue_free()
	_fit_net()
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
	p.barrow_cd = hold + 2.0   # do not hop straight back aboard
	host.add_child(p)
	p.global_position = at
	p.pop(push)
	return p


## Over the side. `side` > 0 is the cart's right.
func spill(count: int, side: float, up: float = 0.0) -> int:
	var n := 0
	var out := Vector3(-cos(heading), 0.0, sin(heading)) * side
	for i in count:
		var id := _pop_cargo()
		if id == "":
			break
		_eject(id, tray_pos() + out * 0.75 + Vector3(0, 0.3 + 0.16 * i, 0), out * 2.8 + forward() * minf(speed, 8.0) * 0.35 + Vector3(0, up, 0), 1.6)
		n += 1
	if n > 0:
		Sfx.play_on(self, "thud", 0.75)
		FX.burst(self, tray_pos() + Vector3(0, 0.3, 0), HAY, 14, 0.09, 3.2, -6.0)
		var g := _game()
		if g != null:
			g.say(["Cargo overboard!", "The goat takes corners as a personal challenge.", "Some of your cart has chosen to stay behind.",
				"Wheee! (said the cargo, leaving)"][randi() % 4])
			g.shake.emit(0.25)
	return n


## Empties the bed: by the sell bin that is a bulk sale, anywhere else it all tumbles out.
func tip(game: GameState, at_bin: bool) -> int:
	if cargo.is_empty():
		game.say("The cart is empty. The goat appreciates it.")
		return 0
	var n := cargo.size()
	var out: Array = cargo.duplicate()
	if at_bin:
		var sale := CartPhysics.bulk_sale(cargo)
		if int(sale["total"]) > 0:
			game.earn(int(sale["total"]))
			game.add_reputation(0.5)
			game.say("Cartload delivered! %d item(s) for $%d (cart bonus included)." % [sale["sold"], sale["total"]])
			game.shake.emit(0.45)
			Sfx.play_on(self, "coin")
			FX.burst(self, tray_pos() + Vector3(0, 0.7, 0), Color(1.0, 0.82, 0.2), mini(80, 16 + n), 0.15, 6.0, -9.0, "sphere", 40.0)
			out = sale["kept"]
		if is_inside_tree():
			FX.hit_stop(get_tree(), 0.35)
	else:
		game.say("Tipped out %d item(s)." % n)
	cargo.clear()
	_rebuild_cargo()
	var back := -forward()
	for i in mini(out.size(), 60):
		var spread := Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))
		_eject(str(out[i]), global_position + back * 1.15 + Vector3(0, 0.7 + 0.05 * i, 0), back * 2.2 + spread, 3.0)
	for i in range(60, out.size()):
		cargo.append(out[i])   # a mountain tips in two goes, so the physics keeps up
	_rebuild_cargo()
	Sfx.play_on(self, "thud", 0.6)
	FX.burst(self, global_position + back * 1.4 + Vector3(0, 0.1, 0), Color(0.75, 0.66, 0.5), 18, 0.17, 2.6, -2.0, "sphere", 85.0)
	_dump_anim()
	return n


func _dump_anim() -> void:
	if not is_inside_tree() or _tray == null:
		return
	var tw := create_tween()
	tw.tween_property(self, "dump_angle", -0.62, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(self, "dump_angle", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func near_bin() -> bool:
	var bin := get_parent().get_node_or_null("SellBin") as Node3D if get_parent() != null else null
	return bin != null and Vector2(bin.global_position.x - global_position.x, bin.global_position.z - global_position.z).length() <= BIN_RANGE


## G from the saddle: clip on, tip or sell, or (empty) slip the shafts. False if not about the cart.
func saddle_action(game: GameState, mount: Critter) -> bool:
	if not visible or mount == null:
		return false
	if goat == mount:
		if cargo.is_empty():
			unhitch()
			game.say("Cart unhitched. Ride back to it and press [G] to clip on again.")
		else:
			tip(game, near_bin())
		return true
	if in_saddle_reach(mount) and hitch(mount):
		game.say("Clipped on! Loose goods hop into the cart as you ride. [G] tips or sells.")
		return true
	return false


## What the HUD adds to the riding prompt.
func saddle_hint(mount: Critter) -> String:
	if not visible or mount == null:
		return ""
	if goat == mount:
		var kg := "%d/%d kg" % [int(round(load_kg())), int(CartPhysics.capacity(has_rails()))]
		if cargo.is_empty():
			return "Cart %s  [{drop_item}] unhitch" % kg
		return "Cart %s  [{drop_item}] %s" % [kg, "SELL the load" if near_bin() else "tip out"]
	return "[{drop_item}] hitch the cart" if in_saddle_reach(mount) else ""


# ---------------------------------------------------------------- on foot

func _action(game: GameState) -> String:
	var ready := goat_near() != null and game.count("goat_cart") > 0
	return CartPhysics.action(cargo.size(), near_bin(), goat != null, ready)


func get_prompt(game: GameState) -> String:
	if not visible:
		return ""
	var kg := "%d/%d kg" % [int(round(load_kg())), int(CartPhysics.capacity(has_rails()))]
	match _action(game):
		"sell":
			return "[E] Sell the whole cartload (%s)" % kg
		"unhitch":
			return "[E] Unhitch the Goat Cart (%s)" % kg
		"hitch":
			return "[E] Hitch your goat to the cart (%s)" % kg
		"tip":
			return "[E] Tip the cart out (%s)" % kg
	if ready_goat() == null:
		return "Goat Cart (%s) - befriend the goat to pull it" % kg
	return "Goat Cart (%s) - bring your goat closer (whistle or lead her over)" % kg


func interact(game: GameState) -> void:
	if not visible:
		return
	match _action(game):
		"sell":
			tip(game, true)
		"unhitch":
			unhitch()
			game.say("Unhitched. The goat does a little victory trot.")
		"hitch":
			if hitch(goat_near()):
				game.say("Hitched! She follows you with it. Ride her and loose goods hop aboard.")
		"tip":
			tip(game, false)
		_:
			game.say("The cart needs a goat. Befriend her, then bring her over.")


# ---------------------------------------------------------------- looks

func _process(delta: float) -> void:
	if not visible:
		return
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
		var slide := Vector3(-tilt * 0.12 * (1.0 + i / 12), 0, 0)   # the heap leans with the roll
		(e[0] as Node3D).position = CartPhysics.slot_pos(i) + Vector3(0, y, 0) + slide
	if absf(mud - _mud_shown) > 0.01:
		_mud_shown = mud
		for m in _paint:
			m.set_shader_parameter("mud", mud)
	if _bell != null and goat != null:
		_bell_v += (-_bell_a * 70.0 - _bell_v * 3.2) * minf(delta, 0.033)
		_bell_a = clampf(_bell_a + _bell_v * minf(delta, 0.033), -0.9, 0.9)
		_bell.rotation.x = _bell_a


## Leans about the outer wheel once the inner one lifts; the shafts reach to the goat.
func _pose() -> void:
	var lift := signf(tilt) * maxf(0.0, absf(tilt) - CartPhysics.LIFT_ANGLE) * 0.9
	var pivot := Vector3(-signf(tilt) * CartPhysics.TRACK * 0.5, 0, 0)
	var lean := Basis(Vector3.BACK, lift)
	var pitch := Basis(Vector3.RIGHT, -_pitch)
	var axle_at := Vector3(0, CartPhysics.WHEEL_R, 0)
	_rig.transform = Transform3D(lean, pivot - lean * pivot)
	var sway := Basis(Vector3.BACK, tilt * 0.35)
	_tray.basis = sway * pitch * Basis(Vector3.RIGHT, dump_angle)
	_tray.position = axle_at
	for k in 2:
		_wheels[k].rotation.x = _roll
	# Shafts: from the bed's front corners, past the crossbar at the hitch, along her flanks.
	var s := goat.scale.x if goat != null else 1.0
	var ring := Vector3(0, 0.66 * s, CartPhysics.DRAW_LEN)
	var tip_at := Vector3(0, 0.66 * s, CartPhysics.DRAW_LEN + 0.78 * s)
	if goat == null:
		ring = Vector3(0, 0.2, CartPhysics.DRAW_LEN)
		tip_at = Vector3(0, 0.05, CartPhysics.DRAW_LEN + 0.55)
	elif _settle < 1.0:
		ring.y = lerpf(0.2, ring.y, _settle)
		tip_at.y = lerpf(0.05, tip_at.y, _settle)
	else:
		# The goat's end of the shafts stays on the goat, however the cart leans or lags.
		var inv := (_rig.global_transform if _rig.is_inside_tree() else Transform3D.IDENTITY).affine_inverse()
		var f := Vector3(sin(goat.rotation.y), 0, cos(goat.rotation.y))
		var base := goat.global_position if goat.is_inside_tree() else goat.position
		ring = inv * (base - f * CartPhysics.HITCH_BACK * s + Vector3(0, 0.66 * s, 0))
		tip_at = inv * (base + f * 0.28 * s + Vector3(0, 0.66 * s, 0))
	var spread := 0.31 * s if goat != null else 0.36
	var side_dir := Vector3.RIGHT
	if goat != null and _settle >= 1.0:
		var d := tip_at - ring
		side_dir = Vector3(d.z, 0, -d.x).normalized()
	for k in 2:
		var sx := -1.0 if k == 0 else 1.0
		var from: Vector3 = _tray.transform * Vector3(0.4 * sx, BED_Y - 0.06 - CartPhysics.WHEEL_R, 0.7)
		var mid := ring + side_dir * spread * sx
		_stretch(_shafts[k * 2], from, mid)
		_stretch(_shafts[k * 2 + 1], mid, tip_at + side_dir * spread * sx)
	_stretch(_bar, ring - side_dir * (spread + 0.06), ring + side_dir * (spread + 0.06))
	_prop.visible = goat == null


## Lays a unit-length beam between two points.
func _stretch(beam: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.01:
		return
	var z := d / length
	var x := Vector3.UP.cross(z)
	x = Vector3.RIGHT if x.length() < 0.01 else x.normalized()
	beam.transform = Transform3D(Basis(x, z.cross(x), z * length), (a + b) * 0.5)


func _painted(parent: Node3D, size: Vector3, pos: Vector3, along: int, colour: Color, flowers: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/shaders/cart_paint.gdshader")
	m.set_shader_parameter("paint", colour)
	m.set_shader_parameter("half_size", Vector2((size.x if along == 0 else size.z) * 0.5, size.y * 0.5))
	m.set_shader_parameter("along_axis", along)
	m.set_shader_parameter("flowers", 1.0 if flowers else 0.0)
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	_paint.append(m)
	return mi


func _torus(parent: Node3D, inner: float, outer: float, c: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 8
	mi.mesh = t
	mi.material_override = Art.mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	var wr := CartPhysics.WHEEL_R
	# Axle beam and two big spoked wheels with iron tyres and yellow felloes.
	var beam := Art.box(Vector3(CartPhysics.TRACK, 0.09, 0.09), IRON)
	beam.position.y = wr
	_rig.add_child(beam)
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * CartPhysics.TRACK * 0.5, wr, 0)
		_rig.add_child(w)
		_torus(w, wr - 0.055, wr, IRON, Vector3.ZERO).rotation.z = PI * 0.5
		_torus(w, wr - 0.13, wr - 0.052, GOLD, Vector3.ZERO).rotation.z = PI * 0.5
		for k in 4:
			var spoke := Art.box(Vector3(0.05, (wr - 0.1) * 2.0, 0.055), GOLD)
			spoke.rotation.x = k * PI / 4.0
			w.add_child(spoke)
		var hub := Art.cylinder(0.1, 0.1, 0.17, RED)
		hub.rotation.z = PI * 0.5
		w.add_child(hub)
		var cap := Art.sphere(0.045, IRON)
		cap.position.x = 0.1 * sx
		w.add_child(cap)
		_wheels.append(w)
	# The tray pivots on the axle, so its parts are hung from an offset node.
	_tray = Node3D.new()
	_tray.position.y = wr
	_rig.add_child(_tray)
	var bed := Node3D.new()
	bed.position.y = -wr
	_tray.add_child(bed)
	for k in 6:
		BuildKit.board(bed, Vector3(0.185, 0.06, 1.5), Vector3(-0.4625 + 0.185 * k, BED_Y, 0), WOOD.darkened(0.04 * (k % 3)))
	for sx in [-1.0, 1.0]:
		_painted(bed, Vector3(0.07, 0.4, 1.56), Vector3(0.59 * sx, BED_Y + 0.21, 0), 2, RED, true)
		BuildKit.board(bed, Vector3(0.1, 0.05, 1.62), Vector3(0.59 * sx, BED_Y + 0.43, 0), WOOD)
		for z in [-0.74, 0.74]:
			BuildKit.board(bed, Vector3(0.11, 0.56, 0.11), Vector3(0.59 * sx, BED_Y + 0.22, z), GREEN)
			var knob := Art.sphere(0.065, GOLD)
			knob.position = Vector3(0.59 * sx, BED_Y + 0.54, z)
			bed.add_child(knob)
		for z in [-0.4, 0.0, 0.4]:
			BuildKit.nail(bed, Vector3(0.632 * sx, BED_Y + 0.37, z))
	_painted(bed, Vector3(1.12, 0.4, 0.07), Vector3(0, BED_Y + 0.21, 0.76), 0, GREEN, true)
	_painted(bed, Vector3(1.12, 0.3, 0.07), Vector3(0, BED_Y + 0.16, -0.76), 0, GREEN, true)
	# A bed of loose straw.
	for k in 46:
		var straw := Art.box(Vector3(0.025, 0.018, 0.2 + 0.1 * (k % 3) / 3.0), HAY.darkened(0.14 * (k % 4) / 3.0))
		straw.position = Vector3(sin(k * 7.13) * 0.46, BED_Y + 0.042 + 0.006 * (k % 5), sin(k * 3.77 + 1.0) * 0.64)
		straw.rotation = Vector3(0, k * 1.7, 0)
		bed.add_child(straw)
	# Harvest Rails (crafted): a second storey of slats.
	_rails = Node3D.new()
	bed.add_child(_rails)
	for sx in [-1.0, 1.0]:
		for hgt in [0.64, 0.82]:
			BuildKit.board(_rails, Vector3(0.045, 0.08, 1.62), Vector3(0.66 * sx, BED_Y + hgt, 0), WOOD.lightened(0.16))
		for z in [-0.74, -0.25, 0.25, 0.74]:
			var post := BuildKit.board(_rails, Vector3(0.06, 0.5, 0.06), Vector3(0.63 * sx, BED_Y + 0.66, z), WOOD.darkened(0.1))
			post.rotation.z = -0.12 * sx
	for z in [-0.8, 0.8]:
		BuildKit.board(_rails, Vector3(1.32, 0.08, 0.045), Vector3(0, BED_Y + 0.82, z), WOOD.lightened(0.16))
	_rails.visible = false
	_cargo_root = Node3D.new()
	bed.add_child(_cargo_root)
	# Rope Net (crafted): knotted lines pulled over the heap and tied down the sides.
	_net = Node3D.new()
	bed.add_child(_net)
	var rope := Color(0.52, 0.38, 0.2)
	for k in 5:
		var z := -0.62 + 0.31 * k
		_net_line(Vector3(-0.58, 0.0, z), Vector3(0.58, 0.0, z), rope)
		for sx in [-1.0, 1.0]:
			_net_line(Vector3(0.58 * sx, 0.0, z), Vector3(0.65 * sx, -1.0, z), rope)
	for k in 5:
		var x := -0.46 + 0.23 * k
		_net_line(Vector3(x, 0.0, -0.66), Vector3(x, 0.0, 0.66), rope)
	_net.visible = false
	# Shafts and crossbar are unit beams, stretched into place every frame.
	for k in 4:
		var shaft := Art.box(Vector3(0.065, 0.065, 1.0), GREEN if k % 2 == 0 else WOOD)
		_rig.add_child(shaft)
		_shafts.append(shaft)
	_bar = Art.box(Vector3(0.075, 0.075, 1.0), WOOD.darkened(0.2))
	_rig.add_child(_bar)
	# A prop leg keeps the parked cart level.
	_prop = Node3D.new()
	_rig.add_child(_prop)
	BuildKit.board(_prop, Vector3(0.08, 0.58, 0.08), Vector3(0, 0.29, 0.66), IRON.lightened(0.15))
	BuildKit.board(_prop, Vector3(0.24, 0.05, 0.14), Vector3(0, 0.025, 0.66), IRON.lightened(0.15))
	# Solid while parked.
	var body := StaticBody3D.new()
	add_child(body)
	_body_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.5, 0.66, 1.6)
	_body_shape.shape = bs
	_body_shape.position = Vector3(0, 0.62, 0)
	body.add_child(_body_shape)
	_ruts = SkidMarks.new()
	add_child(_ruts)
	_pose()


func _net_line(a: Vector3, b: Vector3, c: Color) -> void:
	var mi := Art.box(Vector3(0.022, 0.022, 1.0), c)
	mi.set_meta("a", a)
	mi.set_meta("b", b)
	mi.visibility_range_end = 40.0
	_net.add_child(mi)


## Drapes the net over whatever is aboard: y = 0 in a line's points means "heap top",
## y = -1 means "tied to the side rail".
func _fit_net() -> void:
	if _net == null or not _net.visible:
		return
	var top := BED_Y + maxf(0.46, 0.24 + CartPhysics.heap_height(cargo.size()))
	for mi: MeshInstance3D in _net.get_children():
		var a: Vector3 = mi.get_meta("a")
		var b: Vector3 = mi.get_meta("b")
		a.y = top if a.y > -0.5 else BED_Y + 0.4
		b.y = top if b.y > -0.5 else BED_Y + 0.4
		_stretch(mi, a, b)


## A red collar, breast band and a swinging brass bell while she is in harness.
func _dress_goat(on: bool) -> void:
	if goat == null or goat.rig == null:
		return
	if _harness != null and is_instance_valid(_harness) and _harness.get_parent() != goat.rig.body:
		_harness.queue_free()
		_harness = null
	if _harness == null or not is_instance_valid(_harness):
		if not on:
			return
		_harness = Node3D.new()
		goat.rig.body.add_child(_harness)
		var band := _torus(_harness, 0.245, 0.29, RED, Vector3(0, 0.735, 0.21))
		band.rotation.x = PI * 0.5
		var girth := _torus(_harness, 0.255, 0.29, RED.darkened(0.25), Vector3(0, 0.725, -0.1))
		girth.rotation.x = PI * 0.5
		var collar := _torus(_harness, 0.135, 0.19, GREEN, Vector3(0, 0.86, 0.36))
		collar.rotation.x = 0.62
		_bell = Node3D.new()
		_bell.position = Vector3(0, 0.77, 0.52)
		_harness.add_child(_bell)
		var cup := Art.cylinder(0.035, 0.075, 0.1, GOLD)
		cup.material_override = Art.mat(GOLD, true)
		cup.position.y = -0.07
		_bell.add_child(cup)
		var clapper := Art.sphere(0.028, IRON)
		clapper.position.y = -0.13
		_bell.add_child(clapper)
	_harness.visible = on


# ---------------------------------------------------------------- days and saving

## Gran leads a stray, unhitched cart home overnight (cargo and all).
func on_new_day(game: GameState) -> void:
	if goat != null or not visible:
		return
	if Vector2(position.x - HOME.x, position.z - HOME.z).length() > 45.0 or position.y < -3.0 or position.y > 20.0:
		_place_parked(HOME, HOME_YAW)
		game.say("Gran hauled your cart home overnight. Her back would like a word.")


func to_dict() -> Dictionary:
	return {"x": position.x, "y": position.y, "z": position.z, "yaw": heading, "cargo": cargo.duplicate(),
		"hitched": goat != null or pending_hitch, "mud": mud}


func from_dict(d: Dictionary) -> void:
	unhitch()
	_place_parked(Vector3(float(d.get("x", HOME.x)), float(d.get("y", HOME.y)), float(d.get("z", HOME.z))), float(d.get("yaw", HOME_YAW)))
	mud = clampf(float(d.get("mud", 0.0)), 0.0, 1.0)
	pending_hitch = bool(d.get("hitched", false))
	cargo = []
	for id in d.get("cargo", []):
		if BarrowPhysics.rides(str(id)):
			cargo.append(str(id))
	if _cargo_root != null:
		_rebuild_cargo()
