class_name RiverRaft
extends Node3D
## Gran's River Raft, on the Long River west of the farm. Lash it together at her landing, then
## paddle ([W]/[S], [A]/[D] to steer, Shift to dig deep) against a real current, fish floating
## salvage out of the river as you pass, and hoist a patchwork sail (workbench) to catch the day's
## wind. The raft only moves with you aboard: step ashore and she ties herself up where she is.
## The farmer's side lives in Player.board_raft / _ride_raft. Rules are in RaftRules.

const COST := {"wood": 6, "plank": 4, "hay": 4}
const SAIL_ID := "raft_sail"
const DAILY := 20                  ## pieces of salvage the river brings each day
const AFLOAT := 7                  ## at most this many bobbing about at once
const SCOOP := 1.9
const DECK := 0.3                  ## deck height above the water
const WAKE_LIFE := 2.6
const WOOD := Color(0.62, 0.43, 0.24)
const ROPE := Color(0.82, 0.7, 0.45)

var game: GameState
var built := false
var boat := RaftRules.new_boat(RaftRules.MOOR, RaftRules.MOOR_HEADING)
var rider: Node3D = null
var helm := Vector2.ZERO
var hard := false
var sail_up := false
var spawned := 0                   ## salvage brought down today
var salvage: Array = []            ## {node, pos, kind, item, n, spin, t, from}
var voyage := 0.0
var best := 0.0
var rng := RandomNumberGenerator.new()
var fishing: RiverFishing

var _last_bump := 0.0
var _hull: Node3D
var _deck: Node3D
var _paddle: Node3D
var _mast: Node3D
var _sail: MeshInstance3D
var _sail_mat: ShaderMaterial
var _wreck: Node3D
var _lamp: OmniLight3D
var _wake: MeshInstance3D
var _wake_pts: Array = []          ## {pos, side, age, k}
var _wake_in := 0.0
var _roll := Vector2.ZERO          ## angle, speed
var _pitch := Vector2.ZERO
var _t := 0.0
var _spawn_in := 0.5
var _rock_in := 0.0


class Spot extends Interactable:
	var raft: RiverRaft
	var landing := false

	func get_prompt(g: GameState) -> String:
		return raft.prompt(g, landing)

	func interact(g: GameState) -> void:
		raft.use(g, landing)


static func in_yard(x: float, z: float, margin: float = 0.0) -> bool:
	return x > RaftRules.MOOR.x - 3.0 - margin and x < RaftRules.SPOT.x + 3.0 + margin \
		and absf(z - RaftRules.SPOT.y) < 4.0 + margin


static func cost_text() -> String:
	var parts: PackedStringArray = []
	for id in COST:
		parts.append("%d %s" % [COST[id], GameState.ITEMS[id]["name"]])
	return ", ".join(parts)


static func missing_parts(g: GameState) -> String:
	var miss: PackedStringArray = []
	for id in COST:
		var short := int(COST[id]) - g.count_with_stash(id)
		if short > 0:
			miss.append("%d %s" % [short, GameState.ITEMS[id]["name"]])
	return ", ".join(miss)


func _ready() -> void:
	name = "RiverRaft"
	add_to_group("saveable")
	add_to_group("daily")
	rng.seed = 515
	_build_landing()
	_build_raft()
	fishing = RiverFishing.new()
	fishing.raft = self
	add_child(fishing)
	_refresh()
	_place(0.0)


func has_sail() -> bool:
	return game != null and game.count(SAIL_ID) > 0


func at_mooring() -> bool:
	return (boat["pos"] as Vector2).distance_to(RaftRules.MOOR) < 4.0


func speed() -> float:
	return ((boat["vel"] as Vector2) + RaftRules.current_at(boat["pos"])).length()


func prompt(g: GameState, landing: bool) -> String:
	if not built:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Lash together Gran's Raft (%s)" % cost_text()
		return "Gran's Raft needs %s  (still short: %s)" % [cost_text(), miss]
	if rider != null:
		return ""
	if landing and not at_mooring():
		return "[E] Haul the raft back up to the landing"
	return "[E] Step aboard the raft"


