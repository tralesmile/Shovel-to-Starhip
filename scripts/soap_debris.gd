class_name SoapDebris
extends RigidBody3D
## A part that came off in a crash. It tumbles on the ground; walk up to it (on foot) and
## it hops back to you and into the garage parts bin.

const ARM_TIME := 0.8
const REACH := 2.6

var kind := "wheel"
var game: GameState
var age := 0.0
var _flying := false


func _ready() -> void:
	add_to_group("soap_debris")
	mass = 3.0
	angular_damp = 0.8
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.45
	pm.friction = 0.7
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	if SoapDesign.is_wheel(kind):
		var cyl := CylinderShape3D.new()
		cyl.radius = SoapDesign.PARTS[kind]["radius"]
		cyl.height = 0.16
		cs.shape = cyl
		cs.rotation.z = PI / 2
	else:
		var box := BoxShape3D.new()
		box.size = Vector3(0.44, 0.3, 0.44)
		cs.shape = box
		cs.position.y = 0.06
	add_child(cs)
	add_child(SoapParts.build(kind, Vector3i(1, 0, 0)))


## Back into the bin (only counts if it is still listed as loose).
func gather() -> bool:
	var got := false
	if game != null and int(game.soap_loose.get(kind, 0)) > 0:
		game.soap_loose[kind] = int(game.soap_loose[kind]) - 1
		SoapDesign.return_part(kind, game)
		got = true
	queue_free()
	return got


func _physics_process(delta: float) -> void:
	age += delta
	if global_position.y < -15.0:
		gather()
		return
	if age < ARM_TIME:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null or pl.get("soapbox") != null or pl.get("vehicle") != null:
		return
	var to := pl.global_position + Vector3(0, 0.9, 0) - global_position
	if not _flying and to.length() > REACH:
		return
	_flying = true
	collision_layer = 0    # nothing snags it on the way back
	collision_mask = 0
	gravity_scale = 0.0
	linear_velocity = to.normalized() * 9.0
	if to.length() < 0.7:
		var nm: String = SoapDesign.PARTS[kind]["name"]
		if gather():
			game.say("%s back in the parts bin." % nm)
		Sfx.play_on(pl, "happy", 1.2)
