class_name MineRun
extends Node3D
## Gran's Deep Line: her old mine cart, put back on its rails. Mend it in the Old Mine, then ride
## down through the Deeps: lean into the bends ([A]/[D]), brake ([S]), duck the beams (crouch),
## hop the broken rail (jump) and swing the pick (click or [E]) at iron seams as you fly past.
## The load tips out at the bottom as real pick-ups. Rules are in CartRun; the farmer's side is in
## Player.board_cart / _ride_cart.

const ORIGIN := Vector3(400, 0, 330)
const CART_AT := Vector3(0.0, 0.0, -5.2)   ## where her cart stands, in Old Mine space
const COST := {"plank": 4, "copper_ingot": 2}
const SPRING_ID := "cart_spring"
const SCOOP_ID := "cart_scoop"
const PICK_ID := "iron_pickaxe"
const IRON := Color(0.74, 0.4, 0.26)
const STEEL := Color(0.42, 0.43, 0.5)
const COUNT_IN := 1.4
const RIVER_Y := -6.0
const VEIN_SHADER := preload("res://scripts/shaders/iron_vein.gdshader")
const RIVER_SHADER := preload("res://scripts/shaders/glow_river.gdshader")

var game: GameState
var run := CartRun.new()
var repaired := false
var best := 0
var rider: Node3D = null
var helm := Vector2.ZERO
var ducking := false
var wait := 0.0

var _jump := false
var _scenery: Node3D        ## everything down there to look at; hidden while you are elsewhere
var _mended: Node3D         ## lantern and sign on her cart in the Old Mine
var _cart: Node3D
var _tub: Node3D
var _wheels: Array = []
var _pile: Array = []
var _pick: Node3D
var _swing_t := 0.0
var _swing_side := 1.0
var _lamp: SpotLight3D
var _sparks: Array = []
var _veins: Array = []        ## [node, material]
var _roll := 0.0
var _shake_y := 0.0
var _clack := 0.0
var _screech := 0.0
var _pour: Array = []        ## item ids still to tumble out at the bottom
var _pour_t := 0.0


class Spot extends Interactable:
	var line: MineRun
	var lift := false

	func get_prompt(g: GameState) -> String:
		return "[E] Ride the bucket lift up to the mine" if lift else line.prompt(g)

	func interact(g: GameState) -> void:
		if lift:
			line.ride_lift()
		else:
			line.use(g)


static func inside(p: Vector3) -> bool:
	return absf(p.x - ORIGIN.x) < 70.0 and p.z > ORIGIN.z - 30.0 and p.z < ORIGIN.z + 125.0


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


## World position of a point on the rail.
static func rail_point(s: float) -> Vector3:
	return ORIGIN + (CartRun.sample(s)["pos"] as Vector3)


static func station_centre() -> Vector3:
	var end := CartRun.sample(CartRun.length())
	var h: float = end["heading"]
	return (end["pos"] as Vector3) + Vector3(sin(h), 0, cos(h)) * 2.0


func _ready() -> void:
	name = "MineRun"
	add_to_group("saveable")
	add_to_group("daily")
	position = ORIGIN
	var spot := Spot.new()
	spot.name = "CartSpot"
	spot.line = self
	spot.interact_radius = 2.2
	spot.position = MineCave.ORIGIN + CART_AT - ORIGIN
	add_child(spot)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	_build_cavern(rng)
	_build_track()
	_build_veins(rng)
	_build_hazards()
	_build_stations(rng)
	_build_cart()
	# Tuck all the looks under one node (the lift stays out: it must answer [E]).
	_scenery = Node3D.new()
	var looks := get_children().filter(func(n): return not n is Interactable)
	add_child(_scenery)
	for n in looks:
		n.reparent(_scenery, false)
	_build_mended()
	_place(0.0)


func _build_mended() -> void:
	_mended = Node3D.new()
	_mended.position = MineCave.ORIGIN + CART_AT - ORIGIN
	add_child(_mended)
	var lantern := Art.box(Vector3(0.26, 0.32, 0.2), Color(1.0, 0.82, 0.4))
	lantern.material_override = Art.mat(Color(1.0, 0.82, 0.4), true)
	lantern.position = Vector3(0, 1.25, 0.9)
	_mended.add_child(lantern)
	var sign := Art.label("THE DEEP LINE", 56, Color(1.0, 0.85, 0.4))
	sign.position = Vector3(0, 2.1, 0)
	_mended.add_child(sign)
	_mended.visible = repaired


