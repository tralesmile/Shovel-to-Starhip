class_name Boar
extends Node3D
## Sir Snortsalot, the grumpy wild boar. Follow his hoofprints to today's wallow. He roots
## about until you disturb him, then paws the ground (the lane on the grass shows where he
## is going), and charges. Side-step it and bait him into something solid: he sees stars and
## every hit counts double. Wear down his grit and he drops his snack hoard and sulks off.
## Nobody gets hurt - you get launched, he gets embarrassed.

const LANE := preload("res://scripts/shaders/charge_lane.gdshader")
const LAIRS := [Vector2(-44, -20), Vector2(24, -48), Vector2(44, -3), Vector2(-46, -44)]
const GRIT := 4
const NOTICE := 8.5
const GIVE_UP := 24.0         ## get this far away and he forgets you
const LEASH := 17.0           ## he never strays further than this from the wallow
const ALERT_TIME := 0.7
const PAW_TIME := 1.25
const LOCK_AT := 0.35         ## seconds before the charge when his aim stops following you
const CHARGE_SPEED := 11.5
const CHARGE_RUN := 14.0      ## metres
const OVERSHOOT := 4.0        ## he thunders this far past where you stood
const SKID_TIME := 0.9
const STUN_TIME := 3.8
const GLOAT_TIME := 1.7
const FLOP_TIME := 2.6
const SULK_TIME := 4.5
const LURE_RANGE := 16.0      ## metres from the wallow that bait still tempts him
const HIT_RADIUS := 0.78
const TOSS_REACH := 0.95
const CLEAR_HEIGHT := 0.8     ## feet this high above the ground sail right over him

signal defeated()

var game: GameState
var state := "root"
var t := 0.0                  ## time in the current state
var grit := GRIT
var lair := Vector2.ZERO
var heading := 0.0
var charge_dir := Vector3.FORWARD
var charge_left := 0.0
var run := 0.0
var rig: AnimalRig
var tracks: BoarTracks
var _target := Vector3.ZERO
var _wait := 1.0
var _lane: MeshInstance3D
var _shadow: Node3D
var _lane_mat: ShaderMaterial
var _stars: Node3D
var _mark: Label3D
var _fx_t := 0.0
var _day := -999
var _flinch := 0.0
var _tossed := false
var _told_trail := false
var _roll := 0.0
var luring := false           ## off to a bait pile: too busy to look around much
var _bite_t := 2.0


## Pure (tested): which wallow he picks on a given day.
static func lair_index(day: int) -> int:
	return posmod(day * 7 + 3, LAIRS.size())


## Pure (tested): is he in the world today? Beaten means gone until tomorrow.
static func is_out(day: int, beaten_day: int) -> bool:
	return beaten_day != day


## Pure (tested): how close you can get before he takes offence.
static func notice_range(crouched: bool, cover: bool, sprinting: bool) -> float:
	if crouched:
		return NOTICE * (0.3 if cover else 0.5)
	return NOTICE * (1.35 if sprinting else 1.0)


## Pure (tested): grit knocked off by a hit. Seeing stars doubles it; a flop or a sulk takes none.
static func grit_cost(s: String, kind: String) -> int:
	if s == "defeated" or s == "sulk" or s == "gone":
		return 0
	if s == "stunned":
		return 2
	return 1 if kind != "swing" else 0   # a swing at an alert boar just bounces off


## Pure (tested): does the charge catch someone? `rel` = target - boar, `dir` = charge heading.
static func charge_catches(rel: Vector3, dir: Vector3) -> bool:
	if rel.y > CLEAR_HEIGHT or rel.y < -1.4:
		return false
	var along := rel.x * dir.x + rel.z * dir.z
	var across := absf(rel.x * dir.z - rel.z * dir.x)
	return along > -0.3 and along < 1.15 and across < TOSS_REACH


## Pure (tested): how far a charge at someone `dist` away runs.
static func charge_length(dist: float) -> float:
	return clampf(dist + OVERSHOOT, 7.0, CHARGE_RUN)


