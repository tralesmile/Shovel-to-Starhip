class_name BackPatch
extends Node3D
## Run 101: Gran's back patch, the overgrown strip east of the field. Four old stumps hold it.
## Heave them all out and it becomes four new farm plots.

const SPOTS := [Vector3(6.5, 0, -2.5), Vector3(9.1, 0, -1.3), Vector3(6.4, 0, 0.9), Vector3(8.9, 0, 2.0)]
const PLOTS := [Vector3(6.6, 0, -1.2), Vector3(6.6, 0, 0.8), Vector3(8.6, 0, -1.2), Vector3(8.6, 0, 0.8)]
const FIRST_PLOT := 16
const WEED_SHADER := preload("res://scripts/shaders/weed.gdshader")

var stumps: Array[BackStump] = []
var plots: Array[FarmPlot] = []
var _weeds: Array = []         ## [MeshInstance3D, nearest stump index]
var _sign: Label3D
var _healed := false
var _popped := false        ## cleared just now (watch the craters heal), not loaded that way
var tin: PatchTin            ## run 109: comes up with the last stump
var _last_out := Vector3.ZERO


static func in_yard(x: float, z: float) -> bool:
	return x > 5.0 and x < 10.6 and z > -4.0 and z < 3.6


static func cleared_count(outs: Array) -> int:
	return outs.filter(func(o): return o).size()


func is_cleared() -> bool:
	return stumps.all(func(s): return s.out)


func _ready() -> void:
	name = "BackPatch"
	add_to_group("saveable")
	for i in SPOTS.size():
		var s := BackStump.new()
		s.name = "Stump_%d" % i
		s.index = i
		s.patch = self
		s.position = SPOTS[i]
		add_child(s)
		stumps.append(s)
	for i in PLOTS.size():
		var p := FarmPlot.new()
		p.name = "Plot_%02d" % (FIRST_PLOT + i)
		p.position = PLOTS[i]
		add_child(p)
		plots.append(p)
	_grow_weeds()
	_sign = Art.label("", 34, Color(1, 0.93, 0.75))
	_sign.position = Vector3(10.0, 1.2, 3.2)
	add_child(_sign)
	_refresh()


func _grow_weeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var mat := ShaderMaterial.new()
	mat.shader = WEED_SHADER
	var meshes := [Meadow.tuft_mesh(9, 0.62, 0.13, 0.22), Meadow.tuft_mesh(6, 0.36, 0.17, 0.16)]
	for i in 95:
		var at := Vector3(rng.randf_range(5.3, 10.2), 0, rng.randf_range(-3.6, 3.0))
		var nearest := 0
		for k in SPOTS.size():
			if at.distance_to(SPOTS[k]) < at.distance_to(SPOTS[nearest]):
				nearest = k
		if at.distance_to(SPOTS[nearest]) < 0.55:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i % 2]
		mi.material_override = mat
		mi.position = at
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3.ONE * rng.randf_range(0.7, 1.2)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 45.0
		add_child(mi)
		_weeds.append([mi, nearest])


func _refresh() -> void:
	var done := is_cleared()
	for w in _weeds:
		w[0].visible = not stumps[w[1]].out
	for p in plots:
		p.visible = done
	if done and not _healed:
		_healed = true
		for s in stumps:
			s.heal(4.0 if is_inside_tree() and _popped else 0.0)
	if done and tin == null:
		tin = PatchTin.new()
		add_child(tin)
		if _popped:
			tin.leap_from(_last_out)
	elif not done and tin != null:
		tin.queue_free()
		tin = null
	var left := stumps.filter(func(s): return not s.out).size()
	_sign.text = "BACK PATCH" if done else "GRAN'S BACK PATCH\n%d stump%s to go" % [left, "" if left == 1 else "s"]


func stump_out(s: BackStump) -> void:
	_popped = true
	_last_out = s.position
	for w in _weeds:   # the weeds round it are flung about as it goes
		if w[1] == s.index and w[0].visible and is_inside_tree():
			FX.burst(self, w[0].global_position + Vector3(0, 0.25, 0), Color(0.42, 0.5, 0.18), 2, 0.09, 2.6, -7.0, "box", 60.0)
	_refresh()
	var g := get_node_or_null("/root/Game") as GameState
	if g == null:
		return
	if is_cleared():
		for i in plots.size():
			var p := plots[i]
			p.scale = Vector3(1.0, 0.05, 1.0)
			var tw := p.create_tween()
			tw.tween_interval(0.8 + 0.22 * i)
			tw.tween_callback(func(): Sfx.play_on(self, "clack", 0.7 + 0.12 * i))
			tw.tween_property(p, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play_on(self, "fanfare")
		g.say("The back patch is CLEAR! Four new farm plots. Gran only got two of those stumps out, and she had dynamite.")
	else:
		var left := stumps.filter(func(x): return not x.out).size()
		g.say("Out it comes! %d more to go and the back patch is yours." % left)


func to_dict() -> Dictionary:
	var out: Array = []
	for s in stumps:
		out.append({"roots": s.roots.duplicate(), "out": s.out})
	return {"stumps": out, "tin_opened": tin != null and tin.opened}


func from_dict(d: Dictionary) -> void:
	var list: Array = d.get("stumps", [])
	for i in mini(list.size(), stumps.size()):
		stumps[i].set_state(list[i].get("roots", []), bool(list[i].get("out", false)))
	_refresh()
	if tin != null and d.has("tin_opened"):
		tin.set_opened(bool(d["tin_opened"]))
