class_name Bicycle
extends Interactable
## Gran's Bone-Shaker: a bicycle you build at the workbench, then really ride. Built from tubes
## in code, with spoke-blur wheels, mudguards, a bottle dynamo lamp that only shines while you
## pedal, a bell, and bolt-on extras (wicker basket, playing card, cardboard wings).

const ID := "bicycle"
const BASKET := "bike_basket"
const CARD := "bike_card"
const WINGS := "bike_wings"
const HOME := Vector3(4.6, 0.0, 4.0)
const HOME_YAW := 1.4
const WHEEL_R := 0.36
const REAR := Vector3(0.0, WHEEL_R, -0.46)
const FRONT := Vector3(0.0, WHEEL_R, 0.48)
const CRANK := Vector3(0.0, 0.47, -0.08)
const CRANK_R := 0.07
const SEAT := Vector3(0.0, 0.66, -0.22)
const BARS := Vector3(0.0, 0.93, 0.27)
const GRIP_X := 0.21
const BASKET_REACH := 1.8      ## extra pick-up reach with the basket on
const ENAMEL := preload("res://scripts/shaders/bike_enamel.gdshader")
const SPOKES := preload("res://scripts/shaders/spoke_wheel.gdshader")
const STREAK := preload("res://scripts/shaders/wind_streak.gdshader")

var heading := HOME_YAW
var rider: Node3D = null
var crank_angle := 0.0
var wheel_angle := 0.0
var speed := 0.0
var mud := 0.0
var flex := 0.0              ## suspension squash after a landing
var _flex_v := 0.0
var best_wheelie := 0.0
var best_air := 0.0
var odometer := 0.0
var in_basket: Array = []     ## ids shown in the basket, newest last
var _bell_cd := 0.0
var _clack := 0.0
var _shown := false

var frame: Node3D             ## everything that leans and wheelies
var _steer: Node3D            ## front wheel, fork and bars
var _front_wheel: Node3D
var _rear_wheel: Node3D
var _crank: Node3D
var _pedals: Array[Node3D] = []
var _spoke_mats: Array[ShaderMaterial] = []
var _paint: Array[ShaderMaterial] = []
var _basket_node: Node3D
var _basket_fill: Node3D
var _card_node: Node3D
var _wing_node: Node3D
var _lamp: SpotLight3D
var _lens: StandardMaterial3D
var _stand: Node3D
var _marks: SkidMarks
var _mark_from := Vector3.INF
var _streaks: Node3D
var _streak_mat: ShaderMaterial


func _ready() -> void:
	name = "Bicycle"
	add_to_group("bicycle")
	add_to_group("saveable")
	add_to_group("daily")
	interact_radius = 1.4
	height_reach = 1.6
	position = HOME
	_build()
	_pose_parked()
	var g := _game()
	if g != null:
		g.inventory_changed.connect(refresh_owned.bind(g))
		refresh_owned(g)
	else:
		visible = false


func _game() -> GameState:
	return get_node_or_null("/root/Game") as GameState


func refresh_owned(game: GameState) -> void:
	var owned := game.count(ID) > 0
	var appeared := owned and not _shown and is_inside_tree() and Time.get_ticks_msec() > 4000
	_shown = owned
	visible = owned
	_basket_node.visible = game.count(BASKET) > 0
	_card_node.visible = game.count(CARD) > 0
	_wing_node.visible = game.count(WINGS) > 0
	if appeared:
		scale = Vector3.ONE * 0.3
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		FX.burst(self, global_position + Vector3(0, 0.6, 0), Color(0.93, 0.8, 0.45), 24, 0.12, 3.5, -3.0, "box", 90.0)
		game.say("Gran's Bone-Shaker is leaning by the workbench. [E] to hop on.")


func has_basket() -> bool:
	return _basket_node.visible


func has_card() -> bool:
	return _card_node.visible


func has_wings() -> bool:
	return _wing_node.visible


func get_prompt(_g: GameState) -> String:
	if rider != null:
		return ""
	var extra := "  (best wheelie %.0f m, best air %.1f s)" % [best_wheelie, best_air] if best_wheelie > 1.0 or best_air > 0.5 else ""
	return "[E] Ride Gran's Bone-Shaker" + extra