## Pure (tested): where you land up after being tossed: forwards, off to your side, and up.
static func toss_velocity(rel: Vector3, dir: Vector3) -> Vector3:
	var side := Vector3(dir.z, 0, -dir.x)
	if side.dot(rel) < 0.0:
		side = -side
	return dir * 6.0 + side * 3.0 + Vector3(0, 7.5, 0)


## Pure (tested): the hoard he leaves behind. roll_a, roll_b in 0..1.
static func drops(roll_a: float, roll_b: float, stunned_finish: bool) -> Array:
	var d: Array = [{"item": "truffle", "amount": 2 if roll_a < 0.5 else 3}, {"item": "boar_bristle", "amount": 1}]
	if stunned_finish:
		d.append({"item": "boar_bristle", "amount": 1})   # a clean finish earns a spare
	if roll_b < 0.2:
		d.append({"item": "golden_truffle", "amount": 1})
	return d


func _ready() -> void:
	add_to_group("boar")
	name = "Boar"
	rig = AnimalRig.make("boar")
	add_child(rig)
	_shadow = Critter.blob_shadow(0.7)
	add_child(_shadow)
	_mark = Art.label("", 150, Color(1.0, 0.85, 0.2))
	_mark.position.y = 1.85
	add_child(_mark)
	_stars = Node3D.new()
	_stars.position = Vector3(0, 1.35, 0.55)
	add_child(_stars)
	for i in 4:
		var s := Art.label("*", 160, Color(1.0, 0.88, 0.2) if i % 2 == 0 else Color.WHITE)
		_stars.add_child(s)
	_stars.visible = false
	_lane = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.0)
	_lane.mesh = pm
	_lane_mat = ShaderMaterial.new()
	_lane_mat.shader = LANE
	_lane.material_override = _lane_mat
	_lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lane.top_level = true
	_lane.visible = false
	add_child(_lane)
	tracks = BoarTracks.new()
	tracks.top_level = true
	add_child(tracks)
	refresh_day()


## Move to today's wallow (or stay away if already beaten today).
func refresh_day() -> void:
	if game == null:
		return
	_day = game.day
	var i := lair_index(game.day)
	lair = LAIRS[i]
	tracks.lay(lair, game.day * 31 + i)
	position = Vector3(lair.x, Critter.ground_y(lair.x, lair.y), lair.y)
	heading = randf() * TAU
	grit = GRIT
	_set_state("root" if is_out(game.day, game.boar_beaten_day) else "gone")


func _set_state(s: String) -> void:
	state = s
	t = 0.0
	_lane.visible = s == "paw"
	_stars.visible = s == "stunned"
	visible = true
	rig.visible = s != "gone"
	_mark.text = {"alert": "!", "paw": "!!", "gloat": "HA!", "sulk": "hmph."}.get(s, "")
	_mark.modulate = Color(1.0, 0.35, 0.2) if s == "paw" else Color(1.0, 0.85, 0.2)
	_shadow.visible = s != "gone"
	if s == "root":
		_roll = 0.0
	if s == "paw":
		Sfx.play_on(self, "grind", 1.7)


func can_be_hit() -> bool:
	return state in ["root", "alert", "paw", "charge", "skid", "stunned", "gloat"]


## Arrow / pebble test against his barrel and head.
func hit_by(p: Vector3) -> bool:
	var f := Vector3(sin(heading), 0, cos(heading))
	var mid := global_position + Vector3(0, 0.6, 0)
	return p.distance_to(mid - f * 0.15) < HIT_RADIUS or p.distance_to(mid + f * 0.55) < HIT_RADIUS * 0.7