# ---------------------------------------------------------------- use

func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Put Gran's mine cart back on the rails (%s)" % cost_text()
		return "Gran's cart needs %s  (still short: %s)" % [cost_text(), miss]
	return "[E] Ride the Deep Line  (%d iron seams left today)" % (CartRun.VEINS.size() - run.taken.size())


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	if pl == null or not pl.has_method("board_cart"):
		return
	if pl.call("board_cart", self):
		var hud := get_tree().get_first_node_in_group("hud")
		if hud != null:
			hud.wipe()
		g.say("Down she goes. Lean into the bends, duck, hop, and swing at the rusty seams.")


func repair(g: GameState) -> bool:
	if repaired or missing_parts(g) != "":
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
	repaired = true
	_mended.visible = true
	Sfx.play_on(self, "fanfare", 1.1)
	g.shake.emit(0.3)
	if is_inside_tree():
		var at := MineCave.ORIGIN + CART_AT
		FX.burst(self, at + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.4), 30, 0.07, 4.0, -6.0, "sphere", 80.0, true)
	g.say("New boards, new pins. \"The iron's DOWN there,\" Gran wrote on the side.")
	return true


## The farmer climbs in or out (called by Player).
func set_rider(r: Node3D) -> void:
	rider = r
	helm = Vector2.ZERO
	ducking = false
	_jump = false
	if r != null:
		run.spring = game != null and game.count(SPRING_ID) > 0
		run.scoop = game != null and game.count(SCOOP_ID) > 0
		run.iron_pick = game != null and game.count(PICK_ID) > 0
		run.start()
		wait = COUNT_IN
		_roll = 0.0
	_refresh_pile()
	_place(0.0)
	_lamp.visible = r != null


func jump() -> void:
	_jump = true


## Where the farmer stands in the tub.
func seat() -> Vector3:
	return _cart.global_position + _cart.global_basis.y * 0.45 if _cart.is_inside_tree() else rail_point(run.s) + Vector3(0, 0.45, 0)


func heading() -> float:
	return CartRun.sample(run.s)["heading"]


func swing() -> Dictionary:
	if wait > 0.0:
		return {}
	var hit := run.swing()
	if hit.is_empty():
		return hit
	var h := heading()
	_swing_t = 0.28
	var i: int = hit["vein"]
	if i < 0:
		_swing_side = -_swing_side
		Sfx.play_on(self, "swish", 1.2)
		return hit
	_swing_side = float(CartRun.VEINS[i][1])
	var at := ORIGIN + CartRun.vein_pos(i)
	var q: int = hit["quality"]
	_paint_vein(i)
	Sfx.play_on(self, "crack", 1.0 if q == 3 else 1.25)
	Sfx.play_on(self, "clang", 1.4 if q == 3 else 0.9)
	if game != null:
		game.shake.emit(0.35 if q == 3 else 0.18)
	if is_inside_tree():
		FX.burst(self, at, Color(1.0, 0.85, 0.4), 18 if q == 3 else 8, 0.06, 7.0, -9.0, "sphere", 80.0, true)
		FX.stone_chips(self, at, -CartRun.right_of(h) * _swing_side, 3, 4, Color(0.3, 0.27, 0.32))
		FX.hit_stop(get_tree(), 0.55 if q == 3 else 0.25)
		for k in int(hit["n"]):
			_fly_to_cart(at, hit["item"], 0.28 + k * 0.07)
		_shout(("DEAD ON!  +%d" if q == 3 else "clipped it  +%d") % int(hit["n"]), at + Vector3(0, 0.8, 0))
	return hit


# ---------------------------------------------------------------- frame

## One tick of the ride; Player calls it, and so do tests.
func step(delta: float) -> Array:
	if rider == null:
		return []
	if wait > 0.0:
		wait -= delta
		_place(delta)
		return []
	var events := run.step(helm, _jump, ducking, delta)
	_jump = false
	for e in events:
		_on_event(e)
	_place(delta)
	_effects(delta)
	return events


