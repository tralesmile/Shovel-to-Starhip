class_name SoapGarage
extends Interactable
## Gran's Soapbox Garage: a blueprint pad where you bolt a ride together, and a jump ramp
## with painted distance marks to try it on. Owns the one built contraption in the world.

const SPOT := Vector2(28.0, -4.0)
const PAD_SIZE := Vector2(4.6, 5.8)      ## x/z in grid space (the cart's nose is +z)
const NOSE_YAW := PI / 2.0               ## parked carts face east, at the ramp
const RAMP_START := 8.0                  ## metres east of the pad centre
const RAMP_LENGTH := 3.6
const RAMP_HEIGHT := 0.95
const RAMP_WIDTH := 3.4
const BOARD := preload("res://scripts/shaders/blueprint_pad.gdshader")

var game: GameState
var ride: Soapbox
var editor: SoapEditor
var pad_material: ShaderMaterial
var _lamp: OmniLight3D
var _bulb: MeshInstance3D


## Ground the yard needs kept clear of grass, flowers and clutter (world x/z).
static func in_yard(x: float, z: float) -> bool:
	if absf(x - SPOT.x) < 3.6 and absf(z - SPOT.y) < 3.2:
		return true
	return x > SPOT.x + RAMP_START - 0.4 and x < SPOT.x + RAMP_START + RAMP_LENGTH + 0.3 \
		and absf(z - SPOT.y) < RAMP_WIDTH * 0.5 + 0.3


## World x of the ramp's take-off lip (distances are measured from here).
static func lip_x() -> float:
	return SPOT.x + RAMP_START + RAMP_LENGTH


func _ready() -> void:
	name = "SoapGarage"
	add_to_group("saveable")
	add_to_group("soap_garage")
	interact_radius = 2.6
	position = Vector3(SPOT.x, 0.0, SPOT.y)
	if game == null:
		game = get_node_or_null("/root/Game") as GameState
	_build_pad()
	_build_ramp()
	_build_work_lamp()
	var tools := SoapBench.new()
	tools.name = "ToolBench"
	tools.garage = self
	tools.interact_radius = 1.5
	tools.position = Vector3(-2.6, 0.0, -2.3)
	add_child(tools)
	if game != null:
		game.built_loaded.connect(_on_loaded)


func _build_pad() -> void:
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = PAD_SIZE
	floor_mi.mesh = pm
	pad_material = ShaderMaterial.new()
	pad_material.shader = BOARD
	pad_material.set_shader_parameter("size", PAD_SIZE)
	floor_mi.material_override = pad_material
	floor_mi.position.y = 0.025
	floor_mi.rotation.y = NOSE_YAW
	add_child(floor_mi)
	# Sign and tool bench along the back edge.
	for x in [-1.5, 1.5]:
		var post := Art.box(Vector3(0.14, 2.7, 0.14), Art.WOOD)
		post.position = Vector3(x, 1.35, -2.75)
		add_child(post)
	var board := Art.box(Vector3(3.5, 0.8, 0.1), Color(0.85, 0.28, 0.2))
	board.position = Vector3(0, 2.55, -2.75)
	add_child(board)
	var l := Art.label("GRAN'S SOAPBOX GARAGE\nbrakes sold separately", 52, Color(1.0, 0.95, 0.75))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.position = Vector3(0, 2.55, -2.68)
	l.visibility_range_end = 0.0
	add_child(l)
	var bench := Art.solid_box(self, Vector3(-2.6, 0.0, -2.75), Vector3(1.2, 0.8, 0.6), Color(0.5, 0.34, 0.2))
	bench.name = "Bench"
	var box := Art.box(Vector3(0.55, 0.25, 0.3), Color(0.2, 0.4, 0.85))
	box.position = Vector3(-2.75, 0.93, -2.75)
	add_child(box)
	for i in 3:   # a stack of spare wheels
		var w := SoapParts.build("wheel", Vector3i(1, 0, 0))
		w.position = Vector3(2.55, 0.1 + i * 0.17, -2.7)
		w.rotation = Vector3(0, i * 0.5, PI / 2)
		add_child(w)