## `kind` is "arrow", "swing" or "ram". Returns the grit it knocked off.
func take_hit(g: GameState, kind: String, from_vel: Vector3 = Vector3.ZERO) -> int:
	if not can_be_hit():
		return 0
	var cost := grit_cost(state, kind)
	var at := global_position + Vector3(0, 0.8, 0)
	_flinch = 0.3
	if cost == 0:
		g.say("BOINK. It bounces off. Arrows work - or get him seeing stars first.")
		Sfx.play_on(self, "boing", 0.8)
		_provoke()
		return 0
	var was_stunned := state == "stunned"
	grit = maxi(0, grit - cost)
	FX.burst(get_parent(), at, Color(0.4, 0.26, 0.18), 12, 0.09, 3.0, -7.0, "box", 150.0)
	_float_text("BONK x2!" if cost > 1 else "BONK!", Color(1.0, 0.85, 0.2) if cost > 1 else Color.WHITE)
	Sfx.play_on(self, "honk", 0.42)
	if grit <= 0:
		_defeat(g, was_stunned, from_vel)
	else:
		g.say("Sir Snortsalot's grit: %s%s" % ["#".repeat(grit), "-".repeat(GRIT - grit)])
		_provoke()
	return cost


func _provoke() -> void:
	if state == "root":
		_set_state("alert")


func _float_text(text: String, col: Color) -> void:
	var l := Art.label(text, 110, col)
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(0, 1.7, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _defeat(g: GameState, stunned_finish: bool, from_vel: Vector3) -> void:
	g.boar_beaten_day = g.day
	g.boar_wins += 1
	_set_state("defeated")
	var side := signf(from_vel.x * cos(heading) - from_vel.z * sin(heading))
	_roll = side if side != 0.0 else 1.0
	g.say("Sir Snortsalot flops over, legs in the air. He surrenders his snack hoard!")
	g.shake.emit(0.45)
	FX.hit_stop(get_tree(), 0.8)
	Sfx.play_on(self, "thud", 0.6)
	var list := drops(randf(), randf(), stunned_finish)
	var k := 0
	for d in list:
		for n in int(d["amount"]):
			var item := WoodLog.new()
			item.game = g
			item.item_id = d["item"]
			item.chunk_color = WoodLog.drop_color(item.item_id)
			get_parent().add_child(item)
			var a := k * 2.39
			item.global_position = global_position + Vector3(cos(a) * 0.35, 1.1 + 0.12 * k, sin(a) * 0.35)
			item.linear_velocity = Vector3(cos(a) * 2.2, 3.8, sin(a) * 2.2)
			item.angular_velocity = Vector3(sin(a) * 5.0, 3.0, cos(a) * 5.0)
			k += 1
	FX.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.78, 0.68, 0.5), 22, 0.2, 3.6, -2.5, "sphere", 160.0)
	defeated.emit()


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _process(delta: float) -> void:
	if game == null:
		return
	if game.day != _day or (state == "gone" and is_out(game.day, game.boar_beaten_day)):
		refresh_day()   # a new morning, or a New Game started over
	var pl := _player()
	_hint_trail(pl)
	if state == "gone":
		return
	step(delta, pl)


func _hint_trail(pl: Node3D) -> void:
	if _told_trail or state == "gone" or pl == null:
		return
	if tracks.near_trail(pl.global_position):
		_told_trail = true
		game.say("Fresh hoofprints! Something big and snorty went that way... (they darken as you get closer)")


