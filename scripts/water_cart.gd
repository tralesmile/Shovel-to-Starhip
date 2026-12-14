class_name WaterCart
extends Barrow
## Gran's Watering Cart: a tank on two wheels with a sprinkler rose slung across the front.
## Push it over the field and every dry plot it passes gets a drink. The water really sloshes;
## corner too hard at a run and a wave goes over the side. Refill at the pond or a Rain Barrel.
## It borrows the wheelbarrow's push, balance and tip controls ([E] / [G] / click).

const CART_HOME := Vector3(-3.0, 0.0, 7.0)
const CART_YAW := PI            ## rose facing the field
const TANK := 20.0              ## one unit waters one plot
const POND_FILL := 7.0          ## units a second at the pond's edge
const POND_MARGIN := 2.6
const RAIN_FILL := 0.12
const BARREL_UNITS := 10.0      ## one barrel load
const BARREL_RANGE := 2.4
const SPRAY_SPEED := 0.6        ## the rose only runs while you are walking it
const REACH_SIDE := 1.9
const REACH_BACK := 0.2
const REACH_AHEAD := 2.3
const DUMP_RADIUS := 3.2
const TANK_W := 0.78
const TANK_L := 0.86
const FLOOR_Y := 0.42
const WALL_H := 0.34
const COPPER := Color(0.86, 0.52, 0.28)

var water := 0.0
var slosh := Vector2.ZERO
var _slosh_vel := Vector2.ZERO
var _last_pos := Vector3.ZERO
var _last_vel := Vector3.ZERO
var _agitation := 0.0
var _surface: MeshInstance3D
var _water_shader: ShaderMaterial
var _spray: CPUParticles3D
var _bow: MeshInstance3D
var _bow_mat: ShaderMaterial
var _gauge: Node3D
var _spray_sfx := 0.0
var _fill_sfx := 0.0
var _filling := false


## Pure (tested): is a plot (in cart space, +Z ahead) under the rose?
static func under_rose(local: Vector3) -> bool:
	return absf(local.x) <= REACH_SIDE and local.z >= REACH_BACK and local.z <= REACH_AHEAD


## Pure (tested): water lost over the side for a lean past the spill angle.
static func slop_amount(tilt: float, have: float) -> float:
	return minf(have, 1.0 + maxf(0.0, absf(tilt) - BarrowPhysics.SPILL_ANGLE) * 10.0)


## Pure (tested): one step of the slosh spring. `accel` is the cart's acceleration in its own
## x/z plane; the surface piles up opposite to it. Returns [slope, slope_velocity].
static func slosh_step(s: Vector2, v: Vector2, accel: Vector2, delta: float) -> Array:
	var dt := minf(delta, 1.0 / 30.0)
	var target := (-accel * 0.022).limit_length(0.34)
	v += ((target - s) * 70.0 - v * 3.2) * dt
	s = (s + v * dt).limit_length(0.42)
	return [s, v]