func _process(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	_scenery.visible = rider != null or (pl != null and inside(pl.global_position))
	_pour_t -= delta
	if not _pour.is_empty() and _pour_t <= 0.0:
		_pour_t = 0.09
		_pour_one()
	if _swing_t > 0.0:
		_swing_t = maxf(0.0, _swing_t - delta)
		var u := 1.0 - _swing_t / 0.28
		_pick.visible = true
		_pick.rotation = Vector3(0, 0, -_swing_side * lerpf(-0.9, 1.7, sin(u * PI * 0.5)))
		_pick.position = Vector3(-_swing_side * 0.35, 1.5, 0.1)
		if _swing_t <= 0.0:
			_pick.visible = false


func _on_event(e: Dictionary) -> void:
	var at := rail_point(run.s) + Vector3(0, 0.8, 0)
	var shake := 0.0
	match e["kind"]:
		"hop":
			Sfx.play_on(self, "boing", 0.8)
		"land":
			shake = 0.25
			Sfx.play_on(self, "clang", 0.6)
			_sparks_burst(14)
		"beam":
			shake = 0.8
			Sfx.play_on(self, "thud", 0.7)
			_lose(e["lost"], at)
			_shout("BONK!", at + Vector3(0, 1.4, 0))
		"beam_clear":
			Sfx.play_on(self, "swish", 0.7)
		"gap":
			shake = 0.9
			Sfx.play_on(self, "crunch", 0.8)
			_lose(e["lost"], at)
			_shout("CLANK!", at + Vector3(0, 1.4, 0))
		"gap_clear":
			_shout("WHEEE!", at + Vector3(0, 1.8, 0))
			Sfx.play_on(self, "happy", 1.2)
		"derail":
			shake = 1.0
			Sfx.play_on(self, "crunch", 0.6)
			Sfx.play_on(self, "clang", 0.5)
			_roll = 1.1 * float(e.get("side", 1.0))
			_lose(e["lost"], at)
			_shout("SHE'S OFF THE RAIL!", at + Vector3(0, 1.8, 0))
			if game != null:
				game.say("Heave, grunt, clunk. Back on. Lean INTO the bend next time.")
		"end":
			_finish()
	if shake > 0.0 and game != null:
		game.shake.emit(shake)


## Bottom of the line: the cart bucks and throws the load out onto the platform.
func _finish() -> void:
	var load := run.cargo.duplicate()
	var total := run.load_count()
	var pl := rider
	if pl != null and pl.has_method("leave_cart"):
		pl.call("leave_cart", true)
	else:
		set_rider(null)
	Sfx.play_on(self, "crunch", 1.1)
	if game != null:
		game.shake.emit(0.5)
		var line := "End of the line: %d piece%s aboard." % [total, "" if total == 1 else "s"]
		if total > best:
			line += " Best load yet!"
		game.say(line)
	best = maxi(best, total)
	if is_inside_tree():
		_tip_out(load)
		var tw := _tub.create_tween()
		tw.tween_property(_tub, "rotation:z", -1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.7)
		tw.tween_property(_tub, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## The load pours out one piece at a time (all at once, they would burst apart like popcorn).
func _tip_out(load: Dictionary) -> void:
	for id in load:
		for i in int(load[id]):
			_pour.append(id)


func _pour_one() -> void:
	var id: String = _pour.pop_front()
	var c := WoodLog.new()
	c.game = game
	c.item_id = id
	c.chunk_color = MineRock.GEM_COLOR if id == "gem" else IRON
	add_child(c)
	var side := _cart.global_basis.x
	var ahead := _cart.global_basis.z
	var along := float(_pour.size() % 3 - 1) * 0.45
	c.global_position = _cart.global_position + Vector3(0, 1.25, 0) + side * 0.8 + ahead * along
	c.linear_velocity = side * randf_range(0.8, 2.2) + ahead * along + Vector3(0, randf_range(1.0, 2.4), 0)
	Sfx.play_on(self, "clack", randf_range(0.9, 1.3))


## Back up to the Old Mine, beside her cart.
func ride_lift() -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	if pl == null:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.wipe()
	Sfx.play_on(self, "creak", 0.8)
	pl.global_position = MineCave.ORIGIN + CART_AT + Vector3(1.8, 0.2, -0.9)
	pl.velocity = Vector3.ZERO
	run.s = 0.0
	_place(0.0)


func _place(delta: float) -> void:
	if _cart == null:
		return
	var p := CartRun.sample(run.s)
	var h: float = p["heading"]
	var curve: float = p["curve"]
	# Tipping lifts the inside wheels; leaning pulls them back down.
	var want := run.tip * signf(curve) * 0.5 - run.lean * 0.13
	_roll = lerpf(_roll, want, minf(1.0, (10.0 if delta > 0.0 else 1000.0) * maxf(delta, 0.001)))
	_shake_y = sin(run.s * 5.3) * 0.015 * clampf(run.v / 8.0, 0.0, 1.0)
	var lift := sin(clampf(1.0 - run.hop / CartRun.HOP_TIME, 0.0, 1.0) * PI) * 0.9 if run.hop > 0.0 else 0.0
	var basis := Basis(Vector3.UP, h) * Basis(Vector3.RIGHT, atan(float(p["slope"]))) * Basis(Vector3.BACK, _roll)
	_cart.transform = Transform3D(basis, (p["pos"] as Vector3) + Vector3(0, lift + _shake_y, 0))
	for w in _wheels:
		w.rotation.x = fmod(run.s / 0.24, TAU)


func _effects(delta: float) -> void:
	var curve: float = CartRun.sample(run.s)["curve"]
	var pull := absf(CartRun.lateral(run.v, curve))
	var braking := helm.y < -0.1 and run.hop <= 0.0
	var grinding := run.hop <= 0.0 and (braking or run.tip > 0.1 or pull > 8.0)
	for i in _sparks.size():
		var outer := i == (0 if curve > 0.0 else 1)
		(_sparks[i] as CPUParticles3D).emitting = grinding and (braking or outer)
	_screech -= delta
	if grinding and _screech <= 0.0:
		_screech = 0.24
		Sfx.play_on(self, "skid", 1.5 + run.tip * 0.6)
	_clack -= run.v * delta
	if _clack <= 0.0 and run.hop <= 0.0:
		_clack = 3.0
		Sfx.play_on(self, "clack", 0.55 + run.v * 0.025)
		if game != null and run.v > 9.0:
			game.shake.emit(0.1)


func _sparks_burst(n: int) -> void:
	if is_inside_tree():
		FX.burst(self, rail_point(run.s) + Vector3(0, 0.15, 0), Color(1.0, 0.75, 0.3), n, 0.05, 5.0, -9.0, "sphere", 85.0, true)


## Ore that goes over the side is gone: it twinkles away into the glow-water.
func _lose(lost: Dictionary, at: Vector3) -> void:
	_refresh_pile()
	if not is_inside_tree():
		return
	for id in lost:
		for i in mini(int(lost[id]), 8):
			var n := WoodLog.nugget(id, MineRock.GEM_COLOR if id == "gem" else IRON, 0.22)
			add_child(n)
			n.global_position = at
			var to := at + Vector3(randf_range(-3, 3), -9.0, randf_range(-3, 3))
			var tw := n.create_tween()
			tw.tween_property(n, "global_position:x", to.x, 1.1)
			tw.parallel().tween_property(n, "global_position:z", to.z, 1.1)
			tw.parallel().tween_property(n, "global_position:y", to.y, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(n.queue_free)


## A chunk arcs from the seam into the tub (which is still moving, so it homes in).
func _fly_to_cart(from: Vector3, id: String, time: float) -> void:
	var n := WoodLog.nugget(id, MineRock.GEM_COLOR if id == "gem" else IRON, 0.26)
	add_child(n)
	n.global_position = from
	var arc := func(u: float) -> void:
		var to := _cart.global_position + Vector3(0, 1.1, 0)
		n.global_position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 1.4, 0)
		n.rotation = Vector3(u * 9.0, u * 7.0, 0)
	var tw := n.create_tween()
	tw.tween_method(arc, 0.0, 1.0, time)
	tw.tween_callback(func() -> void:
		_refresh_pile()
		Sfx.play_on(self, "clack", 1.5)
		n.queue_free())


func _shout(text: String, at: Vector3) -> void:
	if not is_inside_tree():
		return
	var l := Art.label(text, 80, Color(1.0, 0.85, 0.35))
	l.no_depth_test = true
	add_child(l)
	l.global_position = at
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.15)
	tw.tween_callback(l.queue_free)


## What the HUD says while you ride.
func status_text() -> String:
	if wait > 0.0:
		return "Hold on to your hat..."
	var warn := ""
	for b in CartRun.BEAMS:
		if b > run.s and b - run.s < 13.0:
			warn = "   DUCK! [{crouch}]"
	if CartRun.GAP > run.s and CartRun.GAP - run.s < 11.0:
		warn = "   HOP! [{jump}]"
	if run.tip > 0.15:
		warn = "   LEAN %s!" % ("RIGHT [{move_right}]" if CartRun.sample(run.s)["curve"] > 0.0 else "LEFT [{move_left}]")
	return "Aboard: %d   %d km/h%s" % [run.load_count(), int(run.v * 3.6), warn]


# ---------------------------------------------------------------- building

func _refresh_pile() -> void:
	var n := mini(run.load_count(), _pile.size()) if rider != null else 0
	for i in _pile.size():
		_pile[i].visible = i < n


func _paint_vein(i: int) -> void:
	var v: Array = _veins[i]
	var ripe := not run.taken.has(i)
	(v[1] as ShaderMaterial).set_shader_parameter("ripe", 1.0 if ripe else 0.0)
	v[0].scale = Vector3.ONE if ripe else Vector3(0.8, 0.7, 0.8)
	for c in v[0].get_children():
		if c.has_meta("seam"):
			c.visible = ripe


func _build_cart() -> void:
	_cart = Node3D.new()
	add_child(_cart)
	_tub = Node3D.new()
	_cart.add_child(_tub)
	var wood := Color(0.52, 0.33, 0.22)
	var floor_box := Art.box(Vector3(1.1, 0.12, 1.5), wood.darkened(0.2))
	floor_box.position.y = 0.45
	_tub.add_child(floor_box)
	for spec in [[Vector3(0.1, 0.6, 1.6), Vector3(0.6, 0.75, 0)], [Vector3(0.1, 0.6, 1.6), Vector3(-0.6, 0.75, 0)],
			[Vector3(1.2, 0.6, 0.1), Vector3(0, 0.75, 0.78)], [Vector3(1.2, 0.42, 0.1), Vector3(0, 0.66, -0.78)]]:
		var side := Art.box(spec[0], wood)
		side.position = spec[1]
		_tub.add_child(side)
		var band := Art.box((spec[0] as Vector3) * Vector3(1.04, 0.0, 1.04) + Vector3(0, 0.09, 0), STEEL)
		band.position = (spec[1] as Vector3) + Vector3(0, (spec[0] as Vector3).y * 0.5, 0)
		_tub.add_child(band)
	for sx in [-0.55, 0.55]:
		for sz in [-0.5, 0.5]:
			var hub := Node3D.new()
			hub.position = Vector3(sx, 0.26, sz)
			_cart.add_child(hub)
			var wheel := Art.cylinder(0.24, 0.24, 0.13, STEEL.darkened(0.45), 9)
			wheel.rotation.z = PI / 2.0
			hub.add_child(wheel)
			var spoke := Art.box(Vector3(0.15, 0.08, 0.36), STEEL)
			hub.add_child(spoke)
			_wheels.append(hub)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for k in 14:
		var n := WoodLog.nugget("iron_ore", IRON, 0.24)
		n.position = Vector3(rng.randf_range(-0.34, 0.34), 0.6 + (k / 5) * 0.14, rng.randf_range(0.15, 0.58))
		n.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf())
		n.visible = false
		_tub.add_child(n)
		_pile.append(n)
	var lantern := Art.box(Vector3(0.24, 0.28, 0.18), Color(1.0, 0.82, 0.4))
	lantern.material_override = Art.mat(Color(1.0, 0.82, 0.4), true)
	lantern.position = Vector3(0, 0.82, 0.92)
	_tub.add_child(lantern)
	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(0, 1.4, 0.9)
	_lamp.rotation = Vector3(-0.12, PI, 0)
	_lamp.light_color = Color(1.0, 0.86, 0.6)
	_lamp.light_energy = 9.0
	_lamp.spot_range = 28.0
	_lamp.spot_angle = 42.0
	_lamp.visible = false
	_cart.add_child(_lamp)
	_pick = Node3D.new()
	var haft := Art.box(Vector3(0.09, 1.2, 0.09), Art.WOOD)
	haft.position.y = 0.6
	_pick.add_child(haft)
	var head := Art.box(Vector3(0.75, 0.13, 0.13), STEEL.lightened(0.25))
	head.position.y = 1.2
	_pick.add_child(head)
	_pick.visible = false
	_cart.add_child(_pick)
	for sx in [0.55, -0.55]:
		var sp := FX.emitter(_cart, Color(1.0, 0.72, 0.25), 26, 0.35, 0.05, Vector3(0.03, 0.02, 0.3), Vector3(0, -7.0, 0), true, "sphere")
		sp.position = Vector3(sx, 0.08, -0.4)
		sp.initial_velocity_min = 1.5
		sp.initial_velocity_max = 3.5
		sp.local_coords = false
		sp.emitting = false
		_sparks.append(sp)


