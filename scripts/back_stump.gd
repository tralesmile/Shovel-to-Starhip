class_name BackStump
extends Interactable
## Run 101: an old stump in Gran's back patch, held down by four roots. [E] takes hold; HOLD to
## heave (the stump tips toward you and the roots stretch), let go and it rocks back, and grab
## again on the rock-back to heave harder. Snap all four and it pops out of the ground.

const ROOT_SHADER := preload("res://scripts/shaders/root.gdshader")
const EARTH_SHADER := preload("res://scripts/shaders/turned_earth.gdshader")
const BODY_H := 0.55
const BODY_R := 0.38
const TIP := 0.34             ## radians at full tension
const STAND := 0.95           ## how far out the farmer's boots go
const WOOD := 3

var index := 0
var patch: Node               ## BackPatch
var roots: Array = []
var heave := StumpRules.fresh()
var out := false
var pull_dir := Vector3(0, 0, 1)   ## toward the farmer who holds it

var _pivot: Node3D            ## tips the body
var _body: Node3D
var _solid: StaticBody3D
var _root_meshes: Array[MeshInstance3D] = []
var _root_mats: Array[ShaderMaterial] = []
var _dirs: Array[Vector3] = []
var _angle := 0.0
var _angle_vel := 0.0
var _creak := 0.0
var _cued := false
var tow_car: Car = null      ## run 106: chained to the back of the car
var _goat_yanks := 0          ## run 129: yanks the goat landed this hook
var tow_rider: Node = null   ## run 121: chained to the goat you ride
var _tow_line: TowLine
var _tow_rope := StumpRules.TOW_ROPE
var _tow_slack := 0.0
var _spin_fx := 0.0


func _ready() -> void:
	add_to_group("back_stump")
	interact_radius = 1.35
	if roots.size() != StumpRules.ROOTS:
		roots = [StumpRules.ROOT_HP, StumpRules.ROOT_HP, StumpRules.ROOT_HP, StumpRules.ROOT_HP]
	_build()
	_show()


func _build() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	_body = make_body(index)
	_pivot.add_child(_body)
	for i in StumpRules.ROOTS:
		var a := TAU * i / StumpRules.ROOTS + 0.5 + index * 0.37
		var dir := Vector3(cos(a), 0, sin(a))
		_dirs.append(dir)
		var m := ShaderMaterial.new()
		m.shader = ROOT_SHADER
		var mi := MeshInstance3D.new()
		mi.material_override = m
		add_child(mi)
		_root_meshes.append(mi)
		_root_mats.append(m)
	_solid = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = BODY_R
	sh.height = BODY_H
	cs.shape = sh
	cs.position.y = BODY_H * 0.5
	_solid.add_child(cs)
	add_child(_solid)


## The stump itself: a fat round of bark with rings on top and a jagged splinter or two.
static func make_body(seed_index: int) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = SplitWood.mesh(BODY_H, PI, BODY_R)
	for s in 3:
		mi.set_surface_override_material(s, SplitWood.mat(s, 0.55, seed_index % 3))
	mi.position.y = BODY_H * 0.5
	mi.rotation.y = seed_index * 1.9
	n.add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed_index
	for k in 4:
		var a := rng.randf() * TAU
		var spike := Art.cylinder(0.0, 0.07, rng.randf_range(0.14, 0.3), Art.WOOD.darkened(0.15), 5)
		spike.position = Vector3(cos(a) * BODY_R * 0.75, BODY_H + 0.05, sin(a) * BODY_R * 0.75)
		spike.rotation = Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25)
		n.add_child(spike)
	var moss := Art.sphere(0.17, Color(0.36, 0.55, 0.18), 5, 8)
	moss.scale = Vector3(1.2, 0.3, 1.0)
	moss.position = Vector3(-0.13, BODY_H + 0.01, 0.08)
	n.add_child(moss)
	return n


