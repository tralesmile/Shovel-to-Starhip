class_name RopeSwing
extends Interactable
## A plank on two ropes slung from a branch. Sit, lean with the swing ([W]/[S]) to climb, then
## [Space] to launch yourself. Swinging high enough rattles the tree's goods loose.

const PIVOT_H := 3.15
const SEAT_DROP := PIVOT_H - SwingRules.LENGTH   ## seat height at rest

var tree: ChoppableTree
var game: GameState
var angle := 0.0
var speed := 0.0
var rider: Node3D
var _arm: Node3D
var _frame: Node3D
var _last_side := 0.0
var _creak_t := 0.0


## `yaw` points from the trunk out to the swing; you swing at right angles to the branch.
func setup(t: ChoppableTree, yaw: float, g: GameState) -> void:
	tree = t
	game = g
	rotation.y = yaw
	position = Vector3(sin(yaw), 0, cos(yaw)) * t.swing_reach()


func _ready() -> void:
	add_to_group("ropeswing")
	interact_radius = 1.5
	var reach := tree.swing_reach() if tree != null else 2.0
	_frame = Node3D.new()
	add_child(_frame)
	var bough := Art.cylinder(0.07, 0.13, reach + 0.35, OrchardArt.BARK, 8)
	bough.rotation.x = PI * 0.5
	bough.position = Vector3(0, PIVOT_H + 0.06, -reach * 0.5 + 0.15)
	_frame.add_child(bough)
	for k in [-1.0, 1.0]:
		var knot := Art.cylinder(0.12, 0.12, 0.06, Color(0.82, 0.7, 0.45), 8)
		knot.rotation.x = PI * 0.5
		knot.position = Vector3(0, PIVOT_H + 0.05, k * 0.26)
		_frame.add_child(knot)
	_arm = Node3D.new()
	_arm.position.y = PIVOT_H
	add_child(_arm)
	for k in [-1.0, 1.0]:
		var rope := Art.cylinder(0.022, 0.022, SwingRules.LENGTH, Color(0.86, 0.74, 0.48), 6)
		rope.position = Vector3(0, -SwingRules.LENGTH * 0.5, k * 0.26)
		_arm.add_child(rope)
	var seat := Art.box(Vector3(0.34, 0.08, 0.72), Color(0.86, 0.32, 0.22))
	seat.position.y = -SwingRules.LENGTH
	_arm.add_child(seat)
	_pose()


## The way "forward" points on the ground (at right angles to the bough).
func forward() -> Vector3:
	return global_transform.basis.x.normalized()


func seat_pos() -> Vector3:
	return global_position + Vector3(0, PIVOT_H, 0) + forward() * sin(angle) * SwingRules.LENGTH - Vector3(0, cos(angle) * SwingRules.LENGTH, 0)


func get_prompt(_g: GameState) -> String:
	return "" if rider != null else "[E] Sit on the swing"


func interact(g: GameState) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and rider == null and pl.has_method("start_swing") and pl.call("start_swing", self):
		g.say("Lean with it: [W] going forward, [S] going back. [Space] to LEAP!")


## One frame of swinging with the rider leaning `push`.
func drive(push: float, delta: float) -> void:
	var r := SwingRules.step(angle, speed, push, delta)
	angle = r[0]
	speed = r[1]
	var side := signf(angle)
	if side != 0.0 and side != _last_side and absf(speed) > 0.7 and is_inside_tree():
		Sfx.play_on(self, "swish", 0.7 + absf(speed) * 0.22)
	_last_side = side
	if absf(speed) < 0.2 and absf(angle) > 0.35 and _creak_t <= 0.0:
		_creak_t = 0.6
		if is_inside_tree():
			Sfx.play_on(self, "tick", 0.45)
			if tree != null:
				tree.swing_rustle(absf(angle), game)
	_creak_t -= delta
	_pose()


func _pose() -> void:
	if _arm != null:
		_arm.rotation.z = angle


func _process(delta: float) -> void:
	if rider != null:
		return
	# Nobody on it: dies down, with a lazy stir in the breeze.
	if absf(angle) > 0.002 or absf(speed) > 0.002:
		var r := SwingRules.step(angle, speed * exp(-0.5 * delta), 0.0, delta)
		angle = r[0]
		speed = r[1]
	_pose()
