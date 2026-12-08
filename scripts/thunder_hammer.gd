class_name ThunderHammer
extends Node3D
## Gran's Thunder Hammer: a hand-winched drop hammer for cracking Thunder Eggs by the mine path.
## [E] sets an egg, [E] starts the winch, [E] lets go. The height IS the force: bigger eggs need
## a higher drop. Too gentle only cracks it (try again, a bit higher), too high smashes the
## crystals. A clean first drop is PRISTINE (two specimens). Gran's shelf shows what you've found.

const SPOT := Vector3(-15.6, 0.0, -17.2)
const REPAIR := {"plank": 4, "copper_ingot": 1}
const TOL := 0.1              ## how far off the right height still splits clean
const WINCH_RATE := 0.42      ## height per second (0..1)
const GRAVITY := 17.0         ## m/s^2 on the weight
const MAX_DROPS := 4          ## the 4th gentle tap crumbles it
const DROP_M := 1.7           ## metres of fall at full height
const BASE_Y := 0.62          ## top of the anvil stone
const PRIZE := 300
const WOOD := Color(0.55, 0.36, 0.2)
const IRON := Color(0.3, 0.31, 0.36)

var game: GameState
var repaired := false
var egg_size := -1.0          ## -1 = nothing on the block
var need := 0.6               ## drop height this egg wants
var weaken := 0.0
var drops := 0
var found: Array = []         ## specimen ids discovered (saved)
var cracked := 0
var prized := false
var state := "idle"           ## idle | winch | fall
var height := 0.0             ## 0..1 of DROP_M above the egg
var last_mark := -1.0         ## chalk tick: where you let go last time
var _drop_from := 0.0
var _vel := 0.0
var _bounce := 0.0            ## visual rebound offset (m)
var _bounce_v := 0.0
var _wobble := 0.0
var _click := 0.0
var _seed := 7

var _weight: Node3D
var _rope: MeshInstance3D
var _crank: Node3D
var _egg_node: Node3D
var _cracks: Node3D
var _frame: Node3D
var _wreck: Node3D
var _working: Node3D
var _chalk: MeshInstance3D
var _shelf: Node3D
var _halves: Node3D
var _tag: Label3D


class Spot extends Interactable:
	var hammer: ThunderHammer

	func get_prompt(g: GameState) -> String:
		return hammer.prompt(g)

	func interact(g: GameState) -> void:
		hammer.use(g)


# ---------------------------------------------------------------- pure rules (tested)

## The height an egg of `size` (0..1) wants; `jitter` is -1..1.
static func need_for(size: float, jitter: float) -> float:
	return clampf(0.34 + 0.5 * size + 0.05 * jitter, 0.25, 0.9)


## "dull" (only cracked), "split" or "smash".
static func judge(h: float, wanted: float) -> String:
	if h < wanted - TOL:
		return "dull"
	if h <= wanted + TOL:
		return "split"
	return "smash"


## How much a too-gentle blow loosens the egg.
static func weaken_by(h: float, wanted: float) -> float:
	return 0.09 * clampf(h / maxf(wanted, 0.01), 0.0, 1.0)


static func hint(h: float, wanted: float) -> String:
	return "It CREAKED. A touch higher!" if h > wanted * 0.65 else "A dull clunk. Much higher."


static func specimens_for(drops_before: int) -> int:
	return 2 if drops_before == 0 else 1


static func in_yard(x: float, z: float) -> bool:
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 2.4


static func missing_parts(g: GameState) -> String:
	var miss: PackedStringArray = []
	for id in REPAIR:
		var short := int(REPAIR[id]) - g.count_with_stash(id)
		if short > 0:
			miss.append("%d %s" % [short, GameState.ITEMS[id]["name"]])
	return ", ".join(miss)


static func repair_text() -> String:
	var parts: PackedStringArray = []
	for id in REPAIR:
		parts.append("%d %s" % [REPAIR[id], GameState.ITEMS[id]["name"]])
	return ", ".join(parts)


# ---------------------------------------------------------------- behaviour

