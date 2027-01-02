class_name CowHerd
extends Node3D
## Gran's three runaway cows, herded by where you stand (stockmanship, not menus). Walk at a cow
## and she ambles away from you; sprint and she bolts and takes her friends with her; sneak or
## stand still and she lets you close. Drive all three through the funnel into the paddock and the
## gate swings shut: a round-up bonus, and calm penned cows give two pails of milk. A craftable
## Cowbell ([R]) makes loose cows follow you.

const SPOT := Vector3(14.0, 0.0, -21.5)        ## middle of the paddock
const PEN_HALF := 3.5
const GATE_HALF := 1.9                      ## the mouth is in the west wall
const WING := Vector2(2.4, 1.7)             ## how far the funnel wings reach out and flare
const ROAM := Rect2(1.0, -26.0, 17.4, 12.5) ## the north meadow loose cows keep to
const NAMES := ["Buttercup", "Marigold", "Dumpling"]
const STARTS := [Vector2(3.5, -17.0), Vector2(5.5, -22.5), Vector2(2.5, -24.5)]
const RADIUS := 0.55                        ## how close a cow's middle comes to a rail
const BOLT_RANGE := 6.5
const BOLT_SPEED_OVER := 6.0                ## farmer faster than this counts as charging
const DRIFT_RANGE := 4.2
const DRIFT_SPEED := 2.1
const BOLT_SPEED := 5.6
const FOLLOW_SPEED := 3.4
const ACCEL := 3.5                          ## cows are heavy: slow to start, slow to stop
const BOLT_ACCEL := 7.0
const PANIC_RANGE := 4.5
const FOLLOW_FED := 25.0
const FOLLOW_BELL := 20.0
const BELL_RANGE := 30.0
const SQUEEZES := 3
const BONUS := 60
const WOOD := Color(0.66, 0.45, 0.25)

var game: GameState
var cows: Array[Cow] = []
var roundup_day := -1       ## the day the gate last shut on all three (saved)
var roundups := 0           ## saved
var meals := 0              ## trough meals eaten by all cows, ever (saved); the calf arrives at CALF_MEALS
var calf_mum := -1          ## index of the cow the calf follows, -1 = not born (saved)
var calf: Node3D
var calf_rig: AnimalRig
var calf_shadow: Node3D
var _trail_cd := 0.0
var _breath_cd := 0.0
var _farmer_flat := Vector2.INF
var _farmer_speed := 0.0
var _farmer_crouch := false
var _calf_pos := Vector2.ZERO
var _calf_prev := Vector2.ZERO
var _nuzzle_cd := 0.0
var _nuzzle_age := 9.0
var _startle_age := 9.0
var _startle_cd := 0.0
var _gate: Node3D
var _gate_body: StaticBody3D
var _gate_angle := OPEN_ANGLE
var _sign: Label3D

const OPEN_ANGLE := -1.9


class Cow extends Interactable:
	var herd: CowHerd
	var index := 0
	var rig: AnimalRig
	var vel := Vector2.ZERO
	var heading := 0.0
	var penned := false
	var milk_day := -1
	var fed_day := -1          ## last day she ate at the Hay Silo trough (saved)
	var feeding := false       ## walking to the trough
	var eat_t := 0.0           ## seconds of a meal left
	var silo: HaySilo = null
	var follow_t := 0.0
	var fear_t := 0.0
	var squeezes := 0
	var mood := "graze"
	var mark: Label3D
	var wander := Vector2.ZERO
	var wait := 0.0
	var moo_t := 6.0
	var bump_cd := 0.0
	var thud := 0.0
	var hoof_acc := 0.0
	var hoof_n := 0

	func flat() -> Vector2:
		return Vector2(position.x, position.z)

	func get_prompt(g: GameState) -> String:
		return herd.prompt(self, g)

	func interact(g: GameState) -> void:
		herd.use(self, g)


# ---------------------------------------------------------------- pure rules (tested)

const CALF_MEALS := 6

## A calf is born once the herd has eaten enough hay and none has come yet.
static func calf_due(total_meals: int, mum: int) -> bool:
	return mum < 0 and total_meals >= CALF_MEALS


## Where a calf wants to stand: a cow-length behind her mum's heading, nudged sideways by `side`.
static func calf_target(mum: Vector2, mum_heading: float, side: float) -> Vector2:
	var back := Vector2(-sin(mum_heading), -cos(mum_heading))
	return mum + back * 1.6 + back.orthogonal() * side * 0.5


## Calf speed: trots to catch up, ambles when close, never faster than a cow bolts.
static func calf_speed(gap: float) -> float:
	return clampf((gap - 0.5) * 2.2, 0.0, 6.2)

## Newborn wobble: (roll radians, hop metres). Stands near-still with a gentle sway, trots with a bouncy rolling gait.
static func calf_wobble(t: float, moved: float) -> Vector2:
	var k := clampf(moved / 3.0, 0.0, 1.0)
	var roll := sin(t * 3.1) * (0.05 + 0.07 * k) + sin(t * 7.3) * 0.03 * k
	var hop := absf(sin(t * (6.0 + 4.0 * k))) * 0.05 * k
	return Vector2(roll, hop)

## Calf frolic: a friendly farmer close by makes her skip in extra hops (metres); a sprinting or crouching one does not.
static func calf_frolic(t: float, dist: float, farmer_speed: float, crouched: bool) -> float:
	if crouched or farmer_speed > 6.0 or dist > 7.0:
		return 0.0
	var k := clampf(1.0 - (dist - 1.5) / 5.5, 0.0, 1.0)
	return absf(sin(t * 8.5)) * 0.22 * k

