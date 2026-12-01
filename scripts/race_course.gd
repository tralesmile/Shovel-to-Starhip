class_name RaceCourse
extends Node3D
## Everything you can see of Gran's Backfield Derby: the dirt ribbon with kerbs, eight
## light gates, boost pads, a start gantry with lamps, bunting and knockable hay bales.
## Sits at the world origin; the shape comes from RaceRules.

const TRACK := preload("res://scripts/shaders/race_track.gdshader")
const PAD := preload("res://scripts/shaders/boost_pad.gdshader")
const GATE := preload("res://scripts/shaders/race_gate.gdshader")
const BUNTING := preload("res://scripts/shaders/bunting.gdshader")
const STRAW := preload("res://scripts/shaders/straw.gdshader")
const FLAG_COLOURS := [Color(0.93, 0.26, 0.2), Color(1.0, 0.8, 0.2), Color(0.2, 0.62, 0.9), Color(0.96, 0.94, 0.86), Color(0.35, 0.74, 0.35)]
const LAMP_OFF := Color(0.16, 0.14, 0.14)
const BALES := [[0.2, 1.0], [0.215, 1.0], [0.23, 1.0], [0.245, 1.0], [0.36, 1.0], [0.375, 1.0], [0.585, -1.0],
	[0.6, -1.0], [0.715, 1.0], [0.73, 1.0], [0.745, 1.0], [0.81, 1.0], [0.825, 1.0]]  ## [lap fraction, side]

var gate_mats: Array = []
var pad_mats: Array = []
var bales: Array = []          ## RigidBody3D
var _bale_homes: Array = []
var _lamps: Array = []         ## StandardMaterial3D
var _gate_flash: Array = []
var _pad_flash := [0.0, 0.0, 0.0]
var game: GameState
var _track_mat: ShaderMaterial
var _lantern: OmniLight3D     ## one lamp that hops to whichever gate is next
var _next := -1


func _ready() -> void:
	name = "RaceCourse"
	_build_ribbon()
	for i in RaceRules.GATES:
		_build_gate(i)
	for i in RaceRules.PAD_AT.size():
		_build_pad(i)
	_build_gantry()
	_build_bunting()
	_build_bales()
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(1.0, 0.8, 0.4)
	_lantern.omni_range = 11.0
	_lantern.visible = false
	add_child(_lantern)
	if game == null:
		game = get_node_or_null("/root/Game") as GameState


## World spot at distance s, `across` metres off the centre line.
static func spot(s: float, across: float = 0.0, y: float = 0.0) -> Vector3:
	var t := RaceRules.tangent_at(s)
	var p := RaceRules.point_at(s) + t.orthogonal() * across
	return Vector3(p.x, y, p.y)


func _build_ribbon() -> void:
	var length := RaceRules.length()
	var n := int(length / 0.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var s0 := length * i / n
		var s1 := length * (i + 1) / n
		var quad := [[s0, -1.0], [s1, -1.0], [s1, 1.0], [s0, -1.0], [s1, 1.0], [s0, 1.0]]
		for v in quad:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], v[0]))
			st.add_vertex(spot(v[0], v[1] * RaceRules.HALF_WIDTH, 0.035))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = TRACK
	m.set_shader_parameter("lap_length", length)
	mi.material_override = m
	_track_mat = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_gate(i: int) -> void:
	var s := RaceRules.gate_s(i)
	var g := Node3D.new()
	g.position = spot(s)
	g.rotation.y = RaceRules.yaw_at(s)
	add_child(g)
	var w := RaceRules.HALF_WIDTH + 0.45
	var finish := i == RaceRules.GATES - 1
	var m := ShaderMaterial.new()
	m.shader = GATE
	gate_mats.append(m)
	_gate_flash.append(0.0)
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w * 2.0, 2.5)
	quad.mesh = qm
	quad.material_override = m
	quad.position.y = 1.25
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(quad)
	if finish:
		return   # the gantry carries the finish line
	for side in [-1.0, 1.0]:
		for k in 6:   # candy-striped post
			var seg := Art.cylinder(0.11, 0.11, 0.36, Color(0.9, 0.25, 0.18) if k % 2 == 0 else Color(0.96, 0.93, 0.84), 8)
			seg.position = Vector3(side * w, 0.18 + k * 0.36, 0)
			g.add_child(seg)
		var knob := Art.sphere(0.17, Color(1.0, 0.8, 0.2))
		knob.position = Vector3(side * w, 2.3, 0)
		g.add_child(knob)
	var num := Art.label(str(i + 1), 70, Color(1.0, 0.92, 0.5))
	num.position = Vector3(w, 2.8, 0)
	g.add_child(num)


