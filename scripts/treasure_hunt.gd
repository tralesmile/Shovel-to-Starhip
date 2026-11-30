class_name TreasureHunt
extends Node3D
## Gran's treasure hunt. A message in a bottle washes up on the pond bank; it holds a hand-drawn
## map with an X and a riddle. Take the Shovel (press [1] again), find the spot and dig: three
## bites and a chest heaves out of the ground. A miss close by "clinks" and tells you which way.
## The craftable Boot-o-Meter pings its way there, and the fifth chest holds a Golden Shovel.

signal map_opened

const HIT_RADIUS := 1.35
const CLINK_RADIUS := 5.0
const GLINT_RADIUS := 4.0
const DIGS := 3
const GOLD_DIGS := 2
const REACH := 1.1
const HOLE_GAP := 0.85        ## a swing this close to an old hole deepens it instead
const MAX_HOLES := 24
const MAX_HOLE_STRIKES := 3
const DAILY_FINDS := 6        ## odds and ends from random digging, per day
const SWING_DELAY := 0.22     ## the blade lands partway through the swing
const MAX_CLODS := 40
const BOTTLE_SPOT := Vector3(-19.4, 0.0, 6.2)
## Map window in world x/z (north = -z, up on the parchment).
const MAP_RECT := Rect2(-46.0, -42.0, 84.0, 58.0)
const LANDMARKS := {
	"pond": Vector2(-27.0, 1.0), "farm": Vector2(0.0, 0.0), "house": Vector2(-13.0, -2.0),
	"store": Vector2(14.0, 4.0), "windmill": Vector2(-23.0, -11.0), "water tower": Vector2(-34.0, -20.0),
	"sawmill": Vector2(-11.0, -28.5), "mine": Vector2(-22.0, -23.0), "rocks": Vector2(0.0, -31.5),
	"muncher": Vector2(12.0, -31.0), "rocket": Vector2(31.0, -18.0),
}
## Hand-picked hiding places, easiest first.
const SITES := [
	{"pos": Vector2(-1.0, -7.0), "clue": "Just past your north fence, where the turnips can't see."},
	{"pos": Vector2(18.0, -8.5), "clue": "Behind the General Store. Not that far behind. Further than that."},
	{"pos": Vector2(-29.5, -10.0), "clue": "West of the windmill, where Gran lost a shoe above the pond."},
	{"pos": Vector2(-10.0, -22.0), "clue": "South of the sawmill, a short stroll from the screaming blade."},
	{"pos": Vector2(7.0, -23.0), "clue": "Between the last trees and the Rockfall. Mind your toes."},
	{"pos": Vector2(-31.5, -16.0), "clue": "In the long shadow of the water tower."},
	{"pos": Vector2(17.0, -25.5), "clue": "East of the Rock Muncher, out of chewing range."},
	{"pos": Vector2(19.5, -18.0), "clue": "Halfway to the rocket, where dreams stop for a snack."},
]

var game: GameState
var map_active := false
var chest_up := false
var site_index := 0
var found := 0             ## chests opened, ever (saved)
var depth := 0             ## good bites taken at the X
var bottle_day := 0        ## the day the last bottle was taken
var finds_today := 0
var bottle: MessageBottle
var chest: TreasureChest
var meter: BootMeter
var _glint_t := 0.0
var _told_shovel := false
var _clods: Array[RigidBody3D] = []


# ---------------------------------------------------------------- pure rules (tested)

static func site_for(chests_found: int) -> int:
	return posmod(chests_found, SITES.size())


static func digs_needed(golden: bool) -> int:
	return GOLD_DIGS if golden else DIGS


## "hit" on the X, "clink" close enough to hint, otherwise "miss".
static func dig_kind(dist: float) -> String:
	if dist <= HIT_RADIUS:
		return "hit"
	return "clink" if dist <= CLINK_RADIUS else "miss"


## Compass word from `from` towards `to` (x/z; north is -z).
static func compass(from: Vector2, to: Vector2) -> String:
	var d := to - from
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return names[posmod(roundi(atan2(d.y, d.x) / (PI / 4.0)), 8)]


