class_name FurnaceBellows
extends Interactable
## Leather bellows beside a Stone Furnace. [E] stamps them shut and blows the fire; they refill on a
## spring, so pumping when they stand fully open is worth far more than mashing.

const SQUEEZED := 0.12

var furnace: FurnaceSpot
var openness := 1.0
var _vel := 0.0
var _lid: Node3D
var _folds: Array = []
var _knob: MeshInstance3D


## Pure (tested): one step of the sprung lid. Returns (openness, velocity).
static func reopen(x: float, v: float, delta: float) -> Vector2:
	v += (1.0 - x) * 24.0 * delta
	v -= v * 5.0 * delta
	return Vector2(x + v * delta, v)


func _ready() -> void:
	interact_radius = 1.15
	var wood := Color(0.5, 0.33, 0.18)
	var base := Art.box(Vector3(0.62, 0.07, 0.46), wood)
	base.position = Vector3(-0.04, 0.2, 0)
	add_child(base)
	for x in [-0.28, 0.2]:
		var leg := Art.box(Vector3(0.08, 0.18, 0.4), wood.darkened(0.3))
		leg.position = Vector3(x, 0.09, 0)
		add_child(leg)
	var nozzle := Art.cylinder(0.035, 0.07, 0.34, Color(0.85, 0.65, 0.25))
	nozzle.rotation.z = -PI / 2.0
	nozzle.position = Vector3(0.4, 0.24, 0)
	add_child(nozzle)
	for i in 3:
		var fold := Art.box(Vector3(0.5 - i * 0.02, 0.07, 0.4 - (i % 2) * 0.07), Color(0.42, 0.16, 0.1).lightened(0.12 * (i % 2)))
		add_child(fold)
		_folds.append(fold)
	_lid = Node3D.new()
	_lid.position = Vector3(0.27, 0.27, 0)   # hinged at the nozzle end
	add_child(_lid)
	var board := Art.box(Vector3(0.62, 0.06, 0.46), wood.lightened(0.1))
	board.position = Vector3(-0.31, 0.0, 0)
	_lid.add_child(board)
	var handle := Art.box(Vector3(0.22, 0.05, 0.08), wood)
	handle.position = Vector3(-0.72, 0.0, 0)
	_lid.add_child(handle)
	_knob = Art.sphere(0.065, Color(0.85, 0.65, 0.25))
	_knob.position = Vector3(-0.84, 0.0, 0)
	_lid.add_child(_knob)
	_pose()


func get_prompt(_game: GameState) -> String:
	if furnace == null or furnace._queue.is_empty():
		return "[E] Bellows (the fire is out: feed the furnace first)"
	var bar := "#".repeat(int(round(furnace.heat * 8.0))).rpad(8, "-")
	return "[E] %s  Heat [%s]" % ["PUMP NOW" if openness >= 0.85 else "...refilling", bar]


func interact(_game: GameState) -> void:
	pump()


func pump() -> void:
	var was := clampf(openness, 0.0, 1.0)
	openness = SQUEEZED
	_vel = 0.0
	_pose()
	Sfx.play_on(self, "bellows" if was >= 0.85 else "wheeze", 0.8 + 0.4 * was)
	FX.burst(self, to_global(Vector3(0.0, 0.08, 0.25)), Color(0.7, 0.62, 0.5, 0.7), int(3 + 7 * was), 0.05, 1.2, -2.0, "sphere", 80.0)
	if furnace != null:
		furnace.blow(was)


func _pose() -> void:
	var h := 0.34 * clampf(openness, 0.05, 1.15)   # gap at the handle end
	_lid.rotation.z = -atan(h / 0.62)
	for i in _folds.size():
		var u := (i + 0.5) / _folds.size()
		var fold: MeshInstance3D = _folds[i]
		fold.position = Vector3(-0.04, 0.25 + u * h * 0.55, 0)
		fold.rotation.z = -atan(h / 0.62) * u
		fold.scale.y = clampf(openness, 0.3, 1.15)


func _process(delta: float) -> void:
	if absf(openness - 1.0) < 0.002 and absf(_vel) < 0.01:
		return
	var s := reopen(openness, _vel, minf(delta, 0.05))
	openness = s.x
	_vel = s.y
	_pose()