## A tapered root tube along the points; UV.x runs out from the stump.
static func tube(pts: Array, r0: float, r1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 7
	var rings: Array = []
	for i in pts.size():
		var f := float(i) / (pts.size() - 1)
		var fwd: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var up := right.cross(fwd).normalized()
		var ring: Array = []
		for k in sides + 1:
			var a := TAU * k / sides
			var n := right * cos(a) + up * sin(a)
			ring.append([pts[i] + n * lerpf(r0, r1, f), n, Vector2(f, float(k) / sides)])
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			for v in [rings[i][k], rings[i + 1][k], rings[i + 1][k + 1], rings[i][k], rings[i + 1][k + 1], rings[i][k + 1]]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
	return st.commit()


## Where root `i` runs, given how far the stump has tipped: the stump end lifts with it.
func _root_points(i: int) -> Array:
	var dir := _dirs[i]
	var side := Vector3(-dir.z, 0, dir.x)
	var start := _pivot.transform * (dir * (BODY_R * 0.75) + Vector3(0, 0.2, 0))
	if float(roots[i]) <= 0.0:   # snapped: a short splintered stub that lifts with the stump
		var tip := _pivot.transform * (dir * (BODY_R + 0.2) + Vector3(0, 0.1, 0))
		return [start, start.lerp(tip, 0.5), tip]
	var mid := dir * (BODY_R + 0.34) + side * 0.09 + Vector3(0, 0.12 + maxf(start.y - 0.2, 0.0) * 0.5, 0)
	var knee := dir * (BODY_R + 0.62) - side * 0.05 + Vector3(0, 0.05, 0)
	var end := dir * (BODY_R + 0.95) + side * 0.04 + Vector3(0, -0.08, 0)
	return [start, mid, knee, end]


func _rebuild_roots() -> void:
	for i in _root_meshes.size():
		var alive := float(roots[i]) > 0.0
		_root_meshes[i].mesh = tube(_root_points(i), 0.13, 0.045 if alive else 0.03)
		var wear := 1.0 - clampf(float(roots[i]) / StumpRules.ROOT_HP, 0.0, 1.0)
		var pull := float(heave["tension"])
		_root_mats[i].set_shader_parameter("stress", 1.0 if not alive else clampf(wear * 0.55 + pull * 0.6, 0.0, 1.0))


func _apply_tip() -> void:
	# Tip about the foot of the stump on the farmer's side of the far root.
	var axis := Vector3.UP.cross(pull_dir).normalized()
	var b := Basis(axis, _angle)
	var foot := pull_dir * BODY_R
	_pivot.transform = Transform3D(b, foot - b * foot + Vector3(0, maxf(_angle, 0.0) * 0.22, 0))


func get_prompt(_game: GameState) -> String:
	if out:
		return ""
	var left := StumpRules.living(roots)
	if tow_rider != null:
		return "[E] Unhook the goat  (back her off, then gallop: yank out %d roots)" % left
	if _goat_rider(_game) != null:
		return "[E] Chain the stump to your goat and YANK it out  (Axe out: heave by hand)"
	if tow_car != null:
		return "[E] Unhook the Tow Chain  (back up, then floor it: yank out %d roots)" % left
	if _can_chain(_game) != null:
		return "[E] Chain the stump to your car and YANK it out  (Axe out: heave by hand)"
	# Untyped on purpose: naming Player here would tie this script to the Game autoload.
	var p: Node = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	if p != null and p.get("stump") == self:
		if heave["held"]:
			return "HEAVE! Let go and catch it on the rock-back (%d roots)" % left
		if StumpRules.in_rock_window(heave["since"]):
			return "NOW! Grab again!"
		return "It's rocking... [E] to heave (%d roots)" % left
	return "[E] Grab the old stump: HOLD to heave, rock it loose (%d roots)" % left


func interact(game: GameState) -> void:
	if out or not is_inside_tree():
		return
	if tow_car != null or tow_rider != null:
		unhook_car()
		game.say("Chain off. The stump looks smug.")
		return
	var gr := _goat_rider(game)
	if gr != null and hook_goat(gr):
		game.say("Clink. Back the goat off for slack, then gallop. She will not enjoy it.")
		return
	var c := _can_chain(game)
	if c != null:
		hook_car(c)
		game.say("Clink. Get in the car, back up for some slack, and give it the beans.")
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null:
		p.call("grab_stump", self)


# ---------------------------------------------------------------- towing (run 106)

func _can_chain(g: GameState) -> Car:
	if g == null or out or g.current_tool == GameState.Tool.AXE or g.count("tow_chain") <= 0:
		return null
	return TowLine.free_car(self, global_position)


## The player, if riding a goat within chain reach of this stump with a Tow Chain and no axe out.
func _goat_rider(g: GameState) -> Node:
	if g == null or out or tow_car != null or tow_rider != null or not is_inside_tree():
		return null
	if g.current_tool == GameState.Tool.AXE or g.count("tow_chain") <= 0:
		return null
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or p.mount == null or p.mount.kind != Critter.Kind.GOAT:
		return null
	if Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() > TowRules.HOOK_REACH:
		return null
	return p


func _goat_anchor() -> Vector3:
	return TowRules.goat_hitch(tow_rider.global_position, tow_rider.mount.rotation.y if tow_rider.mount != null else tow_rider.rotation.y)


func hook_goat(p: Node) -> bool:
	if p == null or out or tow_car != null or tow_rider != null:
		return false
	tow_rider = p
	_goat_yanks = 0
	var h := _goat_anchor()
	_tow_rope = maxf(StumpRules.TOW_ROPE, Vector2(h.x - global_position.x, h.z - global_position.z).length())
	_tow_slack = 0.0
	Sfx.play_on(self, "clang", 0.75)
	if _tow_line == null:
		_tow_line = TowLine.new()
		add_child(_tow_line)
	return true


## Goat on the chain: the stump holds, the chain holds her tail on a circle round the roots.
func _goat_tick(delta: float) -> void:
	var p = tow_rider
	if out or not is_instance_valid(p) or p.mount == null:
		unhook_car()
		return
	var h := _goat_anchor()
	var away := Vector3(h.x - global_position.x, 0, h.z - global_position.z)
	var d := away.length()
	if d > _tow_rope + 8.0:
		unhook_car()
		return
	var dir := away / d if d > 0.001 else Vector3(0, 0, 1)
	var taut := d >= _tow_rope - 0.05
	if not taut:
		_tow_rope = maxf(StumpRules.TOW_ROPE, move_toward(_tow_rope, d, 1.2 * delta))
		_tow_slack += delta
		p.tow_pace = move_toward(p.tow_pace, 1.0, 0.9 * delta)
		heave["tension"] = maxf(0.0, float(heave["tension"]) - 2.5 * delta)
		heave["held"] = false
		return
	pull_dir = dir
	var out_speed: float = maxf(0.0, Vector3(p.velocity.x, 0, p.velocity.z).dot(dir))
	if d > _tow_rope:
		p.global_position -= dir * (d - _tow_rope)
	var yanked := _tow_slack >= TowRules.SLACK_TIME and out_speed > StumpRules.GOAT_YANK_MIN
	_tow_slack = 0.0
	var straining := out_speed > 0.02
	p.tow_pace = move_toward(p.tow_pace, 0.25, 2.0 * delta)
	var damage := StumpRules.goat_wear(out_speed, yanked, straining, delta)
	if yanked:
		_goat_yanks += 1
		p.tow_pace = 0.1
		_angle_vel += minf(3.0, out_speed * 0.4)
		Sfx.play_on(self, "clang", clampf(1.2 - out_speed * 0.03, 0.8, 1.2))
		Sfx.play_on(p.mount, "blip", 0.7)
		if is_inside_tree():
			FX.burst(self, global_position + Vector3(0, 0.15, 0), Color(0.34, 0.22, 0.13), int(clampf(out_speed * 3.0, 8.0, 24.0)), 0.1, 3.4, -10.0, "box", 75.0)
			FX.burst(self, global_position + Vector3(0, 0.05, 0), Color(0.45, 0.33, 0.2, 0.9), TowRules.stump_soil_puffs(out_speed, true), 0.24, 1.6, -0.6, "sphere", 55.0)
			FX.float_text(self, h + Vector3(0, 1.4, 0), "YANK!", Color(1.0, 0.85, 0.3))
		var g := get_node_or_null("/root/Game") as GameState
		if g != null:
			g.shake.emit(clampf(out_speed * 0.04, 0.1, 0.35))
		if p.has_method("tow_rumble"):
			p.tow_rumble(out_speed * 0.6)
	if straining:
		heave["tension"] = minf(0.9, float(heave["tension"]) + delta * 3.0)
		heave["held"] = true
		_spin_fx -= delta
		if _spin_fx <= 0.0 and is_inside_tree():
			_spin_fx = 0.14
			FX.burst(self, p.global_position + Vector3(0, 0.1, 0) + dir * -0.6, Color(0.62, 0.48, 0.32), 4, 0.1, 2.2, -6.0, "sphere", 70.0)
			# run 132: soil crumbles and puffs up where the roots strain
			var soil := TowRules.stump_soil_puffs(out_speed, false)
			if soil > 0:
				FX.burst(self, global_position + Vector3(0, 0.08, 0) - dir * 0.3, Color(0.4, 0.29, 0.18, 0.85), soil, 0.18, 1.3, -0.8, "sphere", 60.0)
			Sfx.play_on(self, "creak", 1.1)
	else:
		heave["tension"] = maxf(0.0, float(heave["tension"]) - 1.0 * delta)
		heave["held"] = false
	var ev := StumpRules.wear_root(roots, damage)
	if ev["snapped"] >= 0:
		_snap(ev["snapped"])
	if ev["out"]:
		var tip := TowRules.goat_stump_tip(_goat_yanks)
		var goat = p.mount
		unhook_car()
		_pop(4.0)
		if tip > 0:
			_goat_tip(tip, goat)


func hook_car(c: Car) -> bool:
	if c == null or out or tow_car != null:
		return false
	tow_car = c
	var h := c.hitch_pos()
	_tow_rope = maxf(StumpRules.TOW_ROPE, Vector2(h.x - global_position.x, h.z - global_position.z).length())
	_tow_slack = 0.0
	TowLine.attach(c, self, _solid, 0.92)
	if _tow_line == null:
		_tow_line = TowLine.new()
		add_child(_tow_line)
	return true


func unhook_car() -> void:
	if tow_rider != null:
		if is_instance_valid(tow_rider):
			tow_rider.tow_pace = 1.0
		tow_rider = null
		if _tow_line != null:
			_tow_line.visible = false
		heave = StumpRules.fresh()
		return
	if tow_car == null:
		return
	if is_instance_valid(tow_car):
		TowLine.detach(tow_car, self, _solid)
	tow_car = null
	if _tow_line != null:
		_tow_line.visible = false
	heave = StumpRules.fresh()


func _physics_process(delta: float) -> void:
	if tow_car != null:
		tow_tick(delta)
	elif tow_rider != null:
		_goat_tick(delta)


## The stump does not move, so the car is the thing that stops: the chain holds the hitch on a
## circle round the roots. Hitting the end of it fast is a yank; leaning on it wears them slowly.
func tow_tick(delta: float) -> void:
	if out or not is_instance_valid(tow_car) or tow_car.towing != self:
		unhook_car()
		return
	var car := tow_car
	var h := car.hitch_pos()
	var away := Vector3(h.x - global_position.x, 0, h.z - global_position.z)
	var d := away.length()
	if d > _tow_rope + 8.0:   # teleported off: drop the chain
		unhook_car()
		return
	var taut := d >= _tow_rope - 0.05
	var dir := away / d if d > 0.001 else Vector3(0, 0, 1)
	if not taut:
		_tow_rope = maxf(StumpRules.TOW_ROPE, move_toward(_tow_rope, d, 1.2 * delta))
		_tow_slack += delta
		heave["tension"] = maxf(0.0, float(heave["tension"]) - 2.5 * delta)
		heave["held"] = false
		return
	pull_dir = dir
	var out_speed := car.velocity.dot(dir) if car.driven else 0.0
	if d > _tow_rope:
		car.global_position -= dir * (d - _tow_rope)
	var spring := car.has_part("spring_hitch")
	var yanked := _tow_slack >= TowRules.SLACK_TIME and out_speed > StumpRules.YANK_MIN
	_tow_slack = 0.0
	var straining := out_speed > 0.02
	var damage := StumpRules.PULL_WEAR * delta if straining else 0.0
	if yanked:
		damage = StumpRules.yank_wear(out_speed, spring)
		car.yank(TowRules.felt(out_speed, spring))
		_angle_vel += minf(4.0, out_speed * 0.45)
		Sfx.play_on(self, "clang", clampf(1.2 - out_speed * 0.03, 0.8, 1.2))
		if is_inside_tree():
			FX.burst(self, global_position + Vector3(0, 0.15, 0), Color(0.34, 0.22, 0.13), int(clampf(out_speed * 3.0, 8.0, 30.0)), 0.1, 3.8, -10.0, "box", 75.0)
			FX.float_text(self, h + Vector3(0, 1.1, 0), "YANK!", Color(1.0, 0.85, 0.3))
		var g := get_node_or_null("/root/Game") as GameState
		if g != null:
			g.shake.emit(clampf(out_speed * 0.05, 0.1, 0.45))
	if straining:
		# The car bounces off the end of the chain, or sits there scrabbling.
		car.speed *= -0.25 if yanked else 0.0
		car.lat = 0.0
		car.velocity -= dir * out_speed
		heave["tension"] = minf(0.9, float(heave["tension"]) + delta * 3.0)
		heave["held"] = true
		_spin_fx -= delta
		if _spin_fx <= 0.0 and is_inside_tree():
			_spin_fx = 0.12
			FX.burst(self, car.global_position + Vector3(0, 0.15, 0) + dir * -1.0, Color(0.62, 0.48, 0.32), 5, 0.12, 2.6, -6.0, "sphere", 70.0)
			Sfx.play_on(self, "creak", 1.1)
	else:
		heave["tension"] = maxf(0.0, float(heave["tension"]) - 1.0 * delta)
		heave["held"] = false
	var ev := StumpRules.wear_root(roots, damage)
	if ev["snapped"] >= 0:
		_snap(ev["snapped"])
	if ev["out"]:
		var towed := not yanked or out_speed > 0.0
		unhook_car()
		_pop(5.0 if towed else 0.8)


## The farmer takes hold from wherever he is standing.
func take_hold(from: Vector3) -> void:
	var d := from - global_position
	d.y = 0.0
	pull_dir = d.normalized() if d.length() > 0.05 else Vector3(0, 0, 1)
	heave = StumpRules.fresh()
	heave["since"] = StumpRules.ROCK_MAX + 0.05   # no free rock on the first pull
	_cued = false


func stand_point() -> Vector3:
	return global_position + pull_dir * STAND


## Run 108: where the farmer's hands go: the near lip of the sawn top, wherever it has tipped to.
func grip_point(side: float) -> Vector3:
	var across := Vector3.UP.cross(pull_dir).normalized()
	return _pivot.global_transform * (pull_dir * (BODY_R * 0.85) + across * (0.22 * side) + Vector3(0, BODY_H, 0))


## One tick of the farmer's grip. Returns the StumpRules events.
func pull(held: bool, lever: bool, delta: float) -> Dictionary:
	var ev := StumpRules.step(heave, roots, held, lever, delta)
	var t: float = heave["tension"]
	if ev["rocked"]:
		_angle_vel += 1.2
		Sfx.play_on(self, "clack", 0.7 + 0.15 * int(heave["momentum"]))
		if is_inside_tree():
			FX.float_text(self, global_position + Vector3(0, 1.2, 0), "ROCK x%d" % int(heave["momentum"]), Color(1.0, 0.9, 0.4))
		_cued = false
	if held:
		_cued = false
		_creak -= delta
		if _creak <= 0.0 and t > 0.3:
			_creak = 0.5 - 0.25 * t
			Sfx.play_on(self, "creak", 0.55 + 0.7 * t)
			if is_inside_tree() and t > StumpRules.BITE:
				FX.burst(self, global_position + _dirs[maxi(StumpRules.weakest(roots), 0)] * 0.6 + Vector3(0, 0.1, 0), Color(0.34, 0.22, 0.13), 3, 0.06, 1.6, -9.0, "box", 70.0)
	elif not _cued and StumpRules.in_rock_window(heave["since"]):
		_cued = true
		Sfx.play_on(self, "tick", 1.3)
	if ev["snapped"] >= 0:
		_snap(ev["snapped"])
	if ev["out"]:
		_pop()
	return ev


## Run 129: the goat's tip for pulling a stump clean out.
func _goat_tip(tip: int, goat) -> void:
	var g := get_node_or_null("/root/Game") as GameState
	if g != null:
		g.earn(tip)
		g.say("Stump pulled by goat! She earned a $%d tip and is not being humble." % tip)
		g.shake.emit(0.08)
	if is_inside_tree() and goat != null and is_instance_valid(goat):
		Sfx.play_on(goat, "blip", 1.3)
		if goat.has_method("_hearts_burst"):
			goat._hearts_burst(3)
		if goat.has_method("pride"):
			goat.pride()


func _snap(i: int) -> void:
	_angle_vel += 2.5
	Sfx.play_on(self, "crack", 0.75 + 0.1 * (StumpRules.ROOTS - StumpRules.living(roots)))
	if not is_inside_tree():
		return
	var at := global_position + _dirs[i] * (BODY_R + 0.3) + Vector3(0, 0.18, 0)
	FX.burst(self, at, Color(0.93, 0.8, 0.55), 12, 0.07, 3.5, -10.0, "box", 75.0)
	FX.burst(self, at, Color(0.34, 0.22, 0.13), 14, 0.09, 2.8, -10.0, "box", 60.0)
	if StumpRules.living(roots) > 0:   # the last one says POP instead
		FX.float_text(self, global_position + Vector3(0, 1.45, 0), "SNAP!", Color(1.0, 0.65, 0.3))
	var g := get_node_or_null("/root/Game") as GameState
	if g != null:
		g.shake.emit(0.25)
	FX.hit_stop(get_tree(), 0.35)


## The last root goes: the stump leaps out, tumbles and breaks into logs.
func _pop(fling: float = 0.8) -> void:
	out = true
	heave = StumpRules.fresh()
	_show()
	if not is_inside_tree():
		return
	Sfx.play_on(self, "thud", 0.8)
	Sfx.play_on(self, "boing", 0.7)
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	var body := RigidBody3D.new()
	body.mass = 8.0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = BODY_R
	sh.height = BODY_H
	cs.shape = sh
	cs.position.y = BODY_H * 0.5
	body.add_child(cs)
	body.add_child(make_body(index))
	# The root ball comes up with it: torn stubs and a clump of earth.
	for i in StumpRules.ROOTS:
		var mi := MeshInstance3D.new()
		var d := _dirs[i]
		mi.mesh = tube([d * 0.2 + Vector3(0, 0.08, 0), d * 0.5 + Vector3(0, -0.04, 0), d * 0.68 + Vector3(0, -0.22, 0)], 0.11, 0.02)
		var m := ShaderMaterial.new()
		m.shader = ROOT_SHADER
		m.set_shader_parameter("stress", 0.8)
		mi.material_override = m
		body.add_child(mi)
	var clod := Art.sphere(0.3, Color(0.24, 0.15, 0.08), 5, 8)
	clod.scale = Vector3(1.1, 0.55, 1.1)
	body.add_child(clod)
	host.add_child(body)
	body.global_position = global_position + Vector3(0, 0.1, 0)
	# Over the farmer's shoulder, so the hole and the flying stump are both in view.
	var aside := pull_dir.cross(Vector3.UP).normalized()
	body.linear_velocity = Vector3(0, 6.2, 0) + aside * 2.0 + pull_dir * fling
	body.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5))
	FX.burst(self, global_position + Vector3(0, 0.2, 0), Color(0.26, 0.16, 0.09), 40, 0.14, 5.5, -12.0, "box", 65.0)
	FX.burst(self, global_position + Vector3(0, 0.3, 0), Color(0.72, 0.6, 0.42, 0.8), 14, 0.24, 2.0, -0.5, "sphere", 90.0)
	FX.shock_ring(self, global_position, Color(0.6, 0.48, 0.32), 2.6, 0.5)
	_crater_scar(host, TowRules.crater_radius(fling, _goat_yanks))
	FX.float_text(self, global_position + Vector3(0, 1.7, 0), "POP!", Color(1.0, 0.85, 0.3))
	var g := get_node_or_null("/root/Game") as GameState
	if g != null:
		g.shake.emit(0.55)
	FX.hit_stop(get_tree(), 0.6)
	get_tree().create_timer(2.6).timeout.connect(_break_up.bind(body))
	if patch != null:
		patch.stump_out(self)


