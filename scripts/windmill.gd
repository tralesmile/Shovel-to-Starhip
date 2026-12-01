class_name Windmill
extends Node3D
## OLD WHIRLIGIG: Gran's windmill east of the spaceport, the tall thing you can see from the
## farm. Grab a passing sail and ride it round: hop off at the top into the crow's nest, or let
## go early and let it fling you. The spyglass up there fills in the map, and Gran's zipline
## takes you home. Local +z is the side the sails are on.

const SPOT := Vector3(49.0, 0.0, -20.5)
const FACING := Vector2(-0.9, -0.43)     ## where the sails look (x, z)
const HUB_Y := 7.6
const ARM := 6.4                          ## hub to the hand grip
const BLADE := 6.6
const PLANE_Z := 2.95                     ## the sails turn in this plane
const DECK_Y := 12.0
const DECK_R := 2.7
const ANCHOR_HEIGHT := 2.35               ## rope anchor above the deck
const HANG_BELOW := 1.75                  ## feet under the grip
const RIDER_Z := 3.4
const CALM_SPIN := 0.55                   ## radians per second
const PUMP_SPIN := 1.55
const PUMP_ACCEL := 0.3
const FLING_BOOST := 1.2
const FLING_UP := 3.2
const FLING_OUT := 2.2
const BOTTOM := -PI * 0.5
const GRAB_WINDOW := 0.5                  ## radians either side of straight down
const HOP_FROM := PI * 0.5 - 0.06         ## step into the crow's nest at the top

var game: GameState
var angle := 0.4            ## blade 0, 0 = pointing local +x, rising anticlockwise from the front
var spin := CALM_SPIN
var rider: Node3D = null
var rider_blade := 0
var waiting: Node3D = null  ## pressed [E] and is waiting for a sail to come round
var _hub: Node3D
var _sail_mats: Array[ShaderMaterial] = []
var _creak_at := 0.0
var _lamp: OmniLight3D


static func yaw() -> float:
	return atan2(FACING.x, FACING.y)


static func to_world(local: Vector3) -> Vector3:
	return SPOT + Basis(Vector3.UP, yaw()) * local


static func in_yard(x: float, z: float) -> bool:
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 5.5


## Pure (tested): the angle of blade `k`.
static func blade_angle(base: float, k: int) -> float:
	return wrapf(base + k * PI * 0.5, -PI, PI)


## Pure (tested): the blade within reach of someone at the bottom, or -1.
static func blade_at_bottom(base: float, window: float = GRAB_WINDOW) -> int:
	for k in 4:
		if absf(wrapf(blade_angle(base, k) - BOTTOM, -PI, PI)) <= window:
			return k
	return -1


## Pure (tested): the hand grip, in the windmill's own space.
static func grip_local(a: float) -> Vector3:
	return Vector3(cos(a) * ARM, HUB_Y + sin(a) * ARM, PLANE_Z)


## Pure (tested): where the hanging farmer's feet are.
static func feet_local(a: float) -> Vector3:
	var g := grip_local(a)
	return Vector3(g.x, maxf(g.y - HANG_BELOW, 0.06), RIDER_Z)


## Pure (tested): how fast and which way you leave if you let go at angle `a`.
static func fling_local(a: float, w: float) -> Vector3:
	var tangent := Vector3(-sin(a), cos(a), 0.0) * w * ARM * FLING_BOOST
	return tangent + Vector3(0.0, FLING_UP, FLING_OUT)


## Pure (tested): the sails creep up to speed while pumped and coast back down.
static func spin_step(w: float, pumping: bool, base: float, delta: float) -> float:
	return move_toward(w, PUMP_SPIN if pumping else base, PUMP_ACCEL * (1.0 if pumping else 0.7) * delta)


