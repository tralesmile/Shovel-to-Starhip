class_name ArmReach
extends SkeletonModifier3D
## Run 108: two-bone arm IK laid over whatever animation is playing, so the farmer's hands can
## take hold of things. Set the world-space targets, then `grip` 0..1.

var target_l := Vector3.ZERO
var target_r := Vector3.ZERO
var grip := 0.0


static func on(model: Node3D) -> ArmReach:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or (found[0] as Skeleton3D).find_bone("upperarm.l") < 0:
		return null
	var m := ArmReach.new()
	found[0].add_child(m)
	return m


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or grip <= 0.01:
		return
	var inv := sk.global_transform.affine_inverse()
	var out := (inv.basis * global_basis_x(sk)).normalized()
	_reach(sk, "l", inv * target_l, out)
	_reach(sk, "r", inv * target_r, -out)


## The farmer's own left, in world space.
static func global_basis_x(sk: Skeleton3D) -> Vector3:
	return sk.global_basis.x.normalized()


func _reach(sk: Skeleton3D, side: String, target: Vector3, out: Vector3) -> void:
	var up := sk.find_bone("upperarm." + side)
	var low := sk.find_bone("lowerarm." + side)
	var hand := sk.find_bone("hand." + side)
	if up < 0 or low < 0 or hand < 0:
		return
	var a := sk.get_bone_global_pose(up).origin
	var b := sk.get_bone_global_pose(low).origin
	var c := sk.get_bone_global_pose(hand).origin
	var elbow := BikeRules.bend_joint(a, target, a.distance_to(b), b.distance_to(c), out - Vector3.UP * 0.4)
	_swing(sk, up, b - a, elbow - a)
	b = sk.get_bone_global_pose(low).origin
	c = sk.get_bone_global_pose(hand).origin
	_swing(sk, low, c - b, target - b)


## Turn a bone so the limb that pointed along `from` points along `to` (by `grip`).
func _swing(sk: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.001 or to.length() < 0.001:
		return
	var q := Quaternion.IDENTITY.slerp(Quaternion(from.normalized(), to.normalized()), clampf(grip, 0.0, 1.0))
	var pose := sk.get_bone_global_pose(bone)
	sk.set_bone_global_pose(bone, Transform3D(Basis(q) * pose.basis, pose.origin))
