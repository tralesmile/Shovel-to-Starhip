class_name TrufflePig
extends Interactable
## Pigsley, the farm's truffle pig. Offer her three bits of veg to win her over. After that
## she sniffs out a buried truffle every morning: she trots in snuffling zig-zags (the "?" over
## her head gets more excited as she nears it), stops, digs with flying soil, and pops the
## truffle out as a physical pick-up. Follow her, or just wait. Every seventh-ish day it is gold.

const HOME := Vector3(-17.0, 0.0, 6.5)
const TAME_AT := 3
const WANDER := 3.5          ## metres she potters from home when idle
const MIN_R := 5.0
const MAX_R := 11.0
const DIG_TIME := 3.2
const PROUD_TIME := 2.2
const WALLOW_WET := 0.35     ## ground wetness at which she flops down in a puddle
const MUD_RATE := 0.2        ## mud gained per second while rolling
const WALLOW_MAX_S := 9.0
const SHAKE_TIME := 0.8
const TRUFFLE_VEG := ["carrot", "turnip", "tomato"]

var game: GameState
var rig: AnimalRig
var state := "idle"
var t := 0.0
var _hoof_acc := 0.0
var _hoof_n := 0
var _target := HOME
var _wait := 1.0
var _mark: Label3D
var _spot := Vector2.ZERO
var _spot_day := -999
var _dig_fx := 0.0
var _snuffle := 0.0
var _mound: MeshInstance3D
var _mound_day := -1
var _heading := 0.0
var _speed_now := 0.0


## Pure (tested): she is a friend once she has been offered enough veg.
## Pure (tested): does she want a roll in the muck? Wet ground and not yet caked.
static func wants_wallow(ground_wet: float, mud: float) -> bool:
	return ground_wet >= WALLOW_WET and mud < 0.9


## Pure (tested): rolling adds mud, dry weather slowly flakes it off (gone in a day and a half).
static func mud_step(mud: float, rolling: bool, ground_wet: float, delta: float) -> float:
	if rolling:
		return minf(1.0, mud + MUD_RATE * delta)
	if ground_wet < WALLOW_WET:
		return maxf(0.0, mud - delta / (GameState.DAY_LENGTH * 1.5))
	return mud


## Pure (tested): a mud-caked pig digs up to 30% quicker (cool skin, happy pig).
static func dig_time_for(mud: float) -> float:
	return DIG_TIME * (1.0 - 0.3 * clampf(mud, 0.0, 1.0))


static func mud_line(mud: float) -> String:
	if mud >= 0.9:
		return "Pigsley is caked in glorious mud."
	if mud > 0.4:
		return "Pigsley is decently muddy."
	return "Pigsley is clean and slightly offended by it."


static func is_tamed(fed: int) -> bool:
	return fed >= TAME_AT


## Pure (tested): which pockets item she accepts, or "".
static func veg_in(inv: Dictionary) -> String:
	for id in TRUFFLE_VEG:
		if int(inv.get(id, 0)) > 0:
			return id
	return ""


## Pure (tested): today's buried truffle, always MIN_R..MAX_R metres from home, same all day.
static func truffle_spot(day: int, home: Vector2) -> Vector2:
	var a := fposmod(float(day) * 2.399963 + 0.7, TAU)     # golden angle: no day repeats the last
	var r := MIN_R + fposmod(float(day) * 0.618034, 1.0) * (MAX_R - MIN_R)
	return home + Vector2(cos(a), sin(a)) * r


## Pure (tested): about one day in ten the truffle is golden.
static func is_golden(day: int) -> bool:
	return posmod(day * 7 + 3, 10) == 0


## Pure (tested): what her "?" says as she closes in on the truffle.
static func sniff_mark(dist: float) -> String:
	if dist > 10.0:
		return "?"
	if dist > 4.0:
		return "sniff?"
	if dist > 1.2:
		return "sniff sniff!"
	return "!!"


