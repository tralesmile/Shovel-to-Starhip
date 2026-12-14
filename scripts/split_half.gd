class_name SplitHalf
extends RigidBody3D
## One half of a freshly split log. It flies off the block, tumbles, clacks down, and after a
## moment breaks into its Firewood pick-ups where it landed, so you see the split happen.

const BREAK_AFTER := 1.15
const LENGTH := 0.6

var game: GameState
var count := 0       ## Firewood this half turns into
var variant := 0
var _age := 0.0
var _prev_vy := 0.0
var _done := false


func _ready() -> void:
	name = "SplitHalf"
	add_to_group("split_half")
	mass = 1.2
	collision_layer = 0      # nobody trips over it
	continuous_cd = true
	var phys := PhysicsMaterial.new()
	phys.bounce = 0.3
	phys.friction = 0.9
	physics_material_override = phys
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.36, LENGTH, 0.19)
	cs.shape = box
	cs.position = Vector3(0, 0, 0.095)
	add_child(cs)
	add_child(SplitWood.piece(LENGTH, PI, 0.0, variant))


func _physics_process(delta: float) -> void:
	_age += delta
	if FX.is_hard_landing(_prev_vy, linear_velocity.y):
		Sfx.play_on(self, "clack", 0.7 + randf() * 0.25)
		FX.burst(get_parent(), global_position, Art.WOOD.lightened(0.45), 5, 0.04, 1.3, -6.0, "box", 90.0)
	_prev_vy = linear_velocity.y
	if _age >= BREAK_AFTER:
		give()


## Turn into pick-ups (once).
func give() -> void:
	if _done:
		return
	_done = true
	var host := get_parent()
	for i in count:
		var w := WoodLog.new()
		w.item_id = "firewood"
		w.game = game
		host.add_child(w)
		w.global_position = global_position + Vector3(0, 0.15 + 0.12 * i, 0)
		w.pop(Vector3(randf_range(-0.5, 0.5), -1.6, randf_range(-0.5, 0.5)))
	if count > 0:
		Sfx.play_on(host as Node3D, "crack", 1.3) if host is Node3D else null
		FX.burst(host, global_position + Vector3(0, 0.1, 0), Art.WOOD.lightened(0.35), 8, 0.05, 2.0, -7.0, "box", 100.0)
	queue_free()