func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Thunder Hammer (%s)" % repair_text()
		return "Broken Thunder Hammer. Needs %s  (still short: %s)" % [repair_text(), miss]
	if state == "winch":
		return "[E] LET GO!  (height %d%%)" % int(height * 100.0)
	if state == "fall":
		return "..."
	if egg_size >= 0.0:
		return "[E] Winch the weight over %s  (taps so far: %d)" % [ThunderEgg.size_word(egg_size), drops]
	if g.count(ThunderEgg.ID) > 0:
		return "[E] Set a Thunder Egg on the block (%d)" % g.count(ThunderEgg.ID)
	return "Thunder Hammer. Break rocks to find Thunder Eggs.  Gran's shelf: %d/%d" % [found.size(), ThunderEgg.ORDER.size()]


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	match state:
		"winch":
			release()
		"idle":
			if egg_size >= 0.0:
				start_winch()
			elif g.count(ThunderEgg.ID) > 0:
				g.remove_item(ThunderEgg.ID, 1)
				set_egg(randf(), randf_range(-1.0, 1.0))
			else:
				g.say("Nothing on the block. Thunder Eggs hide inside rocks; a clean break finds more.")


func repair(g: GameState) -> bool:
	if repaired or missing_parts(g) != "":
		g.say("Needs %s." % repair_text())
		return false
	for id in REPAIR:
		var wanted := int(REPAIR[id])
		var from_pockets := mini(wanted, g.count(id))
		if from_pockets > 0:
			g.remove_item(id, from_pockets)
		if wanted > from_pockets:
			g.stash[id] = int(g.stash.get(id, 0)) - (wanted - from_pockets)
			if int(g.stash[id]) <= 0:
				g.stash.erase(id)
	repaired = true
	_wobble = 1.0
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 0.9)
		FX.burst(self, to_global(Vector3(0, 1.4, 0)), WOOD.lightened(0.3), 20, 0.08, 3.5, -6.0, "box", 120.0)
	g.say("The Thunder Hammer creaks upright. Big eggs want a high drop, little ones a gentle one.")
	_refresh()
	return true


func set_egg(size: float, jitter: float) -> void:
	egg_size = clampf(size, 0.0, 1.0)
	need = need_for(egg_size, jitter)
	weaken = 0.0
	drops = 0
	last_mark = -1.0
	_seed = int(absf(egg_size * 997.0 + jitter * 131.0)) + 3
	_clear_halves()
	_build_egg()
	if is_inside_tree():
		Sfx.play_on(self, "clack", 1.0 - 0.4 * egg_size)
	_refresh()


func start_winch() -> bool:
	if not repaired or egg_size < 0.0 or state != "idle":
		return false
	state = "winch"
	height = 0.0
	_click = 0.0
	_refresh()
	return true


## Let the weight go from wherever the winch has got to.
func release() -> bool:
	if state != "winch":
		return false
	state = "fall"
	_drop_from = height
	last_mark = height
	_vel = 0.0
	if is_inside_tree():
		Sfx.play_on(self, "swish", 1.3 - 0.5 * height)
	_refresh()
	return true


## Advance the winch / the falling weight (called from _process; tests call it directly).
func step(delta: float) -> void:
	if state == "winch":
		height = minf(1.0, height + WINCH_RATE * delta)
		_click += delta
		if height < 1.0 and _click >= 0.16:
			_click = 0.0
			if is_inside_tree():
				Sfx.play_on(self, "clack", 1.2 + height * 0.9)
		if _walked_off():
			state = "idle"
			height = 0.0
			if game != null:
				game.say("You wander off and the winch lowers itself, tutting.")
			_refresh()
	elif state == "fall":
		_vel += GRAVITY * delta
		height -= _vel * delta / DROP_M
		if height <= 0.0:
			height = 0.0
			state = "idle"
			_impact(_drop_from)


func _walked_off() -> bool:
	if not is_inside_tree():
		return false
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	return pl != null and pl.global_position.distance_to(global_position) > 5.0


## Returns "dull", "split" or "smash".
func _impact(h: float) -> String:
	var wanted := need - weaken
	var kind := judge(h, wanted)
	if kind == "dull" and drops + 1 >= MAX_DROPS:
		kind = "smash"
	_bounce_v = 1.2 + 2.4 * h
	_wobble = 0.4 + h
	if is_inside_tree():
		var at := to_global(Vector3(0, BASE_Y, 0))
		Sfx.play_on(self, "thud", 1.2 - 0.6 * h)
		FX.burst(self, at, Color(0.75, 0.68, 0.55), 6 + int(14.0 * h), 0.12, 1.5 + 3.0 * h, -2.0, "sphere", 170.0)
		FX.hit_stop(get_tree(), h)
		if game != null:
			game.shake.emit(0.12 + 0.45 * h)
	match kind:
		"dull":
			drops += 1
			weaken += weaken_by(h, wanted)
			_add_crack()
			if is_inside_tree():
				Sfx.play_on(self, "clang", 0.55 + 0.5 * h / maxf(wanted, 0.01))
			if game != null:
				game.say("%s (%d/%d)" % [hint(h, wanted), drops, MAX_DROPS])
		"split":
			_split()
		"smash":
			_smash()
	_refresh()
	return kind