func interact(_g: GameState) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p != null and visible and p.has_method("mount_bike"):
		p.mount_bike(self)


# ---------------------------------------------------------------- riding

func set_rider(who: Node3D) -> void:
	rider = who
	_stand.visible = who == null
	_mark_from = Vector3.INF
	speed = 0.0
	if who == null:
		_pose_parked()
		_streaks.visible = false
		_set_lamp(0.0)


func forward() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))


## Called by the rider every physics step. lean in radians, wheelie = nose-up angle,
## pitch = slope of the ground, steer -1..1, pedal 0..1.
func ride_pose(at: Vector3, yaw: float, lean: float, wheelie: float, pitch: float, steer: float,
		pedal: float, v: float, on_floor: bool, delta: float) -> void:
	global_position = at
	heading = yaw
	speed = v
	rotation = Vector3(0, yaw, 0)
	_flex_v += (-flex * 190.0 - _flex_v * 14.0) * delta
	flex = clampf(flex + _flex_v * delta, -0.12, 0.08)
	var tip := Basis(Vector3.RIGHT, -pitch - wheelie)
	# Roll about the tyres on the road, then rear up about the back hub.
	var roll := Basis(Vector3.BACK, lean)
	var rear := Transform3D(tip, REAR - tip * REAR) if wheelie > 0.001 else Transform3D(tip, Vector3.ZERO)
	frame.transform = Transform3D(roll, Vector3(0, flex, 0)) * rear
	_steer.rotation.y = lerpf(_steer.rotation.y, -steer * 0.45 / (1.0 + absf(v) * 0.16), minf(1.0, 12.0 * delta))
	wheel_angle = fmod(wheel_angle + v / WHEEL_R * delta, TAU)
	_front_wheel.rotation.x = wheel_angle
	_rear_wheel.rotation.x = wheel_angle
	# Pedals only turn when your legs are doing it; otherwise you freewheel with level feet.
	if pedal > 0.0:
		crank_angle = fmod(crank_angle + clampf(absf(v) * 1.35, 3.5, 12.0) * delta, TAU)
	else:
		crank_angle = lerp_angle(crank_angle, PI * 0.5, minf(1.0, 4.0 * delta))
	_crank.rotation.x = crank_angle
	for p in _pedals:
		p.rotation.x = -crank_angle
	var blur := BikeRules.spoke_blur(v)
	for m in _spoke_mats:
		m.set_shader_parameter("blur", blur)
	odometer += absf(v) * delta
	_effects(on_floor, delta)


func _effects(on_floor: bool, delta: float) -> void:
	var g := _game()
	var wet := g.ground_wet if g != null else 0.0
	var depth := g.water_depth(global_position) if g != null else 0.0
	var on_road := Sfx.surface_at(global_position) == "road"
	var v := absf(speed)
	if on_floor and v > 1.0:
		if depth > 0.01:
			mud = maxf(0.0, mud - delta * 0.5)
		elif not on_road and wet > 0.25:
			mud = minf(1.0, mud + delta * v * 0.012 * wet)
	if g != null and Weather.is_wet(g.weather()):
		mud = maxf(0.0, mud - delta * 0.03)
	for m in _paint:
		m.set_shader_parameter("mud", mud)
	# a single narrow rut behind the back tyre on soft ground
	if on_floor and wet > 0.25 and not on_road and depth <= 0.01 and v > 0.8:
		var here := global_position - forward() * 0.46 + Vector3(0, 0.025, 0)
		if _mark_from != Vector3.INF and here.distance_to(_mark_from) > 0.18:
			_marks.add_segment(_mark_from, here, SkidMarks.DIRT)
			_mark_from = here
		elif _mark_from == Vector3.INF:
			_mark_from = here
	else:
		_mark_from = Vector3.INF
	var every := BikeRules.clack_interval(speed)
	if has_card() and every > 0.0:
		_clack -= delta
		if _clack <= 0.0:
			_clack = every
			Sfx.play_on(self, "clack", 1.7 + randf() * 0.25)
	_bell_cd = maxf(0.0, _bell_cd - delta)
	var night: float = 0.0
	if g != null:
		night = 1.0 - smoothstep(0.22, 0.29, g.time_of_day) if g.time_of_day < 0.5 else smoothstep(0.71, 0.79, g.time_of_day)
	_set_lamp(BikeRules.dynamo(speed) * (0.25 + 0.75 * night))
	var rush := smoothstep(9.5, 15.0, v)
	_streaks.visible = rush > 0.01
	if rush > 0.01:
		_streak_mat.set_shader_parameter("strength", rush)
		var i := 0
		for s: Node3D in _streaks.get_children():
			s.position.z -= (v + 6.0) * delta
			if s.position.z < -3.5:
				s.position = Vector3((0.7 + randf() * 1.6) * (1.0 if i % 2 == 0 else -1.0), 0.3 + randf() * 2.0, 2.5 + randf() * 2.5)
			i += 1