## Rails, sleepers and trestle legs, each batched into one MultiMesh.
func _build_track() -> void:
	var ties: Array = []
	var rails: Array = []
	var legs: Array = []
	var s := 0.0
	var step := 0.75
	var n := 0
	while s < CartRun.length():
		var a := CartRun.sample(s)
		var b := CartRun.sample(s + step)
		var pa: Vector3 = a["pos"]
		var pb: Vector3 = b["pos"]
		var mid := (pa + pb) * 0.5
		var dir := (pb - pa).normalized()
		var basis := Basis.looking_at(dir, Vector3.UP)
		var broken := absf(s + step * 0.5 - CartRun.GAP) < 1.2
		if not broken:
			ties.append(Transform3D(basis, mid + Vector3(0, -0.04, 0)))
			var right := basis.x
			for sx in [-0.55, 0.55]:
				rails.append(Transform3D(basis.scaled_local(Vector3(1, 1, pa.distance_to(pb) / step)), mid + right * sx + Vector3(0, 0.06, 0)))
		if n % 6 == 0 and not broken:
			var h := mid.y - RIVER_Y
			for sx in [-0.6, 0.6]:
				legs.append(Transform3D(Basis.from_scale(Vector3(1, h, 1)), mid + basis.x * sx - Vector3(0, h * 0.5 + 0.1, 0)))
		s += step
		n += 1
	_batch(Vector3(1.6, 0.1, 0.28), Art.WOOD.darkened(0.3), ties)
	_batch(Vector3(0.09, 0.1, 0.78), STEEL.lightened(0.1), rails)
	_batch(Vector3(0.2, 1.0, 0.2), Art.WOOD.darkened(0.45), legs)