## One tick of his little brain (also driven directly by tests and the screenshot director).
func step(delta: float, pl: Node3D) -> void:
	t += delta
	_flinch = maxf(0.0, _flinch - delta)
	_fx_t -= delta
	var pose := {}
	var speed := 0.0
	var to := Vector3.ZERO
	var dist := INF
	if pl != null:
		to = pl.global_position - global_position
		dist = Vector2(to.x, to.z).length()
	if pl != null and state in ["alert", "paw", "skid", "gloat"] and dist > GIVE_UP:
		grit = GRIT
		_set_state("root")
	match state:
		"root":
			speed = _root_about(delta, pose)
			if pl != null and dist < _notice_for(pl) and absf(to.y) < 3.0:
				_set_state("alert")
				game.say("SNORT! Sir Snortsalot has noticed you. Be ready to jump aside!")
				Sfx.play_on(self, "honk", 0.38)
		"alert":
			pose = {"alert": true}
			_face(to, delta, 8.0)
			if t >= ALERT_TIME:
				_set_state("paw")
		"paw":
			pose = {"ram": true, "happy": true}
			if t < PAW_TIME - LOCK_AT:
				_face(to, delta, 7.0)
				charge_left = charge_length(dist)
			charge_dir = Vector3(sin(heading), 0, cos(heading))
			_draw_lane()
			# Scrape, scrape: dirt kicked back and steam from both nostrils.
			if _fx_t <= 0.0:
				_fx_t = 0.28
				var back := -charge_dir
				FX.burst(get_parent(), global_position + back * 0.5 + Vector3(0, 0.1, 0), Color(0.55, 0.4, 0.24), 8, 0.09, 2.8, -7.0, "box", 60.0)
				FX.burst(get_parent(), global_position + charge_dir * 1.0 + Vector3(0, 0.55, 0), Color(1, 1, 1, 0.75), 5, 0.11, 1.0, 0.6, "sphere", 80.0)
				Sfx.play_on(self, "dig", 0.8)
			if t >= PAW_TIME:
				run = charge_left
				_tossed = false
				_set_state("charge")
				Sfx.play_on(self, "honk", 0.5)
		"charge":
			speed = lerpf(5.0, CHARGE_SPEED, clampf(t / 0.35, 0.0, 1.0))
			pose = {"ram": true, "gallop": true}
			_charge_step(speed * delta, pl)
		"skid":
			pose = {"alert": t > 0.45}
			var glide := maxf(0.0, 1.0 - t / 0.4) * 4.0
			if glide > 0.0:
				_move(charge_dir * glide * delta)
				if _fx_t <= 0.0:
					_fx_t = 0.07
					FX.burst(get_parent(), global_position + charge_dir * 0.4 + Vector3(0, 0.1, 0), Color(0.76, 0.66, 0.48), 6, 0.13, 1.6, -1.5, "sphere", 100.0)
			else:
				_face(to, delta, 6.0)
			if t >= SKID_TIME:
				_set_state("paw")
		"stunned":
			for i in _stars.get_child_count():
				var a := t * 5.0 + i * TAU / _stars.get_child_count()
				(_stars.get_child(i) as Node3D).position = Vector3(cos(a) * 0.5, sin(a * 2.0) * 0.08, sin(a) * 0.5)
			if t >= STUN_TIME:
				game.say("He shakes it off, even grumpier.")
				_set_state("paw")
		"gloat":
			pose = {"happy": true, "alert": true, "call": t < 0.8}
			rig.position.y = absf(sin(t * 9.0)) * 0.18 * maxf(0.0, 1.0 - t / GLOAT_TIME)
			if t >= GLOAT_TIME:
				rig.position.y = 0.0
				_set_state("paw")
		"defeated":
			pose = {"flap": 0.0, "happy": false}
			speed = 5.0 if t < FLOP_TIME * 0.75 else 0.0   # trotting thin air
			if t >= FLOP_TIME:
				_set_state("sulk")
		"sulk":
			speed = 2.6
			var away := Vector3(lair.x, global_position.y, lair.y) * 1.6 - global_position
			_face(away, delta, 4.0)
			_move(Vector3(sin(heading), 0, cos(heading)) * speed * delta)
			var left := clampf((SULK_TIME - t) / 1.2, 0.0, 1.0)
			scale = Vector3.ONE * maxf(left, 0.05)
			if t >= SULK_TIME:
				scale = Vector3.ONE
				FX.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(1, 1, 1), 12, 0.16, 2.0, -1.0, "sphere", 180.0)
				_set_state("gone")
				return
	# Defeat roll: onto his back, then back onto his feet as he leaves.
	var want_roll := _roll * PI * 0.92 if state == "defeated" else 0.0
	rig.rotation.z = lerp_angle(rig.rotation.z, want_roll, minf(1.0, 9.0 * delta))
	var lift := sin(absf(rig.rotation.z) * 0.5) * 1.15 if state == "defeated" else 0.0
	if state != "gloat":
		rig.position.y = lift
	rig.position.x = sin(_flinch * 70.0) * _flinch * 0.25
	var droop := 0.55 if state == "stunned" else 0.0
	rig.rotation.x = lerpf(rig.rotation.x, 0.1 if state == "skid" and t < 0.4 else 0.0, minf(1.0, 10.0 * delta))
	rotation.y = heading
	rig.animate(delta, speed, pose)
	if droop > 0.0 and rig.neck != null:
		rig.neck.rotation.x = droop + sin(t * 7.0) * 0.12
		rig.head.rotation.z = sin(t * 5.0) * 0.35
	elif rig.head != null:
		rig.head.rotation.z = 0.0


