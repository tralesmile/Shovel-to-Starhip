class_name FestivalStall
extends Interactable
## Lantern-night decor on the green: a striped stall, a sagging line of bunting with warm bulbs
## that switch on in a ripple, and one soft light that follows the crowd of rising lanterns.
## Everything is code-built, shared materials, and hidden by day. No assets.

const CENTRE := Vector3(-14.0, 0.0, 14.0)
const BULBS := 11
const STALL_OFFSET := Vector3(4.2, 0.0, -1.5)
const STOCK := 3                 ## lanterns on the counter each festival evening
const PRICE := 90                ## first one; each next costs 35 more (the stallholder knows a keen buyer)

var _sold := 0
var _stock_day := -1
var _jars: Array = []

var level := 0.0                 ## 0..1 how lit the evening is
var _bulbs: Array = []           ## MeshInstance3D
var _bulb_mat: StandardMaterial3D
var _glow: OmniLight3D
var _built := false


## Pure (tested): how lit the stall is. Fades in over dusk, holds, fades out at the end.
static func level_for(day: int, t: float) -> float:
	if not LanternFestival.is_festival_day(day):
		return 0.0
	var a := clampf((t - (LanternFestival.FROM - 0.03)) / 0.05, 0.0, 1.0)
	var b := clampf((LanternFestival.TO + 0.015 - t) / 0.03, 0.0, 1.0)
	return minf(a, b)


## Pure (tested): the ripple, bulb i of n is lit once the level passes its turn.
static func bulb_on(i: int, n: int, lvl: float) -> float:
	var start := float(i) / float(maxi(n, 1)) * 0.7
	return clampf((lvl - start) / 0.3, 0.0, 1.0)


## Pure (tested): the crowd light grows with the number of lanterns aloft.
static func glow_energy(count: int, max_count: int) -> float:
	return 0.15 + 1.6 * clampf(float(count) / float(maxi(max_count, 1)), 0.0, 1.0)


## Pure (tested): price of the next lantern after `sold` were bought, or -1 when the counter is bare.
static func price_for(sold: int) -> int:
	if sold < 0 or sold >= STOCK:
		return -1
	return PRICE + 35 * sold


func get_prompt(game: GameState) -> String:
	if level < 0.5:
		return ""
	var p := price_for(_sold if _stock_day == game.day else 0)
	if p < 0:
		return "The stallholder waves: all sold out tonight!"
	return "[E] Buy a Wish Lantern ($%d)" % p


func interact(game: GameState) -> void:
	if level < 0.5:
		return
	if _stock_day != game.day:
		_stock_day = game.day
		_sold = 0
		_refresh_jars()
	var p := price_for(_sold)
	if p < 0:
		game.say("Sold out! Come back next festival.")
	elif not game.spend(p):
		game.say("A lantern costs $%d." % p)
	else:
		_sold += 1
		game.add_item(WishLantern.ITEM, 1)
		game.say("One Wish Lantern, warm from the stallholder's lamp. (Crouch + [E] under open sky)")
		_refresh_jars()


func _refresh_jars() -> void:
	for i in _jars.size():
		(_jars[i] as Node3D).visible = i >= _sold


func tick(delta: float, game: GameState, lanterns: Array, outside: bool) -> void:
	var target := level_for(game.day, game.time_of_day) if outside else 0.0
	level = move_toward(level, target, delta * 0.6)
	if level > 0.01 and not _built:
		_build()
	visible = level > 0.01
	if not _built:
		return
	for i in _bulbs.size():
		var m: MeshInstance3D = _bulbs[i]
		var k := bulb_on(i, _bulbs.size(), level)
		m.scale = Vector3.ONE * (0.2 + 0.8 * k)
		m.visible = k > 0.0
	_bulb_mat.emission_energy_multiplier = 1.2 + 0.25 * sin(Time.get_ticks_msec() * 0.004)
	var centre := Vector3.ZERO
	for l in lanterns:
		centre += (l["node"] as Node3D).global_position
	if lanterns.size() > 0:
		centre /= float(lanterns.size())
		_glow.global_position = centre
	_glow.light_energy = lerpf(_glow.light_energy, glow_energy(lanterns.size(), LanternFestival.MAX_LANTERNS) * level, minf(delta * 2.0, 1.0))


func _build() -> void:
	_built = true
	global_position = CENTRE + STALL_OFFSET
	interact_radius = 2.6
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.5, 0.33, 0.18)
	wood.roughness = 0.9
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.25, 0.2)
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cream := StandardMaterial3D.new()
	cream.albedo_color = Color(0.95, 0.9, 0.78)
	cream.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bulb_mat = StandardMaterial3D.new()
	_bulb_mat.albedo_color = Color(1.0, 0.85, 0.5)
	_bulb_mat.emission_enabled = true
	_bulb_mat.emission = Color(1.0, 0.7, 0.3)
	_bulb_mat.emission_energy_multiplier = 1.2
	# counter and two posts
	_box(Vector3(2.2, 0.9, 0.9), Vector3(0, 0.45, 0), wood)
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.12, 2.2, 0.12), Vector3(sx * 1.05, 1.1, -0.4), wood)
	# striped awning: alternating tilted slats
	for i in 8:
		var slat := _box(Vector3(0.28, 0.05, 1.5), Vector3(-1.0 + i * 0.285, 2.25, 0.05), red if i % 2 == 0 else cream)
		slat.rotation.x = deg_to_rad(-12.0)
	# a few little lanterns for sale on the counter
	for i in 3:
		var jar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.12
		cm.bottom_radius = 0.09
		cm.height = 0.24
		jar.mesh = cm
		jar.material_override = _bulb_mat
		jar.position = Vector3(-0.6 + i * 0.6, 1.02, 0.0)
		add_child(jar)
		_jars.append(jar)
	# bunting line from the stall to a pole, bulbs hung along the sag
	var pole_end := Vector3(-STALL_OFFSET.x * 0.9, 0.0, -STALL_OFFSET.z * 0.9)
	_box(Vector3(0.12, 3.0, 0.12), pole_end + Vector3(0, 1.5, 0), wood)
	var a := Vector3(1.05, 2.2, -0.4)
	var b := pole_end + Vector3(0, 2.9, 0)
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.1
	bulb_mesh.height = 0.2
	bulb_mesh.radial_segments = 8
	bulb_mesh.rings = 4
	for i in BULBS:
		var f := float(i) / float(BULBS - 1)
		var p := a.lerp(b, f)
		p.y -= sin(f * PI) * 0.7
		var m := MeshInstance3D.new()
		m.mesh = bulb_mesh
		m.material_override = _bulb_mat
		m.position = p
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_bulbs.append(m)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.7, 0.35)
	_glow.omni_range = 14.0
	_glow.light_energy = 0.0
	_glow.shadow_enabled = false
	add_child(_glow)
	_glow.global_position = CENTRE + Vector3(0, 4, 0)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	add_child(m)
	return m