func _batch(size: Vector3, color: Color, xforms: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = size
	mm.mesh = box
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Art.mat(color)
	add_child(mi)


## The Deeps are bigger than the mine: a touch more glow so you can read the line at speed.
static func apply_light(env: Environment) -> void:
	env.ambient_light_color = Color(0.5, 0.56, 0.82)
	env.ambient_light_energy = 1.15
	env.fog_light_color = Color(0.05, 0.09, 0.16)
	env.fog_density = 0.01


## Metres (flat) from a point to the nearest bit of rail.
static func rail_clearance(p: Vector3) -> float:
	var best_d := INF
	var s := 0.0
	while s <= CartRun.length():
		var q: Vector3 = CartRun.sample(s)["pos"]
		best_d = minf(best_d, Vector2(p.x - q.x, p.z - q.z).length())
		s += 3.0
	return best_d


func _build_cavern(rng: RandomNumberGenerator) -> void:
	var river := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 170)
	plane.subdivide_width = 40
	plane.subdivide_depth = 44
	river.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = RIVER_SHADER
	river.material_override = mat
	river.position = Vector3(0, RIVER_Y, 47)
	add_child(river)
	# A shell of dark rock shuts the sky out behind the boulders.
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.07, 0.055, 0.11)
	for spec in [[Vector3(122, 1, 138), Vector3(-1, 27, 47)], [Vector3(1, 40, 138), Vector3(-61, 8, 47)], [Vector3(1, 40, 138), Vector3(59, 8, 47)],
			[Vector3(122, 40, 1), Vector3(-1, 8, -21)], [Vector3(122, 40, 1), Vector3(-1, 8, 115)]]:
		var shell := Art.box(spec[0], Color.BLACK)
		shell.material_override = dark
		shell.position = spec[1]
		add_child(shell)
	# Walls: great lumpy boulders round the edge, in three courses.
	var corners := [Vector2(-57, -17), Vector2(55, -17), Vector2(55, 111), Vector2(-57, 111)]
	for c in 4:
		var a: Vector2 = corners[c]
		var b: Vector2 = corners[(c + 1) % 4]
		var count := int(a.distance_to(b) / 7.0) + 1
		for i in count:
			var q := a.lerp(b, float(i) / float(count))
			for course in 3:
				var rock := MineCave.boulder(rng.randf_range(4.5, 6.5), MineCave.ROCK_A.lerp(MineCave.ROCK_B, rng.randf()), rng)
				rock.position = Vector3(q.x + rng.randf_range(-1.5, 1.5), -4.0 + course * 8.5, q.y + rng.randf_range(-1.5, 1.5))
				add_child(rock)
	# Rock pillars and stalagmites standing in the water, clear of the line.
	var placed := 0
	while placed < 46:
		var p := Vector3(rng.randf_range(-50, 48), 0, rng.randf_range(-10, 104))
		if rail_clearance(p) < 6.0 or p.distance_to(station_centre() * Vector3(1, 0, 1)) < 13.0:
			continue
		var h := rng.randf_range(6.0, 22.0)
		var col := Art.cylinder(0.15, rng.randf_range(1.0, 2.6), h, MineCave.ROCK_A.lerp(MineCave.ROCK_B, rng.randf()), 6)
		col.position = Vector3(p.x, RIVER_Y + h * 0.5 - 0.5, p.z)
		add_child(col)
		if placed % 4 == 0:
			var cl := MineCave.crystal_cluster(MineCave.CRYSTAL_COLORS[(placed / 4) % 3], 4, rng.randf_range(1.6, 2.6), rng)
			cl.position = Vector3(p.x + 1.4, RIVER_Y, p.z)
			add_child(cl)
		placed += 1
	# Stalactites far overhead.
	for k in 90:
		var h := rng.randf_range(2.0, 7.0)
		var st := Art.cylinder(0.25 * h, 0.0, h, MineCave.ROCK_B.darkened(0.2), 5)
		st.position = Vector3(rng.randf_range(-52, 50), 25.0 - h * 0.5, rng.randf_range(-12, 106))
		add_child(st)
	# Warm lanterns on posts and cool crystal light along the way.
	var i := 0
	var s := 14.0
	while s < CartRun.length():
		var smp := CartRun.sample(s)
		var side := 1.0 if i % 2 == 0 else -1.0
		var at: Vector3 = (smp["pos"] as Vector3) + CartRun.right_of(smp["heading"]) * side * 3.4
		var post := Art.box(Vector3(0.2, 3.0, 0.2), Art.WOOD.darkened(0.3))
		post.position = at + Vector3(0, 0.6, 0)
		add_child(post)
		var bulb := Art.box(Vector3(0.32, 0.4, 0.32), Color(1.0, 0.75, 0.35))
		bulb.material_override = Art.mat(Color(1.0, 0.75, 0.35), true)
		bulb.position = at + Vector3(0, 2.3, 0)
		add_child(bulb)
		var l := OmniLight3D.new()
		l.position = at + Vector3(0, 2.2, 0)
		l.light_color = Color(1.0, 0.68, 0.36) if i % 3 else Color(0.35, 0.85, 1.0)
		l.light_energy = 3.6
		l.omni_range = 16.0
		add_child(l)
		s += 19.0
		i += 1
	var motes := FX.emitter(self, Color(0.55, 0.95, 0.9, 0.8), 220, 7.0, 0.07, Vector3(45, 7, 55), Vector3(0, 0.12, 0), true, "sphere")
	motes.position = Vector3(0, 4, 47)