## run 135: a torn-earth scar where the root ball ripped out; it swells open, then settles and fades.
func _crater_scar(host: Node, r: float) -> void:
	var disc := Art.cylinder(r, r, 0.02, Color(0.17, 0.1, 0.05, 1.0), 14)
	host.add_child(disc)
	disc.global_position = global_position + Vector3(0, 0.02, 0)
	disc.scale = Vector3(0.2, 1.0, 0.2)
	var tw := disc.create_tween()
	tw.tween_property(disc, "scale", Vector3(1.0, 1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(TowRules.CRATER_LIFE)
	disc.set_meta("kick_cd", 0.0)
	# run 137: a ragged rim of thrown clods, and a pink worm that wriggles out and burrows away.
	for c in TowRules.crater_clods(r, 9, int(global_position.x * 31.0 + global_position.z * 17.0)):
		var clod := Art.box(Vector3(c.z * 1.6, c.z, c.z * 1.3), Color(0.22, 0.13, 0.07))
		disc.add_child(clod)
		clod.position = Vector3(c.x, c.z * 0.4, c.y)
		clod.rotation = Vector3(randf() * 0.6, randf() * TAU, randf() * 0.6)
	var worm := Art.cylinder(0.025, 0.025, 0.28, Color(0.86, 0.5, 0.52), 6)
	disc.add_child(worm)
	worm.position = Vector3(0.0, 0.05, 0.0)
	worm.rotation.z = 1.2
	var wt := worm.create_tween()
	wt.tween_property(worm, "position", Vector3(r * 0.9, 0.05, r * 0.4), 2.5).set_delay(0.8)
	wt.parallel().tween_property(worm, "rotation:y", 0.9, 2.5).set_delay(0.8)
	wt.tween_property(worm, "position:y", -0.3, 0.4)
	wt.tween_callback(worm.queue_free)
	var kick := Timer.new()
	kick.wait_time = 0.1
	kick.timeout.connect(_crater_kick.bind(disc, r))
	disc.add_child(kick)
	kick.start()
	tw.tween_property(disc, "scale", Vector3(0.7, 1.0, 0.7), 4.0)
	tw.tween_callback(disc.queue_free)


## run 136: the farmer (or goat) running through the scar scuffs soil up out of it.
func _crater_kick(disc: Node3D, r: float) -> void:
	if not is_instance_valid(disc) or not disc.is_inside_tree():
		return
	var cd := maxf(0.0, float(disc.get_meta("kick_cd", 0.0)) - 0.1)
	disc.set_meta("kick_cd", cd)
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		return
	var d := Vector2(p.global_position.x - disc.global_position.x, p.global_position.z - disc.global_position.z).length()
	var spd := 0.0
	if "velocity" in p:
		spd = Vector2(p.velocity.x, p.velocity.z).length()
	var n := TowRules.crater_kick(d, r * disc.scale.x, spd, cd)
	if n > 0:
		disc.set_meta("kick_cd", 0.25)
		FX.burst(disc, p.global_position + Vector3(0, 0.1, 0), Color(0.26, 0.16, 0.09), n, 0.1, 2.5, -9.0, "box", 70.0)
		Sfx.play_on(disc, "thud", 0.9)


func _break_up(body: RigidBody3D) -> void:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return
	var at := body.global_position
	var host := body.get_parent()
	var g := get_node_or_null("/root/Game") as GameState
	for i in WOOD:
		var w := WoodLog.new()
		w.game = g
		host.add_child(w)
		w.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.3 + 0.25 * i, randf_range(-0.3, 0.3))
		w.pop(Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)))
	Sfx.play_on(self, "crunch", 1.0)
	FX.burst(host, at + Vector3(0, 0.3, 0), Color(0.8, 0.62, 0.4), 18, 0.08, 3.5, -10.0, "box", 140.0)
	body.queue_free()


