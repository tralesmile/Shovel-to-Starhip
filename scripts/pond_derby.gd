class_name PondDerby
extends Interactable
## Run 102: Gran's Pond Derby. A weighing station beside the jetty: a brass spring scale
## that every catch really lands in, a chalkboard of the standings, and on derby days
## three neighbours fishing round the pond against you. Best three fish win.

const SPOT := Vector3(-16.4, 0.0, 4.6)
const DIAL := preload("res://scripts/shaders/derby_dial.gdshader")
const BUNTING := preload("res://scripts/shaders/bunting.gdshader")
const RIVAL_SPOTS := [Vector2(-25.4, -7.6), Vector2(-27.6, 9.6), Vector2(-35.4, 2.6)]
const PAN_REST := 1.02
const DIAL_FULL := 100.0        ## cm at the end of the sweep
const FLY := 0.7
const SHOW := 3.2               ## seconds a fish sits on the scale

var game: GameState
var running := false
var elapsed := 0.0
var mine: Array = []            ## every real fish length landed this derby
var sched: Array = []
var wins := 0
var best_total := 0
var entered_day := 0

var _seen: Array[int] = [0, 0, 0]
var _rivals: Array[Node3D] = []
var _board: Label3D
var _pan: Node3D
var _coil: Array[MeshInstance3D] = []
var _dial: ShaderMaterial
var _readout: Label3D
var _rosette: Node3D
var _fish: Node3D
var _fish_t := 0.0
var _fish_from := Vector3.ZERO
var _fish_cm := 0
var _queue: Array = []
var _sink := 0.0
var _sink_v := 0.0
var _needle := 0.0
var _needle_v := 0.0
var _flash := 0.0
var _warned := 0
var _shown_day := -1


func _init() -> void:
	name = "PondDerby"
	interact_radius = 2.0


func _ready() -> void:
	add_to_group("pond_derby")
	add_to_group("daily")
	add_to_group("saveable")
	if game == null:
		game = get_node_or_null("/root/Game") as GameState
	_build()
	_refresh_board()


# ------------------------------------------------------------ rules in motion

func get_prompt(g: GameState) -> String:
	if running:
		return "[E] Ask the judge where you stand"
	if g == null:
		return ""
	if not DerbyRules.is_derby_day(g.day):
		return "Gran's Pond Derby: next on Day %d" % DerbyRules.next_derby(g.day)
	if entered_day == g.day:
		return "Today's derby is done. Next: Day %d" % DerbyRules.next_derby(g.day + 1)
	if not DerbyRules.open_now(g.time_of_day):
		return "The derby runs 6 AM to 8 PM"
	return "[E] Enter the POND DERBY (your 3 longest fish win)"


func interact(g: GameState) -> void:
	game = g
	if running:
		var rows := DerbyRules.standings(mine, sched, elapsed)
		g.say("Judge says: you are %s with %d cm. %d seconds left." % [ordinal(DerbyRules.place(rows)), DerbyRules.score(mine), int(ceil(maxf(0.0, DerbyRules.LENGTH - elapsed)))])
	elif DerbyRules.is_derby_day(g.day) and entered_day != g.day and DerbyRules.open_now(g.time_of_day):
		start(g)
	elif not DerbyRules.is_derby_day(g.day):
		g.say("No derby today. The scale still weighs whatever you land, out of habit.")


func start(g: GameState) -> void:
	game = g
	running = true
	elapsed = 0.0
	mine = []
	sched = DerbyRules.schedule(g.day)
	_seen = [0, 0, 0]
	_warned = 0
	for r in _rivals:
		r.visible = true
	_refresh_board()
	Sfx.play_on(self, "chime", 0.8)
	g.shake.emit(0.15)
	g.say("THE DERBY IS ON! Cast at the jetty. Three longest fish. Big shadows, big scores.")


## Called by the fishing spot for every catch.
func weigh(species: String, cm: int, from: Vector3) -> void:
	_queue.append([species, cm, from])


