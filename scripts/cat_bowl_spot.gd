class_name CatBowlSpot
extends Interactable
## Gran's enamel Cat Bowl (build piece). Tip a fish or Kipper Crunchies in with [E] and Gran's
## hearth cat helps herself once a day, even when you are out (Stardew's pet bowl, but with
## fish). She trots over, eats with her head in the dish, and the usual morning present follows.
## The bowl's contents live in its saved build entry (entry["f"]).

const REACH := 6.0           ## how far from her rug the cat will walk for it

var entry := {}
var food := ""
var _heap: Node3D
var _slosh := 0.0


## Pure (tested): what you would tip in from these pockets ("" = nothing, or the bowl is full).
static func fill_with(bowl_food: String, inv: Dictionary) -> String:
	if bowl_food != "":
		return ""
	return HearthCat.food_to_offer(inv)


## Pure (tested): does the cat go to this bowl now? Full, unfed today, close enough to her rug.
static func cat_wants(bowl_food: String, fed_day: int, day: int, dist_from_home: float) -> bool:
	return bowl_food != "" and HearthCat.can_feed(fed_day, day) and dist_from_home <= REACH


func _ready() -> void:
	add_to_group("cat_bowl")
	interact_radius = 1.4
	_build()
	_show()


func set_food(id: String) -> void:
	food = id
	if not entry.is_empty():
		if id == "":
			entry.erase("f")
		else:
			entry["f"] = id
	_show()


func get_prompt(game: GameState) -> String:
	if food != "":
		return "Cat Bowl: %s waiting for her" % game.item_name(food)
	var f := fill_with(food, game.inventory)
	return "[E] Fill the Cat Bowl: %s" % game.item_name(f) if f != "" else "Cat Bowl (empty; she likes fish)"


func interact(game: GameState) -> void:
	var f := fill_with(food, game.inventory)
	if f == "":
		return
	game.remove_item(f, 1)
	set_food(f)
	_slosh = 1.0
	Sfx.play_on(self, "blip", 1.4)
	FX.burst(self, global_position + Vector3(0, 0.2, 0), Color(0.95, 0.85, 0.6), 6, 0.05, 1.2, -6.0, "box", 50.0)
	game.say("You tip %s into the bowl. Clink. Somewhere, a cat's ears swivel." % game.item_name(f))


## The cat eats it: the bowl rattles, then sits empty and licked clean.
func eaten() -> String:
	var was := food
	set_food("")
	_slosh = 0.6
	return was


func _build() -> void:
	var enamel := Color(0.86, 0.9, 0.95)
	var rim := Color(0.2, 0.36, 0.62)
	var base := Art.cylinder(0.17, 0.2, 0.09, enamel, 16)
	base.position.y = 0.045
	add_child(base)
	var band := Art.cylinder(0.205, 0.205, 0.025, rim, 16)
	band.position.y = 0.095
	add_child(band)
	var inner := Art.cylinder(0.15, 0.15, 0.01, Color(0.75, 0.8, 0.86), 16)
	inner.position.y = 0.1
	add_child(inner)
	# A painted fish on the side, because Gran.
	var fish := Art.box(Vector3(0.12, 0.03, 0.01), Color(0.95, 0.55, 0.2))
	fish.position = Vector3(0, 0.05, 0.2)
	add_child(fish)
	var tailfin := Art.box(Vector3(0.03, 0.05, 0.01), Color(0.95, 0.55, 0.2))
	tailfin.position = Vector3(0.075, 0.05, 0.2)
	add_child(tailfin)
	_heap = Node3D.new()
	_heap.position.y = 0.1
	add_child(_heap)
	for k in 7:
		var bit := Art.box(Vector3(0.06, 0.035, 0.04), Color(0.72, 0.5, 0.3).lightened(0.05 * (k % 3)))
		bit.position = Vector3(cos(k * 2.4) * 0.07 * (k % 3), 0.02 + 0.015 * (k % 2), sin(k * 2.4) * 0.07 * (k % 3))
		bit.rotation.y = k * 0.9
		_heap.add_child(bit)


func _show() -> void:
	if _heap != null:
		_heap.visible = food != ""


func _process(delta: float) -> void:
	if _slosh > 0.0:   # a clinky wobble when filled or emptied
		_slosh = maxf(0.0, _slosh - delta * 2.5)
		rotation.z = sin(_slosh * 30.0) * 0.12 * _slosh
		rotation.x = cos(_slosh * 26.0) * 0.08 * _slosh
