class_name HatchShow
extends Node3D
## The big moment: one speckled egg rocks, cracks spread across it, the shell flies apart as
## real little bits and a chick pops out. It only starts when you are close enough to watch.

signal done(at: Vector3)

const WAKE_RANGE := 11.0
const CRACK_AT := 3.4

var t := 0.0
var started := false
var _egg: MeshInstance3D
var _mat: ShaderMaterial
var _taps := 0


func _ready() -> void:
	_egg = NestSpot.egg_mesh(1.35)
	_mat = _egg.material_override as ShaderMaterial
	add_child(_egg)


func _process(delta: float) -> void:
	if not started:
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl == null or pl.global_position.distance_to(global_position) > WAKE_RANGE:
			return
		started = true
		var g := get_node_or_null("/root/Game") as GameState
		if g != null:
			g.say("Tap... tap tap... something is happening in the nest!")
	step(delta)


## Advance the hatch (also used by tests).
func step(delta: float) -> void:
	t += delta
	var lean := HenPen.egg_wobble(t)
	_egg.rotation.z = lean
	_egg.position.x = lean * 0.07
	_egg.position.y = absf(lean) * 0.05
	var crack := clampf((t - 1.1) / (CRACK_AT - 1.1), 0.0, 1.0)
	_mat.set_shader_parameter("crack", crack)
	if int(crack * 4.0) > _taps:
		_taps = int(crack * 4.0)
		Sfx.play_on(self, "tick", 0.8 + 0.18 * _taps)
		FX.burst(self, global_position + Vector3(0, 0.12, 0), NestSpot.SHELL, 3, 0.025, 1.2, -6.0, "box", 80.0)
	if t >= CRACK_AT and not is_queued_for_deletion():
		_shatter()


func _shatter() -> void:
	var host := get_parent()
	var at := global_position
	if is_inside_tree():
		# The two halves of the shell (and a few crumbs) tumble away with real physics.
		var scene: Node = get_tree().current_scene if get_tree().current_scene != null else host
		for k in 7:
			var big := k < 2
			var bit := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.075 if big else 0.022
			sm.height = sm.radius * (1.2 if big else 0.7)
			sm.is_hemisphere = true
			sm.radial_segments = 8
			sm.rings = 3
			bit.mesh = sm
			bit.material_override = Toon.color(NestSpot.SHELL, false, false)   # no ink outline on crumbs
			add_child(bit)
			bit.position = Vector3(0, 0.1 if k == 0 else 0.06, 0)
			var a := TAU * k / 7.0
			BuildDebris.fling(scene, bit, Vector3(cos(a) * 1.1, 2.6 if k == 0 else 1.6, sin(a) * 1.1))
			bit.free()
		FeatherDrift.puff(scene, at + Vector3(0, 0.25, 0), Color(1.0, 0.9, 0.3), 7, 0.06)
		FX.burst(scene, at + Vector3(0, 0.15, 0), Color(1.0, 0.85, 0.3), 14, 0.05, 2.2, -4.0, "sphere", 80.0, true)
		Sfx.play_on(scene, "crack")
		Sfx.play_on(scene, "peep")
	done.emit(at)
	queue_free()
