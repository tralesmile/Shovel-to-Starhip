class_name MessageBottle
extends Interactable
## A bottle washed up on the pond's south bank with a treasure map rolled up inside.

var hunt: TreasureHunt
var _model: Node3D
var _t := 0.0
var _glint := 0.0


func _init() -> void:
	interact_radius = 1.8


func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	var tilt := Node3D.new()
	tilt.rotation.z = 1.15
	tilt.position.y = 0.16
	_model.add_child(tilt)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.35, 0.85, 0.65, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	glass.metallic = 0.2
	glass.emission_enabled = true
	glass.emission = Color(0.1, 0.35, 0.25)
	for part in [[0.15, 0.15, 0.42, 0.0], [0.055, 0.15, 0.12, 0.27], [0.055, 0.055, 0.16, 0.41]]:
		var m := Art.cylinder(part[0], part[1], part[2], Color.WHITE, 10)
		m.material_override = glass
		m.position.y = part[3]
		tilt.add_child(m)
	var paper := Art.cylinder(0.07, 0.07, 0.34, Color(0.96, 0.88, 0.62), 8)
	paper.rotation.z = 0.12
	tilt.add_child(paper)
	var cork := Art.cylinder(0.065, 0.055, 0.09, Color(0.72, 0.52, 0.3), 8)
	cork.position.y = 0.52
	tilt.add_child(cork)
	var l := Art.label("?", 80, Color(1.0, 0.9, 0.4))
	l.position.y = 1.15
	_model.add_child(l)


func get_prompt(_game: GameState) -> String:
	return "[E] Fish out the message in a bottle"


func interact(game: GameState) -> void:
	if hunt != null and visible:
		hunt.take_bottle(game)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_model.position.y = 0.03 * sin(_t * 2.3)
	_model.rotation.z = 0.1 * sin(_t * 1.7)
	_glint -= delta
	if _glint <= 0.0:
		_glint = 1.3
		FX.burst(self, global_position + Vector3(0, 0.35, 0), Color(1.0, 0.95, 0.7), 4, 0.04, 1.0, 0.0, "sphere", 180.0, true)