static func warmth(dist: float) -> float:
	return clampf(1.0 - (dist - HIT_RADIUS) / 24.0, 0.0, 1.0)


static func ping_interval(dist: float) -> float:
	if dist <= HIT_RADIUS:
		return 0.14
	return lerpf(1.5, 0.28, pow(warmth(dist), 1.5))


static func ping_color(w: float) -> Color:
	var cold := Color(0.3, 0.6, 1.0)
	var mild := Color(1.0, 0.9, 0.25)
	var hot := Color(1.0, 0.22, 0.12)
	return cold.lerp(mild, w * 2.0) if w < 0.5 else mild.lerp(hot, w * 2.0 - 1.0)


## What an ordinary hole turns up. `roll` is 0..1.
static func miss_find(roll: float, already: int) -> String:
	if already >= DAILY_FINDS:
		return ""
	if roll < 0.16:
		return "stone"
	if roll < 0.20:
		return "boot"
	if roll < 0.225:
		return "copper_ore"
	return ""


## Chest number `n` (0 = your first ever): coins, goodies, and now and then something special.
static func reward(n: int) -> Dictionary:
	var money := 60 + 20 * mini(n, 8)
	var tables := [
		{"copper_ore": 3, "tomato_seed": 3}, {"copper_ingot": 2, "carrot_seed": 4},
		{"gem": 1, "glow_crystal": 2}, {"copper_ingot": 3, "boom_turnip": 3},
	]
	var items: Dictionary = (tables[posmod(n, tables.size())] as Dictionary).duplicate()
	var special := ""
	if n == 4:
		special = "golden_shovel"
	elif n % 3 == 2:
		special = "rocket_plate"   # the hunt feeds the rocket, like everything else
	return {"money": money, "items": items, "special": special}


## May the shovel bite here? (x/z only; buildings, water, road and work yards are off limits.)
static func diggable(x: float, z: float) -> bool:
	if x > 200.0 or x < -55.0 or x > 52.0 or z < -50.0:
		return false   # indoors, down the mine, or out in the hills
	if z > 11.0:
		return false   # road and town
	if absf(x) < 5.3 and absf(z) < 5.3:
		return false   # the farm plots and their fence
	if x > -17.5 and x < -8.5 and z > -6.0 and z < 3.5:
		return false   # your house
	if x > 8.5 and x < 20.0 and z > -2.0 and z < 11.0:
		return false   # the store
	if x > 23.0 and x < 45.0 and z < -12.0 and z > -30.0:
		return false   # concrete at the spaceport
	if x > -4.5 and x < 4.5 and z > -35.5 and z < -27.5:
		return false   # the Rockfall
	if x > 8.5 and x < 15.5 and z > -33.5 and z < -28.3:
		return false   # the Rock Muncher
	if Sawmill.in_yard(x, z):
		return false
	return Terrain.height_at(x, z) > -0.45   # not the pond or river


## Scenery rocks and the like keep off the hiding places.
static func near_site(x: float, z: float, gap: float = 2.6) -> bool:
	for s in SITES:
		if (s["pos"] as Vector2).distance_to(Vector2(x, z)) < gap:
			return true
	return false


# ---------------------------------------------------------------- world

func _ready() -> void:
	name = "TreasureHunt"
	add_to_group("treasure")
	add_to_group("saveable")
	add_to_group("daily")
	bottle = MessageBottle.new()
	bottle.hunt = self
	bottle.position = BOTTLE_SPOT + Vector3(0, Terrain.height_at(BOTTLE_SPOT.x, BOTTLE_SPOT.z), 0)
	add_child(bottle)
	meter = BootMeter.new()
	meter.visible = false
	add_child(meter)
	_refresh_bottle()


func target_pos() -> Vector2:
	return SITES[site_index]["pos"]


func clue() -> String:
	return SITES[site_index]["clue"]


func bottle_waiting() -> bool:
	return game != null and not map_active and not chest_up and game.day > bottle_day


func _refresh_bottle() -> void:
	if bottle != null:
		bottle.visible = bottle_waiting()