## Calf nuzzle: a slow, standing-close farmer gets a head-bump; at most every NUZZLE_GAP seconds.
const NUZZLE_GAP := 7.0
static func calf_nuzzle(dist: float, farmer_speed: float, cooldown_left: float) -> bool:
	return cooldown_left <= 0.0 and dist < 1.6 and farmer_speed < 2.6

## Nuzzle head-dip pose over `age` seconds since the bump: pitch radians (dip, rebound, settle).
static func calf_nuzzle_pitch(age: float) -> float:
	if age < 0.0 or age > 0.9:
		return 0.0
	return sin(age / 0.9 * PI) * 0.35 * cos(age * 9.0)

## Calf startle: a farmer sprinting close makes her jump with a squeak; at most every STARTLE_GAP seconds.
const STARTLE_GAP := 5.0
static func calf_startle(dist: float, farmer_speed: float, cooldown_left: float) -> bool:
	return cooldown_left <= 0.0 and dist < 4.0 and farmer_speed > 6.0

## Startle jump height (metres) `age` seconds after the scare: one quick leap, then nothing.
static func calf_startle_hop(age: float) -> float:
	if age < 0.0 or age > 0.5:
		return 0.0
	return sin(age / 0.5 * PI) * 0.45

## Startle dust ring: offsets (metres, flat) of small puffs scattered round her hooves when she leaps; one ring of `n` puffs.
static func calf_startle_ring(n: int, radius: float) -> Array:
	var out := []
	for i in maxi(n, 0):
		var a := TAU * float(i) / float(n)
		out.append(Vector2(cos(a), sin(a)) * radius)
	return out

## Calf landing dust: motes kicked up when a hop ends (height falls through the ground band); more for bigger hops.
static func calf_landing_puff(prev_h: float, h: float) -> int:
	if prev_h < 0.05 or h > 0.03:
		return 0
	return clampi(int(prev_h * 40.0), 3, 10)

## Calf squash and stretch: stretch tall while leaping up, squash wide as she lands. `vy` is hop height change per second.
static func calf_stretch(vy: float) -> Vector3:
	var k := clampf(vy * 0.06, -0.18, 0.18)
	return Vector3(1.0 - k * 0.5, 1.0 + k, 1.0 - k * 0.5)

## Calf shadow: shrinks as she leaves the ground, so hops read as height (1.0 on the ground, floor 0.45).
static func calf_shadow_scale(h: float) -> float:
	return clampf(1.0 - maxf(h, 0.0) * 1.2, 0.45, 1.0)

## Calf trot trail: a trotting calf scuffs a tiny dust puff from her hooves every TRAIL_GAP seconds; walking or standing leaves none.
const TRAIL_GAP := 0.32
static func calf_trail_puff(moved: float, cooldown_left: float) -> int:
	if cooldown_left > 0.0 or moved < 3.8:
		return 0
	return clampi(int(moved * 0.6), 2, 4)

## Calf breath: on chilly mornings, evenings and wet days a misty puff leaves her nose every BREATH_GAP seconds; more when she trots.
const BREATH_GAP := 1.6
static func calf_chill(sun: float, wet: bool) -> float:
	return clampf(1.0 - sun, 0.0, 1.0) * 0.8 + (0.35 if wet else 0.0)

static func calf_breath_puff(chill: float, moved: float, cooldown_left: float) -> int:
	if cooldown_left > 0.0 or chill < 0.5:
		return 0
	return 3 if moved >= 3.8 else 2

## What a cow makes of a farmer `dist` metres off moving at `speed`.
static func reaction(dist: float, speed: float, crouched: bool) -> String:
	if crouched:
		return "calm"
	if speed > BOLT_SPEED_OVER and dist < BOLT_RANGE:
		return "bolt"
	if speed > 0.6 and dist < DRIFT_RANGE:
		return "drift"
	return "calm"


## Direction a pushed cow takes: away from you, leaning toward her herd mates.
static func push_dir(cow: Vector2, farmer: Vector2, herd_mid: Vector2) -> Vector2:
	var away := (cow - farmer).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	var to_mid := herd_mid - cow
	if to_mid.length() > 2.0:
		away = (away + to_mid.normalized() * 0.35).normalized()
	return away


static func inside_pen(p: Vector2, margin: float = 0.0) -> bool:
	return absf(p.x - SPOT.x) < PEN_HALF - margin and absf(p.y - SPOT.z) < PEN_HALF - margin


## Rail segments [a, b]: three whole sides, the two ends of the west side, the funnel wings,
## and the gate itself when it is shut.
static func walls(gate_shut: bool) -> Array:
	var w := SPOT.x - PEN_HALF
	var e := SPOT.x + PEN_HALF
	var n := SPOT.z - PEN_HALF
	var s := SPOT.z + PEN_HALF
	var g0 := SPOT.z - GATE_HALF
	var g1 := SPOT.z + GATE_HALF
	var out := [
		[Vector2(w, n), Vector2(e, n)], [Vector2(e, n), Vector2(e, s)], [Vector2(e, s), Vector2(w, s)],
		[Vector2(w, n), Vector2(w, g0)], [Vector2(w, g1), Vector2(w, s)],
		[Vector2(w, g0), Vector2(w - WING.x, g0 - WING.y)], [Vector2(w, g1), Vector2(w - WING.x, g1 + WING.y)],
	]
	if gate_shut:
		out.append([Vector2(w, g0), Vector2(w, g1)])
	return out


