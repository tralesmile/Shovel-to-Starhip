class_name SailGrab
extends Interactable
## The spot under the sails.

var mill: Windmill


func _ready() -> void:
	interact_radius = 2.0
	height_reach = 2.0


func get_prompt(_game: GameState) -> String:
	if mill.rider != null:
		return ""
	if mill.waiting != null:
		return "Waiting for a sail...  ([E] to give up)"
	return "[E] Grab a sail"


func interact(_game: GameState) -> void:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null:
		mill.ask_grab(p)
