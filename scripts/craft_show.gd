class_name CraftShow
extends Node3D
## Making something is a thing that happens, not a number that changes: the ingredients hop out of
## your pockets onto the bench, the hammer comes down three times, and the result springs off the
## top as a real pick-up (or rises in a ring of light and flies to you).
## The items are already in your pockets before the show starts, so nothing is ever lost mid-way.

const FLY := 0.34          ## ingredients in the air
const STRIKE := 0.24       ## one hammer blow
const STRIKES := 3
const MAX_POPS := 10
## Gran's Good Strikes: a one-off thing (a tool, an upgrade, a car part) is hammered out slowly so
## you can time [E] to each blow. Grades: 2 perfect, 1 good, 0 miss. Three good strikes earn
## Gran's Mark (one cheap ingredient saved and hopping back to you, and a gold sheen on the piece).
const FINE_STRIKE := 0.78  ## one slow, readable blow
const GOOD := 0.12         ## seconds either side of the landing that count as good
const PERFECT := 0.05
const STRIKE_SHADER := preload("res://scripts/shaders/strike_ring.gdshader")
const FORGE_SHADER := preload("res://scripts/shaders/fresh_forge.gdshader")

var game: GameState
var bench: WorkbenchModel
var recipe := 0
var times := 1
var t := 0.0
var struck := 0
var done := false
var _motes: Array = []     ## [node, from, to]
var _from := Vector3.ZERO
var fine := false          ## slow, timed blows (one-off trophies made one at a time)
var grades: Array = [-1, -1, -1]   ## per blow: -1 not pressed, 0 miss, 1 good, 2 perfect
var stars := 0
var marked := false
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _pips: Array = []
var _flash := 0.0


## Pure (tested): seconds from pressing Make until the product appears.
static func duration(slow: bool = false) -> float:
	return FLY + period(slow) * STRIKES


## Pure (tested): seconds per blow.
static func period(slow: bool) -> float:
	return FINE_STRIKE if slow else STRIKE


## Pure (tested): a timed show only for a single one-off piece (pop-out goods keep the quick show).
static func is_fine(out: Dictionary, n: int) -> bool:
	if n != 1 or out.is_empty():
		return false
	for id in out:
		if CraftModel.pops_out(str(id)):
			return false
	return true


## Pure (tested): hammer angle (radians; 0 rests flat) at `s` seconds after the first blow starts.
## The slow blow lifts, hangs a moment at the top with a tremble, then slams, so the landing reads.
static func hammer_angle(s: float, slow: bool = false) -> float:
	var per := period(slow)
	if s < 0.0 or s >= per * STRIKES:
		return 0.0
	var u := fmod(s, per) / per
	if slow:
		if u < 0.5:
			return -1.6 * sin(u / 0.5 * PI * 0.5)
		if u < 0.78:
			return -1.6 + 0.04 * sin(u * 90.0)
		return -1.6 * (1.0 - pow((u - 0.78) / 0.22, 2.0))
	if u < 0.7:
		return -1.45 * sin(u / 0.7 * PI * 0.5)     # lift
	return -1.45 * (1.0 - pow((u - 0.7) / 0.3, 2.0))   # slam


## Pure (tested): how many blows have landed by `s` seconds after the first blow starts.
static func blows_by(s: float, slow: bool = false) -> int:
	return clampi(int(floor((s + 0.001) / period(slow))), 0, STRIKES)


## Pure (tested): which blow a press at `s` belongs to (the nearest landing) and its grade.
static func strike_grade(s: float, slow: bool = true) -> Vector2i:
	var per := period(slow)
	var k := clampi(int(round(s / per)) - 1, 0, STRIKES - 1)
	var off := absf(s - float(k + 1) * per)
	var g := 2 if off <= PERFECT else (1 if off <= GOOD else 0)
	return Vector2i(k, g)


