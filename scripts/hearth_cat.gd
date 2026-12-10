class_name HearthCat
extends Interactable
## Gran's old tabby, who turns up the moment there is a lit hearth with a rug in front of it.
## She curls on the rug and breathes; walk close and she lifts her head, stretches and purrs, then
## flops back down once you leave her be. A purring cat is worth one more comfort in the room.
## Feed her a fish (or Kipper Crunchies) once a day and next morning she has left you a present
## on the rug: Stardew's pets bring gifts, Gran's cat brings whatever she found in the night.

const WAKE_DIST := 1.7
const SETTLE_SECS := 4.0
const STRETCH_SECS := 1.6
const CAT_COMFORT := 1
const FOLLOW_SEE := 7.0
const FOLLOW_GAP := 1.3
const LEASH := 4.5
const FUR := Color(0.86, 0.55, 0.28)
const STRIPE := Color(0.55, 0.3, 0.14)
const BELLY := Color(0.96, 0.9, 0.8)

enum Mode { CURLED, STRETCH, SITTING }

## What she will eat, best first (the treat, then the cheapest fish in your pockets).
const FOODS := ["cat_treat", "minnow", "river_perch", "carp", "trout", "pike", "golden_carp"]
const EAT_SECS := 2.4
## Overnight presents: ordinary ones after any fish, better ones after the treat (or a fancy fish).
const GIFTS_PLAIN := ["pinecone", "goose_feather", "copper_ore", "ball_of_yarn"]
const GIFTS_FANCY := ["ball_of_yarn", "gem", "fossil_sock", "honey_calcite"]

var mode: int = Mode.CURLED
var mode_t := 0.0
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _zzz_t := 2.0
var _t := 0.0
var _home := Vector3.ZERO
var walking := false
var eat_t := 0.0
var _nom_t := 0.0
var _gift_day := -999   ## the day the gift check last ran
var _bowl: CatBowlSpot = null   ## a filled Cat Bowl she is heading for
var _bowl_look := 0.0


## Pure (tested): she lives where a lit fire has a rug within reach.
static func lives_here(lit: bool, rug_near: bool) -> bool:
	return lit and rug_near


## Pure (tested): the next mode from this one, the time spent in it and how far the farmer is.
static func next_mode(mode_now: int, t_in: float, dist: float) -> int:
	if dist < WAKE_DIST:
		return Mode.STRETCH if mode_now == Mode.CURLED else (Mode.SITTING if mode_now == Mode.STRETCH and t_in > STRETCH_SECS else mode_now)
	if mode_now == Mode.STRETCH:
		return Mode.SITTING if t_in > STRETCH_SECS else Mode.STRETCH
	if mode_now == Mode.SITTING and t_in > SETTLE_SECS:
		return Mode.CURLED
	return mode_now


## Pure (tested): comfort of a room once the cat is counted in.
static func comfort_with_cat(base: int, has_cat: bool) -> int:
	return mini(base + (CAT_COMFORT if has_cat else 0), CosyRules.MAX_COMFORT)


## Pure (tested): breathing scale (a slow rise and fall, quicker when awake).
static func breath(t: float, awake: bool) -> float:
	return 1.0 + (0.045 if not awake else 0.025) * sin(t * (2.2 if not awake else 3.4))


## Pure (tested): where the cat trots to. Within her leash of the rug she pads after a farmer who
## is close but not petting-close; farther away (or in reach) she heads home / stays put.
## Stops FOLLOW_GAP short of the farmer so she never trips them.
static func follow_target(home: Vector3, cat: Vector3, player: Vector3) -> Vector3:
	var d_pl := cat.distance_to(player)
	var d_home_pl := home.distance_to(player)
	if d_home_pl > FOLLOW_SEE or d_home_pl > LEASH + FOLLOW_SEE * 0.5:
		return home
	if d_pl <= FOLLOW_GAP:
		return cat
	var want := cat + (player - cat).normalized() * (d_pl - FOLLOW_GAP)
	var off := want - home
	off.y = 0.0
	if off.length() > LEASH:
		want = home + off.normalized() * LEASH
	want.y = home.y
	return want


