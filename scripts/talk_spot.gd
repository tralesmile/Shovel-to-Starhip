class_name TalkSpot
extends Interactable
## The [E] on a townsperson. Not offered while they sleep, while you sneak (heists stay
## uninterrupted) or while your hands or wheels are busy.

var npc: Npc


func _ready() -> void:
	interact_radius = 1.7


static func available(asleep: bool, sneaking: bool, busy: bool, picking: bool) -> bool:
	return not asleep and not sneaking and not busy and not picking


func refresh(pl: Node, picking: bool) -> void:
	visible = available(npc.is_asleep(), bool(pl.get("crouching")), pl.get("vehicle") != null or pl.get("mount") != null or pl.get("barrow") != null or pl.get("hauling") != null, picking)


func get_prompt(game: GameState) -> String:
	var tail := ""
	if Friendship.favour_ready(game.friends, game.inventory, npc.npc_name, game.day):
		tail = "  (favour ready!)"
	return "[E] Chat with %s%s" % [npc.npc_name, tail]


func interact(_game: GameState) -> void:
	var box := get_tree().get_first_node_in_group("talkbox") as TalkBox
	if box != null:
		box.talk_to(npc)