func _build_veins(rng: RandomNumberGenerator) -> void:
	for i in CartRun.VEINS.size():
		var root := Node3D.new()
		var at := CartRun.vein_pos(i)
		root.position = at
		add_child(root)
		var mat := ShaderMaterial.new()
		mat.shader = VEIN_SHADER
		var rock := MeshInstance3D.new()
		rock.mesh = RockMesh.lump_mesh(Vector3(0.7, 1.1, 0.7), Vector3.ZERO, 300 + i, 1, RockMesh.UV_SKIN)
		rock.material_override = mat
		root.add_child(rock)
		var gem: bool = CartRun.VEINS[i][2] == "gem"
		var seam := MineCave.crystal_cluster(MineRock.GEM_COLOR if gem else Color(1.0, 0.6, 0.28), 4 if gem else 3, 0.75 if gem else 0.45, rng)
		seam.position = Vector3(0, 0.8, 0)
		seam.set_meta("seam", true)
		root.add_child(seam)
		# The outcrop stands on a column of rock out of the glow-water.
		var h := at.y - 0.9 - RIVER_Y
		var column := Art.cylinder(0.45, 0.9, h, MineCave.ROCK_A, 6)
		column.position = Vector3(at.x, RIVER_Y + h * 0.5, at.z)
		add_child(column)
		_veins.append([root, mat])