## The patch is cleared: rake the crater over so the new plots lie on clean ground.
func heal(after: float) -> void:
	var c := get_node_or_null("Crater") as Node3D
	if c == null:
		return
	if after <= 0.0:
		c.visible = false
		return
	var tw := c.create_tween()
	tw.tween_interval(after)
	tw.tween_property(c, "scale", Vector3(0.01, 1.0, 0.01), 1.2)
	tw.tween_callback(c.hide)


## Restore from a save.
func set_state(r: Array, is_out: bool) -> void:
	if r.size() == StumpRules.ROOTS:
		roots = []
		for v in r:
			roots.append(clampf(float(v), 0.0, StumpRules.ROOT_HP))
	out = is_out or StumpRules.living(roots) == 0
	if out:
		roots = [0.0, 0.0, 0.0, 0.0]
	_show()


func _show() -> void:
	if _body == null:
		return
	_pivot.visible = not out
	for mi in _root_meshes:
		mi.visible = not out
	_solid.process_mode = Node.PROCESS_MODE_DISABLED if out else Node.PROCESS_MODE_INHERIT
	if out and get_node_or_null("Crater") == null:
		var crater := MeshInstance3D.new()
		crater.name = "Crater"
		var q := QuadMesh.new()
		q.size = Vector2(2.1, 2.1)
		q.orientation = PlaneMesh.FACE_Y
		crater.mesh = q
		var m := ShaderMaterial.new()
		m.shader = EARTH_SHADER
		crater.material_override = m
		crater.position.y = 0.09 + 0.002 * index
		add_child(crater)
	elif not out:
		_angle = 0.0
		_apply_tip()
		_rebuild_roots()