func _ready() -> void:
	name = "Windmill"
	add_to_group("windmill")
	add_to_group("saveable")
	position = SPOT
	rotation.y = yaw()
	_build_tower()
	_build_sails()
	_build_deck()
	var grab := SailGrab.new()
	grab.mill = self
	grab.position = Vector3(0, 0, RIDER_Z)
	add_child(grab)
	var glass := Spyglass.new()
	glass.mill = self
	glass.position = Vector3(-1.5, DECK_Y, -0.6)
	add_child(glass)
	var sign := Art.label("OLD WHIRLIGIG\nplease do not ride the sails\n(ride the sails)", 56, Color(1, 0.95, 0.8))
	sign.position = Vector3(4.6, 1.5, 4.0)
	add_child(sign)


func to_dict() -> Dictionary:
	return {}


func from_dict(_d: Dictionary) -> void:
	drop_rider()
	waiting = null
	spin = CALM_SPIN


## Gran's own line runs from the crow's nest down to a post by the farm.
func zip_top() -> Vector3:
	var to := Vector2(ZipLines.GROUND_END.x - SPOT.x, ZipLines.GROUND_END.z - SPOT.z).normalized()
	return SPOT + Vector3(to.x * 2.2, DECK_Y + ANCHOR_HEIGHT, to.y * 2.2)


static func zip_bottom() -> Vector3:
	var e := ZipLines.GROUND_END
	return Vector3(e.x, Terrain.height_at(e.x, e.z) + ZipLines.GROUND_POST - 0.12, e.z)