func use(g: GameState, landing: bool) -> void:
	if not built:
		build(g)
		return
	if rider != null:
		return
	if landing and not at_mooring():
		moor()
		g.say("Hand over hand, you haul her home.")
		Sfx.play_on(self, "creak", 0.9)
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	if pl != null and pl.has_method("board_raft") and pl.call("board_raft", self):
		g.say("[W]/[S] paddle, [A]/[D] steer, [Shift] dig deep, hold [Click] to fish, [E] step ashore." + (" [Space] sail." if has_sail() else ""))


func build(g: GameState) -> bool:
	if built or missing_parts(g) != "":
		g.say("Needs %s." % cost_text())
		return false
	for id in COST:
		var wanted := int(COST[id])
		var from_pockets := mini(wanted, g.count(id))
		if from_pockets > 0:
			g.remove_item(id, from_pockets)
		if wanted > from_pockets:
			g.stash[id] = int(g.stash.get(id, 0)) - (wanted - from_pockets)
			if int(g.stash[id]) <= 0:
				g.stash.erase(id)
	built = true
	_refresh()
	_place(0.0)
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		_splash(boat["pos"], 2.0)
		# The logs drop in one after another and the whole thing slaps the river.
		_roll.y = 1.6
		var i := 0
		for c in _deck.get_children():
			if c.has_meta("log"):
				var rest: Vector3 = c.position
				c.position = rest + Vector3(0, 2.2 + 0.25 * i, 0)
				var tw := create_tween()
				tw.tween_property(c, "position", rest, 0.35 + 0.07 * i).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				i += 1
	g.say("She floats! Mostly. Gran calls her the HMS Probably.")
	return true


func moor() -> void:
	boat = RaftRules.new_boat(RaftRules.MOOR, RaftRules.MOOR_HEADING)
	sail_up = false
	_wake_pts.clear()
	_refresh()
	_place(0.0)


## The farmer steps on or off (called by Player).
func set_rider(r: Node3D) -> void:
	if r == null and rider != null:
		if voyage > best and voyage > 20.0:
			best = voyage
			if game != null:
				game.say("New longest voyage: %d m. Put it on the fridge." % int(best))
		sail_up = false
		boat["vel"] = Vector2.ZERO
		boat["yaw_rate"] = 0.0
		boat["stroke"] = -1.0
		_last_bump = 0.0
		fishing.reset()
	elif r != null:
		voyage = 0.0
		_roll.y = 0.9      # she dips as you step on
	rider = r
	helm = Vector2.ZERO
	hard = false
	_refresh()


func toggle_sail() -> bool:
	if not has_sail():
		if game != null:
			game.say("No sail yet. Gran's old quilt would do (see the workbench).")
		return false
	sail_up = not sail_up
	_refresh()
	if is_inside_tree():
		Sfx.play_on(self, "flap", 0.7 if sail_up else 1.0)
	return true


## Where the farmer's feet go.
func seat() -> Vector3:
	return _deck.global_transform * Vector3(0, DECK, -0.3)


## The nearest dry spot within a hop of the deck, or Vector3.INF mid-river.
func shore_spot() -> Vector3:
	var p: Vector2 = boat["pos"]
	for reach in [2.2, 3.0, 3.8, 4.6]:
		var found := Vector3.INF
		var low := -INF
		for k in 16:
			var q := p + Vector2.from_angle(TAU * k / 16.0) * float(reach)
			var h := Terrain.height_at(q.x, q.y)
			if h > Terrain.WATER_LEVEL + 0.05 and h > low:
				low = h
				found = Vector3(q.x, h + 0.15, q.y)
		if found != Vector3.INF:
			return found
	return Vector3.INF


func status_text() -> String:
	var wind := Wind.dir_for(game.day) if game != null else Vector2(1, 0)
	var s := "%.1f m/s  |  voyage %d m  |  salvage %d" % [speed(), int(voyage), DAILY - spawned + salvage.size()]
	if has_sail():
		if not sail_up:
			s += "  |  sail furled (wind blows %s)" % Wind.compass(wind)
		else:
			var f := RaftRules.sail_fill(boat["heading"], wind)
			s += "  |  SAIL %s" % ("FULL" if f > 0.75 else ("drawing" if f > 0.3 else "flapping: turn downwind"))
	return s