## Pure (tested): zig-zag sideways offset (metres) while following a scent, dying out as she nears.
static func zig(time: float, dist: float) -> float:
	return sin(time * 2.1) * clampf(dist * 0.12, 0.0, 1.4)


## Pure (tested): next dirt-puff gap while digging gets quicker as the hole deepens.
static func dig_gap(progress: float) -> float:
	return lerpf(0.42, 0.18, clampf(progress, 0.0, 1.0))


## Pure (tested): the truffle she turns up.
static func truffle_id(day: int) -> String:
	return "golden_truffle" if is_golden(day) else "truffle"


## Pure-ish (tested): water, tarmac, the player's house and the silo are no place to dig.
static func blocked(p: Vector2) -> bool:
	if Terrain.height_at(p.x, p.y) < -0.2:
		return true
	if absf(p.y - CarPhysics.ROAD_Z) < CarPhysics.ROAD_ASPHALT_HALF + 1.5:
		return true
	if p.distance_to(Vector2(-13.0, -2.0)) < 6.0 or HaySilo.in_yard(p.x, p.y):
		return true
	return false


## Today's truffle spot, nudged round the compass until it is on dry land.
static func dry_spot(day: int) -> Vector2:
	var home := Vector2(HOME.x, HOME.z)
	var p := truffle_spot(day, home)
	var k := 0
	while blocked(p) and k < 24:
		k += 1
		p = home + (p - home).rotated(0.5 * k)
	return p


func _ready() -> void:
	name = "TrufflePig"
	interact_radius = 2.4
	rig = AnimalRig.make("pig")
	rig.scale = Vector3.ONE * 0.7
	add_child(rig)
	_mark = Art.label("", 130, Color(1.0, 0.85, 0.6))
	_mark.position.y = 1.35
	add_child(_mark)
	position = Vector3(HOME.x, Terrain.height_at(HOME.x, HOME.z), HOME.z)
	_target = HOME
	_spot_day = -999


func tamed() -> bool:
	return game != null and is_tamed(game.pig_fed)


func get_prompt(g: GameState) -> String:
	var veg := veg_in(g.inventory)
	if not tamed():
		if veg != "":
			return "[E] Offer %s to the pig (%d/%d)" % [GameState.ITEMS[veg]["name"], g.pig_fed, TAME_AT]
		return "A pink pig eyes your pockets (needs %d veg to trust you: %d so far)" % [TAME_AT, g.pig_fed]
	if state == "sniff":
		return "Pigsley is on the scent! Follow her."
	if state == "dig":
		return "Dig, Pigsley, dig!"
	if g.pig_dug_day == g.day:
		return "[E] Scratch Pigsley (she has dug today's truffle)"
	if state == "wallow":
		return "Pigsley is wallowing. Do not disturb."
	return "[E] Scratch Pigsley (" + mud_line(g.pig_mud).to_lower() + ")"


func interact(g: GameState) -> void:
	if not tamed():
		var veg := veg_in(g.inventory)
		if veg == "":
			g.say("Pigsley sniffs your empty hands and sighs through her snout.")
			return
		g.remove_item(veg, 1)
		g.pig_fed += 1
		_happy()
		if tamed():
			g.say("Pigsley is yours! Each morning she will hunt a truffle. Follow the snuffling.")
		else:
			g.say("Pigsley scoffs it down. Oink! (%d/%d)" % [g.pig_fed, TAME_AT])
		return
	_happy()
	g.say("Pigsley leans into the scratch and falls over a little.")


func _happy() -> void:
	Sfx.play_on(self, "happy", 0.7)
	FX.burst(self, global_position + Vector3(0, 0.9, 0), Color(1.0, 0.5, 0.65), 5, 0.1, 1.8, -1.0, "sphere", 60.0)


func _set_state(s: String) -> void:
	state = s
	t = 0.0
	_dig_fx = 0.0