func _split() -> void:
	var id := ThunderEgg.pick(randf())
	var n := specimens_for(drops)
	var pristine := n > 1
	var r := radius_for(egg_size)
	var is_new := not found.has(id)
	if is_new:
		found.append(id)
	cracked += 1
	egg_size = -1.0
	_build_egg()
	_show_halves(id, r)
	if is_inside_tree():
		Sfx.play_on(self, "crack", 0.8)
		Sfx.play_on(self, "chime", 0.9 if not pristine else 1.2)
		var at := to_global(Vector3(0, BASE_Y + 0.2, 0))
		FX.burst(self, at, ThunderEgg.SPECIMENS[id]["color"], 26, 0.06, 3.8, -4.0, "sphere", 160.0, true)
		FX.pickup_flash(self, at, 2 if not pristine else 3, ("NEW! " if is_new else "") + str(GameState.ITEMS[id]["name"]) + (" x2" if pristine else ""))
		for i in n:
			_toss(id, Vector3(0.4 - 0.8 * i, 0.2, 1.4))
	elif game != null:
		game.add_item(id, n)
	if game != null:
		game.say(("PRISTINE first-drop split!  " if pristine else "CRACK!  ") + str(ThunderEgg.SPECIMENS[id]["line"]))
		if not prized and found.size() >= ThunderEgg.ORDER.size():
			prized = true
			game.earn(PRIZE)
			game.say("Gran's shelf is FULL! Behind the sixth space: an envelope with $%d and 'told you so'." % PRIZE)


func _smash() -> void:
	egg_size = -1.0
	_build_egg()
	if is_inside_tree():
		Sfx.play_on(self, "crunch", 1.1)
		FX.burst(self, to_global(Vector3(0, BASE_Y + 0.1, 0)), Color(0.5, 0.42, 0.36), 30, 0.09, 4.5, -9.0, "box", 140.0)
		for i in 2:
			_toss("stone", Vector3(1.6 - 3.2 * i, 0.0, 0.6))
	elif game != null:
		game.add_item("stone", 2)
	if game != null:
		game.say("SPLAT. Crystal porridge. That was far too much hammer (or one tap too many).")


func _toss(id: String, dir: Vector3) -> void:
	var host := get_parent()
	if host == null:
		return
	var w := WoodLog.new()
	w.item_id = id
	w.game = game
	if id == "stone":
		w.chunk_color = MineRock.STONE_COLOR
	host.add_child(w)
	w.global_position = to_global(Vector3(0, BASE_Y + 0.45, 0.2))
	w.pop(dir.rotated(Vector3.UP, rotation.y))


static func radius_for(size: float) -> float:
	return 0.15 + 0.14 * size


# ---------------------------------------------------------------- visuals