func _set_lamp(k: float) -> void:
	_lamp.light_energy = 5.0 * k
	_lamp.visible = k > 0.03
	_lens.emission_energy_multiplier = 0.15 + 3.0 * k


func bump(hard: float) -> void:
	_flex_v -= hard * 0.32


## TRING TRING. Rabbits bolt, deer scatter.
func ring() -> bool:
	if _bell_cd > 0.0:
		return false
	_bell_cd = 0.55
	Sfx.play_on(self, "tring")
	if is_inside_tree():
		FX.burst(self, global_position + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.45), 7, 0.06, 1.8, 1.0, "sphere", 80.0, true)
		for n in get_tree().get_nodes_in_group("deer_herd"):
			var herd := n as DeerHerd
			if herd != null:
				herd.spook(global_position)
	return true


## A pick-up the basket caught: toss a little copy of it in an arc into the wicker.
func catch_in_basket(item_id: String, from: Vector3) -> void:
	if not has_basket():
		return
	in_basket.append(item_id)
	if in_basket.size() > 6:
		in_basket.pop_front()
	var bit := _basket_bit(item_id, in_basket.size() - 1)
	_basket_fill.add_child(bit)
	while _basket_fill.get_child_count() > 6:
		var old := _basket_fill.get_child(0)
		_basket_fill.remove_child(old)
		old.queue_free()
	var home := bit.position
	if bit.is_inside_tree():
		var start := _basket_fill.to_local(from)
		bit.position = start
		var tw := bit.create_tween()
		tw.tween_method(func(t: float):
			bit.position = start.lerp(home, t) + Vector3(0, sin(t * PI) * 0.7, 0), 0.0, 1.0, 0.32)
		tw.tween_callback(func(): bump(1.2))


func _basket_bit(item_id: String, slot: int) -> MeshInstance3D:
	var col := WoodLog.drop_color(item_id)
	var bit := Art.box(Vector3(0.2, 0.07, 0.07), col) if item_id in ["wood", "plank", "firewood", "dry_firewood"] else Art.sphere(0.065, col, 4, 6)
	bit.position = Vector3(-0.07 + 0.07 * (slot % 3), 0.01 + 0.055 * (slot / 3), -0.04 + 0.08 * (slot % 2))
	bit.rotation = Vector3(slot * 0.7, slot * 1.9, slot * 0.4)
	return bit


func empty_basket() -> void:
	in_basket.clear()
	for n in _basket_fill.get_children():
		_basket_fill.remove_child(n)
		n.queue_free()


# ---------------------------------------------------------------- parking and saving

func park(at: Vector3, yaw: float) -> void:
	position = Vector3(at.x, at.y, at.z)
	heading = yaw
	set_rider(null)
	empty_basket()


func _pose_parked() -> void:
	rotation = Vector3(0, heading, 0)
	if frame != null:
		frame.transform = Transform3D(Basis(Vector3.BACK, 0.1), Vector3.ZERO)
		_steer.rotation.y = 0.35
		for m in _spoke_mats:
			m.set_shader_parameter("blur", 0.0)