## A hanging work lamp: a warm pool over the pad once it is dusk.
func _build_work_lamp() -> void:
	var arm := Art.box(Vector3(0.08, 0.08, 1.1), SoapParts.IRON)
	arm.position = Vector3(0, 3.1, -2.25)
	add_child(arm)
	var shade := Art.cylinder(0.08, 0.28, 0.22, Color(0.2, 0.5, 0.42), 10)
	shade.position = Vector3(0, 3.02, -1.7)
	add_child(shade)
	_bulb = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	_bulb.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.9, 0.6)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.45)
	_bulb.material_override = m
	_bulb.position = Vector3(0, 2.9, -1.7)
	add_child(_bulb)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.82, 0.55)
	_lamp.omni_range = 7.5
	_lamp.light_energy = 0.0
	_lamp.position = Vector3(0, 2.75, -1.2)
	add_child(_lamp)


## Pure (tested): lamp brightness for the time of day (0..1, 0.5 = noon). Off in daylight.
static func lamp_energy(t: float) -> float:
	var daylight := clampf((0.5 - absf(t - 0.5) - 0.24) / 0.08, 0.0, 1.0)
	return 2.4 * (1.0 - daylight)


## With a ride parked on the pad, E there means "climb in"; the bench still opens the garage.
func ride_on_pad() -> bool:
	return ride != null and is_instance_valid(ride) \
		and Vector2(ride.global_position.x - SPOT.x, ride.global_position.z - SPOT.y).length() < 3.2


func _process(_delta: float) -> void:
	interact_radius = 0.0 if ride_on_pad() else 2.6
	if _lamp == null or game == null:
		return
	var e := lamp_energy(game.time_of_day)
	if editor != null:
		e = maxf(e, 0.5)
	_lamp.light_energy = e
	_lamp.visible = e > 0.02
	(_bulb.material_override as StandardMaterial3D).emission_energy_multiplier = 0.2 + e


## A solid wedge east of the pad, striped planks, then a line every 4 m past the lip.
func _build_ramp() -> void:
	var ramp := StaticBody3D.new()
	ramp.name = "Ramp"
	ramp.position = Vector3(RAMP_START, 0.0, 0.0)
	add_child(ramp)
	var hw := RAMP_WIDTH * 0.5
	var pts := PackedVector3Array([
		Vector3(0, -0.05, -hw), Vector3(0, -0.05, hw), Vector3(RAMP_LENGTH, -0.05, -hw), Vector3(RAMP_LENGTH, -0.05, hw),
		Vector3(RAMP_LENGTH, RAMP_HEIGHT, -hw), Vector3(RAMP_LENGTH, RAMP_HEIGHT, hw)])
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	ramp.add_child(cs)
	var slope := atan2(RAMP_HEIGHT, RAMP_LENGTH)
	var run := Vector2(RAMP_LENGTH, RAMP_HEIGHT).length()
	var boards := 9
	for i in boards:
		var u := (i + 0.5) / boards
		var plank := Art.box(Vector3(run / boards - 0.03, 0.07, RAMP_WIDTH),
			Color(0.9, 0.3, 0.22) if i == boards - 1 else (SoapParts.PLANK_A if i % 2 == 0 else SoapParts.PLANK_B))
		plank.position = Vector3(RAMP_LENGTH * u, RAMP_HEIGHT * u - 0.035, 0.0)
		plank.rotation.z = slope
		ramp.add_child(plank)
	for z in [-hw + 0.12, hw - 0.12]:   # trestle legs
		for u in [0.55, 0.96]:
			var h: float = RAMP_HEIGHT * u - 0.06
			var leg := Art.box(Vector3(0.16, h, 0.16), SoapParts.PLANK_B.darkened(0.35))
			leg.position = Vector3(RAMP_LENGTH * u, h * 0.5, z)
			ramp.add_child(leg)
	for i in 4:
		var metres := (i + 1) * 4
		var stripe := Art.box(Vector3(0.18, 0.02, RAMP_WIDTH + 0.6), Color(0.97, 0.95, 0.88))
		stripe.position = Vector3(RAMP_START + RAMP_LENGTH + metres, 0.012, 0.0)
		add_child(stripe)
		var mark := Art.label("%dm" % metres, 90, Color(1.0, 0.9, 0.4))
		mark.position = Vector3(RAMP_START + RAMP_LENGTH + metres, 0.45, hw + 0.75)
		add_child(mark)