func _score_catch(species: String, cm: int) -> void:
	if species in Fishing.JUNK:
		if running and game != null:
			game.say("The judge refuses to weigh a %s." % game.item_name(species).to_lower())
		return
	_flash = 1.0 if cm >= 40 else 0.4
	if not running:
		return
	var v := DerbyRules.verdict(mine, cm)
	mine.append(cm)
	_refresh_board()
	var rows := DerbyRules.standings(mine, sched, elapsed)
	var at := "%s place, %d cm total." % [ordinal(DerbyRules.place(rows)), DerbyRules.score(mine)]
	match v:
		"in":
			game.say("In the basket: %d cm! %s" % [cm, at])
		"bumps":
			game.say("%d cm bumps your smallest! %s" % [cm, at])
			Sfx.play_on(self, "happy", 1.4)
		_:
			game.say("%d cm. Lovely. Too small to count. %s" % [cm, at])


func finish() -> void:
	if not running:
		return
	running = false
	var rows := DerbyRules.standings(mine, sched, DerbyRules.LENGTH)
	var place := DerbyRules.place(rows)
	var total := DerbyRules.score(mine)
	entered_day = game.day
	best_total = maxi(best_total, total)
	var prize: int = DerbyRules.PRIZES[mini(place, DerbyRules.PRIZES.size()) - 1] if total > 0 else 0
	if prize > 0:
		game.earn(prize)
	if place == 1 and total > 0:
		wins += 1
		Sfx.play_on(self, "happy", 0.9)
		game.shake.emit(0.3)
		if is_inside_tree():
			FX.burst(self, global_position + Vector3(0, 2.4, 0), Color(1.0, 0.82, 0.25), 40, 0.09, 4.5, -7.0, "box", 70.0)
		game.say("WINNER! %d cm and $%d. Gran pins a rosette on the scale." % [total, prize])
	elif total <= 0:
		game.say("Time! You weighed in precisely nothing. %s wins." % rows[0][0])
	else:
		game.say("Time! %s wins. You came %s with %d cm and get $%d." % [rows[0][0], ordinal(place), total, prize])
	for r in _rivals:
		r.visible = false
	_refresh_board()


static func ordinal(n: int) -> String:
	return ["1st", "2nd", "3rd", "4th", "5th"][clampi(n, 1, 5) - 1]


func hud_line() -> String:
	if not running:
		return ""
	var left := maxf(0.0, DerbyRules.LENGTH - elapsed)
	var rows := DerbyRules.standings(mine, sched, elapsed)
	if left <= 0.0:
		return "DERBY  OVERTIME: land that fish!"
	return "DERBY  %d:%02d  |  you: %s, %d cm  |  leader: %s %d" % [int(left) / 60, int(left) % 60, ordinal(DerbyRules.place(rows)), DerbyRules.score(mine), rows[0][0], int(rows[0][1])]


## Moves the derby clock on. A fish already on the hook gets to finish.
func tick(delta: float, hooked: bool) -> void:
	if not running:
		return
	elapsed += delta
	for i in sched.size():
		var got := DerbyRules.caught_by(sched[i], elapsed)
		if got.size() > _seen[i]:
			_seen[i] = got.size()
			_rival_catch(i, int(got[-1]))
	var left := DerbyRules.LENGTH - elapsed
	if (left <= 60.0 and _warned == 0) or (left <= 15.0 and _warned == 1):
		_warned += 1
		if game != null:
			game.say("Judge: ONE MINUTE!" if _warned == 1 else "Judge: FIFTEEN SECONDS!")
		Sfx.play_on(self, "chime", 1.3)
	# The last fish must be on the scale (and counted) before the judge calls it.
	if left <= 0.0 and not hooked and _queue.is_empty() and (_fish == null or _fish_t >= FLY):
		finish()