func take_bottle(g: GameState) -> void:
	if not bottle_waiting():
		return
	bottle_day = g.day
	start_map()
	FX.burst(self, bottle.global_position + Vector3(0, 0.4, 0), Color(0.8, 0.6, 0.35), 10, 0.07, 3.5, -9.0, "sphere", 70.0)
	Sfx.play_on(self, "boing", 1.5)
	Sfx.play_on(self, "chime", 0.9)
	g.say("POP! A treasure map! [M] reads it. Press [1] again for your Shovel.")


## A fresh map for the next hiding place.
func start_map() -> void:
	site_index = site_for(found)
	depth = 0
	map_active = true
	_refresh_bottle()
	map_opened.emit()


## The player swings the shovel. Returns false (and says why) if the ground won't take it.
## (Untyped on purpose: player.gd names the Game autoload, which headless tests can't compile.)
func dig(player: Node3D) -> bool:
	var yaw: float = player.get("face_yaw")
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var at := player.global_position + fwd * REACH
	if absf(player.global_position.y - Terrain.height_at(player.global_position.x, player.global_position.z)) > 0.7:
		game.say("The shovel needs actual ground under it.")
		return false
	if not diggable(at.x, at.z) or _on_building(at):
		game.say("Can't dig here. Try open ground.")
		Sfx.play_on(self, "clang", 0.7)
		return false
	player.call("play_action", "1H_Melee_Attack_Chop", 0.6)
	var side := Vector3(fwd.z, 0, -fwd.x)
	if is_inside_tree():
		get_tree().create_timer(SWING_DELAY).timeout.connect(func():
			if is_inside_tree():
				strike(at, side))
	else:
		strike(at, side)
	return true


func _on_building(at: Vector3) -> bool:
	if game == null:
		return false
	for d in game.built:
		if Vector2(float(d.get("x", 0)), float(d.get("z", 0))).distance_to(Vector2(at.x, at.z)) < 1.3:
			return true
	return false


## The blade lands at `at`; `side` is where the spoil gets thrown. Returns what happened.
func strike(at: Vector3, side: Vector3 = Vector3.RIGHT) -> String:
	if chest_up and Vector2(at.x, at.z).distance_to(target_pos()) < 1.6:
		return "chest"
	var ground := Vector3(at.x, Terrain.height_at(at.x, at.z), at.z)
	var kind := "miss"
	if map_active and not chest_up:
		kind = dig_kind(Vector2(at.x, at.z).distance_to(target_pos()))
	if kind == "hit":
		# Every good bite goes into one hole, dead on the X.
		var t := target_pos()
		ground = Vector3(t.x, Terrain.height_at(t.x, t.y), t.y)
	var hole := hole_near(ground, HOLE_GAP)
	var fresh := hole == null
	if hole == null:
		hole = _new_hole(ground, side)
	var spent := hole.strikes >= MAX_HOLE_STRIKES and kind != "hit"
	if not spent:
		hole.deepen()
	_spray(hole.global_position, side, 8 if kind != "hit" else 8 + depth * 4)
	Sfx.play_on(self, "dig", 1.0 + randf_range(-0.08, 0.08) - 0.1 * depth)
	if game != null:
		game.shake.emit(0.1 if kind != "hit" else 0.14 + 0.06 * depth)
	if is_inside_tree():
		FX.hit_stop(get_tree(), 0.25 if kind != "hit" else 0.45)
	match kind:
		"hit":
			depth += 1
			var need := digs_needed(game != null and game.count("golden_shovel") > 0)
			if depth >= need:
				_unearth(ground)
			else:
				Sfx.play_on(self, "clack", 0.6 + 0.15 * depth)
				game.say(["THUNK. Something wooden down there!", "THUNK! A corner of brass! Keep going!"][clampi(depth - 1, 0, 1)])
		"clink":
			Sfx.play_on(self, "clang", 1.5)
			game.say("Clink! Something is %s of here." % compass(Vector2(at.x, at.z), target_pos()))
		_:
			if fresh:
				var item := miss_find(randf(), finds_today)
				if item != "":
					finds_today += 1
					_pop_item(item, ground + Vector3(0, 0.3, 0), side)
					game.say("The hole coughs up: %s!" % game.item_name(item))
			elif spent:
				game.say("Any deeper and you'll hit the other side of the planet.")
	return kind