func _process(delta: float) -> void:
	step(delta)
	if _weight == null:
		return
	# A springy rebound after the thump.
	_bounce_v -= 11.0 * delta
	_bounce = maxf(0.0, _bounce + _bounce_v * delta)
	if _bounce <= 0.0 and _bounce_v < 0.0:
		_bounce_v = -_bounce_v * 0.34 if _bounce_v < -0.5 else 0.0
	var rest := BASE_Y + (radius_for(egg_size) * 1.75 if egg_size >= 0.0 else 0.02)
	var y := rest + height * DROP_M + _bounce * 0.35 + 0.22
	if state == "idle" and _bounce <= 0.05:
		# Parked clear of the waiting egg, or hoisted right out of the way of the opened one.
		y = rest + 0.5 if egg_size >= 0.0 else BASE_Y + 1.5
	_weight.position.y = lerpf(_weight.position.y, y, 1.0 if state != "idle" else 1.0 - exp(-14.0 * delta))
	var top := 3.05
	var len_y := maxf(0.05, top - (_weight.position.y + 0.24))
	_rope.scale.y = len_y
	_rope.position.y = top - len_y * 0.5
	if state == "winch" and height < 1.0:
		_crank.rotation.x += delta * 7.0
	elif state == "fall":
		_crank.rotation.x -= delta * 30.0
	_wobble = maxf(0.0, _wobble - delta * 2.4)
	_frame.rotation.z = sin(_wobble * 34.0) * 0.018 * _wobble
	_chalk.visible = last_mark >= 0.0 and egg_size >= 0.0
	_chalk.position.y = BASE_Y + radius_for(maxf(egg_size, 0.0)) * 1.75 + maxf(last_mark, 0.0) * DROP_M + 0.22
	if _halves != null:
		for h in _halves.get_children():
			var half := h as Node3D
			var side: float = half.get_meta("side")
			half.rotation.z = lerpf(half.rotation.z, -side * 0.5, 1.0 - exp(-7.0 * delta))
			half.rotation.x = lerpf(half.rotation.x, 0.95, 1.0 - exp(-7.0 * delta))
			half.position.x = lerpf(half.position.x, side * 0.34, 1.0 - exp(-9.0 * delta))
			half.position.z = lerpf(half.position.z, 0.16, 1.0 - exp(-9.0 * delta))


func _build_egg() -> void:
	if _egg_node == null:
		return
	for c in _egg_node.get_children():
		c.queue_free()
	for c in _cracks.get_children():
		c.queue_free()
	if egg_size < 0.0:
		return
	var r := radius_for(egg_size)
	var m := ThunderEgg.whole_model(r, _seed)
	m.position.y = r * 0.85
	_egg_node.add_child(m)
	for i in drops:
		_add_crack(i)


func _add_crack(index: int = -1) -> void:
	if _cracks == null or egg_size < 0.0:
		return
	var i := index if index >= 0 else drops - 1
	var r := radius_for(egg_size)
	var glow := Color(1.0, 0.85, 0.45)
	var a := i * 2.4 + 0.6
	var prev_el := 1.45
	var prev_az := a
	for k in 4:
		var el := 1.45 - 0.42 * (k + 1)
		var az := a + (0.35 if k % 2 == 0 else -0.25)
		var p0 := Vector3(cos(prev_el) * sin(prev_az), sin(prev_el) * 0.9, cos(prev_el) * cos(prev_az)) * r * 1.07
		var p1 := Vector3(cos(el) * sin(az), sin(el) * 0.9, cos(el) * cos(az)) * r * 1.07
		var seg := Art.box(Vector3(0.016, 0.016, p0.distance_to(p1)), glow)
		seg.material_override = Art.mat(glow, true)
		seg.position = (p0 + p1) * 0.5 + Vector3(0, r * 0.85, 0)
		seg.basis = Basis.looking_at((p1 - p0).normalized(), Vector3.UP if absf((p1 - p0).normalized().y) < 0.95 else Vector3.RIGHT)
		_cracks.add_child(seg)
		prev_el = el
		prev_az = az


func _clear_halves() -> void:
	if _halves == null:
		return
	for c in _halves.get_children():
		_halves.remove_child(c)
		c.queue_free()


func _show_halves(id: String, r: float) -> void:
	if _halves == null:
		return
	_clear_halves()
	for side in [-1.0, 1.0]:
		var half := ThunderEgg.half_model(r * 1.35, id, _seed)
		half.set_meta("side", side)
		half.position = Vector3(side * r * 0.3, r * 1.0, 0.05)
		half.rotation.z = -side * PI * 0.5
		_halves.add_child(half)


func _refresh_shelf() -> void:
	if _shelf == null:
		return
	for c in _shelf.get_children():
		c.queue_free()
	for i in ThunderEgg.ORDER.size():
		var id: String = ThunderEgg.ORDER[i]
		var at := Vector3(0.0, 0.92 if i < 3 else 0.46, -0.42 + 0.42 * (i % 3))
		if found.has(id):
			var m := ThunderEgg.specimen_model(id, 0.19)
			m.position = at + Vector3(0, 0.08, 0)
			m.rotation.y = -PI * 0.5
			_shelf.add_child(m)
		else:
			var q := Art.label("?", 40, Color(1, 0.95, 0.8, 0.7))
			q.position = at + Vector3(0, 0.14, 0)
			q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			_shelf.add_child(q)