static func by_pond(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(Terrain.POND_CENTER) <= Terrain.POND_RADIUS + POND_MARGIN


func _ready() -> void:
	add_to_group("water_cart")
	add_to_group("saveable")
	add_to_group("daily")
	interact_radius = 1.5
	_build()
	_build_cart_extras()
	position = CART_HOME
	heading = CART_YAW
	rotation.y = heading
	_last_pos = position
	var g := _game()
	if g != null:
		g.inventory_changed.connect(refresh_owned.bind(g))
		refresh_owned(g)
	_show_water()


func refresh_owned(game: GameState) -> void:
	var owned := game.count("water_cart") > 0
	var appeared := owned and not _shown and is_inside_tree() and Time.get_ticks_msec() > 4000
	_shown = owned
	visible = owned
	_set_solid(owned and pusher == null)
	if appeared:
		scale = Vector3.ONE * 0.3
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		FX.burst(self, global_position + Vector3(0, 0.6, 0), SplashFx.WATER, 18, 0.1, 3.0, -7.0, "sphere")
		game.say("Gran's Watering Cart is by the field. Wheel it to the pond to fill up.")


# ---------------------------------------------------------------- water

func accepts(_id: String) -> bool:
	return false


func load_kg() -> float:
	return water * 3.0


func load_frac() -> float:
	return clampf(water / TANK, 0.0, 1.0)


func _catch_loose() -> void:
	pass


func set_water(v: float) -> void:
	water = clampf(v, 0.0, TANK)
	_show_water()


func _show_water() -> void:
	if _surface == null:
		return
	_surface.visible = water > 0.05
	_surface.position.y = lerpf(FLOOR_Y + 0.04, FLOOR_Y + WALL_H - 0.05, load_frac())
	if _gauge != null:
		_gauge.scale.y = maxf(0.02, load_frac())


## Waters every dry plot under the rose. Returns how many drank.
func water_under_rose() -> int:
	if not is_inside_tree():
		return 0
	var n := 0
	# Position and heading only: the pop-in squash must not stretch the rose's reach.
	var inv := Transform3D(Basis(Vector3.UP, heading), global_position).affine_inverse()
	for node in get_tree().get_nodes_in_group("farmplot"):
		var p := node as FarmPlot
		if water < 1.0:
			break
		if p == null or p.state == FarmPlot.State.GRASS or p.watered or not under_rose(inv * p.global_position):
			continue
		p.soak()
		set_water(water - 1.0)
		n += 1
		SplashFx.ring(self, p.global_position + Vector3(0, 0.14, 0), 0.8)
		if water < 1.0:
			var g := _game()
			if g != null:
				g.say("The tank is dry. Wheel it to the pond or a Rain Barrel.")
	return n


## Anyone standing in the spray finds out about it. Returns how many did.
func spray_animals() -> int:
	if not is_inside_tree():
		return 0
	var n := 0
	var inv := Transform3D(Basis(Vector3.UP, heading), global_position).affine_inverse()
	var g := _game()
	for node in get_tree().get_nodes_in_group("goose"):
		var goose := node as Goose
		if goose != null and under_rose(inv * goose.global_position) and goose.drench(g):
			n += 1
	for node in get_tree().get_nodes_in_group("grass_bender"):
		var c := node as Critter
		if c != null and c.visible and under_rose(inv * c.global_position) and c.splashed():
			n += 1
	return n


func _soak_around(at: Vector3, radius: float) -> int:
	if not is_inside_tree():
		return 0
	var n := 0
	for node in get_tree().get_nodes_in_group("farmplot"):
		var p := node as FarmPlot
		if p == null or p.state == FarmPlot.State.GRASS or p.watered:
			continue
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= radius:
			p.soak()
			n += 1
	return n


## Cornered too hard: a wave goes over the side (and waters whatever it lands on).
func spill(_count: int, side: float) -> int:
	if water <= 0.05:
		return 0
	var lost := slop_amount(tilt, water)
	set_water(water - lost)
	var out := Vector3(cos(heading), 0.0, -sin(heading)) * side
	_slosh_vel += Vector2(side * 1.6, 0.0)
	_agitation = 1.0
	var at := global_position + out * 0.9
	_soak_around(at, 1.3)
	Sfx.play_on(self, "splash", 0.8)
	FX.burst(self, global_position + out * 0.45 + Vector3(0, 0.8, 0), SplashFx.WATER, int(10 + lost * 6.0), 0.09, 3.6, -10.0, "sphere", 55.0)
	SplashFx.ring(self, at + Vector3(0, 0.08, 0), 1.3)
	var g := _game()
	if g != null:
		g.say(["Splosh! Your boots are thoroughly watered.", "A wave goes over the side.", "Tides are not meant to happen on a farm."][randi() % 3])
		g.shake.emit(0.15)
	return 1


## [G] / click: pull the bung and dump the lot in one glorious deluge.
func tip(game: GameState, _at_bin: bool) -> int:
	if water < 1.0:
		game.say("The tank gives one sad drip.")
		return 0
	var n := _soak_around(global_position, DUMP_RADIUS)
	var units := water
	set_water(0.0)
	Sfx.play_on(self, "splash", 0.55)
	FX.burst(self, global_position + Vector3(0, 0.8, 0), SplashFx.WATER, int(30 + units * 3.0), 0.12, 5.5, -11.0, "sphere", 75.0)
	FX.shock_ring(self, global_position + Vector3(0, 0.1, 0), Color(0.55, 0.8, 1.0), DUMP_RADIUS, 0.6)
	for k in 6:
		var a := k * TAU / 6.0
		SplashFx.ring(self, global_position + Vector3(cos(a) * 1.6, 0.1, sin(a) * 1.6), 1.2)
	game.shake.emit(0.3)
	game.say("DELUGE! %d plot(s) drenched." % n)
	_dump_anim()
	return n


func _barrel() -> RainBarrelSpot:
	for node in get_tree().get_nodes_in_group("rainbarrel"):
		var b := node as RainBarrelSpot
		if b != null and RainBarrelSpot.loads(b.charge) >= 1 and b.global_position.distance_to(global_position) < BARREL_RANGE:
			return b
	return null


## One step of filling from the pond, a barrel or the sky.
func refill(delta: float) -> void:
	_filling = false
	if water >= TANK - 0.01:
		return
	var g := _game()
	if by_pond(global_position):
		set_water(water + POND_FILL * delta)
		_filling = true
	else:
		var b := _barrel()
		if b != null and TANK - water >= 1.0:
			b.set_charge(b.charge - 1.0)
			set_water(water + BARREL_UNITS)
			_filling = true
			Sfx.play_on(self, "splash", 1.1)
			FX.pour(self, b.global_position + Vector3(0, 1.1, 0), global_position + Vector3(0, 0.8, 0))
		elif g != null and Weather.is_wet(g.weather()):
			set_water(water + RAIN_FILL * delta)
	if _filling:
		_agitation = maxf(_agitation, 0.6)
		_fill_sfx -= delta
		if _fill_sfx <= 0.0:
			_fill_sfx = 0.28
			Sfx.play_on(self, "splosh", 0.7 + 0.8 * load_frac())   # the pitch climbs as it fills
			FX.burst(self, global_position + Vector3(0, 0.82, 0), SplashFx.WATER, 6, 0.05, 1.6, -8.0, "sphere", 50.0)
		if water >= TANK - 0.01 and g != null:
			g.say("Tank full! %d plots' worth." % int(TANK))


func follow(p_pos: Vector3, real_speed: float, delta: float) -> void:
	super.follow(p_pos, real_speed, delta)
	var spraying := real_speed > SPRAY_SPEED and water >= 1.0
	_set_spray(spraying)
	if spraying:
		water_under_rose()
		spray_animals()
		_spray_sfx -= delta
		if _spray_sfx <= 0.0:
			_spray_sfx = 0.34
			Sfx.play_on(self, "splash", randf_range(1.9, 2.3))


func stop_push() -> void:
	super.stop_push()
	_set_spray(false)


func _set_spray(on: bool) -> void:
	if _spray != null:
		_spray.emitting = on


func _process(delta: float) -> void:
	if not visible:
		return
	super._process(delta)
	refill(delta)
	_slosh_tick(delta)
	_bow_tick(delta)


func _slosh_tick(delta: float) -> void:
	if delta <= 0.0:
		return
	var vel := (global_position - _last_pos) / delta
	_last_pos = global_position
	if vel.length() > 14.0:
		vel = Vector3.ZERO   # teleported, not pushed
	var acc := (vel - _last_vel) / delta
	_last_vel = vel
	var right := Vector3(cos(heading), 0.0, -sin(heading))
	var local := Vector2(acc.dot(right), acc.dot(forward())).limit_length(22.0)
	var r := slosh_step(slosh, _slosh_vel, local, delta)
	slosh = r[0]
	_slosh_vel = r[1]
	_agitation = move_toward(_agitation, clampf(_slosh_vel.length() * 0.5, 0.0, 1.0), delta * 1.2)
	if _water_shader != null:
		_water_shader.set_shader_parameter("slosh", slosh)
		_water_shader.set_shader_parameter("agitation", _agitation)


## A rainbow stands in the spray while the sun is out.
func _bow_tick(delta: float) -> void:
	if _bow == null:
		return
	var g := _game()
	var sunny := g == null or (not Weather.is_wet(g.weather()) and g.sun_amount() > 0.5)
	var want := 1.0 if (_spray.emitting and sunny) else 0.0
	var now: float = _bow_mat.get_shader_parameter("strength")
	now = move_toward(now, want, delta * 2.0)
	_bow_mat.set_shader_parameter("strength", now)
	_bow.visible = now > 0.01


# ---------------------------------------------------------------- days and saving

func get_prompt(_game_state: GameState) -> String:
	var t := "%d/%d" % [int(floorf(water)), int(TANK)]
	if pusher != null:
		if _filling:
			return "Filling... %s   [E] set down" % t
		return "Watering Cart %s   walk the field to water   [E] set down   [G] dump it all" % t
	return "[E] Grab Gran's Watering Cart (%s)%s" % [t, "" if water >= 1.0 else " - fill it at the pond"]


func on_new_day(game: GameState) -> void:
	if pusher != null or not visible:
		return
	if Vector2(position.x - CART_HOME.x, position.z - CART_HOME.z).length() > 36.0 or position.y < -3.0 or position.y > 20.0:
		position = CART_HOME
		heading = CART_YAW
		rotation.y = heading
		_last_pos = position
		game.say("Gran wheeled the Watering Cart home overnight.")


func to_dict() -> Dictionary:
	return {"x": position.x, "y": position.y, "z": position.z, "yaw": heading, "water": snappedf(water, 0.01)}


func from_dict(d: Dictionary) -> void:
	position = Vector3(float(d.get("x", CART_HOME.x)), float(d.get("y", CART_HOME.y)), float(d.get("z", CART_HOME.z)))
	heading = float(d.get("yaw", CART_YAW))
	rotation.y = heading
	_last_pos = position
	set_water(float(d.get("water", 0.0)))


# ---------------------------------------------------------------- model

## Replaces the barrow's tray with a tank; keeps its frame hooks (_rig, _tray, _wheel).
func _build() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_tray = Node3D.new()
	_rig.add_child(_tray)
	_cargo_root = Node3D.new()
	_tray.add_child(_cargo_root)
	var wood := Color(0.62, 0.42, 0.24)
	var iron := Color(0.24, 0.25, 0.3)
	var mid_y := FLOOR_Y + WALL_H * 0.5
	BuildKit.board(_tray, Vector3(TANK_W + 0.08, 0.06, TANK_L + 0.08), Vector3(0, FLOOR_Y - 0.02, 0.04), wood.darkened(0.35))
	# Staved walls, two iron bands and a bright copper rim.
	for k in 5:
		var x := -TANK_W * 0.5 + TANK_W * (k + 0.5) / 5.0
		for z in [-TANK_L * 0.5, TANK_L * 0.5]:
			BuildKit.board(_tray, Vector3(TANK_W / 5.0 - 0.008, WALL_H, 0.05), Vector3(x, mid_y, 0.04 + z), wood.darkened(0.07 * (k % 3)))
	for k in 5:
		var z := -TANK_L * 0.5 + TANK_L * (k + 0.5) / 5.0
		for x in [-TANK_W * 0.5, TANK_W * 0.5]:
			BuildKit.board(_tray, Vector3(0.05, WALL_H, TANK_L / 5.0 - 0.008), Vector3(x, mid_y, 0.04 + z), wood.lightened(0.05 * (k % 2)))
	for y in [FLOOR_Y + 0.08, FLOOR_Y + WALL_H - 0.09, FLOOR_Y + WALL_H + 0.005]:
		var rim: bool = y > FLOOR_Y + WALL_H - 0.02
		var c := COPPER if rim else iron
		var t := 0.045 if rim else 0.02
		for z in [-TANK_L * 0.5 - 0.02, TANK_L * 0.5 + 0.02]:
			var a := Art.box(Vector3(TANK_W + 0.1, t, 0.04 if rim else 0.03), c)
			a.position = Vector3(0, y, 0.04 + z)
			_tray.add_child(a)
		for x in [-TANK_W * 0.5 - 0.02, TANK_W * 0.5 + 0.02]:
			var b := Art.box(Vector3(0.04 if rim else 0.03, t, TANK_L + 0.06), c)
			b.position = Vector3(x, y, 0.04)
			_tray.add_child(b)
	# Frame: two shafts to the handles, legs at the back.
	for s in [-1.0, 1.0]:
		var from := Vector3(0.3 * s, FLOOR_Y - 0.07, 0.4)
		var to := Vector3(0.37 * s, 0.68, -0.86)
		var d := to - from
		var shaft := BuildKit.board(_rig, Vector3(0.07, 0.07, d.length()), (from + to) * 0.5, wood.darkened(0.15))
		shaft.basis = Basis.looking_at(d.normalized(), Vector3.UP)
		var grip := Art.cylinder(0.047, 0.047, 0.2, iron)
		grip.position = to + d.normalized() * 0.07
		grip.basis = Basis(Vector3.RIGHT, Vector3.UP.angle_to(d.normalized()))
		_rig.add_child(grip)
		BuildKit.board(_rig, Vector3(0.065, 0.44, 0.065), Vector3(0.3 * s, 0.21, -0.34), iron.lightened(0.12))
		BuildKit.board(_rig, Vector3(0.1, 0.04, 0.16), Vector3(0.3 * s, 0.02, -0.34), iron.lightened(0.12))
		BuildKit.board(_rig, Vector3(0.05, 0.2, 0.08), Vector3(0.3 * s, 0.33, 0.3), iron)
	# Two wheels on one axle; _wheel turns the pair.
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, WHEEL_R, WHEEL_Z - 0.42)
	_rig.add_child(_wheel)
	var axle := Art.cylinder(0.03, 0.03, 1.1, iron)
	axle.rotation.z = PI * 0.5
	_wheel.add_child(axle)
	for s in [-1.0, 1.0]:
		var side := Node3D.new()
		side.position.x = 0.54 * s
		_wheel.add_child(side)
		for ring in [[0.2, WHEEL_R, iron], [0.155, 0.205, wood]]:
			var mi := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = ring[0]
			tm.outer_radius = ring[1]
			tm.rings = 20
			tm.ring_segments = 8
			mi.mesh = tm
			mi.material_override = Art.mat(ring[2])
			mi.rotation.z = PI * 0.5
			side.add_child(mi)
		for k in 3:
			var spoke := Art.box(Vector3(0.04, 0.34, 0.045), wood.lightened(0.14))
			spoke.rotation.x = k * PI / 3.0
			side.add_child(spoke)
		var hub := Art.cylinder(0.065, 0.065, 0.12, COPPER)
		hub.rotation.z = PI * 0.5
		side.add_child(hub)
	_body = StaticBody3D.new()
	add_child(_body)
	_body_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.0, 0.6, 1.1)
	_body_shape.shape = bs
	_body_shape.position = Vector3(0, 0.45, 0.1)
	_body.add_child(_body_shape)
	_ruts = SkidMarks.new()
	add_child(_ruts)


