class_name BraggingBoard
extends Node3D
## Gran's Bragging Board build piece: whatever is the longest fish in your journal hangs here,
## true to size, with the numbers painted underneath. Walk up and it slaps its tail at you.

const NEAR := 2.6
const BOARD_Y := 1.15

var game: GameState
var shown := ["", 0]             ## species, cm
var slaps := 0

var _fish: Node3D
var _label: Label3D
var _check := 0.0
var _flop := 0.0
var _cool := 0.0
var _was_near := false


## Pure (tested): the longest real fish in a journal as [species, cm], or ["", 0].
static func best_catch(book: Dictionary) -> Array:
	var out := ["", 0]
	for species in book:
		var cm := int(book[species].get("best", 0))
		if cm > int(out[1]) and not species in Fishing.JUNK and FishModel.has_model(species):
			out = [species, cm]
	return out


## Pure (tested): model scale so a longer record looks longer, but still fits the board.
static func mount_scale(cm: int) -> float:
	return clampf(cm / 75.0, 0.45, 2.1)


func _ready() -> void:
	if game == null:
		game = get_node_or_null("/root/Game") as GameState
	var wood := Color(0.5, 0.32, 0.18)
	for x in [-0.78, 0.78]:
		var post := Art.box(Vector3(0.13, 1.7, 0.13), wood.darkened(0.25))
		post.position = Vector3(x, 0.85, 0)
		add_child(post)
	var board := Art.box(Vector3(1.7, 0.9, 0.1), wood)
	board.position.y = BOARD_Y
	add_child(board)
	var frame := Art.box(Vector3(1.78, 0.09, 0.16), Color(0.86, 0.66, 0.24))
	frame.position.y = BOARD_Y + 0.48
	add_child(frame)
	var plate := Art.box(Vector3(1.0, 0.2, 0.04), Color(0.86, 0.66, 0.24))
	plate.position = Vector3(0, BOARD_Y - 0.31, 0.06)
	add_child(plate)
	_label = Art.label("", 30, Color(1.0, 0.95, 0.8))
	_label.position = Vector3(0, BOARD_Y + 0.72, 0)
	add_child(_label)
	refresh()


func refresh() -> void:
	var best := best_catch(game.fish_log) if game != null else ["", 0]
	if best == shown and _label.text != "":
		return
	shown = best
	if _fish != null:
		_fish.queue_free()
		_fish = null
	if str(best[0]) == "":
		_label.text = "NOTHING YET\n(go and exaggerate)"
		return
	_fish = FishModel.build(best[0])
	_fish.scale = Vector3.ONE * mount_scale(int(best[1]))
	_fish.position = Vector3(0, BOARD_Y + 0.08, 0.08 + 0.1 * mount_scale(int(best[1])))
	add_child(_fish)
	_label.text = "%s\n%d cm (honest)" % [game.item_name(best[0]), int(best[1])]


func slap() -> void:
	if _fish == null or _cool > 0.0:
		return
	_cool = 2.5
	_flop = 1.2
	slaps += 1
	if is_inside_tree():
		Sfx.play_on(self, "step_wood", 1.5)
		Sfx.play_on(self, "squeak", 0.7)
		FX.burst(self, to_global(Vector3(0, BOARD_Y + 0.1, 0.3)), Color(0.8, 0.93, 1.0), 10, 0.05, 2.0, -6.0, "sphere", 80.0)


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		refresh()
	_cool = maxf(0.0, _cool - delta)
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var near := pl != null and pl.global_position.distance_to(global_position) < NEAR
	if near and not _was_near:
		slap()
	_was_near = near
	if _fish != null:
		_flop = maxf(0.0, _flop - delta)
		var k := _flop / 1.2
		_fish.rotation = Vector3(0, sin(_flop * 22.0) * 0.5 * k, sin(_flop * 17.0) * 0.3 * k)