func _process(delta: float) -> void:
	if out or _pivot == null:
		return
	if tow_car != null and is_instance_valid(tow_car) and _tow_line != null:
		var top := global_position + pull_dir * BODY_R + Vector3(0, BODY_H * 0.6, 0)
		_tow_line.draw(tow_car.hitch_pos(), top, _tow_rope, 0.06, float(heave["tension"]) > 0.3, delta)
	if tow_rider != null and is_instance_valid(tow_rider) and _tow_line != null:
		var top2 := global_position + pull_dir * BODY_R + Vector3(0, BODY_H * 0.6, 0)
		_tow_line.draw(_goat_anchor(), top2, _tow_rope, 0.06, float(heave["tension"]) > 0.3, delta)
	var t: float = heave["tension"]
	var held: bool = heave["held"]
	# Underdamped spring: lets go, swings past, rocks back toward the farmer. That is the cue.
	var target := t * TIP
	var dt := minf(delta, 1.0 / 30.0)
	_angle_vel += ((target - _angle) * (160.0 if held else 110.0) - _angle_vel * (14.0 if held else 2.6)) * dt
	_angle = clampf(_angle + _angle_vel * dt, -0.22, TIP + 0.1)
	if absf(_angle) < 0.001 and absf(_angle_vel) < 0.01 and t <= 0.0:
		return
	_apply_tip()
	var strain := clampf(float(heave["strain"]) / StumpRules.SLIP, 0.0, 1.0)
	_pivot.position.x += sin(Time.get_ticks_msec() * 0.06) * 0.018 * strain
	_rebuild_roots()
