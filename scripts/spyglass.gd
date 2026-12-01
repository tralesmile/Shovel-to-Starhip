class_name Spyglass
extends Interactable
## The brass telescope in the crow's nest: a long look round fills in a big stretch of map.

var mill: Windmill


func _ready() -> void:
	interact_radius = 1.5
	height_reach = 1.2
	var legs := Art.cylinder(0.05, 0.22, 1.0, Art.WOOD.darkened(0.3), 6)
	legs.position.y = 0.5
	add_child(legs)
	var tube := Art.cylinder(0.13, 0.09, 0.95, Color(0.9, 0.68, 0.22), 12)
	tube.position.y = 1.12
	tube.rotation = Vector3(PI * 0.5 - 0.12, 0.5, 0)
	add_child(tube)


func get_prompt(_game: GameState) -> String:
	return "[E] Look through Gran's spyglass"


func interact(_game: GameState) -> void:
	var map := get_tree().get_first_node_in_group("worldmap") as WorldMap
	if map != null:
		map.survey(Vector2(Windmill.SPOT.x, Windmill.SPOT.z))
