class_name LitterScoop
extends Interactable
## The [E] spot in the middle of a leaf-litter patch: scoop the leaves up in an armful (or with
## the Shovel, a bigger heap) and they swirl into a pile that pops out as Compost pick-ups.
## Rake-the-leaves games make tidying the reward in itself; here it also feeds the crops.

var litter: LeafLitter


func _ready() -> void:
	interact_radius = 2.6


func get_prompt(game: GameState) -> String:
	if litter == null or litter.gathering():
		return ""
	var shovel := game.current_tool == GameState.Tool.SHOVEL
	return "[E] %s the leaves into compost" % ("Shovel up" if shovel else "Scoop up")


func interact(game: GameState) -> void:
	if litter == null or litter.gathering():
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var at := pl.global_position if pl != null else global_position
	litter.start_gather(at, game.current_tool == GameState.Tool.SHOVEL)