## Pure (tested): what you would feed her from these pockets ("" = nothing she eats).
static func food_to_offer(inv: Dictionary) -> String:
	for f in FOODS:
		if int(inv.get(f, 0)) > 0:
			return f
	return ""


## Pure (tested): one meal a day.
static func can_feed(fed_day: int, day: int) -> bool:
	return fed_day != day


## Pure (tested): a present is waiting once a night has passed since she ate.
static func gift_due(fed_day: int, day: int, food: String) -> bool:
	return food != "" and fed_day >= 0 and day > fed_day


## Pure (tested): the present she leaves. Roll is 0..1; a treat or a fancy fish buys a better one.
static func gift_for(food: String, roll: float) -> String:
	var fancy := food in ["cat_treat", "trout", "pike", "golden_carp"]
	var table: Array = GIFTS_FANCY if fancy else GIFTS_PLAIN
	return table[clampi(int(clampf(roll, 0.0, 0.999) * table.size()), 0, table.size() - 1)]


## Pure (tested): where she stands to eat from a bowl: just on her rug's side of it.
static func bowl_stand(bowl: Vector3, home: Vector3) -> Vector3:
	var off := home - bowl
	off.y = 0.0
	if off.length() < 0.01:
		off = Vector3.BACK
	return bowl + off.normalized() * 0.32


## Pure (tested): pace of her walk, a trot while the farmer is moving off, a stroll near home.
static func walk_speed(dist_to_target: float) -> float:
	return clampf(0.6 + dist_to_target * 0.8, 0.6, 2.6)


func _ready() -> void:
	_home = global_position
	interact_radius = 1.3
	_build()


## Her rug spot (the place she curls up, follows you from and walks home to).
func set_home(at: Vector3) -> void:
	_home = at


func home() -> Vector3:
	return _home


func get_prompt(game: GameState) -> String:
	if eat_t > 0.0:
		return "Nom nom nom..."
	var food := food_to_offer(game.inventory)
	if food != "" and can_feed(game.cat_fed_day, game.day):
		return "[E] Feed Gran's cat: %s" % game.item_name(food)
	if not can_feed(game.cat_fed_day, game.day):
		return "[E] Scratch behind her ears (she's had her dinner)"
	return "[E] Scratch behind her ears (she'd love a fish)"


func interact(game: GameState) -> void:
	var food := food_to_offer(game.inventory)
	mode = Mode.SITTING
	mode_t = 0.0
	if eat_t > 0.0:
		return
	if food != "" and can_feed(game.cat_fed_day, game.day):
		game.remove_item(food, 1)
		game.cat_fed_day = game.day
		game.cat_food = food
		eat_t = EAT_SECS
		_nom_t = 0.0
		Sfx.play_on(self, "pickup", 0.7)
		game.say("She sniffs the %s, then wolfs it down. Purring like a tractor." % game.item_name(food))
		return
	Sfx.play_on(self, "blip", 2.0)
	FX.float_text(self, global_position + Vector3(0, 0.8, 0), "purrrr", Color(1.0, 0.75, 0.8))
	FX.burst(self, global_position + Vector3(0, 0.6, 0), Color(1.0, 0.5, 0.6), 5, 0.07, 0.8, -0.3, "sphere", 60.0)


## The morning after a meal she leaves a present on the rug beside her.
func _deliver_gift() -> void:
	var g := get_node_or_null("/root/Game") as GameState
	if g != null:
		_gift_day = g.day
	if g == null or not gift_due(g.cat_fed_day, g.day, g.cat_food) or get_parent() == null:
		return
	var id := gift_for(g.cat_food, randf())
	g.cat_food = ""
	var at := global_position + global_basis.z * 0.45 + Vector3(0, 0.3, 0)
	var p := Boulder.spawn_ore(get_parent(), g, id, at, Vector3(0, 1.6, 0) + global_basis.z * 0.8, 0.4)
	if p != null:
		p.set_meta("cat_gift", true)
	FX.float_text(self, at + Vector3(0, 0.6, 0), "a present!", Color(1.0, 0.85, 0.5))
	g.say("Gran's cat has left you something on the rug: %s. She looks very pleased with herself." % g.item_name(id))


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m