func hole_near(at: Vector3, gap: float) -> DigHole:
	for n in get_children():
		var h := n as DigHole
		if h != null and not h.is_queued_for_deletion() and Vector2(h.position.x - at.x, h.position.z - at.z).length() < gap:
			return h
	return null


func holes() -> Array:
	return get_children().filter(func(n): return n is DigHole and not n.is_queued_for_deletion())


func _new_hole(at: Vector3, side: Vector3) -> DigHole:
	var old := holes()
	if old.size() >= MAX_HOLES:
		old[0].queue_free()
	var h := DigHole.new()
	h.heap_dir = side
	h.position = at
	add_child(h)
	var md := _meadow()
	if md != null:
		md.dig_patch(Vector2(at.x, at.z), 1.2)
	return h


func _meadow() -> Meadow:
	return get_tree().get_first_node_in_group("meadow") as Meadow if is_inside_tree() else null


## Dirt flies to the side: a particle spray plus a few real clods that bounce and crumble.
func _spray(at: Vector3, side: Vector3, amount: int) -> void:
	if not is_inside_tree():
		return
	FX.burst(self, at + Vector3(0, 0.2, 0), DigHole.SOIL.lightened(0.15), amount + 8, 0.09, 4.2, -12.0, "box", 38.0)
	FX.burst(self, at + Vector3(0, 0.15, 0), Color(0.75, 0.62, 0.45), 6, 0.2, 1.2, -0.5, "sphere", 80.0)
	_clods = _clods.filter(func(c): return is_instance_valid(c))
	for i in mini(amount / 2, MAX_CLODS - _clods.size()):
		var c := RigidBody3D.new()
		c.collision_layer = 0
		c.collision_mask = 1
		c.mass = 0.2
		var s := randf_range(0.08, 0.17)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3.ONE * s
		cs.shape = bx
		c.add_child(cs)
		c.add_child(Art.box(Vector3.ONE * s, DigHole.SOIL.lightened(randf_range(-0.1, 0.2))))
		add_child(c)
		c.global_position = at + Vector3(randf_range(-0.2, 0.2), 0.35, randf_range(-0.2, 0.2))
		c.linear_velocity = side.normalized() * randf_range(1.0, 3.0) + Vector3(randf_range(-0.8, 0.8), randf_range(2.5, 4.5), randf_range(-0.8, 0.8))
		c.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		var tw := c.create_tween()
		tw.tween_interval(randf_range(1.8, 3.0))
		tw.tween_property(c.get_child(1), "scale", Vector3.ONE * 0.05, 0.4)
		tw.tween_callback(c.queue_free)
		_clods.append(c)


func _pop_item(id: String, at: Vector3, dir: Vector3, amount: int = 1) -> void:
	if game == null:
		return
	if not is_inside_tree() or get_tree().get_nodes_in_group("pickup").size() >= Meadow.MAX_LOOSE_PICKUPS:
		game.add_item(id, amount)
		return
	var l := WoodLog.new()
	l.item_id = id
	l.amount = amount
	l.chunk_color = WoodLog.drop_color(id)
	l.game = game
	get_parent().add_child(l)
	l.global_position = at
	l.pop(dir.normalized() * 1.2)


func _unearth(at: Vector3) -> void:
	chest_up = true
	map_active = false
	_spawn_chest(at, false)
	chest.rise()
	_spray(at, Vector3.RIGHT, 14)
	_spray(at, Vector3.LEFT, 14)
	Sfx.play_on(self, "crunch", 0.8)
	Sfx.play_on(self, "fanfare")
	if game != null:
		game.shake.emit(0.5)
		game.say("X MARKS THE SPOT! A chest is heaving itself out of the ground!")


func _spawn_chest(at: Vector3, already_up: bool) -> void:
	if chest != null and is_instance_valid(chest):
		chest.queue_free()
	chest = TreasureChest.new()
	chest.hunt = self
	chest.risen = already_up
	chest.position = at
	add_child(chest)