func _solid(shape: Shape3D, at: Vector3, yaw_local: float = 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	body.rotation.y = yaw_local
	add_child(body)


func _part(mesh: MeshInstance3D, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	mesh.position = at
	(self if parent == null else parent).add_child(mesh)
	return mesh


func _build_tower() -> void:
	var stone := Color(0.86, 0.8, 0.68)
	_part(Art.cylinder(2.45, 2.75, 0.9, Color(0.5, 0.5, 0.54), 8), Vector3(0, 0.45, 0))
	# Banded plaster storeys, each a little narrower than the one below.
	var radii := [2.4, 2.25, 2.1, 1.95, 1.8]
	for k in 4:
		var h := (DECK_Y - 1.1) / 4.0
		_part(Art.cylinder(radii[k + 1], radii[k], h, stone.darkened(0.05 * (k % 2)), 8), Vector3(0, 0.9 + h * (k + 0.5), 0))
		_part(Art.cylinder(radii[k + 1] + 0.1, radii[k + 1] + 0.1, 0.14, Art.WOOD.darkened(0.2), 8), Vector3(0, 0.9 + h * (k + 1), 0))
	var tower := CylinderShape3D.new()
	tower.radius = 2.15
	tower.height = DECK_Y - 0.4
	_solid(tower, Vector3(0, (DECK_Y - 0.4) * 0.5, 0))
	# A red door and round windows on the back and sides.
	_part(Art.box(Vector3(1.1, 1.9, 0.2), Color(0.76, 0.22, 0.18)), Vector3(0, 0.95, -2.45))
	_part(Art.sphere(0.08, Color(1.0, 0.82, 0.3)), Vector3(0.32, 0.95, -2.58))
	for spec in [[PI * 0.5, 4.2], [-PI * 0.5, 6.6], [PI, 8.8]]:
		var win := Art.cylinder(0.38, 0.38, 0.18, Color(1.0, 0.84, 0.45), 12)
		win.material_override = Art.mat(Color(1.0, 0.84, 0.45), true)
		var a: float = spec[0]
		var r: float = lerpf(2.38, 1.85, float(spec[1]) / DECK_Y)
		_part(win, Vector3(sin(a) * r, spec[1], cos(a) * r))
		win.rotation = Vector3(PI * 0.5, a, 0)
	# The axle sticking out to the sails.
	var axle := Art.cylinder(0.28, 0.28, 1.5, Art.WOOD.darkened(0.3), 10)
	axle.rotation.x = PI * 0.5
	_part(axle, Vector3(0, HUB_Y, PLANE_Z - 0.75))


func _build_sails() -> void:
	_hub = Node3D.new()
	_hub.position = Vector3(0, HUB_Y, PLANE_Z)
	add_child(_hub)
	var nose := Art.sphere(0.42, Color(0.76, 0.22, 0.18), 8, 12)
	_hub.add_child(nose)
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI * 0.5
		_hub.add_child(arm)
		# The arm points along +x.
		_part(Art.box(Vector3(BLADE, 0.16, 0.12), Art.WOOD.darkened(0.15)), Vector3(BLADE * 0.5, 0, 0), arm)
		var cloth := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.35, BLADE - 1.5)
		plane.orientation = PlaneMesh.FACE_Z
		plane.subdivide_width = 6
		plane.subdivide_depth = 14
		cloth.mesh = plane
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/shaders/sail.gdshader")
		cloth.material_override = m
		_sail_mats.append(m)
		cloth.rotation.z = PI * 0.5
		_part(cloth, Vector3(1.5 + (BLADE - 1.5) * 0.5, -0.76, 0.02), arm)
		_part(Art.box(Vector3(BLADE - 1.5, 0.08, 0.08), Art.WOOD), Vector3(1.5 + (BLADE - 1.5) * 0.5, -1.45, 0), arm)
		for j in 6:
			_part(Art.box(Vector3(0.07, 1.5, 0.06), Art.WOOD), Vector3(1.5 + j * (BLADE - 1.5) / 5.0, -0.72, -0.07), arm)
		# The bright red hand grip you grab.
		var grip := Art.cylinder(0.09, 0.09, 0.85, Color(0.88, 0.2, 0.16), 10)
		grip.rotation.x = PI * 0.5
		_part(grip, Vector3(ARM, 0, 0.35), arm)
		_part(Art.sphere(0.14, Color(1.0, 0.83, 0.2)), Vector3(ARM, 0, 0.8), arm)
	_hub.rotation.z = angle


func _build_deck() -> void:
	var boards := Art.cylinder(DECK_R, DECK_R, 0.28, Art.WOOD, 12)
	_part(boards, Vector3(0, DECK_Y - 0.14, 0))
	var disc := CylinderShape3D.new()
	disc.radius = DECK_R
	disc.height = 0.3
	_solid(disc, Vector3(0, DECK_Y - 0.15, 0))
	for k in 8:
		var a := k * TAU / 8.0
		var strut := Art.box(Vector3(0.14, 1.5, 0.14), Art.WOOD.darkened(0.25))
		_part(strut, Vector3(sin(a) * 2.2, DECK_Y - 0.85, cos(a) * 2.2))
		strut.rotation = Vector3(0, a, 0)
		strut.rotate_object_local(Vector3.RIGHT, 0.55)
	# Railing, open at the front (hop on) and toward the zipline.
	var top := zip_top() - SPOT
	var zip_dir := Basis(Vector3.UP, -yaw()) * Vector3(top.x, 0, top.z)
	var zip_a := atan2(zip_dir.x, zip_dir.z)
	for k in 16:
		var a := (k + 0.5) * TAU / 16.0 - PI
		if absf(a) < 0.62 or absf(wrapf(a - zip_a, -PI, PI)) < 0.45:
			continue
		var at := Vector3(sin(a) * (DECK_R - 0.12), DECK_Y, cos(a) * (DECK_R - 0.12))
		_part(Art.cylinder(0.06, 0.06, 0.95, Art.WOOD.darkened(0.2), 6), at + Vector3(0, 0.47, 0))
		var rail := Art.box(Vector3(1.05, 0.1, 0.1), Color(0.95, 0.9, 0.78))
		_part(rail, at + Vector3(0, 0.95, 0))
		rail.rotation.y = a
		var box := BoxShape3D.new()
		box.size = Vector3(1.05, 1.1, 0.14)
		_solid(box, at + Vector3(0, 0.55, 0), a)
	# The anchor mast for the zipline, then a pointed cap on four posts above the nest.
	var mast_at := Vector3(sin(zip_a) * 2.2, DECK_Y, cos(zip_a) * 2.2)
	_part(Art.cylinder(0.08, 0.11, ANCHOR_HEIGHT, Art.WOOD.darkened(0.2), 8), mast_at + Vector3(0, ANCHOR_HEIGHT * 0.5, 0))
	for a in [PI * 0.7, -PI * 0.7, PI * 0.95]:
		_part(Art.cylinder(0.07, 0.07, 3.1, Art.WOOD, 6), Vector3(sin(a) * 1.7, DECK_Y + 1.55, cos(a) * 1.7))
	_part(Art.cylinder(0.05, 2.3, 1.5, Color(0.76, 0.22, 0.18), 8), Vector3(0, DECK_Y + 3.85, -0.7))
	_part(Art.cylinder(0.04, 0.04, 1.0, Color(0.3, 0.3, 0.34), 6), Vector3(0, DECK_Y + 5.05, -0.7))
	var flag := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.45)
	q.center_offset = Vector3(0.45, 0, 0)
	q.subdivide_width = 8
	flag.mesh = q
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://scripts/shaders/ribbon.gdshader")
	fm.set_shader_parameter("tint", Color(1.0, 0.8, 0.15))
	flag.material_override = fm
	_part(flag, Vector3(0, DECK_Y + 5.3, -0.7))
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.78, 0.45)
	_lamp.omni_range = 7.0
	_lamp.light_energy = 0.0
	_lamp.position = Vector3(0, DECK_Y + 2.6, -0.4)
	add_child(_lamp)


