class_name DerbyPost
extends Interactable
## The entry flag beside the Soapbox Garage: sign up without walking round the town.
## [E] has Gran's neighbours wheel your ride straight to the Derby start line.

const POS := Vector3(23.6, 0.0, -2.2)

var race: SoapRace


func _ready() -> void:
	name = "DerbyPost"
	interact_radius = 2.0
	position = POS
	var pole := Art.box(Vector3(0.12, 2.3, 0.12), Art.WOOD)
	pole.position.y = 1.15
	add_child(pole)
	for row in 3:
		for col in 4:   # a chequered flag
			var sq := Art.box(Vector3(0.22, 0.2, 0.03), Color(0.96, 0.96, 0.96) if (row + col) % 2 == 0 else Color(0.09, 0.09, 0.11))
			sq.position = Vector3(0.17 + col * 0.22, 2.2 - row * 0.2, 0.0)
			add_child(sq)
	var l := Art.label("TO THE DERBY", 52, Color(1.0, 0.92, 0.55))
	l.position = Vector3(0.3, 1.35, 0.0)
	add_child(l)


func get_prompt(game: GameState) -> String:
	if race == null:
		return ""
	return race.get_prompt(game)


func interact(game: GameState) -> void:
	if race != null:
		race.interact(game)