func _blob(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 14
	s.rings = 8
	_blob(_body, s, FUR, Vector3(0, 0.16, 0), Vector3(0.46, 0.3, 0.58))
	_blob(_body, s, BELLY, Vector3(0.0, 0.1, 0.12), Vector3(0.3, 0.14, 0.34))
	for i in 3:
		_blob(_body, s, STRIPE, Vector3(0, 0.3 - i * 0.002, -0.12 + i * 0.12), Vector3(0.36, 0.03, 0.07))
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.2, 0.3)
	_body.add_child(_head)
	_blob(_head, s, FUR, Vector3.ZERO, Vector3(0.28, 0.25, 0.26))
	var ear := CylinderMesh.new()
	ear.top_radius = 0.0
	ear.bottom_radius = 0.06
	ear.height = 0.12
	ear.radial_segments = 4
	for sgn in [-1.0, 1.0]:
		_blob(_head, ear, FUR, Vector3(0.09 * sgn, 0.13, -0.02))
		var eye := _blob(_head, s, Color(0.1, 0.1, 0.1), Vector3(0.065 * sgn, 0.03, 0.115), Vector3(0.05, 0.02, 0.03))
		eye.name = "Eye"
	_blob(_head, s, Color(0.95, 0.6, 0.62), Vector3(0, -0.02, 0.13), Vector3(0.04, 0.03, 0.03))
	_tail = Node3D.new()
	_tail.position = Vector3(0.0, 0.12, -0.26)
	_body.add_child(_tail)
	var cap := CapsuleMesh.new()
	cap.radius = 0.045
	cap.height = 0.5
	var tl := _blob(_tail, cap, FUR, Vector3(0.14, 0.0, 0.0))
	tl.rotation = Vector3(0, 0, PI * 0.5)


func _process(delta: float) -> void:
	_t += delta
	mode_t += delta
	var g := get_node_or_null("/root/Game") as GameState
	if g != null and g.day != _gift_day:
		_deliver_gift()
	_look_for_bowl(g, delta)
	if eat_t > 0.0:
		eat_t -= delta
		mode_t = 0.0
		_nom_t -= delta
		if _nom_t <= 0.0:
			_nom_t = 0.6
			FX.float_text(self, global_position + Vector3(0, 0.6, 0), "nom", Color(1.0, 0.9, 0.7))
		if eat_t <= 0.0:
			FX.burst(self, global_position + Vector3(0, 0.6, 0), Color(1.0, 0.5, 0.6), 8, 0.08, 1.0, -0.3, "sphere", 60.0)
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	var d := global_position.distance_to(pl.global_position) if pl != null else 99.0
	var nm := next_mode(mode, mode_t, d)
	if nm != mode:
		mode = nm
		mode_t = 0.0
		if mode == Mode.STRETCH:
			Sfx.play_on(self, "blip", 1.7)
	_walk(delta, pl)
	pose(delta, d, pl)


## Once a second: is there a filled bowl near her rug and has she not eaten today? Off she goes.
func _look_for_bowl(g: GameState, delta: float) -> void:
	if _bowl != null and (not is_instance_valid(_bowl) or _bowl.food == ""):
		_bowl = null
	_bowl_look -= delta
	if g == null or _bowl != null or eat_t > 0.0 or _bowl_look > 0.0 or not is_inside_tree():
		return
	_bowl_look = 1.0
	for n in get_tree().get_nodes_in_group("cat_bowl"):
		var b := n as CatBowlSpot
		if b != null and CatBowlSpot.cat_wants(b.food, g.cat_fed_day, g.day, b.global_position.distance_to(_home)):
			_bowl = b
			mode = Mode.SITTING
			mode_t = 0.0
			FX.float_text(self, global_position + Vector3(0, 0.8, 0), "mrrow?", Color(1.0, 0.9, 0.7))
			Sfx.play_on(self, "blip", 1.9)
			return


