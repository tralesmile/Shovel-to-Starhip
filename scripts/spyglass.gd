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


func interact(game: GameState) -> void:
	var sf := get_tree().root.find_child("StarFall", true, false) as StarFall
	var cam := get_viewport().get_camera_3d()
	if sf != null and cam != null and StarFall.can_see_constellations(game.time_of_day, game.weather()):
		var line := sf.look_through(game, -cam.global_transform.basis.z)
		if line != "":
			game.say(line)
			Sfx.play_on(self, "coin", 1.4)
	var map := get_tree().get_first_node_in_group("worldmap") as WorldMap
	if map != null:
		map.survey(Vector2(Windmill.SPOT.x, Windmill.SPOT.z))
