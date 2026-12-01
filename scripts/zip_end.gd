class_name ZipEnd
extends Interactable
## The grab spot at one end of a zipline: [E] takes hold and rides toward the other end.

var lines: ZipLines
var a := Vector3.ZERO
var b := Vector3.ZERO
var from_a := true


func _ready() -> void:
	interact_radius = 1.9
	height_reach = 2.4


func get_prompt(_game: GameState) -> String:
	var here := a if from_a else b
	var there := b if from_a else a
	var metres := roundi(Vector2(there.x - here.x, there.z - here.z).length())
	if there.y < here.y - 0.5:
		return "[E] Zip down  (%d m)" % metres
	if there.y > here.y + 0.5:
		return "[E] Hang on and haul yourself up  (%d m)" % metres
	return "[E] Zip across  (%d m)" % metres


func interact(_game: GameState) -> void:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null:
		p.start_zip(a, b, from_a)