## [E] at the foot: grab the sail that is here, or get ready for the next one.
func ask_grab(p: Node3D) -> void:
	if rider != null:
		return
	var k := blade_at_bottom(angle)
	if k >= 0:
		_take(p, k)
	elif waiting == p:
		waiting = null
	else:
		waiting = p
		say("Arms up... here comes a sail.")


func say(text: String) -> void:
	if game != null:
		game.say(text)


func _take(p: Node3D, k: int) -> void:
	waiting = null
	if p.start_sail(self):
		rider = p
		rider_blade = k
		Sfx.play_on(self, "thud", 1.5)
		say("Got it! [Jump] lets go and flings you. Hold [Sprint] to wind the sails faster.")


func drop_rider() -> void:
	if rider != null:
		var p: Node3D = rider
		rider = null
		p.end_sail()


func rider_angle() -> float:
	return blade_angle(angle, rider_blade)


func base_spin() -> float:
	return CALM_SPIN * (1.35 if game != null and Weather.is_wet(Weather.for_day(game.day)) else 1.0)


## One physics tick of turning; the rider (if any) calls the shots on pumping.
func turn(delta: float, pumping: bool) -> void:
	spin = spin_step(spin, pumping, base_spin(), delta)
	var before := angle
	angle = wrapf(angle + spin * delta, -PI, PI)
	_hub.rotation.z = angle
	if floorf(before / (PI * 0.5)) != floorf(angle / (PI * 0.5)):
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl != null and pl.global_position.distance_to(global_position) < 16.0:
			Sfx.play_on(self, "swish", 0.45 + spin * 0.2)
	if waiting != null:
		if not is_instance_valid(waiting) or waiting.global_position.distance_to(to_world(Vector3(0, 0, RIDER_Z))) > 2.6 \
				or not waiting.is_on_foot_and_free():
			waiting = null
		else:
			var k := blade_at_bottom(angle, 0.12)
			if k >= 0:
				_take(waiting, k)


func _physics_process(delta: float) -> void:
	turn(delta, rider != null and rider.sail_pumping)
	for m in _sail_mats:
		m.set_shader_parameter("gust", 0.6 + spin)
	if game != null:
		var night := game.time_of_day > 0.76 or game.time_of_day < 0.24
		_lamp.light_energy = move_toward(_lamp.light_energy, 1.6 if night else 0.0, delta)