func _refresh() -> void:
	if _tag == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	var line := "(needs mending)"
	if repaired:
		line = "bring Thunder Eggs" if egg_size < 0.0 else ThunderEgg.size_word(egg_size)
	_tag.text = "THUNDER HAMMER\n%s%s" % [line, "   shelf %d/%d" % [found.size(), ThunderEgg.ORDER.size()] if cracked > 0 else ""]
	if _shelf.get_meta("shown", -1) != found.size():
		_shelf.set_meta("shown", found.size())
		_refresh_shelf()


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "egg": egg_size, "need": need, "weaken": weaken, "drops": drops, "found": found.duplicate(), "cracked": cracked, "prized": prized}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	egg_size = clampf(float(d.get("egg", -1.0)), -1.0, 1.0)
	if egg_size < 0.0:
		egg_size = -1.0
	need = clampf(float(d.get("need", 0.6)), 0.25, 0.9)
	weaken = clampf(float(d.get("weaken", 0.0)), 0.0, 0.5)
	drops = clampi(int(d.get("drops", 0)), 0, MAX_DROPS - 1)
	found = []
	for id in d.get("found", []):
		if ThunderEgg.SPECIMENS.has(str(id)) and not found.has(str(id)):
			found.append(str(id))
	cracked = maxi(0, int(d.get("cracked", 0)))
	prized = bool(d.get("prized", false))
	state = "idle"
	height = 0.0
	last_mark = -1.0
	_clear_halves()
	_build_egg()
	_refresh()


func _ready() -> void:
	name = "ThunderHammer"
	add_to_group("saveable")
	add_to_group("thunder_hammer")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	rotation.y = 0.55
	_build()
	var s := Spot.new()
	s.hammer = self
	s.interact_radius = 2.0
	s.position = Vector3(0, 0, 0.8)
	add_child(s)
	if game != null:
		game.inventory_changed.connect(_refresh)
	_refresh()


# ---------------------------------------------------------------- model

func _put(parent: Node3D, mi: Node3D, at: Vector3) -> Node3D:
	mi.position = at
	parent.add_child(mi)
	return mi