## Advance the raft one frame with someone aboard. Tests call this directly.
func step(delta: float) -> Dictionary:
	if not built or rider == null:
		return {}
	var wind := Wind.dir_for(game.day) if game != null else Vector2(1, 0)
	var was: Vector2 = boat["pos"]
	fishing.step(delta, helm.y < -0.2, _last_bump)
	var ev := RaftRules.step(boat, helm, hard, 1.0 if sail_up and has_sail() else 0.0, wind, delta)
	voyage += was.distance_to(boat["pos"])
	_last_bump = float(ev["bump"])
	if ev["stroke"]:
		_roll.y += -float(boat["side"]) * (0.55 if hard else 0.32)
		_pitch.y += 0.18 * float(boat["dir"])
	if float(ev["bump"]) > 0.0:
		var kick: Vector2 = ev["kick"]
		var fwd := RaftRules.forward(boat["heading"])
		_pitch.y += kick.dot(fwd) * float(ev["bump"]) * 0.8
		_roll.y += kick.dot(Vector2(fwd.y, -fwd.x)) * float(ev["bump"]) * 1.1
		if is_inside_tree():
			Sfx.play_on(self, "thud", 0.8)
			_splash((boat["pos"] as Vector2) - kick * 1.2, 1.4)
			if game != null:
				game.shake.emit(clampf(float(ev["bump"]) * 0.14, 0.1, 0.4))
	_salvage_step(delta)
	return ev


func _salvage_step(delta: float) -> void:
	var p: Vector2 = boat["pos"]
	_spawn_in -= delta
	if _spawn_in <= 0.0:
		_spawn_in = rng.randf_range(1.2, 2.6)
		if salvage.size() < AFLOAT and spawned < DAILY:
			_spawn_ahead()
	for i in range(salvage.size() - 1, -1, -1):
		var s: Dictionary = salvage[i]
		if float(s["t"]) >= 0.0:
			# Flying aboard.
			s["t"] = float(s["t"]) + delta / 0.4
			var u := minf(float(s["t"]), 1.0)
			var n: Node3D = s["node"]
			if n != null:
				var from: Vector3 = s["from"]
				var to := seat() + Vector3(0, 0.6, 0) if is_inside_tree() else Vector3(p.x, 0, p.y)
				n.position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 1.4, 0)
				n.scale = Vector3.ONE * (1.0 - u * 0.6)
			if u >= 1.0:
				_take(i)
			continue
		var at: Vector2 = s["pos"]
		var drift := RaftRules.current_at(at) * 0.55
		if RaftRules.floats(at + drift * delta):
			at += drift * delta
		s["pos"] = at
		var node: Node3D = s["node"]
		if node != null:
			node.position = Vector3(at.x, Terrain.WATER_LEVEL + 0.06 + RaftRules.wave_height(at, _t), at.y)
			node.rotation = Vector3(sin(_t * 1.7 + float(s["spin"])) * 0.12, float(s["spin"]) + _t * 0.3, cos(_t * 1.3 + float(s["spin"])) * 0.12)
		if at.distance_to(p) < SCOOP:
			s["t"] = 0.0
			s["from"] = node.position if node != null else Vector3.ZERO
			if is_inside_tree():
				_splash(at, 0.7)
				if str(s["kind"]) == "crate":
					Sfx.play_on(self, "crunch", 1.2)
					FX.burst(self, s["from"] + Vector3(0, 0.3, 0), WOOD.lightened(0.2), 18, 0.12, 4.0, -9.0, "box", 80.0)
				elif str(s["kind"]) == "duck":
					Sfx.play_on(self, "squeak", 1.2)
		elif at.distance_to(p) > 55.0:
			if node != null:
				node.queue_free()
			salvage.remove_at(i)
			spawned = maxi(0, spawned - 1)     # it was never fished out, so it can come round again