## At the bowl: she eats it as if you had fed her by hand (one meal a day, present tomorrow).
func _eat_from_bowl() -> void:
	var g := get_node_or_null("/root/Game") as GameState
	var food := _bowl.eaten()
	_bowl = null
	if g == null or food == "":
		return
	g.cat_fed_day = g.day
	g.cat_food = food
	eat_t = EAT_SECS
	_nom_t = 0.0
	Sfx.play_on(self, "pickup", 0.7)


func _walk(delta: float, pl: Node3D) -> void:
	if _bowl != null and eat_t <= 0.0:
		var spot := bowl_stand(_bowl.global_position, _home)
		var dvb := spot - global_position
		dvb.y = 0.0
		mode_t = 0.0
		if dvb.length() < 0.06:
			walking = false
			var face := _bowl.global_position - global_position
			rotation.y = atan2(face.x, face.z)
			_eat_from_bowl()
			return
		walking = true
		global_position += dvb.normalized() * minf(walk_speed(dvb.length()) * delta, dvb.length())
		rotation.y = lerp_angle(rotation.y, atan2(dvb.x, dvb.z), 1.0 - exp(-8.0 * delta))
		return
	if eat_t > 0.0 or mode == Mode.CURLED or mode == Mode.STRETCH or pl == null:
		walking = false
		return
	# Only once she is up and sitting does she pad after you.
	var tgt := follow_target(_home, global_position, pl.global_position)
	var dv := tgt - global_position
	dv.y = 0.0
	walking = dv.length() > 0.08
	if not walking:
		return
	mode_t = 0.0   # busy: she does not curl up mid-stroll
	var step := minf(walk_speed(dv.length()) * delta, dv.length())
	global_position += dv.normalized() * step
	rotation.y = lerp_angle(rotation.y, atan2(dv.x, dv.z), 1.0 - exp(-8.0 * delta))


func pose(delta: float, dist: float, pl: Node3D) -> void:
	var awake := mode != Mode.CURLED
	var k := 1.0 - exp(-8.0 * delta)
	var br := breath(_t, awake)
	var stretch := 0.0
	if mode == Mode.STRETCH:
		stretch = sin(clampf(mode_t / STRETCH_SECS, 0.0, 1.0) * PI)   # arches up and back
	var target_sc := Vector3(1.0 - 0.1 * stretch, br, 1.0 + 0.3 * stretch)
	if mode == Mode.SITTING:
		target_sc = Vector3(0.9, 1.5 * br, 0.95)
	_body.scale = _body.scale.lerp(target_sc, k)
	var head_up := 0.0 if mode == Mode.CURLED else (0.14 if mode == Mode.SITTING else 0.1)
	if eat_t > 0.0:   # head down in the dish, bobbing as she chews
		head_up = -0.08 + absf(sin(_t * 9.0)) * 0.04
	_head.position.y = lerpf(_head.position.y, 0.2 + head_up, k)
	if pl != null and awake and eat_t <= 0.0:
		var to := pl.global_position - global_position
		var yaw := atan2(to.x, to.z) - global_rotation.y
		_head.rotation.y = lerp_angle(_head.rotation.y, clampf(wrapf(yaw, -PI, PI), -1.0, 1.0), k)
	else:
		_head.rotation.y = lerp_angle(_head.rotation.y, 0.0, k)
	if walking:   # trot: body bobs, tail up
		_body.position.y = absf(sin(_t * 12.0)) * 0.03
	else:
		_body.position.y = lerpf(_body.position.y, 0.0, k)
	_tail.rotation.y = sin(_t * (4.0 if awake else 0.9)) * (0.5 if awake else 0.12)
	for e in _head.get_children():
		if e.name.begins_with("Eye"):
			(e as Node3D).scale.y = 0.2 if mode == Mode.CURLED else 1.0   # eyes shut while curled
	if mode == Mode.CURLED:
		_zzz_t -= delta
		if _zzz_t <= 0.0:
			_zzz_t = 3.2
			FX.float_text(self, global_position + Vector3(0, 0.7, 0), "z z", Color(0.8, 0.85, 1.0))
	elif mode == Mode.SITTING and fmod(_t, 2.6) < delta:
		FX.float_text(self, global_position + Vector3(0, 0.9, 0), "mrrp", Color(1.0, 0.9, 0.7))