func _build_hazards() -> void:
	for b in CartRun.BEAMS:
		var smp := CartRun.sample(b)
		var root := Node3D.new()
		root.position = smp["pos"]
		root.rotation.y = smp["heading"]
		add_child(root)
		for sx in [-1.35, 1.35]:
			var post := Art.box(Vector3(0.28, 3.0, 0.28), Art.WOOD.darkened(0.2))
			post.position = Vector3(sx, 1.1, 0)
			root.add_child(post)
		var beam := Art.box(Vector3(3.2, 0.42, 0.34), Art.WOOD)
		beam.position.y = 2.15
		root.add_child(beam)
		for k in 5:
			var stripe := Art.box(Vector3(0.26, 0.44, 0.36), Color(0.95, 0.8, 0.2))
			stripe.position = Vector3(-1.2 + k * 0.6, 2.15, 0)
			root.add_child(stripe)
		var sign := Art.label("DUCK", 90, Color(1.0, 0.85, 0.3))
		sign.position.y = 2.9
		root.add_child(sign)
	var gap := CartRun.sample(CartRun.GAP - 2.4)
	var warn := Art.label("RAIL'S OUT. HOP!", 70, Color(1.0, 0.55, 0.35))
	warn.position = (gap["pos"] as Vector3) + Vector3(0, 2.6, 0)
	add_child(warn)