## Pure (tested): 0..1 how far the gold ring has closed toward the landing of the current blow.
static func ring_close(s: float, slow: bool = true) -> float:
	var per := period(slow)
	if s < 0.0:
		return 0.0
	return clampf(fmod(s, per) / per, 0.0, 1.0)


## Pure (tested): good strikes counted from the grades.
static func count_stars(g: Array) -> int:
	var n := 0
	for v in g:
		if int(v) >= 1:
			n += 1
	return n


## Pure (tested): Gran's Mark saves one of the cheapest ingredient (by sell value, then name).
static func thrifty_refund(ins: Dictionary) -> String:
	var best := ""
	var best_v := 1 << 30
	for id in ins:
		var v := int(GameState.ITEMS.get(id, {}).get("sell", 0))
		if v < best_v or (v == best_v and str(id) < best):
			best = str(id)
			best_v = v
	return best


func start(g: GameState, wb: WorkbenchModel, idx: int, n: int, from: Vector3) -> void:
	game = g
	bench = wb
	recipe = idx
	times = n
	_from = from
	fine = is_fine(GameState.RECIPES[idx]["out"], n)


func _ready() -> void:
	var top := Vector3(0, WorkbenchModel.TOP_Y + 0.12, 0.06)
	var start_at := to_local(_from + Vector3(0, 0.9, 0))
	var k := 0
	for id in GameState.RECIPES[recipe]["in"]:
		for i in mini(int(GameState.RECIPES[recipe]["in"][id]) * times, 4):
			var col: Color = Art.WOOD if id in ["wood", "plank"] else WoodLog.drop_color(id)
			var mote := Art.box(Vector3(0.22, 0.09, 0.1) if id in ["wood", "plank"] else Vector3.ONE * 0.13, col)
			add_child(mote)
			mote.position = start_at
			_motes.append([mote, start_at, top + Vector3(randf_range(-0.35, 0.3), 0.0, randf_range(-0.2, 0.2)), 0.03 * k])
			k += 1
	Sfx.play_on(self, "swish", 1.4)
	if fine:
		_build_ring()
		if game != null:
			game.say("Gran's Good Strikes: tap [E] just as the hammer lands!")


## The chalk target and closing gold ring where the hammer head lands, plus three star pips.
func _build_ring() -> void:
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = STRIKE_SHADER
	_ring = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.orientation = PlaneMesh.FACE_Y
	_ring.mesh = q
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position = Vector3(0.13, WorkbenchModel.TOP_Y + 0.012, 0.12)
	add_child(_ring)
	for k in STRIKES:
		var pip := Art.sphere(0.05, Color(0.35, 0.32, 0.3))
		pip.position = Vector3(-0.16 + 0.16 * k, WorkbenchModel.TOP_Y + 0.42, 0.05)
		pip.scale = Vector3(1.0, 1.0, 0.45)
		add_child(pip)
		_pips.append(pip)


## [E] during a slow show grades the blow nearest in time (first press per blow only, so mashing
## locks in misses). Returns the grade, or -1 if the press was ignored.
func press() -> int:
	if not fine or done:
		return -1
	var s := t - FLY
	if s < -0.2:
		return -1
	var r := strike_grade(maxf(s, 0.0), true)
	if int(grades[r.x]) >= 0:
		return -1
	grades[r.x] = r.y
	_grade_fx(r.x, r.y)
	return r.y


func _input(event: InputEvent) -> void:
	if not fine or done or not is_inside_tree():
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl != null and pl.global_position.distance_to(global_position) > 5.0:
			return
		press()
		get_viewport().set_input_as_handled()