func _spawn_ahead() -> bool:
	var p: Vector2 = boat["pos"]
	for attempt in 8:
		var z := p.y + rng.randf_range(10.0, 30.0) * (-1.0 if rng.randf() < 0.65 else 1.0)
		var at := Vector2(RaftRules.centre_x(z) + rng.randf_range(-6.0, 6.0), z)
		if RaftRules.floats(at):
			add_salvage(at, rng.randf())
			return true
	return false


func add_salvage(at: Vector2, roll: float) -> void:
	var s := RaftRules.flotsam(roll)
	s["pos"] = at
	s["spin"] = rng.randf() * TAU
	s["t"] = -1.0
	s["from"] = Vector3.ZERO
	s["node"] = null
	if is_inside_tree():
		var node := _salvage_model(s["kind"])
		add_child(node)
		node.position = Vector3(at.x, Terrain.WATER_LEVEL + 0.06, at.y)
		s["node"] = node
	salvage.append(s)
	spawned += 1


func _take(i: int) -> void:
	var s: Dictionary = salvage[i]
	salvage.remove_at(i)
	if s["node"] != null:
		(s["node"] as Node3D).queue_free()
	if game == null:
		return
	var item: String = s["item"]
	var n: int = s["n"]
	if item == "":
		game.earn(n)
		game.say("A message in a bottle! It says 'IOU nothing' and holds $%d." % n)
		Sfx.play_on(self, "coin", 1.0)
		return
	game.add_item(item, n)
	var words := {"crate": "The crate bursts: ", "boot": "Something rattles in the boot: ", "duck": "A duck. Wooden. Unbothered: "}
	game.say("%s+%d %s" % [words.get(s["kind"], "Scooped up: "), n, GameState.ITEMS[item]["name"]])
	Sfx.play_on(self, "blip", 1.3)
	if rider != null and is_inside_tree():
		FX.pickup_flash(self, seat() + Vector3(0, 1.0, 0), FX.rarity_tier(int(GameState.ITEMS[item]["sell"])))


func _splash(at: Vector2, size: float) -> void:
	if not is_inside_tree():
		return
	var pond := get_tree().get_first_node_in_group("pond") as PondLife
	if pond != null:
		pond.add_ripple(at, minf(1.0, 0.5 + 0.3 * size))
	FX.burst(self, Vector3(at.x, Terrain.WATER_LEVEL + 0.1, at.y), Color(0.85, 0.96, 1.0), int(6 + 8 * size), 0.05 + 0.03 * size, 1.6 + 1.2 * size, -9.0, "sphere", 45.0)


func on_new_day(_g: GameState) -> void:
	spawned = salvage.size()
	fishing.angler.bites = 0


func to_dict() -> Dictionary:
	var p: Vector2 = boat["pos"]
	return {"built": built, "x": p.x, "z": p.y, "h": boat["heading"], "spawned": spawned - salvage.size(), "best": best,
		"bites": fishing.angler.bites, "whiskers_day": fishing.legend_day}


func from_dict(d: Dictionary) -> void:
	if rider != null and rider.has_method("leave_raft"):
		rider.call("leave_raft", false)
	built = bool(d.get("built", false))
	var p := Vector2(float(d.get("x", RaftRules.MOOR.x)), float(d.get("z", RaftRules.MOOR.y)))
	if not RaftRules.floats(p):
		p = RaftRules.MOOR
	boat = RaftRules.new_boat(p, float(d.get("h", RaftRules.MOOR_HEADING)))
	for s in salvage:
		if s["node"] != null:
			(s["node"] as Node3D).queue_free()
	salvage.clear()
	spawned = clampi(int(d.get("spawned", 0)), 0, DAILY)
	best = maxf(0.0, float(d.get("best", 0.0)))
	fishing.reset()
	fishing.angler.shadows.clear()
	fishing.angler.bites = clampi(int(d.get("bites", 0)), 0, RiverAngler.DAILY)
	fishing.legend_day = maxi(0, int(d.get("whiskers_day", 0)))
	_refresh()
	_place(0.0)