## Untyped on purpose: naming the Player class here would stop the headless tests compiling.
func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null


func get_prompt(_game: GameState) -> String:
	if editor != null:
		return ""
	var best := ""
	if game != null and game.soap_best_jump > 0.0:
		best = "  (best jump %.1f m)" % game.soap_best_jump
	return "[E] Open the Soapbox Garage" + best


func interact(_game: GameState) -> void:
	open_editor()


## Gran's one-off crate of spare parts.
func give_starter_stock() -> bool:
	if game == null or game.soap_gift:
		return false
	game.soap_gift = true
	for k in SoapDesign.STARTER_STOCK:
		game.soap_stock[k] = int(game.soap_stock.get(k, 0)) + int(SoapDesign.STARTER_STOCK[k])
	game.say("Gran's crate of spare parts is yours. Press 'Gran's Classic' for a quick start.")
	return true


func open_editor() -> SoapEditor:
	if editor != null or game == null:
		return editor
	var pl := _player()
	if pl != null and not pl.is_on_foot_and_free():
		return null
	# Gran sweeps up any bits still lying about, and the ride goes back on the blocks.
	for d in get_tree().get_nodes_in_group("soap_debris"):
		(d as SoapDebris).gather()
	recall_ride()
	give_starter_stock()
	editor = SoapEditor.new()
	editor.garage = self
	editor.game = game
	add_child(editor)
	game.building = true
	pad_material.set_shader_parameter("editing", 1.0)
	return editor


## Leave the editor; `drive` also puts the farmer straight in the seat.
func close_editor(drive: bool = false) -> void:
	if editor == null:
		return
	editor.shut()
	editor.queue_free()
	editor = null
	game.building = false
	pad_material.set_shader_parameter("editing", 0.0)
	if SoapDesign.count_of(game.soap_design, "seat") == 0:
		return
	spawn_ride(Vector3(SPOT.x, 0.0, SPOT.y), NOSE_YAW)
	var pl := _player()
	if pl == null:
		return
	if drive:
		game.soap_blueprint = game.soap_design.duplicate(true)
		pl.enter_soapbox(ride)
	else:
		# Step out of the way of the freshly parked cart.
		pl.global_position = Vector3(SPOT.x, 0.1, SPOT.y + 3.0)


func spawn_ride(ground: Vector3, yaw: float) -> Soapbox:
	recall_ride()
	if game == null or game.soap_design.is_empty():
		return null
	ride = Soapbox.new()
	ride.name = "SoapRide"
	ride.game = game
	ride.design = game.soap_design.duplicate(true)
	get_parent().add_child(ride)
	ride.place_at(ground, yaw)
	return ride


func recall_ride() -> void:
	if ride != null and is_instance_valid(ride):
		var pl := _player()
		if pl != null and pl.get("soapbox") == ride:
			pl.exit_soapbox()
		ride.queue_free()
		ride.name = "SoapRideOld"
	ride = null


func to_dict() -> Dictionary:
	if ride == null or not is_instance_valid(ride):
		return {}
	var at := ride.global_position
	return {"x": at.x, "y": at.y - ride.ride_height(), "z": at.z, "yaw": ride.yaw()}


func from_dict(data: Dictionary) -> void:
	_saved = data


var _saved: Dictionary = {}


## After a load: park the saved contraption where it was left.
func _on_loaded() -> void:
	if editor != null:
		close_editor()
	recall_ride()
	if _saved.has("x") and not game.soap_design.is_empty():
		var x := float(_saved["x"])
		var z := float(_saved["z"])
		var y := maxf(float(_saved.get("y", 0.0)), Terrain.height_at(x, z))
		spawn_ride(Vector3(x, y + 0.05, z), float(_saved.get("yaw", NOSE_YAW)))
	_saved = {}