func _rival_catch(i: int, cm: int) -> void:
	_refresh_board()
	if game != null and cm >= 40:
		game.say("%s lands a %d cm whopper!" % [DerbyRules.RIVALS[i]["name"], cm])
	if not is_inside_tree() or i >= _rivals.size():
		return
	var who := _rivals[i]
	var at := who.global_position
	var water := Vector2(at.x, at.z).move_toward(Terrain.POND_CENTER, 3.2)
	get_tree().call_group("pond", "splash", water, 0.9)
	var fish := FishModel.build("carp" if cm >= 28 else "minnow")
	fish.scale = Vector3.ONE * BraggingBoard.mount_scale(cm)
	add_child(fish)
	fish.global_position = Vector3(water.x, Terrain.WATER_LEVEL, water.y)
	var tag := Art.label("%d cm!" % cm, 90, Color(1.0, 0.92, 0.4))
	add_child(tag)
	tag.global_position = at + Vector3(0, 2.6, 0)
	var t := create_tween()
	t.tween_property(fish, "global_position", at + Vector3(0, 2.0, 0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(who, "position:y", who.position.y + 0.45, 0.16)
	t.tween_property(who, "position:y", who.position.y, 0.2)
	t.tween_interval(0.9)
	t.tween_callback(fish.queue_free)
	t.tween_callback(tag.queue_free)


func on_new_day(_g: GameState) -> void:
	if running:
		running = false
		for r in _rivals:
			r.visible = false
	_refresh_board.call_deferred()


func to_dict() -> Dictionary:
	return {"wins": wins, "best": best_total, "day": entered_day}


func from_dict(d: Dictionary) -> void:
	wins = int(d.get("wins", 0))
	best_total = int(d.get("best", 0))
	entered_day = int(d.get("day", 0))
	running = false
	_refresh_board()


# ------------------------------------------------------------ what you see

func _process(delta: float) -> void:
	var spot := get_tree().get_first_node_in_group("fishing_spot") as FishingSpot
	if game != null and game.day != _shown_day:
		_shown_day = game.day
		_refresh_board()
	tick(delta, spot != null and spot.phase == FishingSpot.Phase.FIGHT)
	_step_scale(delta)


## The catch arcs onto the pan, the pan bounces and the needle overshoots and settles.
func _step_scale(delta: float) -> void:
	if _fish == null and not _queue.is_empty():
		var q: Array = _queue.pop_front()
		var species: String = q[0]
		_fish_cm = int(q[1])
		_fish = FishModel.build(species) if FishModel.has_model(species) else Art.box(Vector3(0.3, 0.2, 0.2), Color(0.4, 0.3, 0.2))
		_fish.scale = Vector3.ONE * BraggingBoard.mount_scale(_fish_cm)
		add_child(_fish)
		_fish_from = to_local(q[2])
		_fish.position = _fish_from
		_fish.set_meta("species", species)
		_fish_t = 0.0
	var load_cm := 0.0
	if _fish != null:
		var was := _fish_t
		_fish_t += delta
		var seat := Vector3(0, PAN_REST - _sink + 0.14, 0)
		if _fish_t < FLY:
			var k := _fish_t / FLY
			_fish.position = _fish_from.lerp(seat, k) + Vector3(0, sin(k * PI) * 1.3, 0)
			_fish.rotation.z = k * TAU
		else:
			load_cm = float(_fish_cm)
			if was < FLY:
				_sink_v += 0.5 + _fish_cm * 0.02
				_needle_v += 0.8
				Sfx.play_on(self, "clang", 1.5 - minf(0.7, _fish_cm * 0.009))
				if game != null and _fish_cm >= 40:
					game.shake.emit(0.16)
				_readout.text = "%d cm" % _fish_cm
				_score_catch(str(_fish.get_meta("species")), _fish_cm)
			# It does not care for being weighed.
			var flop := maxf(0.0, 1.0 - (_fish_t - FLY) / 2.0)
			_fish.position = seat + Vector3(0, absf(sin(_fish_t * 13.0)) * 0.12 * flop, 0)
			_fish.rotation.z = sin(_fish_t * 17.0) * 0.45 * flop
		if _fish_t > SHOW or (_fish_t > FLY + 0.8 and not _queue.is_empty()):
			_fish.queue_free()
			_fish = null
	else:
		_readout.text = ""
	var s := DerbyRules.spring(_sink, _sink_v, clampf(load_cm * 0.0035, 0.0, 0.3), delta)
	_sink = s[0]
	_sink_v = s[1]
	var n := DerbyRules.spring(_needle, _needle_v, load_cm / DIAL_FULL, delta)
	_needle = n[0]
	_needle_v = n[1]
	_flash = move_toward(_flash, 0.0, delta * 1.4)
	_dial.set_shader_parameter("needle", _needle)
	_dial.set_shader_parameter("flash", _flash)
	_pan.position.y = PAN_REST - _sink
	for i in _coil.size():
		var top := 1.72
		var bottom := PAN_REST - _sink + 0.42
		_coil[i].position.y = lerpf(top, bottom, i / float(_coil.size() - 1))


func _refresh_board() -> void:
	if _board == null:
		return
	if _rosette != null:
		_rosette.visible = wins > 0
	if running:
		_board.text = "POND DERBY\n" + DerbyRules.board_text(DerbyRules.standings(mine, sched, elapsed))
	elif game != null and DerbyRules.is_derby_day(game.day) and entered_day != game.day:
		_board.text = "DERBY DAY!\nsign on here\nbest 3 fish\nbest ever: %d cm" % best_total
	else:
		var d := game.day if game != null else 1
		if entered_day == d:
			d += 1
		_board.text = "POND DERBY\nnext: Day %d\nwins: %d\nbest: %d cm" % [DerbyRules.next_derby(d), wins, best_total]


func _build() -> void:
	var wood := Color(0.5, 0.32, 0.18)
	var brass := Color(0.86, 0.66, 0.24)
	# The scale: a gallows frame, a coil spring, a brass pan on chains and a dial.
	for x in [-0.62, 0.62]:
		var post := Art.box(Vector3(0.12, 2.0, 0.12), wood.darkened(0.2))
		post.position = Vector3(x, 1.0, -0.1)
		add_child(post)
	var beam := Art.box(Vector3(1.55, 0.14, 0.16), wood)
	beam.position = Vector3(0, 2.02, -0.1)
	add_child(beam)
	var arm := Art.box(Vector3(0.07, 0.07, 0.2), brass.darkened(0.3))
	arm.position = Vector3(0, 1.95, -0.02)
	add_child(arm)
	var hang := Art.cylinder(0.02, 0.02, 0.24, brass.darkened(0.3), 6)
	hang.position = Vector3(0, 1.84, 0)
	add_child(hang)
	for i in 8:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.045
		tm.outer_radius = 0.075
		tm.rings = 12
		tm.ring_segments = 5
		ring.mesh = tm
		ring.material_override = Art.mat(Color(0.66, 0.68, 0.72))
		add_child(ring)
		_coil.append(ring)
	_pan = Node3D.new()
	_pan.position.y = PAN_REST
	add_child(_pan)
	_pan.add_child(Art.cylinder(0.42, 0.3, 0.08, brass, 16))
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var from := Vector3(cos(a) * 0.38, 0.03, sin(a) * 0.38)
		var chain := Art.cylinder(0.008, 0.008, from.distance_to(Vector3(0, 0.42, 0)), brass.darkened(0.35), 4)
		chain.position = (from + Vector3(0, 0.42, 0)) * 0.5
		var up := (Vector3(0, 0.42, 0) - from).normalized()
		chain.basis = Basis(Quaternion(Vector3.UP, up))
		_pan.add_child(chain)
	var dial := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	dial.mesh = q
	_dial = ShaderMaterial.new()
	_dial.shader = DIAL
	dial.material_override = _dial
	dial.position = Vector3(0, 2.46, 0.0)
	add_child(dial)
	var back := Art.cylinder(0.37, 0.37, 0.08, brass.darkened(0.25), 24)
	back.rotation.x = PI * 0.5
	back.position = Vector3(0, 2.46, -0.06)
	add_child(back)
	_readout = Art.label("", 56, Color(1.0, 0.95, 0.75))
	_readout.position = Vector3(0, 3.05, 0)
	add_child(_readout)
	# Chalkboard.
	var slate := Art.box(Vector3(1.25, 1.05, 0.08), Color(0.13, 0.2, 0.17))
	slate.position = Vector3(1.55, 1.3, -0.1)
	add_child(slate)
	for dy in [-0.56, 0.56]:
		var rail := Art.box(Vector3(1.35, 0.08, 0.12), wood)
		rail.position = Vector3(1.55, 1.3 + dy, -0.1)
		add_child(rail)
	for x in [1.05, 2.05]:
		var leg := Art.box(Vector3(0.08, 0.85, 0.08), wood.darkened(0.2))
		leg.position = Vector3(x, 0.4, -0.14)
		add_child(leg)
	_board = Label3D.new()
	_board.font_size = 40
	_board.pixel_size = 0.0033
	_board.outline_size = 4
	_board.modulate = Color(0.97, 0.97, 0.9)
	_board.position = Vector3(1.55, 1.3, -0.05)
	add_child(_board)
	_build_flags()
	_rosette = Node3D.new()
	_rosette.position = Vector3(-0.62, 1.55, 0.0)
	var disc := Art.cylinder(0.17, 0.17, 0.04, Color(0.2, 0.36, 0.85), 14)
	disc.rotation.x = PI * 0.5
	_rosette.add_child(disc)
	var heart := Art.cylinder(0.09, 0.09, 0.05, brass, 12)
	heart.rotation.x = PI * 0.5
	heart.position.z = 0.02
	_rosette.add_child(heart)
	for x in [-0.07, 0.07]:
		var tail := Art.box(Vector3(0.08, 0.3, 0.02), Color(0.2, 0.36, 0.85))
		tail.position = Vector3(x, -0.24, -0.01)
		tail.rotation.z = x * 2.5
		_rosette.add_child(tail)
	_rosette.visible = false
	add_child(_rosette)
	_build_rivals()


## Two tall poles and a sagging string of flags over the scale (same shader as the race).
func _build_flags() -> void:
	var a := Vector3(-1.5, 3.55, -0.3)
	var b := Vector3(2.6, 3.55, -0.3)
	for p in [a, b]:
		var pole := Art.box(Vector3(0.09, 3.6, 0.09), Art.WOOD.darkened(0.15))
		pole.position = Vector3(p.x, 1.8, p.z)
		add_child(pole)
	var colours := [Color(0.93, 0.26, 0.2), Color(1.0, 0.8, 0.2), Color(0.2, 0.62, 0.9), Color(0.96, 0.94, 0.86), Color(0.35, 0.74, 0.35)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 11:
		var u0 := (f + 0.08) / 11.0
		var u1 := (f + 0.92) / 11.0
		var p0 := a.lerp(b, u0) + Vector3(0, -sin(u0 * PI) * 0.3, 0)
		var p1 := a.lerp(b, u1) + Vector3(0, -sin(u1 * PI) * 0.3, 0)
		var tip := (p0 + p1) * 0.5 + Vector3(0, -0.36, 0)
		for v in [[p0, 0.0], [p1, 0.0], [tip, 1.0]]:
			st.set_color(colours[f % colours.size()])
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(0.0, v[1]))
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = BUNTING
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_rivals() -> void:
	for i in DerbyRules.RIVALS.size():
		var r := Node3D.new()
		r.top_level = true
		add_child(r)
		var at: Vector2 = RIVAL_SPOTS[i]
		var to := Terrain.POND_CENTER - at
		r.position = Vector3(at.x, Terrain.height_at(at.x, at.y), at.y)
		r.rotation.y = atan2(to.x, to.y)
		var m := Models.put(r, Models.CHAR + str(DerbyRules.RIVALS[i]["model"]), Vector3.ZERO, 0.72)
		var anim := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim != null and anim.has_animation("Idle"):
			anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			anim.play("Idle")
		var rod := Art.cylinder(0.012, 0.025, 1.7, Color(0.55, 0.4, 0.2), 5)
		rod.position = Vector3(0.25, 1.25, 0.75)
		rod.rotation.x = 0.95
		r.add_child(rod)
		var tag := Art.label(str(DerbyRules.RIVALS[i]["name"]), 56, Color(0.85, 0.95, 1.0))
		tag.position.y = 2.25
		r.add_child(tag)
		r.visible = false
		_rivals.append(r)
