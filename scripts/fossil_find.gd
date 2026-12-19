class_name FossilFind
extends Interactable
## Run 116: Gran's fossil, buried under the boulder patch. It shows in the bare hollows once the
## last boulder is gone: a dusty slab with a long-necked skeleton in it. Three [E] brushes sweep the
## dust off (the shader clears patch by patch), then it gives up coins and a few pick-ups.

const SHADER := preload("res://scripts/shaders/fossil_slab.gdshader")
const SPOT := Vector3(8.9, 0, -9.0)
const BRUSHES := 3
const COINS := 120
const LOOT := {"gem": 1, "copper_ingot": 1, "stone": 2}

var done := false
var brushes := 0

var _mat: ShaderMaterial
var _slab: MeshInstance3D
var _dust := 1.0
var _wobble := 0.0


## Pure (tested): how much dust is left after `n` of `total` brushes.
static func dust_after(n: int, total: int) -> float:
	return clampf(1.0 - float(n) / float(maxi(total, 1)), 0.0, 1.0)


func _ready() -> void:
	name = "FossilFind"
	interact_radius = 1.5
	_slab = MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 1.1
	m.bottom_radius = 1.2
	m.height = 0.08
	m.radial_segments = 24
	_slab.mesh = m
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_slab.material_override = _mat
	_slab.position.y = 0.05
	add_child(_slab)
	_dust = dust_after(brushes, BRUSHES)
	_apply()


func _apply() -> void:
	if _mat != null:
		_mat.set_shader_parameter("dust", _dust)
		_mat.set_shader_parameter("glint", 1.0 if done else 0.0)


func get_prompt(_game: GameState) -> String:
	if done:
		return ""
	if brushes == 0:
		return "[E] Something pale under the dust. Brush it"
	return "[E] Brush again (%d more)" % (BRUSHES - brushes)


func interact(game: GameState) -> void:
	if done:
		return
	brushes += 1
	_wobble = 0.25
	if is_inside_tree():
		Sfx.play_on(self, "clack", 0.8 + 0.2 * brushes)
		FX.burst(self, global_position + Vector3(0, 0.2, 0), Color(0.5, 0.38, 0.26), 12, 0.07, 1.4, -4.0, "sphere", 90.0)
	if brushes >= BRUSHES:
		_finish(game)


func _finish(game: GameState) -> void:
	done = true
	game.earn(COINS)
	game.say("A whole skeleton! A long-necked something, with a very smug face. The museum can't have it. +%d coins" % COINS)
	_apply()
	if not is_inside_tree():
		return
	Sfx.play_on(self, "fanfare")
	var top := global_position + Vector3(0, 0.3, 0)
	FX.burst(self, top, Color(0.95, 0.9, 0.7), 28, 0.06, 3.4, -8.0, "sphere", 60.0, true)
	FX.shock_ring(self, global_position, Color(0.95, 0.88, 0.6), 2.0, 0.5)
	FX.float_text(self, top + Vector3(0, 1.0, 0), "+%d coins" % COINS)
	game.shake.emit(0.15)
	var i := 0
	for id in LOOT:
		for n in int(LOOT[id]):
			var w := WoodLog.new()
			w.game = game
			w.item_id = id
			w.chunk_color = WoodLog.drop_color(id)
			get_parent().add_child(w)
			w.global_position = top + Vector3(0, 0.15 + 0.08 * i, 0)
			var a := TAU * i / 4.0
			w.linear_velocity = Vector3(cos(a) * 1.3, 4.0, sin(a) * 1.3)
			i += 1


func set_done(v: bool) -> void:
	done = v
	brushes = BRUSHES if v else 0
	_dust = dust_after(brushes, BRUSHES)
	_apply()


func _process(delta: float) -> void:
	var goal := dust_after(brushes, BRUSHES)
	_dust = move_toward(_dust, goal, delta * 1.5)
	_apply()
	if _wobble > 0.0 and _slab != null:
		_wobble = maxf(0.0, _wobble - delta)
		_slab.rotation.z = sin(_wobble * 50.0) * _wobble * 0.06
