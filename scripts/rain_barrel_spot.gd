class_name RainBarrelSpot
extends Interactable
## Gran's Rain Barrel (build piece). It fills while it rains. Pull the bung to flood the grass
## in front of it: crops in reach get a drink and you get a home-made belly slide. On dry
## mornings it waters thirsty plots in reach by itself.

const CAPACITY := 3.0
const SECONDS_PER_LOAD := 14.0
const REACH := 3.0
const POUR_RADIUS := 2.7
const POUR_AHEAD := 2.3     ## the new puddle sits this far out from the tap

var charge := 0.0
var guttered := false       ## a roof gutter feeds it (set by EaveRunoff)
var entry := {}             ## the saved build entry; the water level lives in entry["w"]
var _water: MeshInstance3D
var _float: Node3D
var _spill := 0.0
var _gush: CPUParticles3D
var _slosh := 0.0


## Pure (tested): rain tops the barrel up.
static func fill(have: float, seconds: float) -> float:
	return minf(CAPACITY, have + seconds / SECONDS_PER_LOAD)


## Pure (tested): whole loads ready to pour.
static func loads(have: float) -> int:
	return int(floorf(have + 0.001))


func _ready() -> void:
	add_to_group("rainbarrel")
	interact_radius = 2.0
	_build()
	_gush = CPUParticles3D.new()
	_gush.amount = 40
	_gush.lifetime = 0.55
	_gush.mesh = FX._mesh("sphere", 0.09, true)
	_gush.direction = Vector3(0, 0.15, 1)
	_gush.spread = 8.0
	_gush.initial_velocity_min = 2.4
	_gush.initial_velocity_max = 3.4
	_gush.gravity = Vector3(0, -9.0, 0)
	_gush.color = SplashFx.WATER
	_gush.local_coords = false
	_gush.emitting = false
	_gush.position = Vector3(0, 0.3, 0.55)
	add_child(_gush)
	_show()


func _build() -> void:
	var wood := Color(0.6, 0.38, 0.2)
	var iron := Color(0.28, 0.29, 0.33)
	# Open-topped staves round a bulging middle, so you can see the water rise inside.
	var staves := 14
	for k in staves:
		var a := k * TAU / staves
		for half in 2:
			var s := Art.box(Vector3(0.21, 0.55, 0.07), wood.darkened(0.12 * (k % 3)))
			s.position = Vector3(sin(a) * 0.47, 0.34 + half * 0.52, cos(a) * 0.47)
			s.basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.09 if half == 1 else -0.09)
			s.position.x *= 0.985 if half == 1 else 1.0
			add_child(s)
	for y in [0.14, 0.6, 1.04]:
		var hoop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		var r := 0.52 if y == 0.6 else 0.485
		tm.inner_radius = r - 0.025
		tm.outer_radius = r + 0.025
		tm.rings = 20
		tm.ring_segments = 6
		hoop.mesh = tm
		hoop.material_override = Art.mat(iron)
		hoop.position.y = y
		add_child(hoop)
	var floor_disc := Art.cylinder(0.45, 0.45, 0.06, wood.darkened(0.45), 14)
	floor_disc.position.y = 0.1
	add_child(floor_disc)
	_water = Art.cylinder(0.435, 0.435, 0.04, Color(0.3, 0.62, 0.86), 18)
	add_child(_water)
	_float = Node3D.new()
	add_child(_float)
	var duck := Art.sphere(0.1, Color(1.0, 0.84, 0.15), 6, 10)
	duck.scale = Vector3(1.0, 0.75, 1.25)
	_float.add_child(duck)
	var head := Art.sphere(0.065, Color(1.0, 0.84, 0.15), 6, 10)
	head.position = Vector3(0, 0.1, 0.08)
	_float.add_child(head)
	var beak := Art.box(Vector3(0.06, 0.025, 0.06), Color(1.0, 0.5, 0.1))
	beak.position = Vector3(0, 0.09, 0.15)
	_float.add_child(beak)
	var spout := Art.cylinder(0.035, 0.035, 0.18, Color(0.82, 0.55, 0.25), 8)
	spout.rotation.x = PI * 0.5
	spout.position = Vector3(0, 0.3, 0.54)
	add_child(spout)
	var handle := Art.box(Vector3(0.14, 0.04, 0.04), Color(0.82, 0.25, 0.18))
	handle.position = Vector3(0, 0.39, 0.57)
	add_child(handle)


func set_charge(v: float) -> void:
	charge = clampf(v, 0.0, CAPACITY)
	if not entry.is_empty():
		entry["w"] = snappedf(charge, 0.01)
	_show()


func _show() -> void:
	if _water == null:
		return
	var y := lerpf(0.17, 1.0, charge / CAPACITY)
	_water.position.y = y
	_water.visible = charge > 0.02
	_float.position = Vector3(0.1, y + 0.07, -0.05)


func rain_tick(seconds: float) -> void:
	if charge < CAPACITY:
		set_charge(fill(charge, seconds))


func fill_up() -> void:
	set_charge(CAPACITY)


## Where the water lands when you pull the bung (in front of the tap).
func pour_spot() -> Vector3:
	var ahead := global_transform.basis.z
	ahead.y = 0.0
	return global_position + ahead.normalized() * POUR_AHEAD


## Spend one load: flood the grass and water what it reaches. Returns plots watered, or -1.
func pour(game: GameState) -> int:
	if loads(charge) < 1:
		return -1
	set_charge(charge - 1.0)
	var at := pour_spot()
	game.pour_puddle(at, POUR_RADIUS)
	var got := SplashFx.soak(get_tree(), game, global_position, REACH)
	var more := SplashFx.soak(get_tree(), game, at, POUR_RADIUS * 0.7)
	_spill = 1.1
	_slosh = 1.0
	_gush.emitting = true
	SplashFx.ring(self, at, POUR_RADIUS, 0.9)
	Sfx.play_on(self, "splash", 0.75)
	return int(got["plots"]) + int(more["plots"])


## A dry morning: use a load only if something in reach is thirsty.
func morning_pour(game: GameState) -> int:
	if loads(charge) < 1 or not is_inside_tree():
		return 0
	for n in get_tree().get_nodes_in_group("farmplot"):
		var p := n as FarmPlot
		if p.state != FarmPlot.State.GRASS and not p.watered \
				and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() <= REACH:
			return maxi(0, pour(game))
	return 0


func get_prompt(_game: GameState) -> String:
	if loads(charge) >= 1:
		return "[E] Pull the bung (%d of %d loads)" % [loads(charge), int(CAPACITY)]
	return "Rain Barrel: %s" % ("guttered to your roof. It will fill fast." if guttered else "thirsty. It fills when it rains.")


func interact(game: GameState) -> void:
	var n := pour(game)
	if n < 0:
		Sfx.play_on(self, "step_wood", 0.7)
		_slosh = 0.6
		game.say("Bonk. Hollow. Come back after some rain.")
	elif n > 0:
		game.say("GLUG-WHOOSH! Watered %d plot(s). The grass out front is now a slip-n-slide." % n)
	else:
		game.say("GLUG-WHOOSH! Instant mud. Take a run-up and tap Crouch to belly-slide.")


func _process(delta: float) -> void:
	if _spill > 0.0:
		_spill -= delta
		if _spill <= 0.0:
			_gush.emitting = false
	if _slosh > 0.0 and _float != null:
		_slosh = maxf(0.0, _slosh - delta * 1.4)
		_float.rotation.z = sin(Time.get_ticks_msec() * 0.018) * 0.4 * _slosh