func _notice_for(pl: Node3D) -> float:
	var crouched := bool(pl.get("crouching")) if pl.get("crouching") != null else false
	var cover := bool(pl.get("in_cover")) if pl.get("in_cover") != null else false
	var sprinting := false
	if pl is CharacterBody3D:
		sprinting = Vector2((pl as CharacterBody3D).velocity.x, (pl as CharacterBody3D).velocity.z).length() > 6.0
	if pl.get("vehicle") != null:
		return 0.0
	return notice_range(crouched, cover, sprinting) * (0.65 if luring else 1.0)


func _face(dir: Vector3, delta: float, rate: float) -> void:
	if Vector2(dir.x, dir.z).length() > 0.1:
		heading = lerp_angle(heading, atan2(dir.x, dir.z), minf(1.0, rate * delta))


func _move(step_v: Vector3) -> void:
	position += step_v
	position.y = Critter.ground_y(position.x, position.z)


func _root_about(delta: float, pose: Dictionary) -> float:
	var tempted := _go_to_bait(delta, pose)
	if tempted >= 0.0:
		return tempted
	if _wait > 0.0:
		_wait -= delta
		pose["graze"] = true
		pose["chew"] = true
		if _fx_t <= 0.0:
			_fx_t = 0.5
			var f := Vector3(sin(heading), 0, cos(heading))
			FX.burst(get_parent(), global_position + f * 1.05 + Vector3(0, 0.1, 0), Color(0.36, 0.23, 0.12), 6, 0.08, 2.0, -8.0, "box", 70.0)
		return 0.0
	var to := _target - position
	to.y = 0.0
	if to.length() < 0.3:
		_wait = randf_range(1.5, 4.0)
		var a := randf() * TAU
		_target = Vector3(lair.x + cos(a) * randf_range(0.4, 2.4), position.y, lair.y + sin(a) * randf_range(0.4, 2.0))
		return 0.0
	_face(to, delta, 5.0)
	_move(to.normalized() * 1.1 * delta)
	return 1.1


## Pure (tested): will a bait pile `from_lair` metres from his wallow tempt him over?
static func takes_bait(from_lair: float) -> bool:
	return from_lair <= LURE_RANGE


## A bait pile within temptation range: trot over, plant your snout and munch.
func _go_to_bait(delta: float, pose: Dictionary) -> float:
	var bait: BaitSpot = null
	if is_inside_tree():
		bait = BaitSpot.nearest(get_tree(), Vector3(lair.x, 0, lair.y), LURE_RANGE)
	if bait == null:
		luring = false
		return -1.0
	if not luring:
		luring = true
		_bite_t = 2.0
		game.say("Sir Snortsalot's snout twitches... TURNIPS!")
	var to := bait.global_position - position
	to.y = 0.0
	if to.length() > 1.45:
		_face(to, delta, 5.0)
		_move(to.normalized() * 2.0 * delta)
		return 2.0
	_face(to, delta, 6.0)
	pose["graze"] = true
	pose["chew"] = true
	pose["happy"] = true
	_bite_t -= delta
	if _bite_t <= 0.0:
		_bite_t = 1.8
		bait.bite(game)
	return 0.0