func _grade_fx(k: int, g: int) -> void:
	var cols := [Color(0.6, 0.55, 0.55), Color(1.0, 0.82, 0.3), Color(1.0, 0.97, 0.75)]
	_flash = 1.0
	if _ring_mat != null:
		_ring_mat.set_shader_parameter("flash_col", cols[g] if g > 0 else Color(0.5, 0.3, 0.3))
	if k < _pips.size() and g > 0:
		var pip := _pips[k] as MeshInstance3D
		pip.material_override = Art.mat(cols[g], true)
		var tw := pip.create_tween()
		tw.tween_property(pip, "scale", Vector3(1.9, 1.9, 0.8), 0.06)
		tw.tween_property(pip, "scale", Vector3(1.0, 1.0, 0.45), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not is_inside_tree():
		return
	var at := global_position + global_basis * Vector3(0.13, WorkbenchModel.TOP_Y + 0.6, 0.12)
	FX.float_text(self, at, ["MISS", "GOOD!", "PERFECT!"][g], cols[g])
	Sfx.play_on(self, "blip" if g == 0 else "chime", [0.6, 1.2, 1.5][g] + 0.08 * k)


func _process(delta: float) -> void:
	step(delta)


## Advance the show (called every frame; tests call it directly).
func step(delta: float) -> void:
	t += delta
	for m in _motes:
		var u := clampf((t - float(m[3])) / FLY, 0.0, 1.0)
		var node := m[0] as Node3D
		node.position = (m[1] as Vector3).lerp(m[2], u) + Vector3(0, sin(u * PI) * 0.7, 0)
		node.rotation = Vector3(u * 7.0, u * 5.0, 0)
	if done:
		return
	var s := t - FLY
	if bench != null and is_instance_valid(bench):
		bench.hammer.rotation.z = hammer_angle(s, fine)
	if _ring_mat != null:
		_flash = maxf(0.0, _flash - delta * 3.0)
		_ring_mat.set_shader_parameter("close", ring_close(s, true) if s >= 0.0 else 0.0)
		_ring_mat.set_shader_parameter("flash", _flash)
	while struck < blows_by(s, fine):
		struck += 1
		_blow()
	if t >= duration(fine):
		done = true
		_deliver()


func _blow() -> void:
	var top := global_position + global_basis * Vector3(0.1, WorkbenchModel.TOP_Y + 0.15, 0.1) if is_inside_tree() else Vector3.ZERO
	if bench != null and is_instance_valid(bench):
		bench.jolt()
	Sfx.play_on(self, "clang" if struck < STRIKES else "thud", 0.85 + 0.12 * struck)
	var g := int(grades[struck - 1]) if fine else 0
	if g < 0 and fine:
		grades[struck - 1] = 0   # let it land unpressed: a plain blow
	if g == 2:
		# A perfect blow rings true: a fat fan of white-gold sparks, a freeze-frame and a kick.
		FX.burst(self, top, Color(1.0, 0.95, 0.7), 26, 0.045, 6.0, -9.0, "sphere", 80.0)
		FX.hit_stop(get_tree() if is_inside_tree() else null, 0.7)
		if is_inside_tree():
			FX.shock_ring(self, top - Vector3(0, 0.1, 0), Color(1.0, 0.85, 0.4), 0.9, 0.35)
	FX.burst(self, top, Color(1.0, 0.78, 0.3), 10 + 4 * struck, 0.05, 4.2, -9.0, "sphere", 65.0)
	FX.burst(self, top, Color(0.95, 0.82, 0.55), 6, 0.07, 2.6, -8.0, "box", 80.0)
	if game != null:
		game.shake.emit(0.07 * struck + (0.12 if g == 2 else 0.0))
	# Each blow squashes what is left of the ingredients, the last one swallows them.
	for m in _motes:
		(m[0] as Node3D).scale = Vector3.ONE * (1.0 - float(struck) / STRIKES) + Vector3(0.001, 0.001, 0.001)


func _deliver() -> void:
	var out: Dictionary = GameState.RECIPES[recipe]["out"]
	var top := Vector3(0, WorkbenchModel.TOP_Y + 0.25, 0.05)
	var popped := false
	for id in out:
		var total := int(out[id]) * times
		if game != null and CraftModel.pops_out(id) and is_inside_tree():
			var n := mini(mini(total, MAX_POPS), game.count(id))
			if n > 0 and game.remove_item(id, n):
				popped = true
				for i in n:
					var p := WoodLog.new()
					p.game = game
					p.item_id = id
					p.tidy_after = 8.0   # never let a crafted thing lie there and rot
					if id != "plank":
						p.chunk_color = WoodLog.drop_color(id)
					get_parent().add_child(p)
					p.global_position = global_position + global_basis * (top + Vector3(randf_range(-0.4, 0.4), 0.12 * i, randf_range(-0.1, 0.2)))
					var toward := _from - global_position
					toward.y = 0.0
					p.pop(toward.normalized() * 0.9)
	if fine:
		_settle_stars(str(out.keys()[0]), top)
	Sfx.play_on(self, "boing" if popped else "fanfare", 1.1)
	FX.burst(self, global_position + top, Color(1.0, 0.92, 0.55), 22, 0.07, 3.4, -3.0, "sphere", 180.0)
	if not popped and is_inside_tree():
		_trophy(str(out.keys()[0]), top)
		return
	_end(0.5)


## Count the good strikes, remember the best make, and pay out Gran's Mark.
func _settle_stars(id: String, top: Vector3) -> void:
	if _ring != null:
		_ring.visible = false
	stars = count_stars(grades)
	if game == null:
		return
	game.craft_stars[id] = maxi(int(game.craft_stars.get(id, 0)), stars)
	marked = stars >= STRIKES
	if not marked:
		game.say(["Clunk. It works. Gran would have hit it straighter.", "One good strike. Serviceable.", "Two good strikes! Nicely made."][stars])
		return
	var back := thrifty_refund(GameState.RECIPES[recipe]["in"])
	game.say("Three true strikes: Gran's Mark! You saved a %s." % GameState.ITEMS.get(back, {}).get("name", back))
	if back == "":
		return
	if not is_inside_tree():
		game.add_item(back, 1)
		return
	var p := WoodLog.new()
	p.game = game
	p.item_id = back
	p.tidy_after = 8.0
	if back != "plank":
		p.chunk_color = WoodLog.drop_color(back)
	get_parent().add_child(p)
	p.global_position = global_position + global_basis * (top + Vector3(-0.3, 0.1, 0.0))
	var toward := _from - global_position
	toward.y = 0.0
	p.pop(toward.normalized() * 1.2)


## A one-off treasure rises off the bench, turns, then leaps into your pockets.
func _trophy(id: String, top: Vector3) -> void:
	var holder := Node3D.new()
	add_child(holder)
	holder.position = top
	var model := CraftModel.build(id)
	holder.add_child(model)
	if fine:
		_forge_glow(model)
	holder.scale = Vector3.ONE * 0.05
	var to := to_local(_from + Vector3(0, 0.9, 0))
	var tw := holder.create_tween()
	tw.tween_property(holder, "scale", Vector3.ONE * 0.9, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "position:y", top.y + 0.75, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "rotation:y", TAU * 1.5, 1.0)
	tw.tween_interval(0.6)
	tw.tween_property(holder, "position", to, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(holder, "scale", Vector3.ONE * 0.15, 0.28)
	tw.tween_callback(func():
		Sfx.play_on(self, "coin", 1.2)
		_end(0.4))


## Fresh from the hammer the piece glows and cools; with Gran's Mark a gold sheen sweeps over it.
func _forge_glow(model: Node) -> void:
	var m := ShaderMaterial.new()
	m.shader = FORGE_SHADER
	m.set_shader_parameter("mark", 1.0 if marked else 0.0)
	var meshes: Array = model.find_children("*", "GeometryInstance3D", true, false)
	if model is GeometryInstance3D:
		meshes.append(model)
	for g in meshes:
		(g as GeometryInstance3D).material_overlay = m
	var tw := model.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("heat", v), 1.0, 0.0, 1.4).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v: float): m.set_shader_parameter("sweep", v), 0.0, 1.0, 1.2)


func _end(after: float) -> void:
	for m in _motes:
		(m[0] as Node3D).visible = false
	if is_inside_tree():
		get_tree().create_timer(after).timeout.connect(queue_free)