## The lid is open: pay out. Coins straight to your purse, goodies pop out onto the ground.
func open_chest(g: GameState) -> Dictionary:
	if not chest_up:
		return {}
	chest_up = false
	var r := reward(found)
	found += 1
	g.earn(int(r["money"]))
	var at := (chest.global_position if chest.is_inside_tree() else chest.position) + Vector3(0, 0.75, 0)
	var i := 0
	for id in r["items"]:
		for k in int(r["items"][id]):
			var a := TAU * i / 7.0
			_pop_item(id, at, Vector3(cos(a), 0, sin(a)))
			i += 1
	var special := str(r["special"])
	if special != "":
		g.add_item(special, 1)
	if chest.is_inside_tree():
		FX.burst(self, at, Color(1.0, 0.82, 0.25), 40, 0.09, 6.5, -11.0, "sphere", 45.0, true)
		FX.burst(self, at, Color(1.0, 0.97, 0.75), 20, 0.05, 3.0, -1.0, "sphere", 160.0, true)
		FX.hit_stop(get_tree(), 0.6)
	Sfx.play_on(self, "coin", 0.8)
	Sfx.play_on(self, "happy", 1.1)
	g.shake.emit(0.35)
	var line := "Treasure #%d: $%d and a pile of goodies!" % [found, int(r["money"])]
	if special == "golden_shovel":
		line = "GRAN'S GOLDEN SHOVEL! Chests now come up in two bites."
	elif special == "rocket_plate":
		line = "$%d, goodies... and a Rocket Hull Plate. Gran, what were you building?" % int(r["money"])
	g.say(line)
	_refresh_bottle()
	return r


func on_new_day(_g: GameState) -> void:
	finds_today = 0
	for h in holes():
		h.queue_free()
	var md := _meadow()
	if md != null:
		md.fill_patches()
	_refresh_bottle.call_deferred()


func _process(delta: float) -> void:
	_refresh_bottle()
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var shovelling: bool = player != null and game != null and game.current_tool == GameState.Tool.SHOVEL \
			and bool(player.call("is_on_foot_and_free"))
	var out: bool = shovelling and map_active and game.count("boot_meter") > 0
	meter.visible = out
	if out:
		var yaw: float = player.get("face_yaw")
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var left := Vector3(fwd.z, 0, -fwd.x)
		var at := player.global_position + fwd * 0.9 + left * 0.45
		meter.global_position = Vector3(at.x, player.global_position.y, at.z)
		meter.rotation.y = yaw
		# It reads where the shovel would bite, so a hot boot means "dig now".
		var bite := player.global_position + fwd * REACH
		meter.tick(delta, Vector2(bite.x, bite.z).distance_to(target_pos()))
	if map_active and player != null:
		_glint_t -= delta
		var t := target_pos()
		var near := Vector2(player.global_position.x, player.global_position.z).distance_to(t)
		if _glint_t <= 0.0 and near < GLINT_RADIUS:
			_glint_t = 0.9
			var at := Vector3(t.x + randf_range(-0.35, 0.35), Terrain.height_at(t.x, t.y) + 0.2, t.y + randf_range(-0.35, 0.35))
			FX.burst(self, at, Color(1.0, 0.93, 0.55), 3, 0.05, 1.6, -3.0, "sphere", 40.0, true)


func to_dict() -> Dictionary:
	return {"map": map_active, "chest": chest_up, "site": site_index, "found": found,
		"depth": depth, "bottle_day": bottle_day, "finds": finds_today}


func from_dict(d: Dictionary) -> void:
	map_active = bool(d.get("map", false))
	chest_up = bool(d.get("chest", false))
	site_index = clampi(int(d.get("site", 0)), 0, SITES.size() - 1)
	found = maxi(0, int(d.get("found", 0)))
	depth = clampi(int(d.get("depth", 0)), 0, DIGS - 1)
	bottle_day = int(d.get("bottle_day", 0))
	finds_today = int(d.get("finds", 0))
	if chest_up:
		var t := target_pos()
		_spawn_chest(Vector3(t.x, Terrain.height_at(t.x, t.y), t.y), true)
	_refresh_bottle()