func _process(delta: float) -> void:
	if not built:
		return
	if _mast.visible != has_sail():
		_mast.visible = has_sail()   # crafted since last frame
	_t += delta
	_place(delta)
	_animate(delta)
	if rider == null:
		return
	_rock_in -= delta
	if _rock_in <= 0.0:
		_rock_in = 0.9
		var pond := get_tree().get_first_node_in_group("pond") as PondLife
		if pond != null:
			for i in RaftRules.ROCKS.size():
				if RaftRules.rock_at(i).distance_to(boat["pos"]) < 28.0:
					pond.add_ripple(RaftRules.rock_at(i), 0.8)


## Sit the hull on the water: bob on the swell and wobble like something made of logs.
func _place(delta: float) -> void:
	if _hull == null:
		return
	var p: Vector2 = boat["pos"]
	var h: float = boat["heading"]
	var fwd := RaftRules.forward(h)
	var side := Vector2(fwd.y, -fwd.x)
	var bow := RaftRules.wave_height(p + fwd * 1.3, _t)
	var stern := RaftRules.wave_height(p - fwd * 1.3, _t)
	var port := RaftRules.wave_height(p + side, _t)
	var stbd := RaftRules.wave_height(p - side, _t)
	_hull.position = Vector3(p.x, Terrain.WATER_LEVEL + (bow + stern + port + stbd) * 0.25, p.y)
	_hull.rotation.y = h
	if delta > 0.0:
		_roll = RaftRules.wobble(_roll.x, _roll.y, float(boat["yaw_rate"]) * speed() * 0.03, delta)
		_pitch = RaftRules.wobble(_pitch.x, _pitch.y, 0.0, delta)
	_deck.rotation = Vector3(clampf(-(bow - stern) * 0.5 + _pitch.x * 0.25, -0.2, 0.2), 0.0, clampf((port - stbd) * 0.6 + _roll.x * 0.3, -0.24, 0.24))


func _animate(delta: float) -> void:
	# The paddle: dips at the front, drags past, then swings back through the air.
	var t: float = boat["stroke"]
	var s: float = boat["side"]
	var grip := Vector3(s * 0.22, DECK + 1.15, -0.2)
	var blade := Vector3(s * 1.0, DECK + 0.35, 0.35)
	if t >= 0.0 and rider != null:
		var u := t / RaftRules.stroke_len(boat["hard"])
		var back: float = 1.0 if float(boat["dir"]) >= 0.0 else -1.0
		if u < 0.65:
			var k := u / 0.65
			blade = Vector3(s * 1.2, -0.12, lerpf(0.95, -1.15, k) * back)
		else:
			var k := (u - 0.65) / 0.35
			blade = Vector3(s * 1.25, 0.1 + sin(k * PI) * 0.45, lerpf(-1.15, 0.95, k) * back)
		if u < 0.65 and Engine.get_process_frames() % 5 == 0:
			var w := _deck.global_transform * blade
			FX.burst(self, Vector3(w.x, Terrain.WATER_LEVEL + 0.08, w.z), Color(0.85, 0.96, 1.0), 5, 0.06, 1.6, -9.0, "sphere", 50.0)
		if u - delta / RaftRules.stroke_len(boat["hard"]) <= 0.0:
			var w := _deck.global_transform * blade
			_splash(Vector2(w.x, w.z), 0.6 if boat["hard"] else 0.25)
			Sfx.play_on(self, "splosh", 1.25 if boat["hard"] else 1.5)
	_paddle.visible = rider != null
	var d := blade - grip
	if d.length() > 0.1:
		_paddle.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT), grip)
	# Sail.
	var wind := Wind.dir_for(game.day) if game != null else Vector2(1, 0)
	var fill := RaftRules.sail_fill(boat["heading"], wind) if sail_up else 0.0
	var cur: float = _sail_mat.get_shader_parameter("fill")
	_sail_mat.set_shader_parameter("fill", lerpf(cur, fill, minf(1.0, 3.0 * delta)))
	var open := move_toward(_sail.scale.y, 1.0 if sail_up else 0.1, delta * 2.2)
	_sail.scale.y = open
	_sail.position.y = 3.05 - 0.75 * open
	# Wake.
	var moving := (boat["vel"] as Vector2).length() if rider != null else 0.0
	_wake_in -= delta
	if _wake_in <= 0.0 and moving > 0.5:
		_wake_in = 0.12
		var fwd := RaftRules.forward(boat["heading"])
		_wake_pts.append({"pos": (boat["pos"] as Vector2) - fwd * 1.2, "side": Vector2(fwd.y, -fwd.x), "age": 0.0, "k": clampf(moving / 3.0, 0.2, 1.0)})
	for i in range(_wake_pts.size() - 1, -1, -1):
		var w: Dictionary = _wake_pts[i]
		w["age"] = float(w["age"]) + delta
		w["pos"] = (w["pos"] as Vector2) + RaftRules.current_at(w["pos"]) * delta
		if float(w["age"]) >= WAKE_LIFE:
			_wake_pts.remove_at(i)
	_draw_wake()
	var night := game != null and (game.time_of_day > 0.76 or game.time_of_day < 0.24)
	_lamp.visible = night
	(_wake.material_override as ShaderMaterial).set_shader_parameter("daylight", 0.35 if night else 1.0)