func _build_pad(i: int) -> void:
	var s := RaceRules.pad_s(i)
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	for k in n:
		var a := float(k) / n
		var b := float(k + 1) / n
		for v in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], v[0]))
			st.add_vertex(spot(s - 1.2 + 2.4 * v[0], (v[1] - 0.5) * 2.6, 0.06))
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = PAD
	mi.material_override = m
	pad_mats.append(m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The start gantry spans the finish line: banner and three starting lamps.
func _build_gantry() -> void:
	var g := Node3D.new()
	g.position = spot(0.0)
	g.rotation.y = RaceRules.yaw_at(0.0)
	add_child(g)
	var w := RaceRules.HALF_WIDTH + 0.55
	for side in [-1.0, 1.0]:
		var post := Art.box(Vector3(0.24, 5.1, 0.24), Art.WOOD)
		post.position = Vector3(side * w, 2.55, 0)
		g.add_child(post)
		for k in 3:
			var tyre := Art.cylinder(0.42, 0.42, 0.24, Color(0.13, 0.13, 0.15), 14)
			tyre.position = Vector3(side * (w + 0.55), 0.13 + k * 0.25, 0)
			g.add_child(tyre)
	var beam := Art.box(Vector3(w * 2.0 + 0.3, 0.75, 0.2), Color(0.16, 0.34, 0.62))
	beam.position = Vector3(0, 4.95, 0)
	g.add_child(beam)
	for face in [-1.0, 1.0]:
		var l := Art.label("GRAN'S BACKFIELD DERBY", 70, Color(1.0, 0.93, 0.6))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.visibility_range_end = 0.0
		l.position = Vector3(0, 4.95, 0.12 * face)
		l.rotation.y = 0.0 if face > 0.0 else PI
		g.add_child(l)
		for k in 12:   # chequered trim
			var sq := Art.box(Vector3(0.28, 0.14, 0.02), Color(0.96, 0.96, 0.96) if (k + int(face > 0.0)) % 2 == 0 else Color(0.08, 0.08, 0.1))
			sq.position = Vector3((k - 5.5) * 0.28, 5.4, 0.1 * face)
			g.add_child(sq)
	var housing := Art.box(Vector3(1.9, 0.6, 0.22), Color(0.1, 0.1, 0.12))
	housing.position = Vector3(0, 4.3, 0)
	g.add_child(housing)
	for k in 3:
		var m := StandardMaterial3D.new()
		m.albedo_color = LAMP_OFF
		m.emission_enabled = true
		m.emission = Color.BLACK
		_lamps.append(m)
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.21
		sm.height = 0.42
		bulb.mesh = sm
		bulb.material_override = m
		bulb.position = Vector3((k - 1) * 0.58, 4.3, 0)
		bulb.scale.z = 0.75
		g.add_child(bulb)
	for node in g.find_children("*", "GeometryInstance3D", true, false):
		var gi := node as GeometryInstance3D
		if gi.position.y > 4.0:
			gi.visibility_range_begin = 5.0


## n lamps lit in a colour (n = 0 turns them off).
func set_lamps(n: int, colour: Color = Color(1.0, 0.18, 0.1)) -> void:
	for k in _lamps.size():
		var m := _lamps[k] as StandardMaterial3D
		var on := k < n
		m.albedo_color = colour if on else LAMP_OFF
		m.emission = colour if on else Color.BLACK
		m.emission_energy_multiplier = 2.2


## Strings of flags between poles along the straights, all in one mesh.
func _build_bunting() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := RaceRules.length()
	var k := 0
	for run in [[length - 17.0, length + 11.0, -1.0], [length - 17.0, length + 11.0, 1.0], [length * 0.55, length * 0.68, 1.0]]:
		var a: float = run[0]
		var side: float = float(run[2]) * (RaceRules.HALF_WIDTH + 1.0)
		var s := a
		while s + 3.5 <= float(run[1]):
			var from := spot(s, side, 2.0)
			var to := spot(s + 3.5, side, 2.0)
			var pole := Art.box(Vector3(0.09, 2.1, 0.09), Art.WOOD.darkened(0.15))
			pole.position = Vector3(from.x, 1.05, from.z)
			add_child(pole)
			var dir := (to - from).normalized()
			var normal := dir.cross(Vector3.UP).normalized()
			for f in 8:
				var u0 := (f + 0.1) / 8.0
				var u1 := (f + 0.9) / 8.0
				var p0 := from.lerp(to, u0) + Vector3(0, -sin(u0 * PI) * 0.28, 0)
				var p1 := from.lerp(to, u1) + Vector3(0, -sin(u1 * PI) * 0.28, 0)
				var tip := (p0 + p1) * 0.5 + Vector3(0, -0.38, 0)
				var col: Color = FLAG_COLOURS[k % FLAG_COLOURS.size()]
				k += 1
				for v in [[p0, 0.0], [p1, 0.0], [tip, 1.0]]:
					st.set_color(col)
					st.set_normal(normal)
					st.set_uv(Vector2(0.0, v[1]))
					st.add_vertex(v[0])
			s += 3.5
		var last := spot(s, side, 1.05)
		var end_pole := Art.box(Vector3(0.09, 2.1, 0.09), Art.WOOD.darkened(0.15))
		end_pole.position = last
		add_child(end_pole)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = BUNTING
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Hay bales round the outside of the bends. They are real: plough through them.
func _build_bales() -> void:
	var straw := ShaderMaterial.new()
	straw.shader = STRAW
	for row in BALES:
		var s: float = float(row[0]) * RaceRules.length()
		# Whichever side is the outside of the bend here.
		var turn := RaceRules.tangent_at(s - 2.0).angle_to(RaceRules.tangent_at(s + 2.0))
		var outside := -signf(turn) if absf(turn) > 0.05 else float(row[1])
		var body := RigidBody3D.new()
		body.name = "Bale_%d" % bales.size()
		body.mass = 7.0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.6, 0.55, 1.0)
		cs.shape = bx
		body.add_child(cs)
		var mesh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bx.size
		mesh.mesh = bm
		mesh.material_override = straw
		body.add_child(mesh)
		for z in [-0.28, 0.28]:
			var twine := Art.box(Vector3(0.63, 0.58, 0.045), Color(0.7, 0.24, 0.16))
			twine.position.z = z
			body.add_child(twine)
		body.position = spot(s, outside * (RaceRules.HALF_WIDTH + 0.85), 0.29)
		body.rotation.y = RaceRules.yaw_at(s)
		body.sleeping = true
		add_child(body)
		bales.append(body)
		_bale_homes.append(body.transform)


