class_name Planting
extends Interactable
## A seed you dug in yourself: a soil mound, then a springy sprout and sapling. Land on the fresh
## mound to pack it; water or compost it to hurry; walk through it and it bends and springs back.

var orchard: Orchard
var id := 0
var species := "pine"
var points := 0
var stomped := false
var watered := false
var composted := false
var seen_stage := 0          ## the stage the player last saw: overnight growth springs up on approach

var tilt := Vector2.ZERO     ## bend of the stem (x = lean towards +X, y = towards +Z)
var _tilt_vel := Vector2.ZERO
var _soil: Node3D
var _mound: Node3D
var _flag: Node3D
var _pivot: Node3D
var _plant: Node3D
var _grow_t := -1.0
var _inside := false


func _ready() -> void:
	add_to_group("planting")
	interact_radius = 1.1
	_soil = Node3D.new()
	add_child(_soil)
	var disc := Art.cylinder(0.5, 0.56, 0.05, DigHole.SOIL, 14)
	disc.position.y = 0.025
	_soil.add_child(disc)
	_mound = Art.sphere(0.3, DigHole.SOIL.lightened(0.07), 6, 12)
	_mound.position.y = 0.03
	_soil.add_child(_mound)
	_flag = Node3D.new()
	_flag.position = Vector3(0.42, 0, 0.1)
	var stick := Art.cylinder(0.018, 0.018, 0.6, Art.WOOD.lightened(0.2), 6)
	stick.position.y = 0.3
	_flag.add_child(stick)
	var ribbon := Art.box(Vector3(0.18, 0.11, 0.015), Color(0.95, 0.3, 0.25) if species == "apple" else Color(0.98, 0.8, 0.2))
	ribbon.position = Vector3(0.09, 0.54, 0)
	_flag.add_child(ribbon)
	add_child(_flag)
	_pivot = Node3D.new()
	add_child(_pivot)
	_show()


func stage() -> int:
	return OrchardRules.stage_for(points)


func _show() -> void:
	if _pivot == null:
		return
	if _plant != null:
		_plant.queue_free()
		_plant = null
	if seen_stage > 0:
		_plant = OrchardArt.growing(species, seen_stage)
		_pivot.add_child(_plant)
	_mound.scale = Vector3(1.0, 0.3 if stomped or seen_stage > 0 else 0.55, 1.0)
	_soil.scale = Vector3.ONE * (0.8 if watered else 1.0)
	_flag.visible = seen_stage < 3


func get_prompt(game: GameState) -> String:
	var what := "%s %s" % [species.capitalize(), OrchardRules.STAGE_NAMES[stage()]]
	if game.current_tool == GameState.Tool.WATER and not watered:
		return "[E] Water the %s" % what
	if not composted and game.count("compost") > 0:
		return "[E] Mulch with compost  (%s)" % what
	if points == 0 and not stomped:
		return "%s: hop on it to pack it down [Space]" % what
	return "%s%s%s" % [what, " - watered" if watered else "", " - mulched" if composted else ""]


func interact(game: GameState) -> void:
	if game.current_tool == GameState.Tool.WATER and not watered:
		water()
		Sfx.play_on(self, "splosh", 1.2)
		FX.burst(self, global_position + Vector3(0, 0.7, 0), Color(0.5, 0.75, 1.0), 18, 0.05, 1.2, -8.0, "sphere", 60.0)
		game.say("Glug. It looks pleased.")
		return
	if not composted and game.remove_item("compost", 1):
		composted = true
		points = mini(OrchardRules.GROWN, points + OrchardRules.COMPOST_BOOST)
		FX.burst(self, global_position + Vector3(0, 0.2, 0), Color(0.28, 0.2, 0.1), 16, 0.09, 2.4, -9.0, "box", 50.0)
		Sfx.play_on(self, "rustle", 0.8)
		game.say("Mulched. You can practically hear it growing.")
		grow_into_view(game)
		return
	nudge(Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 3.0)
	Sfx.play_on(self, "rustle", 1.6)
	game.say("You whisper encouragement to the %s." % OrchardRules.STAGE_NAMES[stage()])


func water() -> void:
	watered = true
	_show()


## Landed on the fresh mound.
func stomp(game: GameState) -> bool:
	if stomped or points > 0:
		nudge(Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 6.0)
		return false
	stomped = true
	_show()
	FX.burst(self, global_position + Vector3(0, 0.12, 0), DigHole.SOIL.lightened(0.2), 20, 0.08, 3.0, -9.0, "box", 80.0)
	Sfx.play_on(self, "thud", 1.4)
	game.shake.emit(0.12)
	game.say("STOMP. Packed tight. It'll get a head start.")
	return true


func nudge(v: Vector2) -> void:
	_tilt_vel += v


func on_new_day(game: GameState) -> void:
	points = OrchardRules.night(points, watered or Weather.is_wet(game.weather()), stomped)
	watered = false
	_show()


## The new stage springs up out of the old one, in front of you.
func grow_into_view(game: GameState) -> void:
	var s := stage()
	if s <= seen_stage:
		return
	seen_stage = s
	if s >= 4:
		if orchard != null:
			orchard.mature(self, game)
		return
	_show()
	_grow_t = 0.0
	FX.burst(self, global_position + Vector3(0, 0.3 + 0.4 * s, 0), Color(0.7, 0.95, 0.4), 14, 0.07, 2.2, -2.0, "box", 150.0)
	FX.burst(self, global_position + Vector3(0, 0.1, 0), DigHole.SOIL.lightened(0.2), 10, 0.07, 2.0, -9.0, "box", 70.0)
	Sfx.play_on(self, "boing", 1.7 - 0.25 * s)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		var d := player.global_position - global_position
		var flat := Vector2(d.x, d.z)
		if flat.length() < 4.5 and stage() > seen_stage:
			var g := orchard.game if orchard != null else null
			if g != null:
				grow_into_view(g)
				if is_queued_for_deletion():
					return
		# Walking through shoves the stem over; it springs back behind you.
		var near := flat.length() < 0.55 and absf(d.y) < 1.0 and seen_stage > 0
		if near:
			var v: Vector3 = player.get("velocity") if "velocity" in player else Vector3.ZERO
			var push := Vector2(v.x, v.z) * 0.09 - flat.normalized() * 0.25
			nudge(push * delta * 60.0 * 0.22)
			if not _inside:
				Sfx.play_on(self, "rustle", 1.5)
				FX.burst(self, global_position + Vector3(0, 0.35 * seen_stage, 0), Color(0.5, 0.75, 0.3), 5, 0.06, 1.4, -4.0, "box", 120.0)
		_inside = near
	var wind := sin(Time.get_ticks_msec() * 0.0013 + id) * 0.012
	var r := OrchardRules.bend_step(tilt, _tilt_vel, Vector2(wind, 0), delta)
	tilt = r[0]
	_tilt_vel = r[1]
	var stiff := 1.0 if seen_stage < 3 else 0.25
	_pivot.rotation = Vector3(tilt.y * stiff, 0.0, -tilt.x * stiff)
	if _grow_t >= 0.0:
		_grow_t += delta
		var k := Orchard.spring_up(_grow_t)
		_pivot.scale = Vector3(2.0 - k, k, 2.0 - k).clampf(0.2, 1.8)
		if _grow_t > 1.2:
			_grow_t = -1.0
			_pivot.scale = Vector3.ONE


func to_dict() -> Dictionary:
	return {"id": id, "species": species, "x": position.x, "y": position.y, "z": position.z, "points": points,
		"stomped": stomped, "watered": watered, "composted": composted, "seen": seen_stage}