## Where a step from `from` to `to` really ends: never through a rail, sliding along it instead.
static func blocked_step(from: Vector2, to: Vector2, rails: Array, radius: float = RADIUS) -> Vector2:
	var p := to
	for pass_i in 2:
		for r in rails:
			var a: Vector2 = r[0]
			var b: Vector2 = r[1]
			var near := Geometry2D.get_closest_point_to_segment(p, a, b)
			var off := p - near
			var crossed: bool = Geometry2D.segment_intersects_segment(from, p, a, b) != null
			if off.length() >= radius and not crossed:
				continue
			var normal := (b - a).orthogonal().normalized()
			var side := signf(normal.dot(from - a))
			if absf(normal.dot(off.normalized())) < 0.99 and not crossed:
				p = near + off.normalized() * radius     # rounding the end of a rail
			else:
				p = near + normal * (side if side != 0.0 else 1.0) * radius
	return p


## Nobody walks through a tree or a boulder: push a step back out to its edge.
static func around(p: Vector2, things: Array, radius: float = 1.1) -> Vector2:
	for t in things:
		var off := p - (t as Vector2)
		if off.length() < radius:
			p = (t as Vector2) + (off.normalized() if off.length() > 0.001 else Vector2.LEFT) * radius
	return p


static func clamp_roam(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, ROAM.position.x, ROAM.end.x), clampf(p.y, ROAM.position.y, ROAM.end.y))


## Pails from one milking: calm penned cows give two.
static func milk_yield(is_penned: bool, fed: bool = false) -> int:
	return (2 if is_penned else 1) + (1 if fed else 0)


## A loose, calm cow that has not eaten today heads for a stocked trough.
static func wants_trough(fed_day: int, today: int, penned: bool, following: bool, scared: bool) -> bool:
	return fed_day != today and not penned and not following and not scared


## A hungry loose cow shows a "hay?" bubble when you are near and a stocked trough is waiting.
static func hunger_mark(hungry: bool, silo_ready: bool, dist: float) -> String:
	return "hay?" if hungry and silo_ready and dist < 16.0 else ""


## The bubble bobs gently, a hand's width.
static func hunger_bob(t: float) -> float:
	return sin(t * 3.0) * 0.06


## Cows hang about the trough for as long as the little animals' meal, a bit longer.
static func meal_seconds() -> float:
	return HaySilo.EAT_SECONDS * 1.25


static func can_milk(last_day: int, today: int) -> bool:
	return last_day != today


## The gate opens again the morning after a round-up.
static func gate_shut(done_day: int, today: int) -> bool:
	return done_day == today


## The farmer standing by the mouth (either side) gets the gate held open.
static func gate_opens_for(farmer: Vector2) -> bool:
	var w := SPOT.x - PEN_HALF
	var near := Geometry2D.get_closest_point_to_segment(farmer, Vector2(w, SPOT.z - GATE_HALF), Vector2(w, SPOT.z + GATE_HALF))
	return farmer.distance_to(near) < 1.8


static func in_yard(x: float, z: float, pad: float = 0.0) -> bool:
	return x > SPOT.x - PEN_HALF - WING.x - pad and x < SPOT.x + PEN_HALF + 0.8 + pad \
		and absf(z - SPOT.z) < PEN_HALF + 0.8 + pad


# ---------------------------------------------------------------- build

func _ready() -> void:
	name = "CowHerd"
	add_to_group("saveable")
	add_to_group("cow_herd")
	_build_paddock()
	for i in NAMES.size():
		var c := Cow.new()
		c.herd = self
		c.index = i
		c.name = NAMES[i]
		c.interact_radius = 2.2
		c.rig = AnimalRig.make("cow", i)
		c.add_child(c.rig)
		c.add_child(Critter.blob_shadow(0.8))
		c.mark = Art.label("", 130, Color(1.0, 0.95, 0.75))
		c.mark.position.y = 2.05
		c.add_child(c.mark)
		add_child(c)
		var s: Vector2 = STARTS[i]
		c.position = Vector3(s.x, Terrain.height_at(s.x, s.y), s.y)
		c.wander = s
		c.heading = i * 2.1
		c.moo_t = 4.0 + i * 5.0
		cows.append(c)
	_update_sign()