## Stack the bales back up (before each race).
func tidy_bales() -> void:
	for i in bales.size():
		var b := bales[i] as RigidBody3D
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.transform = _bale_homes[i]
		b.reset_physics_interpolation()
		b.sleeping = true


## Light the gate you want next (-1 = none).
func show_next_gate(i: int) -> void:
	_next = i
	if i >= 0 and _lantern != null:
		_lantern.position = spot(RaceRules.gate_s(i), 0.0, 2.6)
	for k in gate_mats.size():
		(gate_mats[k] as ShaderMaterial).set_shader_parameter("state", 1.0 if k == i else 0.0)


func flash_gate(i: int) -> void:
	_gate_flash[i] = 1.0


func flash_pad(i: int) -> void:
	_pad_flash[i] = 1.0


func _process(delta: float) -> void:
	if game != null and _track_mat != null:
		var dusk := SoapGarage.lamp_energy(game.time_of_day) / 2.4
		_track_mat.set_shader_parameter("dusk", dusk)
		_lantern.visible = _next >= 0 and dusk > 0.05
		_lantern.light_energy = 2.2 * dusk
	for i in _gate_flash.size():
		if _gate_flash[i] > 0.0:
			_gate_flash[i] = maxf(0.0, _gate_flash[i] - delta * 1.7)
			(gate_mats[i] as ShaderMaterial).set_shader_parameter("flash", _gate_flash[i])
	for i in pad_mats.size():
		if _pad_flash[i] > 0.0:
			_pad_flash[i] = maxf(0.0, _pad_flash[i] - delta * 3.0)
			(pad_mats[i] as ShaderMaterial).set_shader_parameter("hit", _pad_flash[i])
