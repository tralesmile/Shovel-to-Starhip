class_name SoapBench
extends Interactable
## The tool bench beside the pad: always opens the build screen, even with a ride parked.

var garage: SoapGarage


func get_prompt(_game: GameState) -> String:
	return "" if garage.editor != null else "[E] Work on your contraption (Gran wheels it back)"


func interact(_game: GameState) -> void:
	garage.open_editor()