func _process(delta: float) -> void:
	if game == null:
		return
	t += delta
	if _spot_day != game.day:
		_spot_day = game.day
		_spot = dry_spot(game.day)
	_show_mound()
	var moved := 0.0
	var graze := false
	match state:
		"idle":
			moved = _idle(delta)
			if tamed() and game.pig_dug_day != game.day:
				_set_state("sniff")
			elif tamed() and wants_wallow(game.ground_wet, game.pig_mud) and t > 3.0:
				_set_state("wallow")
				Sfx.play_on(self, "happy", 0.6)
		"sniff":
			var dist := Vector2(global_position.x - _spot.x, global_position.z - _spot.y).length()
			if game.pig_dug_day == game.day:
				_set_state("idle")
			elif dist < 0.7:
				_set_state("dig")
				Sfx.play_on(self, "happy", 1.3)
			else:
				var to := Vector3(_spot.x - global_position.x, 0, _spot.y - global_position.z).normalized()
				var side := Vector3(to.z, 0, -to.x) * zig(t, dist)
				var want := (to + side * 0.9).normalized()
				moved = _walk_dir(delta, want, 2.6 if dist > 1.5 else 1.4)
				_snuffle -= delta
				graze = _snuffle < 0.0 and _snuffle > -0.7
				if _snuffle < -0.7:
					_snuffle = 1.2
				if graze and int((t + delta) * 6.0) != int(t * 6.0):
					Sfx.play_on(self, "rustle", 1.7)
				_mark.text = sniff_mark(dist)
		"dig":
			graze = true
			_dig_fx -= delta
			if _dig_fx <= 0.0:
				_dig_fx = dig_gap(t / dig_time_for(game.pig_mud))
				Sfx.play_on(self, "dig", 1.5 + t * 0.1)
				var dirt := Color(0.38, 0.26, 0.16)
				FX.burst(self, global_position + Vector3(sin(rotation.y) * 0.45, 0.1, cos(rotation.y) * 0.45), dirt, 6, 0.09, 3.2, -9.0, "box", 40.0)
			rig.position.x = sin(t * 38.0) * 0.015
			if t >= dig_time_for(game.pig_mud):
				_unearth()
		"wallow":
			game.pig_mud = mud_step(game.pig_mud, true, game.ground_wet, delta)
			var settle := minf(1.0, t / 0.5)
			rig.rotation.z = lerpf(rig.rotation.z, 1.35 * settle * (1.0 if int(t / 2.2) % 2 == 0 else -1.0), minf(1.0, 4.0 * delta))
			rig.position.y = -0.18 * settle
			rig.position.x = sin(t * 11.0) * 0.03
			_dig_fx -= delta
			if _dig_fx <= 0.0:
				_dig_fx = randf_range(0.18, 0.34)
				var mud_c := Color(0.36, 0.25, 0.16)
				FX.burst(self, global_position + Vector3(randf_range(-0.3, 0.3), 0.15, randf_range(-0.3, 0.3)), mud_c, 4, 0.1, 2.4, -8.0, "sphere", 40.0)
				Sfx.play_on(self, "rustle", randf_range(0.55, 0.8))
			if int(t * 1.7) != int((t - delta) * 1.7):
				Sfx.play_on(self, "happy", randf_range(0.5, 0.75))
			_mark.text = "~ mud ~" if game.pig_mud < 1.0 else "SPA DAY"
			if game.pig_mud >= 1.0 or not wants_wallow(game.ground_wet, 0.0) or t > WALLOW_MAX_S:
				_set_state("shake")
		"shake":
			rig.rotation.z = lerpf(rig.rotation.z, 0.0, minf(1.0, 12.0 * delta))
			rig.position.y = lerpf(rig.position.y, 0.0, minf(1.0, 12.0 * delta))
			rig.rotation.y = sin(t * 46.0) * 0.45 * maxf(0.0, 1.0 - t / SHAKE_TIME)
			if int(t * 18.0) != int((t - delta) * 18.0):
				var dir := Vector3(cos(t * 40.0), 0.4, sin(t * 40.0))
				FX.burst(self, global_position + Vector3(0, 0.6, 0) + dir * 0.3, Color(0.36, 0.25, 0.16), 3, 0.08, 3.6, -9.0, "box", 50.0)
			if t >= SHAKE_TIME:
				rig.rotation.y = 0.0
				game.say(mud_line(game.pig_mud) + " Squee!")
				_set_state("idle")
		"proud":
			rig.position.y = absf(sin(t * 8.0)) * 0.22 * maxf(0.0, 1.0 - t / PROUD_TIME)
			rotation.y += delta * 5.0 * maxf(0.0, 1.0 - t / PROUD_TIME)
			if t >= PROUD_TIME:
				rig.position.y = 0.0
				_set_state("idle")
	if state != "sniff":
		_mark.text = {"dig": "...", "proud": "TA-DA!", "wallow": _mark.text, "shake": "BRRRR"}.get(state, "")
	if state != "dig" and state != "wallow":
		rig.position.x = 0.0
	if state != "wallow" and state != "shake":
		rig.rotation.z = lerpf(rig.rotation.z, 0.0, minf(1.0, 10.0 * delta))
		if state != "proud":
			game.pig_mud = mud_step(game.pig_mud, false, game.ground_wet, delta)
	rig.set_mud(game.pig_mud)
	_speed_now = lerpf(_speed_now, moved, minf(1.0, 8.0 * delta))
	if state != "wallow" and state != "dig":
		var r := MudTracks.trot(self, _hoof_acc, moved, delta, rotation.y, 0.9, _hoof_n)
		_hoof_acc = r["acc"]
		if r["stepped"]:
			_hoof_n += 1
	rig.animate(delta, _speed_now, {"graze": graze or state == "dig", "happy": state == "proud"})