## Left it miles away (or in the pond)? A kindly neighbour wheels it home overnight.
func on_new_day(g: GameState) -> void:
	if rider == null and g.count(ID) > 0 and (position.distance_to(HOME) > 30.0 or position.y < -0.5):
		park(HOME, HOME_YAW)
		g.say("Someone wheeled your Bone-Shaker back to the workbench.")


func to_dict() -> Dictionary:
	var at := position if rider == null else global_position
	return {"x": at.x, "y": at.y, "z": at.z, "yaw": heading, "wheelie": best_wheelie, "air": best_air, "mud": mud, "km": odometer}


func from_dict(d: Dictionary) -> void:
	best_wheelie = float(d.get("wheelie", 0.0))
	best_air = float(d.get("air", 0.0))
	mud = float(d.get("mud", 0.0))
	odometer = float(d.get("km", 0.0))
	park(Vector3(float(d.get("x", HOME.x)), float(d.get("y", HOME.y)), float(d.get("z", HOME.z))), float(d.get("yaw", HOME_YAW)))


# ---------------------------------------------------------------- the model

func _enamel(col: Color, striped: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ENAMEL
	m.set_shader_parameter("paint", col)
	m.set_shader_parameter("striped", striped)
	_paint.append(m)
	return m


func _tube(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := Art.cylinder(r, r, a.distance_to(b), Color.WHITE, 8)
	mi.material_override = mat
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


func _wheel(parent: Node3D, at: Vector3) -> Node3D:
	var hub := Node3D.new()
	hub.position = at
	parent.add_child(hub)
	for ring in [[WHEEL_R - 0.06, WHEEL_R, Color(0.1, 0.1, 0.12)], [WHEEL_R - 0.075, WHEEL_R - 0.055, Color(0.8, 0.82, 0.88)]]:
		var mi := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = ring[0]
		torus.outer_radius = ring[1]
		torus.rings = 28
		torus.ring_segments = 8
		mi.mesh = torus
		mi.material_override = Art.mat(ring[2])
		mi.rotation.z = PI * 0.5
		hub.add_child(mi)
	var disc := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(WHEEL_R - 0.065, WHEEL_R - 0.065) * 2.0
	disc.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = SPOKES
	disc.material_override = m
	disc.rotation.y = PI * 0.5
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hub.add_child(disc)
	_spoke_mats.append(m)
	return hub


## A mudguard: short flat segments hugging the top of the tyre.
func _guard(parent: Node3D, centre: Vector3, from_a: float, to_a: float, mat: Material) -> void:
	var r := WHEEL_R + 0.035
	for i in 7:
		var a := lerpf(from_a, to_a, (i + 0.5) / 7.0)
		var seg := Art.box(Vector3(0.11, 0.018, absf(to_a - from_a) / 7.0 * r + 0.012), Color.WHITE)
		seg.material_override = mat
		seg.position = centre + Vector3(0, cos(a) * r, sin(a) * r)
		seg.rotation.x = a
		parent.add_child(seg)


func _build() -> void:
	var teal := _enamel(Color(0.08, 0.5, 0.56))
	var cream := _enamel(Color(0.95, 0.88, 0.68), 0.0)
	var chrome := Art.mat(Color(0.78, 0.8, 0.86))
	var dark := Art.mat(Color(0.14, 0.13, 0.15))
	var leather := Art.mat(Color(0.5, 0.27, 0.13))
	frame = Node3D.new()
	add_child(frame)
	_rear_wheel = _wheel(frame, REAR)
	var head_lo := Vector3(0, 0.62, 0.33)
	var head_hi := Vector3(0, 0.82, 0.29)
	var seat_top := Vector3(0, 0.62, -0.215)
	for pair in [[CRANK, head_lo], [CRANK, seat_top], [seat_top, head_hi]]:
		_tube(frame, pair[0], pair[1], 0.028, teal)
	_tube(frame, head_lo - Vector3(0, 0.02, -0.004), head_hi + Vector3(0, 0.03, -0.006), 0.036, teal)
	for sx in [-0.06, 0.06]:
		_tube(frame, CRANK + Vector3(sx * 0.4, 0, 0), REAR + Vector3(sx, 0, 0), 0.018, teal)
		_tube(frame, seat_top + Vector3(sx * 0.4, 0, 0), REAR + Vector3(sx, 0, 0), 0.016, teal)
	_tube(frame, seat_top, SEAT, 0.018, chrome)
	var saddle := Art.sphere(0.1, Color.WHITE, 6, 10)
	saddle.material_override = leather
	saddle.scale = Vector3(0.8, 0.4, 1.35)
	saddle.position = SEAT
	frame.add_child(saddle)
	for sx2 in [-0.045, 0.045]:   # saddle springs
		var coil := Art.cylinder(0.022, 0.022, 0.05, Color(0.75, 0.76, 0.8), 6)
		coil.position = SEAT + Vector3(sx2, -0.045, -0.07)
		frame.add_child(coil)
	_guard(frame, REAR, -1.9, 0.55, cream)
	var tail := Art.box(Vector3(0.07, 0.05, 0.03), Color(1.0, 0.2, 0.12))
	tail.position = REAR + Vector3(0, 0.14, -0.38)
	frame.add_child(tail)
	# chain guard and cranks
	_tube(frame, CRANK + Vector3(0.055, 0.035, 0), REAR + Vector3(0.055, 0.03, 0), 0.012, dark)
	_tube(frame, CRANK + Vector3(0.055, -0.045, 0), REAR + Vector3(0.055, -0.03, 0), 0.012, dark)
	_crank = Node3D.new()
	_crank.position = CRANK
	frame.add_child(_crank)
	var ring := Art.cylinder(0.075, 0.075, 0.015, Color(0.7, 0.72, 0.78), 14)
	ring.rotation.z = PI * 0.5
	ring.position.x = 0.055
	_crank.add_child(ring)
	for side in [1.0, -1.0]:
		var tip := Vector3(0.09 * side, CRANK_R * side, 0)
		_tube(_crank, Vector3(0.075 * side, 0, 0), tip, 0.016, chrome)
		var pedal := Node3D.new()
		pedal.position = tip + Vector3(0.035 * side, 0, 0)
		_crank.add_child(pedal)
		var pad := Art.box(Vector3(0.09, 0.028, 0.065), Color(0.16, 0.14, 0.15))
		pedal.add_child(pad)
		_pedals.append(pedal)
	# front end turns about the head tube
	var neck := Node3D.new()
	neck.position = head_hi
	frame.add_child(neck)
	_steer = Node3D.new()
	neck.add_child(_steer)
	var f := -head_hi
	_front_wheel = _wheel(_steer, FRONT + f)
	for sx3 in [-0.06, 0.06]:
		_tube(_steer, head_lo + f + Vector3(sx3 * 0.5, 0, 0), FRONT + f + Vector3(sx3, 0, 0), 0.018, teal)
	_guard(_steer, FRONT + f, -0.75, 1.25, cream)
	_tube(_steer, head_hi + f, BARS + f + Vector3(0, 0, 0.04), 0.017, chrome)
	_tube(_steer, BARS + f + Vector3(-0.14, 0, 0.04), BARS + f + Vector3(0.14, 0, 0.04), 0.016, chrome)
	for sx4 in [-1.0, 1.0]:
		_tube(_steer, BARS + f + Vector3(0.14 * sx4, 0, 0.04), BARS + f + Vector3(GRIP_X * sx4, 0, -0.01), 0.016, chrome)
		_tube(_steer, BARS + f + Vector3(0.18 * sx4, 0, 0.015), BARS + f + Vector3((GRIP_X + 0.04) * sx4, 0, -0.02), 0.027, leather)
	var bell := Art.sphere(0.042, Color(0.98, 0.78, 0.25), 6, 10)
	bell.scale.y = 0.65
	bell.position = BARS + f + Vector3(0.1, 0.04, 0.035)
	_steer.add_child(bell)
	var can := Art.sphere(0.07, Color.WHITE, 6, 10)
	can.material_override = chrome
	can.position = head_lo + f + Vector3(0, 0.07, 0.12)
	_steer.add_child(can)
	var lens := Art.sphere(0.052, Color.WHITE, 6, 10)
	_lens = StandardMaterial3D.new()
	_lens.albedo_color = Color(1.0, 0.95, 0.75)
	_lens.emission_enabled = true
	_lens.emission = Color(1.0, 0.88, 0.55)
	lens.material_override = _lens
	lens.scale.z = 0.4
	lens.position = can.position + Vector3(0, 0, 0.065)
	_steer.add_child(lens)
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(1.0, 0.9, 0.62)
	_lamp.spot_range = 14.0
	_lamp.spot_angle = 34.0
	_lamp.position = lens.position + Vector3(0, 0, 0.05)
	_lamp.rotation = Vector3(-0.16, PI, 0)
	_lamp.visible = false
	_steer.add_child(_lamp)
	# bolt-on extras
	_basket_node = Node3D.new()
	_basket_node.position = f + Vector3(0, 0.84, 0.55)
	_steer.add_child(_basket_node)
	var wicker := Color(0.8, 0.6, 0.3)
	var floor_ := Art.box(Vector3(0.28, 0.025, 0.22), wicker.darkened(0.2))
	floor_.position.y = -0.08
	_basket_node.add_child(floor_)
	for row in 4:
		var w := 0.28 + row * 0.018
		var d := 0.22 + row * 0.018
		var col := wicker if row % 2 == 0 else wicker.darkened(0.22)
		for z in [-d * 0.5, d * 0.5]:
			var plank := Art.box(Vector3(w, 0.032, 0.018), col)
			plank.position = Vector3(0, -0.055 + row * 0.04, z)
			_basket_node.add_child(plank)
		for x in [-w * 0.5, w * 0.5]:
			var end := Art.box(Vector3(0.018, 0.032, d), col)
			end.position = Vector3(x, -0.055 + row * 0.04, 0)
			_basket_node.add_child(end)
	_basket_fill = Node3D.new()
	_basket_node.add_child(_basket_fill)
	_card_node = Node3D.new()
	_card_node.position = REAR + Vector3(0.085, 0.16, 0.14)
	frame.add_child(_card_node)
	var card := Art.box(Vector3(0.008, 0.14, 0.1), Color(0.97, 0.96, 0.9))
	card.rotation.x = -0.5
	_card_node.add_child(card)
	var pip := Art.box(Vector3(0.012, 0.04, 0.04), Color(0.85, 0.15, 0.18))
	pip.rotation.x = -0.5 + PI * 0.25
	_card_node.add_child(pip)
	_wing_node = Node3D.new()
	_wing_node.position = Vector3(0, 0.56, -0.24)
	frame.add_child(_wing_node)
	for s in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.rotation = Vector3(0.12, -0.22 * s, 0.2 * s)
		_wing_node.add_child(wing)
		for k in 3:
			var slat := Art.box(Vector3(0.58 - k * 0.1, 0.016, 0.11), Color(0.72, 0.55, 0.34).lightened(k * 0.08))
			slat.position = Vector3(s * (0.34 - k * 0.05), -0.012 * k, -k * 0.105)
			wing.add_child(slat)
		var roundel := Art.cylinder(0.06, 0.06, 0.006, Color(0.86, 0.2, 0.16), 12)
		roundel.position = Vector3(s * 0.45, 0.014, 0)
		wing.add_child(roundel)
		_tube(wing, Vector3(0, 0, 0), Vector3(s * 0.55, 0.004, 0), 0.012, dark)
	_stand = Node3D.new()
	add_child(_stand)
	_tube(_stand, Vector3(-0.05, 0.36, -0.2), Vector3(-0.2, 0.02, -0.26), 0.016, dark)
	_marks = SkidMarks.new()
	_marks.width = 0.09
	add_child(_marks)
	_streaks = Node3D.new()
	add_child(_streaks)
	_streak_mat = ShaderMaterial.new()
	_streak_mat.shader = STREAK
	for i in 10:
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.012, 0.012, 1.4)
		line.mesh = box
		line.material_override = _streak_mat
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.position = Vector3((0.7 + (i % 5) * 0.32) * (1.0 if i % 2 == 0 else -1.0), 0.35 + fmod(i * 0.57, 1.9), -3.0 + i * 0.75)
		_streaks.add_child(line)
	_streaks.visible = false
