class_name TreasureChest
extends Interactable
## The thing at the X: heaves itself up out of the hole in a shaft of light; E throws the lid open.

const WOOD := Color(0.55, 0.32, 0.16)
const BRASS := Color(0.93, 0.72, 0.24)
const RAY_SHADER := preload("res://scripts/shaders/god_ray.gdshader")
const RISE_TIME := 1.1
const BURIED_Y := -0.9
const REST_Y := 0.02

var hunt: TreasureHunt
var opened := false
var risen := false
var _body: Node3D
var _lid: Node3D
var _ray_mat: ShaderMaterial
var _light: OmniLight3D
var _t := 0.0


func _init() -> void:
	interact_radius = 1.7


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_part(_body, Vector3(0.86, 0.4, 0.56), Vector3(0, 0.2, 0), WOOD)
	for sx in [-0.3, 0.3]:
		_part(_body, Vector3(0.09, 0.43, 0.6), Vector3(sx, 0.2, 0), BRASS)
	_part(_body, Vector3(0.9, 0.06, 0.6), Vector3(0, 0.03, 0), BRASS.darkened(0.25))
	# Gold heaped inside, seen once the lid swings back.
	for i in 11:
		var coin := Art.cylinder(0.075, 0.075, 0.035, BRASS.lightened(0.2), 8)
		coin.material_override = Art.mat(BRASS.lightened(0.15), true)
		coin.position = Vector3(-0.3 + 0.06 * i, 0.4 + 0.03 * (i % 3), -0.12 + 0.12 * (i % 3))
		coin.rotation = Vector3(0.3 * (i % 2), 0, 0.25 * ((i % 3) - 1))
		_body.add_child(coin)
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.42, -0.28)
	_body.add_child(_lid)
	var dome := Art.cylinder(0.28, 0.28, 0.86, WOOD.lightened(0.08), 10)
	dome.rotation.z = PI / 2.0
	dome.scale = Vector3(0.62, 1.0, 1.0)
	dome.position = Vector3(0, 0.0, 0.28)
	_lid.add_child(dome)
	for sx in [-0.3, 0.3]:
		var band := Art.cylinder(0.295, 0.295, 0.09, BRASS, 10)
		band.rotation.z = PI / 2.0
		band.scale = Vector3(0.65, 1.0, 1.0)
		band.position = Vector3(sx, 0.0, 0.28)
		_lid.add_child(band)
	_part(_lid, Vector3(0.14, 0.18, 0.06), Vector3(0, -0.02, 0.57), BRASS.lightened(0.1))
	var ray := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 0.5
	cm.height = 3.2
	cm.radial_segments = 20
	cm.cap_top = false
	cm.cap_bottom = false
	ray.mesh = cm
	ray.position.y = 1.7
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ray_mat = ShaderMaterial.new()
	_ray_mat.shader = RAY_SHADER
	ray.material_override = _ray_mat
	add_child(ray)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.8, 0.35)
	_light.omni_range = 4.0
	_light.light_energy = 1.2
	_light.position = Vector3(0, 0.9, 0.3)
	add_child(_light)
	_body.position.y = REST_Y if risen else BURIED_Y


func _part(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var m := Art.box(size, color)
	m.position = pos
	parent.add_child(m)


## Spring up out of the ground with a wobble.
func rise() -> void:
	if not is_inside_tree():
		risen = true
		return
	_body.position.y = BURIED_Y
	var tw := create_tween()
	tw.tween_property(_body, "position:y", REST_Y, RISE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_body, "rotation:z", 0.0, RISE_TIME).from(0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): risen = true)


func get_prompt(_game: GameState) -> String:
	if opened:
		return ""
	return "[E] Open the treasure chest!" if risen else "Something heavy is coming up..."


func interact(game: GameState) -> void:
	if opened or not risen or hunt == null:
		return
	opened = true
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(_body, "scale", Vector3(1.15, 0.8, 1.15), 0.09)
		tw.tween_property(_body, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_lid, "rotation:x", -1.95, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(7.0)
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
	else:
		_lid.rotation.x = -1.95
	hunt.open_chest(game)


func _process(delta: float) -> void:
	_t += delta
	var fade := 1.0 if not opened else maxf(0.0, _ray_mat.get_shader_parameter("strength") - delta * 0.25)
	_ray_mat.set_shader_parameter("strength", fade)
	_light.light_energy = (1.2 + 0.35 * sin(_t * 5.0)) * (0.4 + 0.6 * fade)
	if risen and not opened:
		_body.rotation.z = sin(_t * 17.0) * 0.025 * maxf(0.0, sin(_t * 1.7))
