class_name SoapSeat
extends Interactable
## E at the parked contraption: climb in.

var ride: Soapbox


func get_prompt(_game: GameState) -> String:
	if ride == null or ride.driven:
		return ""
	if ride.is_flipped():
		return "[E] Heave your contraption back onto its wheels"
	if SoapDesign.count_of(ride.design, "seat") == 0:
		return "No seat! Fix it at the Soapbox Garage"
	return "[E] Climb into your contraption"


func interact(_game: GameState) -> void:
	if ride == null or ride.driven:
		return
	if ride.is_flipped():
		ride.flip_upright()
		return
	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		p.call("enter_soapbox", ride)