## One slice of the charge: catch the farmer, flatten crates, and stop dead on anything solid.
func _charge_step(dist: float, pl: Node3D) -> void:
	var f := charge_dir
	if _fx_t <= 0.0:
		_fx_t = 0.07
		FX.burst(get_parent(), global_position - f * 0.5 + Vector3(0, 0.12, 0), Color(0.72, 0.6, 0.4), 6, 0.15, 2.0, -3.0, "sphere", 70.0)
	if pl != null and not _tossed and pl.get("vehicle") == null and pl.get("soapbox") == null:
		var rel := pl.global_position - global_position
		if charge_catches(rel, f):
			_tossed = true
			if pl.has_method("boar_toss"):
				pl.boar_toss(toss_velocity(rel, f))
			_set_state("gloat")
			return
		if rel.y > CLEAR_HEIGHT and Vector2(rel.x, rel.z).length() < 1.1:
			_tossed = true
			_float_text("OLE!", Color(0.5, 1.0, 0.6))
	for n in get_tree().get_nodes_in_group("smashable"):
		var c := n as PropCrate
		if c != null and GoatRam.in_front(global_position, heading, c.global_position, 1.3):
			c.game = game
			for i in PropCrate.HITS_TO_SMASH:
				if c.smash_hit():
					break
	var bonk := _obstacle_ahead(dist)
	if not bonk.is_empty():
		_crash(bonk["collider"])
		return
	_move(f * dist)
	run -= dist
	var off := Vector2(position.x - lair.x, position.z - lair.y)
	if run <= 0.0 or off.length() > LEASH:
		_set_state("skid")


## Something solid (not the ground, not the farmer) right in front of the snout?
func _obstacle_ahead(dist: float) -> Dictionary:
	if not is_inside_tree():
		return {}
	var space := get_world_3d().direct_space_state
	var side := Vector3(charge_dir.z, 0, -charge_dir.x)
	for off in [0.0, 0.32, -0.32]:
		var a: Vector3 = global_position + Vector3(0, 0.65, 0) + side * off
		var q := PhysicsRayQueryParameters3D.create(a, a + charge_dir * (0.9 + dist))
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var col: Object = hit["collider"]
		if col is Terrain or col is CharacterBody3D or col is PropCrate or (hit["normal"] as Vector3).y > 0.6:
			continue
		if col is RigidBody3D and (col as RigidBody3D).mass < 12.0:
			(col as RigidBody3D).sleeping = false
			(col as RigidBody3D).apply_central_impulse((charge_dir * 6.0 + Vector3(0, 3.0, 0)) * (col as RigidBody3D).mass)
			continue
		return hit
	return {}


## Face, meet tree.
func _crash(col: Object) -> void:
	_set_state("stunned")
	_float_text("CRUNCH!", Color(1.0, 0.7, 0.2))
	var snout := global_position + charge_dir * 0.9 + Vector3(0, 0.6, 0)
	FX.burst(get_parent(), snout, Color(1.0, 0.9, 0.3), 12, 0.1, 4.0, -5.0, "box", 160.0)
	FX.hit_stop(get_tree(), 0.6)
	Sfx.play_on(self, "crunch", 0.8)
	var pl := _player()
	if pl != null and pl.global_position.distance_to(global_position) < 18.0:
		game.shake.emit(0.4)
	if col is Node and (col as Node).get_parent() is ChoppableTree:
		((col as Node).get_parent() as ChoppableTree).shake_tree(game)
	game.say("CRUNCH! He's seeing stars - hits count DOUBLE!")
	_move(-charge_dir * 0.35)


func _draw_lane() -> void:
	var fill := clampf(t / (PAW_TIME * 0.7), 0.0, 1.0)
	var length := maxf(charge_left, 1.0)
	var mid := global_position + charge_dir * (length * 0.5 + 0.7)
	mid.y = Critter.ground_y(mid.x, mid.z) + 0.07
	(_lane.mesh as PlaneMesh).size = Vector2(1.9, length)
	# PlaneMesh UV.y grows towards +Z, so +Z points back at the boar.
	_lane.global_transform = Transform3D(Basis(Vector3.UP, heading + PI), mid)
	_lane_mat.set_shader_parameter("fill", fill)
	_lane_mat.set_shader_parameter("locked", 1.0 if t >= PAW_TIME - LOCK_AT else 0.0)
	_lane_mat.set_shader_parameter("length_m", length)
