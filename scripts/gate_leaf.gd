class_name GateLeaf
extends DoorLeaf
## The Pen Gate's swinging half-height picket leaf. Same springy self-closing swing as a house
## door (it opens away from you and clacks shut behind), only shorter, so you see your hens.


func _ready() -> void:
	position = Vector3(-0.66, 0, 0)
	var c := Color(0.84, 0.62, 0.36)
	for y in [0.3, 0.7]:
		BuildKit.board(self, Vector3(1.28, 0.1, 0.06), Vector3(0.66, y, 0), c.darkened(0.12))
	var brace := BuildKit.board(self, Vector3(1.3, 0.08, 0.04), Vector3(0.66, 0.5, 0.05), c.darkened(0.22))
	brace.rotation.z = 0.32
	for k in 6:
		var x := 0.1 + k * 0.224
		var h := 0.74 + sin(k / 5.0 * PI) * 0.14
		BuildKit.board(self, Vector3(0.13, h, 0.05), Vector3(x, 0.1 + h * 0.5, 0), c.lightened(0.07 * (k % 2)))
	for side in [-0.08, 0.08]:
		var knob := Art.sphere(0.045, Color(0.96, 0.8, 0.3), 4, 7)
		knob.position = Vector3(1.2, 0.72, side)
		add_child(knob)
	for y2 in [0.3, 0.7]:
		var hinge := Art.box(Vector3(0.22, 0.05, 0.09), BuildKit.IRON)
		hinge.position = Vector3(0.1, y2, 0)
		add_child(hinge)