func _build() -> void:
	# Flagstone footing and the anvil stone the egg sits on.
	_put(self, Art.cylinder(1.15, 1.25, 0.1, Color(0.58, 0.55, 0.52), 11), Vector3(0, 0.03, 0))
	var stone := MeshInstance3D.new()
	stone.mesh = RockMesh.lump_mesh(Vector3(0.52, 0.3, 0.46), Vector3.ZERO, 41, 2, RockMesh.UV_SKIN)
	stone.material_override = MineRock.rock_material("", false, false)
	_put(self, stone, Vector3(0, 0.3, 0))
	_put(self, Art.cylinder(0.36, 0.4, 0.09, IRON.lightened(0.1), 12), Vector3(0, BASE_Y - 0.045, 0))
	_wreck = Node3D.new()
	_working = Node3D.new()
	add_child(_wreck)
	add_child(_working)
	# Wreck: one post still standing, the rest in the grass with the weight.
	_put(_wreck, Art.box(Vector3(0.16, 1.7, 0.16), WOOD.darkened(0.2)), Vector3(-0.62, 0.9, 0)).rotation.z = 0.12
	_put(_wreck, Art.box(Vector3(0.16, 2.4, 0.16), WOOD.darkened(0.25)), Vector3(0.55, 0.14, 0.75)).rotation = Vector3(0.0, 0.9, PI * 0.5)
	_put(_wreck, Art.cylinder(0.3, 0.34, 0.46, IRON.darkened(0.1), 10), Vector3(0.95, 0.26, -0.35)).rotation.z = 1.25
	# Frame: two guide posts, braces, crossbar with a pulley.
	_frame = Node3D.new()
	_working.add_child(_frame)
	for sx in [-0.62, 0.62]:
		_put(_frame, Art.box(Vector3(0.15, 3.2, 0.15), WOOD), Vector3(sx, 1.6, 0))
		_put(_frame, Art.box(Vector3(0.1, 1.2, 0.1), WOOD.darkened(0.2)), Vector3(sx, 0.5, -0.38)).rotation.x = 0.72
		for k in 5:   # chalk-ruled brass notches, for judging height by eye
			_put(_frame, Art.box(Vector3(0.17, 0.025, 0.17), Color(0.85, 0.66, 0.28)), Vector3(sx, BASE_Y + 0.55 + k * 0.4, 0))
	_put(_frame, Art.box(Vector3(1.62, 0.18, 0.22), WOOD.darkened(0.15)), Vector3(0, 3.22, 0))
	_put(_frame, Art.cylinder(0.14, 0.14, 0.07, IRON, 14), Vector3(0, 3.07, 0)).rotation.x = PI * 0.5
	# The weight: a banded iron drum with a grumpy face.
	_weight = Node3D.new()
	_weight.position.y = 1.4
	_working.add_child(_weight)
	_put(_weight, Art.cylinder(0.36, 0.4, 0.44, IRON, 12), Vector3.ZERO)
	_put(_weight, Art.cylinder(0.415, 0.415, 0.07, Color(0.82, 0.62, 0.26), 12), Vector3(0, -0.13, 0))
	_put(_weight, Art.cylinder(0.07, 0.07, 0.12, IRON.lightened(0.25), 8), Vector3(0, 0.27, 0))
	for sx in [-0.13, 0.13]:
		_put(_weight, Art.box(Vector3(0.07, 0.07, 0.03), Color(1.0, 0.95, 0.8)), Vector3(sx, 0.06, 0.385))
		_put(_weight, Art.box(Vector3(0.14, 0.028, 0.03), Color(0.08, 0.07, 0.07)), Vector3(sx, 0.13, 0.39)).rotation.z = -0.35 * signf(sx)
	for sx in [-0.49, 0.49]:   # runners riding the posts
		_put(_weight, Art.box(Vector3(0.18, 0.1, 0.1), IRON.lightened(0.15)), Vector3(sx, 0.05, 0))
	_rope = Art.box(Vector3(0.035, 1.0, 0.035), Color(0.82, 0.72, 0.5))
	_working.add_child(_rope)
	# Side winch with a handle that spins.
	_put(_working, Art.cylinder(0.12, 0.12, 0.26, WOOD.lightened(0.15), 10), Vector3(0.8, 1.15, 0)).rotation.z = PI * 0.5
	_crank = Node3D.new()
	_crank.position = Vector3(0.96, 1.15, 0)
	_working.add_child(_crank)
	_put(_crank, Art.box(Vector3(0.04, 0.34, 0.05), IRON), Vector3(0, 0.17, 0))
	_put(_crank, Art.cylinder(0.04, 0.04, 0.16, WOOD.darkened(0.2), 8), Vector3(0.08, 0.34, 0)).rotation.z = PI * 0.5
	_chalk = Art.box(Vector3(0.2, 0.05, 0.19), Color(1, 1, 1))
	_chalk.position.x = -0.62
	_working.add_child(_chalk)
	_egg_node = Node3D.new()
	_egg_node.position.y = BASE_Y
	add_child(_egg_node)
	_cracks = Node3D.new()
	_cracks.position.y = BASE_Y
	add_child(_cracks)
	_halves = Node3D.new()
	_halves.position.y = BASE_Y
	add_child(_halves)
	# Gran's specimen shelf: six spaces.
	var rack := Node3D.new()
	rack.position = Vector3(-1.55, 0, 0.15)
	rack.rotation.y = PI * 0.5 + 0.25   # boards run across your view
	add_child(rack)
	for sz in [-0.66, 0.66]:
		_put(rack, Art.box(Vector3(0.1, 0.95, 0.08), WOOD.darkened(0.2)), Vector3(-0.1, 0.47, sz))
	for y in [0.42, 0.88]:
		_put(rack, Art.box(Vector3(0.34, 0.05, 1.42), WOOD.lightened(0.12)), Vector3(0, y, 0))
	_shelf = Node3D.new()
	rack.add_child(_shelf)
	_tag = Art.label("THUNDER HAMMER", 40, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 3.75, 0)
	add_child(_tag)
	for sx in [-0.62, 0.62]:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.18, 1.6, 0.18)
		cs.shape = bx
		body.add_child(cs)
		body.position = Vector3(sx, 0.8, 0)
		add_child(body)
	var base := StaticBody3D.new()
	var bcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.48
	cyl.height = BASE_Y
	bcs.shape = cyl
	base.add_child(bcs)
	base.position.y = BASE_Y * 0.5
	add_child(base)
