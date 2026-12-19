class_name BoulderPatch
extends Node3D
## Run 115: Gran's boulder patch, the second farm expansion (north-east of the field). Four big
## boulders squat on good soil. Roll them out (walk-push, heave, headbutt from the goat), chain
## them to the car and drag them off, or send them to the Rock Muncher; once all are off the strip
## four new farm plots rise. The boulders belong to the patch (saved here), not to the Rockfall.

const SPOTS := [Vector3(7.2, 0, -10.8), Vector3(10.2, 0, -10.3), Vector3(7.6, 0, -7.6), Vector3(10.6, 0, -7.2)]
const KINDS := ["stone", "stone", "copper", "stone"]
const PLOTS := [Vector3(7.0, 0, -10.0), Vector3(9.4, 0, -10.0), Vector3(7.0, 0, -7.8), Vector3(9.4, 0, -7.8)]
const FIRST_PLOT := 20
const X0 := 5.4
const X1 := 12.4
const Z0 := -12.4
const Z1 := -5.8

var boulders: Array[Boulder] = []
var plots: Array[FarmPlot] = []
var cleared := false
var fossil: FossilFind     ## run 116: under the last boulder
var _sign: Label3D
var _holes: Array = []
var _was_in: Array = []
var _t := 0.0


static func in_strip(x: float, z: float) -> bool:
	return x > X0 and x < X1 and z > Z0 and z < Z1


## Pure: how many of these [x, z, gone] rows still squat on the strip.
static func remaining(rows: Array) -> int:
	return rows.filter(func(r): return not r[2] and in_strip(r[0], r[1])).size()


func _ready() -> void:
	name = "BoulderPatch"
	add_to_group("saveable")
	for i in PLOTS.size():
		var p := FarmPlot.new()
		p.name = "Plot_%02d" % (FIRST_PLOT + i)
		p.position = PLOTS[i]
		p.visible = false
		add_child(p)
		plots.append(p)
	for i in SPOTS.size():
		var h := MeshInstance3D.new()
		var d := CylinderMesh.new()
		d.top_radius = 1.0
		d.bottom_radius = 1.05
		d.height = 0.04
		h.mesh = d
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.22, 0.15, 0.09)
		h.material_override = m
		h.position = SPOTS[i] + Vector3(0, Terrain.height_at(SPOTS[i].x, SPOTS[i].z) + 0.02, 0)
		add_child(h)
		_holes.append(h)
	_sign = Art.label("", 34, Color(1, 0.93, 0.75))
	_sign.position = Vector3(12.0, 1.4, -6.0)
	add_child(_sign)
	for i in SPOTS.size():
		_add_boulder(KINDS[i], SPOTS[i], 0.0)
	_refresh()


func _add_boulder(k: String, at: Vector3, lift: float) -> Boulder:
	var b := Boulder.new()
	b.kind = k if Boulder.KINDS.has(k) else "stone"
	b.game = get_node_or_null("/root/Game") as GameState
	b.home = at + Vector3(0, Boulder.RADIUS + 0.4, 0)
	b.position = Vector3(at.x, Terrain.height_at(at.x, at.z) + Boulder.RADIUS + 0.02 + lift, at.z)
	add_child(b)
	boulders.append(b)
	return b


func _rows() -> Array:
	return boulders.map(func(b): return [b.position.x, b.position.z, not is_instance_valid(b) or b.is_queued_for_deletion() or b.captured])


func left() -> int:
	return remaining(_rows())


func _process(delta: float) -> void:
	if cleared:
		return
	_t += delta
	if _t < 0.4:
		return
	_t = 0.0
	_refresh()


func _refresh() -> void:
	boulders = boulders.filter(func(b): return is_instance_valid(b) and not b.is_queued_for_deletion())
	var n := left()
	for i in _holes.size():   # a bare hollow shows where each one sat until the plots rise
		_holes[i].visible = not cleared
	if n == 0 and not cleared:
		cleared = true
		_open(true)
	elif cleared:
		_open(false)
	if cleared and fossil == null:
		fossil = FossilFind.new()
		fossil.position = Vector3(FossilFind.SPOT.x, Terrain.height_at(FossilFind.SPOT.x, FossilFind.SPOT.z), FossilFind.SPOT.z)
		add_child(fossil)
	_sign.text = "BOULDER PATCH" if cleared else "GRAN'S BOULDER PATCH\n%d boulder%s to move" % [n, "" if n == 1 else "s"]
	if not cleared and n < _was_in.size() and is_inside_tree():
		var g := get_node_or_null("/root/Game") as GameState
		FX.burst(self, SPOTS[1] + Vector3(0, 0.4, 0), Color(0.62, 0.52, 0.38), 14, 0.2, 2.4, -3.0, "sphere", 80.0)
		Sfx.play_on(self, "thud", 0.7)
		if g != null:
			g.say("Off the strip! %d more boulder%s to go." % [n, "" if n == 1 else "s"])
	_was_in = range(n)


func _open(pop: bool) -> void:
	for i in plots.size():
		var p := plots[i]
		p.visible = true
		if pop:
			p.scale = Vector3(1.0, 0.05, 1.0)
			var tw := p.create_tween()
			tw.tween_interval(0.6 + 0.22 * i)
			tw.tween_callback(func(): Sfx.play_on(self, "clack", 0.7 + 0.12 * i))
			tw.tween_property(p, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for h in _holes:
		h.visible = false
	if pop:
		Sfx.play_on(self, "fanfare")
		var g := get_node_or_null("/root/Game") as GameState
		if g != null:
			g.say("The boulder patch is CLEAR! Four more farm plots. Gran said it was 'a bit stony'.")


func to_dict() -> Dictionary:
	var rows := []
	for b in boulders:
		if is_instance_valid(b) and not b.is_queued_for_deletion() and not b.captured:
			rows.append([b.kind, snappedf(b.position.x, 0.01), snappedf(b.position.y, 0.01), snappedf(b.position.z, 0.01)])
	return {"cleared": cleared, "boulders": rows, "fossil_done": fossil != null and fossil.done}


func from_dict(d: Dictionary) -> void:
	if not d.has("boulders"):
		return
	for b in boulders:
		if is_instance_valid(b):
			b.queue_free()
			remove_child(b)
	boulders.clear()
	for row in d["boulders"]:
		var b := _add_boulder(str(row[0]), Vector3(float(row[1]), 0, float(row[3])), 0.0)
		b.position.y = maxf(float(row[2]), b.position.y)
	cleared = bool(d.get("cleared", false))
	_was_in = range(left())
	if cleared:
		_open(false)
	_refresh()
	if fossil != null and d.has("fossil_done"):
		fossil.set_done(bool(d["fossil_done"]))
