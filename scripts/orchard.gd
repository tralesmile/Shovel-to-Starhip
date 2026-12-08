class_name Orchard
extends Node3D
## Everything you have planted. Seeds go into shovel holes; grown ones become real trees you can
## shake, tap, fell or hang a swing on.

var game: GameState
var next_id := 0
var plantings: Array[Planting] = []
var trees: Array[ChoppableTree] = []


func _init() -> void:
	name = "Orchard"


func _ready() -> void:
	add_to_group("orchard")
	add_to_group("saveable")
	add_to_group("daily")


## An elastic 0 -> 1 pop with an overshoot, for things that spring out of the ground.
static func spring_up(t: float) -> float:
	if t >= 1.2:
		return 1.0
	return 1.0 - exp(-5.0 * t) * cos(13.0 * t)


func room_for(at: Vector3) -> bool:
	var tr: Array = []
	var things: Array = []
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("interactable"):
			var p: Vector3 = (n as Node3D).global_position
			var v := Vector2(p.x, p.z)
			if n is ChoppableTree or n is Planting:
				tr.append(v)
			elif not n is RopeSwing:
				things.append(v)
	return OrchardRules.has_room(Vector2(at.x, at.z), tr, things)


func count_plantings() -> int:
	return plantings.size() + trees.size()


## [E] with the shovel over a fresh hole while carrying a seed. Returns true if that press was used.
func try_plant(player: Node3D, g: GameState, crouching: bool) -> bool:
	var hunt := get_tree().get_first_node_in_group("treasure") as TreasureHunt
	if hunt == null:
		return false
	var seed_id := OrchardRules.pick_seed(g.count("pinecone"), g.count("apple"), crouching)
	if seed_id == "":
		return false
	var yaw: float = player.get("face_yaw")
	var at := player.global_position + Vector3(sin(yaw), 0, cos(yaw)) * TreasureHunt.REACH
	var hole := hunt.hole_near(Vector3(at.x, 0, at.z), TreasureHunt.HOLE_GAP)
	if hole == null or (hunt.map_active and Vector2(at.x, at.z).distance_to(hunt.target_pos()) < 2.5):
		return false
	var spot := hole.global_position
	if count_plantings() >= OrchardRules.MAX_PLANTINGS:
		g.say("That's plenty of forest for one farmer.")
		return false
	if not room_for(spot):
		g.say("No elbow room for a tree here. Dig further from things.")
		return false
	if player.has_method("play_action"):
		player.call("play_action", "PickUp", 0.5)
	hole.queue_free()
	plant(g, seed_id, spot)
	return true


func plant(g: GameState, seed_id: String, spot: Vector3) -> Planting:
	if not OrchardRules.SEEDS.has(seed_id) or not g.remove_item(seed_id, 1):
		return null
	game = g
	var p := _spawn_planting({"id": next_id, "species": OrchardRules.SEEDS[seed_id], "x": spot.x, "y": spot.y, "z": spot.z})
	next_id += 1
	FX.burst(self, spot + Vector3(0, 0.2, 0), DigHole.SOIL.lightened(0.15), 16, 0.09, 3.0, -10.0, "box", 40.0)
	Sfx.play_on(p, "dig", 1.3)
	g.say("In goes the %s. Now HOP on it! [Space]" % seed_id)
	return p


func _spawn_planting(d: Dictionary) -> Planting:
	var p := Planting.new()
	p.orchard = self
	p.id = int(d.get("id", 0))
	p.species = str(d.get("species", "pine"))
	p.points = int(d.get("points", 0))
	p.stomped = bool(d.get("stomped", false))
	p.watered = bool(d.get("watered", false))
	p.composted = bool(d.get("composted", false))
	p.seen_stage = int(d.get("seen", 0))
	p.name = "Planting_%d" % p.id
	p.position = Vector3(float(d.get("x", 0)), float(d.get("y", 0)), float(d.get("z", 0)))
	add_child(p)
	plantings.append(p)
	return p


## Someone landed at `at` falling at `speed`.
func landed(g: GameState, at: Vector3, speed: float) -> bool:
	if speed < OrchardRules.STOMP_SPEED:
		return false
	for p in plantings:
		var d := at - p.global_position
		if Vector2(d.x, d.z).length() < 0.75 and absf(d.y) < 0.8:
			return p.stomp(g)
	return false


## The sapling becomes a full tree with a great big stretch.
func mature(p: Planting, g: GameState) -> ChoppableTree:
	plantings.erase(p)
	var t := _spawn_tree(p.id, p.species, p.position)
	t.scale = Vector3(1.3, 0.35, 1.3)
	if is_inside_tree():
		var tw := t.create_tween()
		tw.tween_property(t, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		LeafShower.spawn(self, p.position + Vector3(0, 2.6, 0), 40, p.position.y, 1.4)
		FX.burst(self, p.position + Vector3(0, 0.2, 0), DigHole.SOIL.lightened(0.2), 24, 0.12, 3.6, -9.0, "box", 75.0)
		Sfx.play_on(t, "boing", 0.6)
		Sfx.play_on(t, "chime", 1.1)
		g.shake.emit(0.25)
	else:
		t.scale = Vector3.ONE
	g.say("BOINNNG! Your %s tree is all grown up!" % p.species)
	p.remove_from_group("interactable")
	p.queue_free()
	return t


func _spawn_tree(id: int, species: String, at: Vector3) -> ChoppableTree:
	var t := ChoppableTree.new()
	t.species = species
	t.name = "Planted_%d" % id
	t.position = at
	add_child(t)
	t.remove_from_group("saveable")   # the orchard saves it
	trees.append(t)
	return t


func on_new_day(g: GameState) -> void:
	game = g
	for p in plantings:
		p.on_new_day(g)


func to_dict() -> Dictionary:
	var pl := plantings.map(func(p: Planting): return p.to_dict())
	var tr: Array = []
	for t in trees:
		tr.append({"id": int(str(t.name).trim_prefix("Planted_")), "species": t.species, "x": t.position.x, "y": t.position.y, "z": t.position.z, "state": t.to_dict()})
	return {"next": next_id, "plantings": pl, "trees": tr}


func from_dict(d: Dictionary) -> void:
	for n in plantings + trees:
		if is_instance_valid(n):
			n.name = "Old"
			n.remove_from_group("interactable")
			n.queue_free()
	plantings.clear()
	trees.clear()
	next_id = int(d.get("next", 0))
	for p in d.get("plantings", []):
		_spawn_planting(p)
	for e in d.get("trees", []):
		var t := _spawn_tree(int(e.get("id", 0)), str(e.get("species", "pine")), Vector3(float(e.get("x", 0)), float(e.get("y", 0)), float(e.get("z", 0))))
		t.from_dict(e.get("state", {}))