func _build_paddock() -> void:
	var wood := Toon.color(WOOD)
	var dark := Toon.color(WOOD.darkened(0.28))
	var base_y := Terrain.height_at(SPOT.x, SPOT.z)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(PEN_HALF * 2.0, PEN_HALF * 2.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = Toon.color(Color(0.72, 0.58, 0.32), false, false)
	floor_mesh.position = Vector3(SPOT.x, base_y + 0.02, SPOT.z)
	add_child(floor_mesh)
	# Straw scattered on the bedding.
	var straw := Toon.color(Color(0.98, 0.84, 0.4), false, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i in 70:
		var stalk := _box(self, Vector3(0.34, 0.015, 0.035), straw,
			Vector3(SPOT.x + rng.randf_range(-3.2, 3.2), base_y + 0.035, SPOT.z + rng.randf_range(-3.2, 3.2)))
		stalk.rotation.y = rng.randf() * TAU
	for r in walls(false):
		_rail_run(r[0], r[1], base_y, wood, dark)
	# The swinging gate, hinged on the north post.
	_gate = Node3D.new()
	_gate.position = Vector3(SPOT.x - PEN_HALF, base_y, SPOT.z - GATE_HALF)
	add_child(_gate)
	var span := GATE_HALF * 2.0
	for y in [0.35, 0.65, 0.95]:
		_box(_gate, Vector3(0.07, 0.12, span), wood, Vector3(0, y, span * 0.5))
	for k in [0.05, 0.5, 0.95]:
		_box(_gate, Vector3(0.09, 0.9, 0.12), dark, Vector3(0, 0.62, span * k))
	var brace := _box(_gate, Vector3(0.05, 0.09, span * 0.98), dark, Vector3(0.01, 0.65, span * 0.5))
	brace.rotation.x = atan2(0.6, span)
	_gate.rotation.y = _gate_angle
	_gate_body = _wall_body(Vector2(SPOT.x - PEN_HALF, SPOT.z - GATE_HALF), Vector2(SPOT.x - PEN_HALF, SPOT.z + GATE_HALF), base_y)
	_set_gate_solid(false)
	# Water trough and a name board.
	_box(self, Vector3(1.7, 0.4, 0.6), dark, Vector3(SPOT.x + 1.9, base_y + 0.2, SPOT.z - 2.6))
	_box(self, Vector3(1.5, 0.04, 0.42), Toon.color(Color(0.35, 0.7, 0.95), true, false), Vector3(SPOT.x + 1.9, base_y + 0.41, SPOT.z - 2.6))
	_box(self, Vector3(0.14, 1.9, 0.14), dark, Vector3(SPOT.x - PEN_HALF, base_y + 0.95, SPOT.z + GATE_HALF))
	_sign = Art.label("", 48, Color(1.0, 0.92, 0.6))
	_sign.pixel_size = 0.007
	_sign.position = Vector3(SPOT.x - PEN_HALF, base_y + 2.25, SPOT.z + GATE_HALF)
	add_child(_sign)


func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _rail_run(a: Vector2, b: Vector2, base_y: float, wood: Material, dark: Material) -> void:
	var d := b - a
	var length := d.length()
	var mid := (a + b) * 0.5
	var yaw := atan2(d.x, d.y)
	for y in [0.55, 0.95]:
		var rail := _box(self, Vector3(0.08, 0.13, length), wood, Vector3(mid.x, base_y + y, mid.y))
		rail.rotation.y = yaw
	var posts := maxi(1, int(ceil(length / 1.8)))
	for k in posts + 1:
		var p := a + d * (float(k) / posts)
		_box(self, Vector3(0.17, 1.2, 0.17), dark, Vector3(p.x, base_y + 0.6, p.y))
		_box(self, Vector3(0.22, 0.07, 0.22), wood, Vector3(p.x, base_y + 1.22, p.y))
	_wall_body(a, b, base_y)


func _wall_body(a: Vector2, b: Vector2, base_y: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var d := b - a
	box.size = Vector3(0.18, 1.15, d.length())
	shape.shape = box
	body.add_child(shape)
	var mid := (a + b) * 0.5
	body.position = Vector3(mid.x, base_y + 0.58, mid.y)
	body.rotation.y = atan2(d.x, d.y)
	add_child(body)
	return body


func _set_gate_solid(on: bool) -> void:
	(_gate_body.get_child(0) as CollisionShape3D).disabled = not on


# ---------------------------------------------------------------- play

## Standing trees and mine rocks near the meadow (felled and broken ones are no obstacle).
func _obstacles() -> Array:
	var out := []
	var host := get_parent()
	if host == null:
		return out
	for holder in ["Trees", "Rocks"]:
		var h := host.get_node_or_null(holder)
		if h == null:
			continue
		for n in h.get_children():
			if not (n is ChoppableTree or n is MineRock) or n.get("felled") == true or n.get("broken") == true:
				continue
			var p := Vector2((n as Node3D).position.x, (n as Node3D).position.z)
			if ROAM.grow(1.5).has_point(p):
				out.append(p)
	out.append(Vector2(ButterChurn.SPOT.x, ButterChurn.SPOT.z))
	return out


func today() -> int:
	return game.day if game != null else 0


func is_shut() -> bool:
	return gate_shut(roundup_day, today())


func penned_count() -> int:
	var n := 0
	for c in cows:
		if c.penned:
			n += 1
	return n


func prompt(c: Cow, g: GameState) -> String:
	var who: String = NAMES[c.index]
	if c.mood == "bolt":
		return "%s is legging it! Slow down." % who
	if not c.penned and c.follow_t <= 0.0 and g.count("hay") > 0:
		return "[E] Offer %s some hay (she will follow you)" % who
	if can_milk(c.milk_day, g.day):
		if c.squeezes > 0:
			return "[E] Keep milking %s (%d/%d)" % [who, c.squeezes, SQUEEZES]
		return "[E] Milk %s%s" % [who, " (calm: 2 pails)" if c.penned else ""]
	return "[E] Scratch %s behind the ears" % who


func use(c: Cow, g: GameState) -> void:
	var who: String = NAMES[c.index]
	if c.mood == "bolt":
		g.say("%s has no time for you. Walk, don't run." % who)
		return
	if not c.penned and c.follow_t <= 0.0 and g.count("hay") > 0:
		g.remove_item("hay", 1)
		c.follow_t = FOLLOW_FED
		_squash(c)
		_moo(c, 1.15)
		_hearts(c, 5)
		g.say("%s munches the hay and decides you are her person (for a bit)." % who)
		return
	if can_milk(c.milk_day, g.day):
		squeeze(c, g)
		return
	_squash(c)
	_moo(c, 1.0)
	_hearts(c, 4)
	g.say("%s closes her eyes and leans on you. All 600 kilos of her." % who)


## One tug. The third fills the pail, which pops out onto the grass.
func squeeze(c: Cow, g: GameState) -> void:
	if not can_milk(c.milk_day, g.day):
		return
	c.squeezes += 1
	c.wait = 2.0
	c.vel = Vector2.ZERO
	_squash(c)
	var udder := c.position + Vector3(0, 0.45, 0)
	if is_inside_tree():
		Sfx.play_on(c, "splosh", 1.1 + c.squeezes * 0.25)
		FX.burst(c.get_parent(), udder, Color(0.98, 0.98, 0.94), 5 + c.squeezes * 3, 0.07, 2.0, -7.0, "sphere", 55.0)
	if c.squeezes < SQUEEZES:
		return
	c.squeezes = 0
	c.milk_day = g.day
	var n := milk_yield(c.penned, c.fed_day == g.day)
	var host := get_parent()
	if host != null and is_inside_tree():
		var side := Vector3(cos(c.heading), 0, -sin(c.heading))
		for k in n:
			Boulder.spawn_ore(host, g, "cow_milk", udder + side * 0.7, side * (1.6 + k * 0.7) + Vector3(0, 3.4 + k * 0.5, 0), 0.5)
	else:
		g.add_item("cow_milk", n)
	_moo(c, 0.9)
	g.say("A pail of Cow Milk pops out!" if n == 1 else "A contented cow: TWO pails of Cow Milk!")


## The Cowbell: every loose cow within earshot comes along. Returns how many.
func ring(at: Vector3) -> int:
	var n := 0
	for c in cows:
		if c.penned or c.position.distance_to(at) > BELL_RANGE:
			continue
		c.follow_t = FOLLOW_BELL
		c.fear_t = 0.0
		_moo(c, 1.05 + c.index * 0.08)
		n += 1
	if is_inside_tree():
		for i in 3:
			get_tree().create_timer(0.18 * i).timeout.connect(func(): Sfx.play_on(self, "clang", 0.62 + 0.04 * i))
	return n


## A cow has crossed the mouth of the paddock.
func arrive(c: Cow) -> void:
	if c.penned:
		return
	c.penned = true
	c.follow_t = 0.0
	c.fear_t = 0.0
	c.wander = Vector2(SPOT.x + randf_range(-1.5, 1.5), SPOT.z + randf_range(-1.5, 1.5))
	_moo(c, 1.0)
	_hearts(c, 6)
	var n := penned_count()
	if n < cows.size():
		if game != null:
			game.say("%s is in the paddock (%d/%d)." % [NAMES[c.index], n, cows.size()])
	else:
		_finish_roundup()
	_update_sign()


func _finish_roundup() -> void:
	roundup_day = today()
	roundups += 1
	if game != null:
		game.earn(BONUS)
		game.say("ROUND-UP! The gate swings shut on all three. Gran's tin pays $%d. Penned cows give double milk." % BONUS)
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, SPOT + Vector3(0, 2.2, 0), Color(1.0, 0.82, 0.3), 40, 0.13, 5.0, -4.0, "box", 160.0)


## Morning after a round-up: the gate swings open and they wander off again.
func release() -> void:
	_set_gate_solid(false)
	for c in cows:
		if c.penned:
			c.penned = false
			var s: Vector2 = STARTS[c.index]
			c.position = Vector3(s.x, Terrain.height_at(s.x, s.y), s.y)
			c.wander = s
			c.vel = Vector2.ZERO
	_update_sign()


func _update_sign() -> void:
	if _sign != null:
		_sign.text = "Gran's Cows %d/%d%s" % [penned_count(), NAMES.size(), "  - all home!" if penned_count() == NAMES.size() else ""]


func _squash(c: Cow) -> void:
	if not is_inside_tree():
		return
	var tw := c.create_tween()
	tw.tween_property(c.rig, "scale", Vector3(1.09, 0.9, 1.09), 0.08)
	tw.tween_property(c.rig, "scale", Vector3(0.96, 1.05, 0.96), 0.12)
	tw.tween_property(c.rig, "scale", Vector3.ONE, 0.22)


func _moo(c: Cow, pitch: float) -> void:
	c.moo_t = randf_range(9.0, 20.0)
	Sfx.play_on(c, "moo", pitch * (1.0 - 0.08 * c.index))


func _hearts(c: Cow, n: int) -> void:
	if is_inside_tree():
		FX.burst(self, c.position + Vector3(0, 1.7, 0), Color(1.0, 0.42, 0.6), n, 0.11, 1.8, -1.0, "sphere", 60.0)


func _herd_mid(skip: Cow) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for c in cows:
		if c != skip and not c.penned:
			sum += c.flat()
			n += 1
	return sum / n if n > 0 else skip.flat()


func _physics_process(delta: float) -> void:
	if roundup_day >= 0 and not is_shut() and penned_count() == cows.size():
		release()
	var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
	var farmer := Vector2.INF
	var speed := 0.0
	var crouched := false
	if pl != null and game != null and not game.talking:
		farmer = Vector2(pl.global_position.x, pl.global_position.z)
		speed = Vector2(pl.velocity.x, pl.velocity.z).length()
		crouched = bool(pl.get("crouching"))
	for c in cows:
		step(c, delta, farmer, speed, crouched, pl)
	_farmer_flat = farmer
	_farmer_speed = speed
	_farmer_crouch = crouched
	_calf_step(delta)
	# The shut gate lifts its latch for the farmer (nobody gets penned in with the cows).
	var held := not is_shut() or gate_opens_for(farmer)
	_set_gate_solid(not held)
	var want := OPEN_ANGLE if held else 0.0
	_gate_angle = lerpf(_gate_angle, want, minf(1.0, 5.0 * delta))
	_gate.rotation.y = _gate_angle


## Heading to the silo trough, eating there, and giving up when scared or hustled.
func _trough_logic(c: Cow, delta: float) -> void:
	if game == null or not is_inside_tree():
		return
	var scared := c.fear_t > 0.0
	if c.feeding and (scared or c.penned or c.follow_t > 0.0 or not is_instance_valid(c.silo)):
		c.feeding = false
		c.eat_t = 0.0
		if is_instance_valid(c.silo):
			c.silo.cow_abort()
		return
	if not c.feeding:
		if wants_trough(c.fed_day, game.day, c.penned, c.follow_t > 0.0, scared) and c.squeezes == 0:
			var s := get_tree().get_first_node_in_group("hay_silo") as HaySilo
			if s != null and s.cow_can_eat() and s.global_position.distance_to(c.global_position) < 26.0:
				c.silo = s
				c.feeding = true
				c.eat_t = 0.0
				s.cow_begin()
		return
	if c.eat_t > 0.0:
		var prev := c.eat_t
		c.eat_t -= delta
		if int(prev * 2.0) != int(c.eat_t * 2.0):
			_squash(c)
		if c.eat_t <= 0.0:
			c.eat_t = 0.0
			c.feeding = false
			c.fed_day = game.day
			c.silo.cow_done()
			meals += 1
			if calf_due(meals, calf_mum):
				_birth_calf(c)
			_moo(c, 0.95)
			_hearts(c, 5)
			game.say("%s polishes off a trough of hay. Extra milk tomorrow!" % NAMES[c.index])


## One cow, one tick. `farmer` is Vector2.INF when nobody is about.
func step(c: Cow, delta: float, farmer: Vector2, speed: float, crouched: bool, pl: CharacterBody3D = null) -> void:
	var at := c.flat()
	var dist := at.distance_to(farmer) if farmer != Vector2.INF else INF
	c.follow_t = maxf(0.0, c.follow_t - delta)
	c.fear_t = maxf(0.0, c.fear_t - delta)
	c.bump_cd = maxf(0.0, c.bump_cd - delta)
	var react := "calm"
	if not c.penned and c.follow_t <= 0.0 and c.squeezes == 0 and dist < INF:
		react = reaction(dist, speed, crouched)
	if react == "bolt":
		if c.fear_t <= 0.0:
			_moo(c, 1.4)
			c.mark.text = "!!"
		c.fear_t = 1.4
		for m in cows:      # panic spreads through the herd
			if m != c and not m.penned and m.follow_t <= 0.0 and m.flat().distance_to(at) < PANIC_RANGE:
				m.fear_t = maxf(m.fear_t, 1.0)
	var desired := Vector2.ZERO
	var accel := ACCEL
	_trough_logic(c, delta)
	if c.fear_t > 0.0 and farmer != Vector2.INF:
		c.mood = "bolt"
		desired = push_dir(at, farmer, _herd_mid(c)) * BOLT_SPEED
		accel = BOLT_ACCEL
	elif react == "drift":
		c.mood = "drift"
		desired = push_dir(at, farmer, _herd_mid(c)) * DRIFT_SPEED
		c.wander = at + desired
		c.wait = 1.5
	elif c.follow_t > 0.0 and farmer != Vector2.INF:
		c.mood = "follow"
		if dist > 2.0:
			desired = (farmer - at).normalized() * (FOLLOW_SPEED if dist < 8.0 else BOLT_SPEED)
	elif c.feeding and is_instance_valid(c.silo):
		c.mood = "graze"
		var to: Vector3 = c.silo.cow_pos(c.index)
		var gap := Vector2(to.x, to.z) - at
		if gap.length() > 0.5:
			desired = gap.normalized() * FOLLOW_SPEED * 0.7
		elif c.eat_t <= 0.0:
			c.eat_t = meal_seconds()
	else:
		c.mood = "graze"
		c.wait -= delta
		if c.squeezes == 0 and c.wait <= 0.0:
			if at.distance_to(c.wander) < 0.4:
				c.wait = randf_range(3.0, 8.0)
				var reach := 1.8 if c.penned else 3.5
				c.wander = at + Vector2(randf_range(-reach, reach), randf_range(-reach, reach))
				if c.penned:
					c.wander = c.wander.clamp(Vector2(SPOT.x - 2.5, SPOT.z - 2.5), Vector2(SPOT.x + 2.5, SPOT.z + 2.5))
			else:
				desired = (c.wander - at).normalized() * 0.65
	if c.squeezes > 0 and dist > 3.5:
		c.squeezes = 0       # walked off mid-milking
	# Keep their bulk apart.
	for m in cows:
		if m == c:
			continue
		var off := at - m.flat()
		if off.length() < 1.5 and off.length() > 0.001:
			desired += off.normalized() * (1.5 - off.length()) * 1.6
	c.vel = c.vel.move_toward(desired, accel * delta)
	var next := at + c.vel * delta
	next = blocked_step(at, next, walls(is_shut()))
	if c.penned:
		next = next.clamp(Vector2(SPOT.x - PEN_HALF + RADIUS, SPOT.z - PEN_HALF + RADIUS), Vector2(SPOT.x + PEN_HALF - RADIUS, SPOT.z + PEN_HALF - RADIUS))
	else:
		next = clamp_roam(around(next, _obstacles()))
	var moved := next.distance_to(at) / maxf(delta, 0.0001)
	c.position = Vector3(next.x, Terrain.height_at(next.x, next.y), next.y)
	if not c.penned and inside_pen(next, 0.5):
		arrive(c)
	# Turn like something heavy, and lean into it.
	var turn := 0.0
	if c.vel.length() > 0.2:
		var want := atan2(c.vel.x, c.vel.y)
		turn = clampf(wrapf(want - c.heading, -PI, PI), -3.2 * delta, 3.2 * delta)
		c.heading += turn
	c.rotation.y = c.heading
	c.rig.rotation.z = lerpf(c.rig.rotation.z, clampf(-turn / maxf(delta, 0.0001) * moved * 0.012, -0.16, 0.16), minf(1.0, 6.0 * delta))
	c.rig.animate(delta, moved, {"graze": c.mood == "graze" and moved < 0.15 and c.squeezes == 0 and c.wait > 1.0,
		"gallop": moved > 3.8, "happy": c.follow_t > 0.0 or c.squeezes > 0, "call": c.moo_t > 100.0,
		"chew": c.mood == "graze" and moved < 0.15, "alert": c.mood == "drift"})
	c.mark.text = "!!" if c.mood == "bolt" else ("♪" if c.mood == "follow" else "")
	if c.mark.text == "" and game != null and not c.feeding:
		var hs := get_tree().get_first_node_in_group("hay_silo") as HaySilo if is_inside_tree() else null
		var d := farmer.distance_to(c.flat()) if farmer != Vector2.INF else INF
		c.mark.text = hunger_mark(wants_trough(c.fed_day, game.day, c.penned, c.follow_t > 0.0, c.fear_t > 0.0), hs != null and hs.cow_can_eat(), d)
	c.mark.position.y = 2.05 + (hunger_bob(Time.get_ticks_msec() * 0.001 + c.index) if c.mark.text == "hay?" else 0.0)
	if not is_inside_tree() or game == null:
		return
	if game.has_method("water_depth"):
		var tr := MudTracks.trot(c, c.hoof_acc, moved, delta, c.heading, 2.0, c.hoof_n)
		c.hoof_acc = float(tr["acc"])
		if bool(tr["stepped"]):
			c.hoof_n += 1
	c.moo_t -= delta
	if c.moo_t <= 0.0 and dist < 25.0:
		_moo(c, 1.0)
	if moved > 3.0:
		c.thud -= delta * moved
		if c.thud <= 0.0:
			c.thud = 1.3
			FX.burst(self, c.position + Vector3(0, 0.12, 0), Color(0.72, 0.6, 0.42), 5, 0.14, 1.6, -3.0, "box", 80.0)
			if dist < 12.0:
				Sfx.play_on(c, "thud", 0.65)
				game.shake.emit(0.07 * (1.0 - dist / 12.0))
		# Get in the way of a bolting cow and you go flying.
		if pl != null and dist < 1.1 and c.bump_cd <= 0.0 and pl.get("vehicle") == null and pl.get("mount") == null:
			c.bump_cd = 1.5
			var shove := (farmer - next).normalized()
			pl.velocity += Vector3(shove.x * 7.0, 4.0, shove.y * 7.0)
			game.shake.emit(0.45)
			Sfx.play_on(c, "boing", 0.6)
			game.say("Moo-ved out of the way, you were not.")


# ---------------------------------------------------------------- calf

func _birth_calf(mum: Cow) -> void:
	calf_mum = mum.index
	_make_calf(mum.flat() + Vector2(0.0, 1.2))
	_moo(mum, 1.6)
	_hearts(mum, 8)
	game.say("A wobbly little calf stumbles out behind %s! She trails her everywhere." % NAMES[mum.index])


func _make_calf(at: Vector2) -> void:
	if calf != null:
		return
	calf = Node3D.new()
	calf.name = "Calf"
	calf_rig = AnimalRig.make("cow", 1)
	calf_rig.scale = Vector3.ONE * 0.55
	calf.add_child(calf_rig)
	calf_shadow = Critter.blob_shadow(0.5)
	calf.add_child(calf_shadow)
	add_child(calf)
	_calf_pos = at
	_calf_prev = at
	calf.position = Vector3(at.x, Terrain.height_at(at.x, at.y), at.y)


func _calf_step(delta: float) -> void:
	if calf == null or calf_mum < 0 or calf_mum >= cows.size():
		return
	var m := cows[calf_mum]
	var want := calf_target(m.flat(), m.heading, sin(Time.get_ticks_msec() * 0.0007))
	var gap := _calf_pos.distance_to(want)
	var sp := calf_speed(gap)
	if gap > 0.001:
		_calf_pos += (want - _calf_pos).normalized() * minf(sp * delta, gap)
	_calf_pos = around(blocked_step(_calf_prev, _calf_pos, walls(is_shut())), _obstacles(), 0.6)
	var moved := _calf_pos.distance_to(_calf_prev) / maxf(delta, 0.0001)
	var face := _calf_pos - _calf_prev
	if face.length() > 0.002:
		calf.rotation.y = lerp_angle(calf.rotation.y, atan2(face.x, face.y), minf(1.0, 8.0 * delta))
	_calf_prev = _calf_pos
	calf.position = Vector3(_calf_pos.x, Terrain.height_at(_calf_pos.x, _calf_pos.y), _calf_pos.y)
	calf_rig.animate(delta, moved, {"gallop": moved > 3.8, "happy": moved > 0.5})
	var wob := calf_wobble(Time.get_ticks_msec() * 0.001, moved)
	calf_rig.rotation.z = lerpf(calf_rig.rotation.z, wob.x, minf(1.0, 10.0 * delta))
	var skip := 0.0
	if _farmer_flat != Vector2.INF:
		skip = calf_frolic(Time.get_ticks_msec() * 0.001, _calf_pos.distance_to(_farmer_flat), _farmer_speed, _farmer_crouch)
	_nuzzle_cd -= delta
	_nuzzle_age += delta
	if _farmer_flat != Vector2.INF and calf_nuzzle(_calf_pos.distance_to(_farmer_flat), _farmer_speed, _nuzzle_cd):
		_nuzzle_cd = NUZZLE_GAP
		_nuzzle_age = 0.0
		Sfx.play_on(calf, "moo", 1.7)
		FX.burst(self, calf.position + Vector3(0, 0.9, 0), Color(1.0, 0.42, 0.6), 4, 0.1, 1.6, -1.0, "sphere", 60.0)
	_startle_cd -= delta
	_startle_age += delta
	if _farmer_flat != Vector2.INF and calf_startle(_calf_pos.distance_to(_farmer_flat), _farmer_speed, _startle_cd):
		_startle_cd = STARTLE_GAP
		_startle_age = 0.0
		Sfx.play_on(calf, "moo", 2.1)
		FX.burst(self, calf.position + Vector3(0, 1.1, 0), Color(1.0, 0.9, 0.3), 5, 0.1, 1.8, -1.0, "sphere", 60.0)
		for o in calf_startle_ring(6, 0.5):
			FX.burst(self, calf.position + Vector3(o.x, 0.05, o.y), Color(0.62, 0.52, 0.38), 2, 0.07, 1.0, -1.0, "sphere", 80.0)
	skip += calf_startle_hop(_startle_age)
	calf_rig.rotation.x = lerpf(calf_rig.rotation.x, calf_nuzzle_pitch(_nuzzle_age), minf(1.0, 18.0 * delta))
	_trail_cd -= delta
	var trail := calf_trail_puff(moved, _trail_cd)
	if trail > 0:
		_trail_cd = TRAIL_GAP
		FX.burst(self, calf.position + Vector3(0, 0.05, 0), Color(0.6, 0.5, 0.36), trail, 0.06, 0.8, -1.0, "sphere", 80.0)
	_breath_cd -= delta
	if game != null:
		var br := calf_breath_puff(calf_chill(game.sun_amount(), Weather.is_wet(game.weather())), moved, _breath_cd)
		if br > 0:
			_breath_cd = BREATH_GAP
			FX.burst(self, calf.position + Vector3(0, 0.62, 0.42).rotated(Vector3.UP, calf.rotation.y), Color(0.95, 0.97, 1.0, 0.7), br, 0.05, 0.5, 0.3, "sphere", 40.0)
	var prev_h := calf_rig.position.y
	calf_rig.position.y = lerpf(calf_rig.position.y, wob.y + skip, minf(1.0, 20.0 * delta))
	var sq := calf_stretch((calf_rig.position.y - prev_h) / maxf(delta, 0.0001))
	calf_rig.scale = calf_rig.scale.lerp(Vector3.ONE * 0.55 * sq, minf(1.0, 25.0 * delta))
	if calf_shadow != null:
		calf_shadow.scale = Vector3.ONE * calf_shadow_scale(calf_rig.position.y)
	var dust := calf_landing_puff(prev_h, calf_rig.position.y)
	if dust > 0:
		FX.burst(self, calf.position + Vector3(0, 0.06, 0), Color(0.62, 0.52, 0.38), dust, 0.1, 1.2, -1.5, "sphere", 80.0)


# ---------------------------------------------------------------- save

func to_dict() -> Dictionary:
	var list := []
	for c in cows:
		list.append({"x": c.position.x, "z": c.position.z, "penned": c.penned, "milk_day": c.milk_day, "fed_day": c.fed_day})
	return {"roundup_day": roundup_day, "roundups": roundups, "meals": meals, "calf_mum": calf_mum, "cows": list}


func from_dict(d: Dictionary) -> void:
	roundup_day = int(d.get("roundup_day", -1))
	roundups = int(d.get("roundups", 0))
	meals = int(d.get("meals", 0))
	calf_mum = int(d.get("calf_mum", -1))
	var list: Array = d.get("cows", [])
	for i in cows.size():
		var c := cows[i]
		var e: Dictionary = list[i] if i < list.size() else {}
		var s: Vector2 = STARTS[i]
		c.penned = bool(e.get("penned", false))
		c.milk_day = int(e.get("milk_day", -1))
		c.fed_day = int(e.get("fed_day", -1))
		c.feeding = false
		c.eat_t = 0.0
		var x := float(e.get("x", s.x))
		var z := float(e.get("z", s.y))
		c.position = Vector3(x, Terrain.height_at(x, z), z)
		c.wander = Vector2(x, z)
		c.vel = Vector2.ZERO
		c.follow_t = 0.0
		c.fear_t = 0.0
		c.squeezes = 0
	if calf_mum >= 0 and calf_mum < cows.size():
		var mp := cows[calf_mum].flat()
		_make_calf(mp + Vector2(0.0, 1.6))
		_calf_pos = mp + Vector2(0.0, 1.6)
		_calf_prev = _calf_pos
	_set_gate_solid(is_shut())
	_gate_angle = 0.0 if is_shut() else OPEN_ANGLE
	_gate.rotation.y = _gate_angle
	_update_sign()