func _idle(delta: float) -> float:
	_wait -= delta
	var to := _target - global_position
	to.y = 0
	if to.length() < 0.5:
		if _wait <= 0.0:
			var a := randf() * TAU
			_target = HOME + Vector3(cos(a), 0, sin(a)) * randf_range(0.8, WANDER)
			_wait = randf_range(2.0, 5.0)
		return 0.0
	return _walk_dir(delta, to.normalized(), 1.5)


func _walk_dir(delta: float, dir: Vector3, speed: float) -> float:
	_heading = lerp_angle(_heading, atan2(dir.x, dir.z), minf(1.0, 6.0 * delta))
	rotation.y = _heading
	global_position += dir * speed * delta
	global_position.y = Terrain.height_at(global_position.x, global_position.z)
	return speed


func _unearth() -> void:
	game.pig_dug_day = game.day
	var id := truffle_id(game.day)
	var host := get_parent()
	if host != null:
		var at := global_position + Vector3(sin(rotation.y) * 0.5, 0.35, cos(rotation.y) * 0.5)
		Boulder.spawn_ore(host, game, id, at, Vector3(randf_range(-0.8, 0.8), 4.4, randf_range(-0.8, 0.8)), 0.5)
	FX.burst(self, global_position + Vector3(0, 0.3, 0.4), Color(0.38, 0.26, 0.16), 14, 0.11, 4.0, -9.0, "box", 50.0)
	if id == "golden_truffle":
		FX.burst(self, global_position + Vector3(0, 0.8, 0.4), Color(1.0, 0.85, 0.25), 12, 0.08, 3.0, -2.0, "sphere", 80.0, true)
	Sfx.play_on(self, "happy", 1.0)
	game.say("Pigsley unearths a %s! Squee!" % GameState.ITEMS[id]["name"])
	_set_state("proud")


## A disturbed patch of earth where today's truffle came out.
func _show_mound() -> void:
	var show_it := game.pig_dug_day == game.day
	if not show_it:
		if _mound != null:
			_mound.visible = false
		return
	if _mound == null:
		_mound = MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.55
		m.height = 0.3
		_mound.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.3, 0.2, 0.12)
		_mound.material_override = mat
		_mound.top_level = true
		add_child(_mound)
	if _mound_day != game.day:
		_mound_day = game.day
		_mound.global_position = Vector3(_spot.x, Terrain.height_at(_spot.x, _spot.y) - 0.04, _spot.y)
	_mound.visible = true