func _draw_wake() -> void:
	var m := _wake.mesh as ImmediateMesh
	m.clear_surfaces()
	if _wake_pts.size() < 2:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for w in _wake_pts:
		var age: float = float(w["age"]) / WAKE_LIFE
		var half := 0.75 + float(w["age"]) * 0.75
		var p: Vector2 = w["pos"]
		for e in [0.0, 1.0]:
			var q: Vector2 = p + (w["side"] as Vector2) * half * (e * 2.0 - 1.0)
			m.surface_set_color(Color(1, 1, 1, float(w["k"])))
			m.surface_set_uv(Vector2(e, age))
			m.surface_add_vertex(Vector3(q.x, Terrain.WATER_LEVEL + 0.09 + RaftRules.wave_height(q, _t), q.y))
	m.surface_end()


func _refresh() -> void:
	if _hull == null:
		return
	_hull.visible = built
	_wreck.visible = not built
	_mast.visible = has_sail()


func _put(parent: Node, n: Node3D, at: Vector3, rot: Vector3 = Vector3.ZERO) -> Node3D:
	n.position = at
	n.rotation = rot
	parent.add_child(n)
	return n


func _build_landing() -> void:
	var x0 := RaftRules.SPOT.x
	var z0 := RaftRules.SPOT.y
	# A short plank slip stepping down the bank, with mooring posts and a sign.
	for i in 8:
		var x := x0 + 0.8 - i * 0.55
		var y := maxf(Terrain.height_at(x, z0), Terrain.WATER_LEVEL + 0.05) + 0.05
		var plank := _put(self, Art.box(Vector3(0.48, 0.07, 1.7), WOOD if i % 2 == 0 else WOOD.darkened(0.12)), Vector3(x, y, z0))
		plank.rotation.y = 0.04 * ((i % 3) - 1)
	for zo in [-1.05, 1.05]:
		_put(self, Art.cylinder(0.11, 0.13, 1.4, WOOD.darkened(0.35)), Vector3(x0 - 3.1, Terrain.WATER_LEVEL + 0.35, z0 + zo))
		_put(self, Art.cylinder(0.14, 0.14, 0.09, ROPE), Vector3(x0 - 3.1, Terrain.WATER_LEVEL + 0.85, z0 + zo))
	var sx := x0 + 1.2
	var sy := Terrain.height_at(sx, z0 + 2.0)
	_put(self, Art.box(Vector3(0.12, 1.3, 0.12), WOOD.darkened(0.2)), Vector3(sx, sy + 0.6, z0 + 2.0))
	var sign_text := Art.label("GRAN'S LANDING\n(river goes north, mostly)", 40, Color(0.9, 0.96, 1.0))
	_put(self, sign_text, Vector3(sx, sy + 1.6, z0 + 2.0))
	# Before she is built: a stack of logs waiting by the slip.
	_wreck = Node3D.new()
	add_child(_wreck)
	for i in 5:
		var lx := x0 + 0.1 + (0.2 if i >= 3 else 0.0)
		var lz := z0 - 2.4 + (i % 3) * 0.42 + (0.21 if i >= 3 else 0.0)
		_put(_wreck, Art.cylinder(0.19, 0.19, 2.2, WOOD.darkened(0.15)), Vector3(lx, Terrain.height_at(lx, lz) + 0.19 + (0.33 if i >= 3 else 0.0), lz), Vector3(0, 0, PI * 0.5))
	for i in RaftRules.ROCKS.size():
		var at := RaftRules.rock_at(i)
		var r: float = RaftRules.ROCKS[i][2]
		var rock := MeshInstance3D.new()
		rock.mesh = RockMesh.lump_mesh(Vector3(r, r * 0.75, r), Vector3.ZERO, 300 + i, 1, RockMesh.UV_SKIN)
		rock.material_override = MineRock.rock_material("", true, false)
		_put(self, rock, Vector3(at.x, Terrain.WATER_LEVEL, at.y))
	var spot := Spot.new()
	spot.raft = self
	spot.landing = true
	spot.interact_radius = 2.4
	spot.position = Vector3(x0 - 1.0, 0, z0)
	add_child(spot)