func _build_stations(rng: RandomNumberGenerator) -> void:
	# The top: a plank staging behind the buffer.
	var top: Vector3 = CartRun.sample(0.0)["pos"]
	var deck := Art.box(Vector3(5.0, 0.4, 5.0), Art.WOOD.darkened(0.25))
	deck.position = top + Vector3(0, -0.35, -2.0)
	add_child(deck)
	# The bottom: a walled stone platform the load tips out onto.
	var c := station_centre()
	var y := c.y - 0.1
	Buildings.solid_box(self, Vector3(13.0, 0.6, 13.0), Vector3(c.x, y - 0.3, c.z), MineCave.FLOOR_COL)
	var column := Art.box(Vector3(12.0, y - 0.6 - RIVER_Y, 12.0), MineCave.ROCK_A.darkened(0.2))
	column.position = Vector3(c.x, (y - 0.6 + RIVER_Y) * 0.5, c.z)
	add_child(column)
	for w in [[Vector3(15.0, 5.0, 1.4), Vector3(0, 2.5, -7.0)], [Vector3(15.0, 5.0, 1.4), Vector3(0, 2.5, 7.0)],
			[Vector3(1.4, 5.0, 15.0), Vector3(-7.0, 2.5, 0)], [Vector3(1.4, 5.0, 15.0), Vector3(7.0, 2.5, 0)]]:
		MineCave.wall_body(self, w[0], c + (w[1] as Vector3))
	for k in 26:
		var a := TAU * k / 26.0
		var rim := MineCave.boulder(rng.randf_range(0.35, 0.65), MineCave.ROCK_B, rng)
		rim.position = Vector3(c.x + clampf(cos(a) * 9.0, -6.4, 6.4), y + 0.15, c.z + clampf(sin(a) * 9.0, -6.4, 6.4))
		if rail_clearance(rim.position) > 1.6:
			add_child(rim)
	var lift := Spot.new()
	lift.name = "Lift"
	lift.line = self
	lift.lift = true
	lift.interact_radius = 1.8
	lift.position = Vector3(c.x, y + 0.05, c.z - 4.6)
	add_child(lift)
	var bucket := Art.cylinder(0.85, 0.65, 0.9, Art.WOOD.darkened(0.15), 10)
	bucket.position = lift.position + Vector3(0, 0.45, 0)
	add_child(bucket)
	var rope := Art.cylinder(0.04, 0.04, 22.0, Color(0.75, 0.65, 0.45), 5)
	rope.position = lift.position + Vector3(0, 11.9, 0)
	add_child(rope)
	var sign := Art.label("THE DEEPS\nbucket lift", 64, Color(1.0, 0.9, 0.65))
	sign.position = lift.position + Vector3(0, 2.4, 0)
	add_child(sign)
	var l := OmniLight3D.new()
	l.position = Vector3(c.x, y + 3.4, c.z)
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 2.6
	l.omni_range = 11.0
	add_child(l)


# ---------------------------------------------------------------- save

func on_new_day(_game: GameState) -> void:
	run.refill()
	for i in _veins.size():
		_paint_vein(i)


func to_dict() -> Dictionary:
	return {"repaired": repaired, "best": best, "taken": run.taken.keys()}


func from_dict(d: Dictionary) -> void:
	if rider != null and rider.has_method("leave_cart"):
		rider.call("leave_cart", false)
	repaired = bool(d.get("repaired", false))
	best = int(d.get("best", 0))
	_mended.visible = repaired
	run.taken = {}
	for i in d.get("taken", []):
		run.taken[int(i)] = true
	run.s = 0.0
	for i in _veins.size():
		_paint_vein(i)
	_place(0.0)