func _build_cart_extras() -> void:
	var iron := Color(0.24, 0.25, 0.3)
	_surface = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(TANK_W - 0.05, TANK_L - 0.05)
	plane.subdivide_width = 14
	plane.subdivide_depth = 14
	_surface.mesh = plane
	_water_shader = ShaderMaterial.new()
	_water_shader.shader = load("res://scripts/shaders/tank_water.gdshader")
	_surface.material_override = _water_shader
	_surface.position = Vector3(0, FLOOR_Y, 0.04)
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tray.add_child(_surface)
	# A brass level gauge on the handle end.
	var back := 0.04 - TANK_L * 0.5 - 0.05
	var slot := Art.box(Vector3(0.09, WALL_H - 0.06, 0.02), Color(0.93, 0.9, 0.8))
	slot.position = Vector3(0.18, FLOOR_Y + WALL_H * 0.5, back)
	_tray.add_child(slot)
	_gauge = Node3D.new()
	_gauge.position = Vector3(0.18, FLOOR_Y + 0.04, back - 0.015)
	_tray.add_child(_gauge)
	var bar := Art.box(Vector3(0.05, WALL_H - 0.08, 0.012), SplashFx.WATER)
	bar.position.y = (WALL_H - 0.08) * 0.5
	_gauge.add_child(bar)
	# Feed pipe and the rose: a wide copper bar slung low across the front.
	var pipe := Art.cylinder(0.035, 0.035, 0.5, COPPER, 8)
	pipe.rotation.x = PI * 0.5
	pipe.position = Vector3(0, FLOOR_Y + 0.08, 0.7)
	_tray.add_child(pipe)
	var rose := Art.cylinder(0.05, 0.05, 2.3, COPPER, 10)
	rose.rotation.z = PI * 0.5
	rose.position = Vector3(0, FLOOR_Y + 0.08, 0.94)
	_tray.add_child(rose)
	for k in 9:
		var nozzle := Art.cylinder(0.03, 0.045, 0.07, iron, 8)
		nozzle.position = Vector3(-1.08 + k * 0.27, FLOOR_Y + 0.02, 0.94)
		_tray.add_child(nozzle)
	_spray = CPUParticles3D.new()
	_spray.amount = 160
	_spray.lifetime = 0.42
	_spray.mesh = FX._mesh("sphere", 0.055, true)
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(1.1, 0.01, 0.02)
	_spray.direction = Vector3(0, 0.35, 1)
	_spray.spread = 16.0
	_spray.initial_velocity_min = 1.1
	_spray.initial_velocity_max = 2.1
	_spray.gravity = Vector3(0, -9.0, 0)
	_spray.color = Color(0.7, 0.9, 1.0)
	_spray.scale_amount_min = 0.5
	_spray.scale_amount_max = 1.1
	_spray.local_coords = false
	_spray.emitting = false
	_spray.position = Vector3(0, FLOOR_Y + 0.02, 0.96)
	add_child(_spray)
	_bow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 1.3)
	_bow.mesh = q
	_bow_mat = ShaderMaterial.new()
	_bow_mat.shader = load("res://scripts/shaders/spray_bow.gdshader")
	_bow_mat.set_shader_parameter("strength", 0.0)
	_bow.material_override = _bow_mat
	_bow.position = Vector3(0, 0.75, 1.25)
	_bow.visible = false
	add_child(_bow)