func _build_raft() -> void:
	_hull = Node3D.new()
	add_child(_hull)
	_deck = Node3D.new()
	_hull.add_child(_deck)
	for i in 5:
		var x := -0.78 + i * 0.39
		var len := 2.7 - absf(i - 2) * 0.14
		var log := Node3D.new()
		log.set_meta("log", true)
		_put(_deck, log, Vector3(x, 0.07, 0))
		_put(log, Art.cylinder(0.2, 0.2, len, WOOD if i % 2 == 0 else WOOD.darkened(0.14), 9), Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
		for end in [-1.0, 1.0]:
			_put(log, Art.cylinder(0.14, 0.14, 0.03, Color(0.86, 0.68, 0.44), 9), Vector3(0, 0, end * (len * 0.5 + 0.005)), Vector3(PI * 0.5, 0, 0))
	for z in [-0.9, 0.9]:
		_put(_deck, Art.box(Vector3(2.0, 0.08, 0.18), WOOD.darkened(0.3)), Vector3(0, 0.27, z))
		for x in [-0.78, 0.0, 0.78]:
			_put(_deck, Art.box(Vector3(0.1, 0.11, 0.24), ROPE), Vector3(x, 0.27, z))
	# Crate, coil of rope, flag and lantern.
	_put(_deck, Art.box(Vector3(0.42, 0.34, 0.42), WOOD.lightened(0.2)), Vector3(-0.62, 0.45, -0.95), Vector3(0, 0.3, 0))
	_put(_deck, Art.cylinder(0.2, 0.22, 0.1, ROPE, 10), Vector3(0.6, 0.34, 0.45))
	_put(_deck, Art.cylinder(0.03, 0.03, 1.1, WOOD.darkened(0.3), 6), Vector3(0.75, 0.8, -1.1))
	_put(_deck, Art.box(Vector3(0.02, 0.24, 0.4), Color(0.85, 0.3, 0.25)), Vector3(0.75, 1.22, -0.88))
	var glass := Art.sphere(0.11, Color(1.0, 0.82, 0.4), 4, 6)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.82, 0.4)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.7, 0.3)
	glass.material_override = gm
	_put(_deck, glass, Vector3(-0.78, 0.46, 1.15))
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.75, 0.4)
	_lamp.light_energy = 1.4
	_lamp.omni_range = 6.0
	_put(_deck, _lamp, Vector3(-0.78, 0.8, 1.15))
	# Mast and Gran's quilt.
	_mast = Node3D.new()
	_deck.add_child(_mast)
	_put(_mast, Art.cylinder(0.055, 0.075, 3.0, WOOD.darkened(0.2), 7), Vector3(0, 1.7, 0.75))
	_put(_mast, Art.box(Vector3(2.0, 0.08, 0.08), WOOD.darkened(0.3)), Vector3(0, 3.08, 0.8))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.85, 1.5)
	quad.subdivide_width = 10
	quad.subdivide_depth = 10
	_sail = MeshInstance3D.new()
	_sail.mesh = quad
	_sail_mat = ShaderMaterial.new()
	_sail_mat.shader = load("res://scripts/shaders/quilt_sail.gdshader")
	_sail_mat.set_shader_parameter("fill", 0.0)
	_sail.material_override = _sail_mat
	_sail.scale.y = 0.1
	_put(_mast, _sail, Vector3(0, 2.97, 0.86))
	# The paddle: local -Z runs from the grip to the blade.
	_paddle = Node3D.new()
	_deck.add_child(_paddle)
	_put(_paddle, Art.cylinder(0.03, 0.03, 1.5, WOOD.lightened(0.15), 6), Vector3(0, 0, -0.7), Vector3(PI * 0.5, 0, 0))
	_put(_paddle, Art.box(Vector3(0.05, 0.26, 0.46), WOOD.lightened(0.3)), Vector3(0, 0, -1.55))
	_wake = MeshInstance3D.new()
	_wake.mesh = ImmediateMesh.new()
	var wm := ShaderMaterial.new()
	wm.shader = load("res://scripts/shaders/wake.gdshader")
	wm.render_priority = 1      # over the see-through water, not under it
	_wake.material_override = wm
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wake)
	var spot := Spot.new()
	spot.raft = self
	spot.interact_radius = 2.6
	_hull.add_child(spot)


