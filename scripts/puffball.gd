class_name Puffball
extends Node3D
## A fat little puffball on the ground. Run, ride or drop something onto it and it goes POOF in a
## glowing cloud, now and then leaving a spore behind. Swells back overnight.

const TRIGGER := 0.75
const SPORE_CHANCE := 0.4

var index := 0
var popped := false
var size := 0.3
var owner_hollow: Node
var _mesh: Node3D


## Pure (tested): does this poof leave a spore? Deterministic per puffball and day.
static func has_spore(idx: int, day: int) -> bool:
	return float(posmod(idx * 7919 + day * 104729, 1000)) / 1000.0 < SPORE_CHANCE


## Pure (tested): a stroll leaves it alone; only something quick or dropping sets it off.
static func triggers(flat_dist: float, height: float, speed: float, r: float) -> bool:
	return flat_dist < TRIGGER + r and absf(height) < 1.2 and speed > 2.6


func _ready() -> void:
	add_to_group("puffball")
	_mesh = Node3D.new()
	add_child(_mesh)
	var body := Art.sphere(size, Color(0.97, 0.93, 0.82), 7, 12)
	body.material_override = ShroomKit.stem_material()
	body.position.y = size * 0.75
	body.scale = Vector3(1.0, 0.85, 1.0)
	_mesh.add_child(body)
	for k in 6:
		var a := TAU * k / 6.0
		var wart := Art.sphere(size * 0.16, Color(0.55, 1.0, 0.85), 4, 6)
		wart.material_override = Art.mat(Color(0.55, 1.0, 0.85), true)
		wart.position = Vector3(cos(a) * size * 0.62, size * (1.15 + 0.16 * (k % 2)), sin(a) * size * 0.62)
		_mesh.add_child(wart)
	_mesh.scale = Vector3.ONE * (0.25 if popped else 1.0)


func set_popped(v: bool) -> void:
	popped = v
	if _mesh != null:
		_mesh.scale = Vector3.ONE * (0.25 if popped else 1.0)


func poof(game: GameState) -> bool:
	if popped:
		return false
	popped = true
	var at := global_position + Vector3(0, size, 0)
	FX.burst(self, at, Color(0.6, 1.0, 0.85), 34, 0.13, 2.6, -0.7, "sphere", 180.0, true)
	FX.burst(self, at, Color(0.95, 0.9, 0.78), 12, 0.1, 3.0, -6.0)
	Sfx.play_on(self, "rustle", 0.45)
	Sfx.play_on(self, "squeak", 0.5 + randf() * 0.2)
	if _mesh != null and is_inside_tree():
		var tw := create_tween()
		tw.tween_property(_mesh, "scale", Vector3(1.6, 0.3, 1.6), 0.07)
		tw.tween_property(_mesh, "scale", Vector3.ONE * 0.25, 0.2)
	if game != null and has_spore(index, game.day) and get_parent() != null:
		var p := WoodLog.new()
		p.game = game
		p.item_id = "glowspore"
		p.chunk_color = WoodLog.drop_color("glowspore")
		get_parent().add_child(p)
		p.global_position = at + Vector3(0, 0.3, 0)
		p.pop()
	return true