func _salvage_model(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"driftwood":
			_put(n, Art.cylinder(0.17, 0.15, 1.2, WOOD.darkened(0.2), 7), Vector3(0, 0.05, 0), Vector3(0, 0, PI * 0.5))
			_put(n, Art.cylinder(0.05, 0.07, 0.4, WOOD.darkened(0.25), 5), Vector3(0.2, 0.22, 0), Vector3(0, 0, -0.6))
		"crate":
			_put(n, Art.box(Vector3(0.6, 0.5, 0.6), WOOD.lightened(0.15)), Vector3(0, 0.12, 0))
			for y in [-0.06, 0.3]:
				_put(n, Art.box(Vector3(0.64, 0.07, 0.64), WOOD.darkened(0.2)), Vector3(0, y, 0))
		"apples":
			for i in 3:
				_put(n, Art.sphere(0.13, Color(0.88, 0.18, 0.15), 5, 8), Vector3(-0.15 + i * 0.16, 0.05, 0.08 * (i % 2)))
		"hay":
			_put(n, Art.box(Vector3(0.75, 0.32, 0.5), Color(0.92, 0.78, 0.35)), Vector3(0, 0.1, 0))
			_put(n, Art.box(Vector3(0.08, 0.34, 0.52), ROPE.darkened(0.3)), Vector3(0, 0.1, 0))
		"bottle":
			_put(n, Art.cylinder(0.12, 0.12, 0.4, Color(0.3, 0.7, 0.45), 8), Vector3(0, 0.08, 0), Vector3(0, 0, 1.1))
			_put(n, Art.cylinder(0.045, 0.06, 0.18, Color(0.5, 0.35, 0.2), 6), Vector3(-0.27, 0.22, 0), Vector3(0, 0, 1.1))
		"duck":
			var yellow := Color(0.82, 0.6, 0.3)
			_put(n, Art.sphere(0.24, yellow, 5, 8), Vector3(0, 0.08, 0))
			_put(n, Art.sphere(0.15, yellow.lightened(0.1), 5, 8), Vector3(0, 0.34, 0.16))
			_put(n, Art.box(Vector3(0.12, 0.05, 0.14), Color(0.95, 0.55, 0.15)), Vector3(0, 0.32, 0.33))
		_:
			_put(n, Art.box(Vector3(0.24, 0.4, 0.24), Color(0.35, 0.24, 0.18)), Vector3(0, 0.16, -0.05))
			_put(n, Art.box(Vector3(0.24, 0.18, 0.42), Color(0.35, 0.24, 0.18)), Vector3(0, 0.03, 0.05))
	# A glint so you can spot it from the landing.
	var glint := FX.emitter(n, Color(1.0, 0.97, 0.7), 3, 0.9, 0.06, Vector3(0.3, 0.05, 0.3), Vector3(0, 0.5, 0), true, "sphere")
	glint.position.y = 0.45
	return n
