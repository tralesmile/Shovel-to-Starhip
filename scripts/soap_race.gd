class_name SoapRace
extends Interactable
## Gran's Backfield Derby. [E] at the race board wheels your home-built ride to the grid;
## rival carts (real Soapbox bodies with AI drivers) line up beside you. Gates, boost pads,
## slipstream, rocket starts, a ghost of your best run, medals, cash and new cups.

enum State { IDLE, COUNTDOWN, RACING, FINISHED }

const BOARD_POS := Vector3(12.5, 0.0, 34.6)
const HOLO := preload("res://scripts/shaders/holo_part.gdshader")
const COUNTDOWN := 3.2
const LINGER := 8.0            ## how long rivals hang about after you finish
const PLAYER_TOUGHNESS := 1.5

var game: GameState
var course: RaceCourse
var hud: RaceHud
var state: int = State.IDLE
var cup := 0                   ## the cup being raced
var chosen := -1               ## cup picked on the board (-1 = newest unlocked)
var clock := 0.0
var count_t := 0.0
var finish_t := 0.0
var racer: Soapbox             ## the player's cart
var rivals: Array = []         ## {ride, cfg, s, progress, time, stuck, off, pads, bar}
var gate := 0                  ## gates passed so far
var splits: Array = []
var progress := 0.0
var track_s := 0.0
var draft := 0.0
var autopilot := false         ## tests and screenshots: the AI drives your cart too
var _prev := Vector2.ZERO
var _held := -1.0              ## seconds the pedal has been down during the countdown
var _flood := 0.0
var _pad_cd := [0.0, 0.0, 0.0]
var _stuck := 0.0
var _off := 0.0
var _rec: Array = []
var _rec_t := 0.0
var _ghost: Node3D
var _ghost_frames: Array = []
var _ghost_splits: Array = []
var _drafted := false
var _last_count := 99
var result: Dictionary = {}


func _ready() -> void:
	name = "SoapRace"
	process_physics_priority = 10   # after the farmer, so the autopilot has the last word
	interact_radius = 2.4
	position = BOARD_POS
	if game == null:
		game = get_node_or_null("/root/Game") as GameState
	_build_board()
	hud = RaceHud.new()
	hud.visible = false
	add_child(hud)
	if game != null:
		game.built_loaded.connect(abort)


func _build_board() -> void:
	for x in [-1.0, 1.0]:
		var post := Art.box(Vector3(0.13, 2.1, 0.13), Art.WOOD)
		post.position = Vector3(x, 1.05, 0)
		add_child(post)
	var board := Art.box(Vector3(2.3, 1.1, 0.1), Color(0.12, 0.24, 0.2))
	board.position = Vector3(0, 1.55, 0)
	add_child(board)
	var frame := Art.box(Vector3(2.45, 0.12, 0.16), Color(0.86, 0.26, 0.18))
	frame.position = Vector3(0, 2.15, 0)
	add_child(frame)
	for face in [-1.0, 1.0]:
		var l := Art.label("DERBY SIGN-UP\nbring your own wheels", 50, Color(0.96, 0.95, 0.86))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.position = Vector3(0, 1.55, 0.07 * face)
		l.rotation.y = 0.0 if face > 0.0 else PI
		add_child(l)
	var cup_top := Art.cylinder(0.22, 0.1, 0.28, Color(1.0, 0.78, 0.18), 12)
	cup_top.position = Vector3(0, 2.5, 0)
	add_child(cup_top)
	var stem := Art.cylinder(0.05, 0.12, 0.16, Color(0.9, 0.66, 0.14), 10)
	stem.position = Vector3(0, 2.29, 0)
	add_child(stem)


func _is_entry(target) -> bool:
	return target == self or target is DerbyPost


func picked_cup() -> int:
	var top := int(game.race_record["unlocked"])
	return top if chosen < 0 else mini(chosen, top)


func cycle_cup() -> void:
	var top := int(game.race_record["unlocked"])
	chosen = (picked_cup() + 1) % (top + 1)


func get_prompt(_game: GameState) -> String:
	if state == State.COUNTDOWN or state == State.RACING or game == null:
		return ""
	if SoapDesign.count_of(game.soap_design, "seat") == 0:
		return "Derby: build a ride at Gran's Soapbox Garage first"
	var c := picked_cup()
	var e := RaceRules.cup_entry(game.race_record, c)
	var text := "[E] Race the %s  (%d laps, 1st wins $%d)" % [RaceRules.CUPS[c]["name"], RaceRules.LAPS, RaceRules.CUPS[c]["purse"][0]]
	if float(e["best"]) > 0.0:
		text += "  best %s" % RaceRules.format_time(float(e["best"]))
		if int(e["medal"]) > 0:
			text += " (%s)" % RaceRules.MEDAL_NAMES[int(e["medal"])]
	else:
		text += "  gold under %s" % RaceRules.format_time(RaceRules.CUPS[c]["medals"][0])
	if int(game.race_record["unlocked"]) > 0:
		text += "  |  [Q] other cup"
	return text


func interact(_game: GameState) -> void:
	start(picked_cup())


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null


func _garage() -> SoapGarage:
	return get_tree().get_first_node_in_group("soap_garage") as SoapGarage


## Wheel the cart to the grid, seat the farmer and start the lights.
func start(which: int) -> bool:
	if state == State.COUNTDOWN or state == State.RACING:
		return false
	if SoapDesign.count_of(game.soap_design, "seat") == 0:
		game.say("You need a ride with a Bathtub Seat. Try Gran's Soapbox Garage.")
		return false
	var pl := _player()
	var garage := _garage()
	if garage == null or (pl != null and not pl.is_on_foot_and_free()):
		return false
	_clear_race()
	cup = clampi(which, 0, RaceRules.CUPS.size() - 1)
	var slot := RaceRules.grid_slot(0)
	var at: Vector2 = slot["pos"]
	racer = garage.spawn_ride(Vector3(at.x, 0.0, at.y), slot["yaw"])
	if racer == null:
		return false
	if pl != null and not pl.enter_soapbox(racer):
		return false
	racer.driven = true
	racer.autopilot = autopilot
	racer.crash_toughness = PLAYER_TOUGHNESS
	racer.freeze = true
	course.tidy_bales()
	var list: Array = RaceRules.CUPS[cup]["rivals"]
	for i in list.size():
		rivals.append(_spawn_rival(list[i], RaceRules.grid_slot(i + 1)))
	state = State.COUNTDOWN
	count_t = COUNTDOWN
	clock = 0.0
	gate = 0
	splits = []
	progress = -float(slot["back"])
	track_s = slot["s"]
	_prev = at
	_held = -1.0
	_flood = 0.0
	draft = 0.0
	_drafted = false
	_stuck = 0.0
	_off = 0.0
	_rec = []
	_rec_t = 0.0
	_pad_cd = [0.0, 0.0, 0.0]
	_last_count = 99
	result = {}
	var e := RaceRules.cup_entry(game.race_record, cup)
	_ghost_frames = (e["ghost"] as Array).duplicate()
	_ghost_splits = (e["splits"] as Array).duplicate()
	_make_ghost(e["design"])
	hud.visible = true
	hud.card.visible = false
	course.show_next_gate(0)
	course.set_lamps(0)
	var names: PackedStringArray = []
	for cfg in list:
		names.append(cfg["name"])
	game.say("%s! Against %s. Press the pedal just before GREEN. [E] gives up." % [RaceRules.CUPS[cup]["name"], " and ".join(names)])
	return true


func _spawn_rival(cfg: Dictionary, slot: Dictionary) -> Dictionary:
	var r := Soapbox.new()
	r.name = "Rival_%s" % str(cfg["name"]).replace(" ", "_")
	r.design = RaceRules.design_for(cfg["build"])
	r.unbreakable = true
	get_parent().add_child(r)
	r.seat_spot.remove_from_group("interactable")
	var at: Vector2 = slot["pos"]
	r.place_at(Vector3(at.x, 0.0, at.y), slot["yaw"])
	r.driven = true
	r.freeze = true
	_seat_driver(r, cfg)
	return {"ride": r, "cfg": cfg, "s": float(slot["s"]), "progress": -float(slot["back"]), "time": -1.0,
		"stuck": 0.0, "pads": [0.0, 0.0, 0.0]}


## A townsperson sat in the bathtub, with a floating name.
func _seat_driver(r: Soapbox, cfg: Dictionary) -> void:
	var seat_local := r.global_transform.affine_inverse() * r.seat_transform()
	var path: String = Models.CHAR + str(cfg["model"])
	if ResourceLoader.exists(path):
		var m := Models.put(r, path, seat_local.origin + Vector3(0, -0.06, 0), Npc.MODEL_SCALE, 0.0)
		var found := m.find_children("*", "AnimationPlayer", true, false)
		if not found.is_empty():
			var anim: AnimationPlayer = found[0]
			if anim.has_animation("Sit_Chair_Idle"):
				Models.set_loops(anim, ["Sit_Chair_Idle"])
				anim.play("Sit_Chair_Idle")
		for node in m.find_children("*", "MeshInstance3D", true, false):
			for junk in ["Sword", "Shield", "Axe", "Knife", "Crossbow", "Mug", "Throwable", "Wand", "Staff", "Spellbook", "Offhand"]:
				if str(node.name).contains(junk):
					(node as MeshInstance3D).visible = false
	var tag := Art.label(str(cfg["name"]), 56, Color(1.0, 0.92, 0.6))
	tag.position = seat_local.origin + Vector3(0, 2.0, 0)
	tag.visibility_range_end = 45.0
	tag.visibility_range_begin = 4.5
	r.add_child(tag)


## A see-through replay of your best run in the cart you drove it in.
func _make_ghost(design: Array) -> void:
	if _ghost_frames.is_empty() or design.is_empty():
		return
	_ghost = Node3D.new()
	_ghost.name = "RaceGhost"
	get_parent().add_child(_ghost)
	var mat := ShaderMaterial.new()
	mat.shader = HOLO
	mat.set_shader_parameter("tint", Color(0.3, 0.65, 1.0, 1.0))
	for p in design:
		var cell := SoapDesign.cell_of(p)
		var node := SoapParts.build(p["k"], cell, int(p["r"]))
		node.position = SoapDesign.local_pos(cell)
		_ghost.add_child(node)
		var flame := node.find_child("flame", true, false)
		if flame != null:
			(flame as Node3D).visible = false
	SoapParts.make_ghost(_ghost, mat)
	_ghost.visible = false


func _physics_process(delta: float) -> void:
	if state == State.IDLE:
		return
	if state == State.COUNTDOWN:
		_countdown(delta)
		return
	clock += delta
	if state == State.RACING:
		var pl := _player()
		if not is_instance_valid(racer) or (pl != null and pl.get("soapbox") != racer):
			game.say("You hopped out. The Derby carries on without you.")
			abort()
			return
		_drive_player(delta)
		if state == State.IDLE:
			return
	for r in rivals:
		_drive_rival(r, delta)
	if state == State.FINISHED:
		finish_t += delta
		if finish_t > LINGER:
			_clear_race()
			return
	_update_hud(delta)


func _countdown(delta: float) -> void:
	var pl := _player()
	if not is_instance_valid(racer) or (pl != null and pl.get("soapbox") != racer):
		abort()
		return
	count_t -= delta
	var pedal := (autopilot and count_t < 0.45) or Input.get_axis("move_back", "move_forward") > 0.3
	_held = (maxf(_held, 0.0) + delta) if pedal else -1.0
	var n := int(ceil(count_t - 0.2))
	if n != _last_count and n >= 1 and n <= 3:
		_last_count = n
		course.set_lamps(4 - n)
		hud.shout(str(n), Color(1.0, 0.45, 0.3))
		Sfx.play_on(self, "tick", 0.7)
		if is_instance_valid(racer):
			Sfx.play_on(racer, "tick", 0.7)
	hud.top.text = RaceRules.CUPS[cup]["name"]
	if count_t > 0.0:
		return
	state = State.RACING
	course.set_lamps(3, Color(0.2, 1.0, 0.3))
	hud.shout("GO!", Color(0.45, 1.0, 0.45), 1.0)
	Sfx.play_on(racer, "honk", 1.35)
	racer.freeze = false
	racer.linear_velocity = Vector3.ZERO
	for r in rivals:
		var ride := r["ride"] as Soapbox
		ride.freeze = false
		ride.linear_velocity = Vector3.ZERO
	var verdict := RaceRules.start_verdict(_held)
	if verdict == "perfect":
		_kick(racer, RaceRules.yaw_at(track_s), 4.2)
		hud.shout("ROCKET START!", Color(1.0, 0.85, 0.25), 1.2)
		game.shake.emit(0.3)
		Sfx.play_on(racer, "turbo")
		FX.burst(self, racer.global_position + Vector3(0, 0.2, 0), Color(1.0, 0.7, 0.2), 26, 0.12, 5.0, -8.0, "box", 120.0, true)
	elif verdict == "flooded":
		_flood = 1.3
		hud.shout("WHEELSPIN!", Color(0.8, 0.8, 0.85), 1.2)
		FX.burst(self, racer.global_position, Color(0.8, 0.75, 0.65), 22, 0.22, 2.0, 0.6, "sphere", 150.0)


func _kick(ride: Soapbox, yaw: float, speed_gain: float) -> void:
	ride.apply_central_impulse(Vector3(sin(yaw), 0.0, cos(yaw)) * ride.mass * speed_gain)
	ride._crash_cd = maxf(ride._crash_cd, 0.2)   # a boost is not a crash


func _drive_player(delta: float) -> void:
	var at := Vector2(racer.global_position.x, racer.global_position.z)
	var near := RaceRules.nearest(at, track_s)
	progress += RaceRules.step_s(track_s, near["s"])
	track_s = near["s"]
	_flood = maxf(0.0, _flood - delta)
	racer.power_mult = 0.35 if _flood > 0.0 else 1.0
	if autopilot:
		var ai := RaceRules.ai_drive(at, racer.yaw(), racer.speed, track_s, 0.0)
		racer.in_steer = ai["steer"]
		racer.in_throttle = ai["throttle"]
	_boost_pads(racer, at, _pad_cd, delta, true)
	_slipstream(at, delta)
	if gate < RaceRules.GATES * RaceRules.LAPS and RaceRules.crossed_gate(_prev, at, gate % RaceRules.GATES):
		_pass_gate()
	_prev = at
	if state != State.RACING:
		return
	_rec_t -= delta
	if _rec_t <= 0.0 and _rec.size() < RaceRules.GHOST_MAX * 4:
		_rec_t += RaceRules.GHOST_STEP
		var p := racer.global_position
		_rec.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(racer.yaw(), 0.01)])
	# Rescue a cart that is on its back, wedged, or has wandered into the town.
	_stuck = _stuck + delta if (racer.is_flipped() or (clock > 4.0 and racer.linear_velocity.length() < 0.5)) else 0.0
	_off = _off + delta if float(near["dist"]) > RaceRules.HALF_WIDTH + 5.0 else 0.0
	if _stuck > 3.0 or _off > 2.5:
		_rescue_player()


## Back to the last gate you took, facing the right way.
func _rescue_player() -> void:
	var s := RaceRules.gate_s(gate - 1) + 0.8 if gate > 0 else float(RaceRules.grid_slot(0)["s"])
	var p := RaceRules.point_at(s)
	progress += RaceRules.step_s(track_s, s)
	track_s = fposmod(s, RaceRules.length())
	racer.place_at(Vector3(p.x, 0.0, p.y), RaceRules.yaw_at(s))
	_prev = p
	_stuck = 0.0
	_off = 0.0
	hud.show_split("Gran drags you back onto the track", Color(1.0, 0.8, 0.5))
	FX.burst(self, racer.global_position + Vector3(0, 0.4, 0), Color(0.9, 0.88, 0.8), 18, 0.25, 2.5, 0.5, "sphere", 150.0)
	Sfx.play_on(racer, "boing", 0.7)


func _boost_pads(ride: Soapbox, at: Vector2, cds: Array, delta: float, mine: bool) -> void:
	for i in cds.size():
		cds[i] = maxf(0.0, float(cds[i]) - delta)
		if cds[i] <= 0.0 and ride.grounded_wheels > 0 and RaceRules.on_pad(at, i):
			cds[i] = 1.5
			_kick(ride, RaceRules.yaw_at(RaceRules.pad_s(i)), RaceRules.PAD_KICK)
			course.flash_pad(i)
			FX.burst(self, ride.global_position + Vector3(0, 0.15, 0), Color(1.0, 0.65, 0.1), 16, 0.1, 4.5, -6.0, "box", 130.0, true)
			Sfx.play_on(ride, "turbo", 1.2)
			if mine:
				game.shake.emit(0.18)
				var pl := _player()
				if pl != null:
					var cam: Camera3D = pl.get("camera")
					if cam != null:
						cam.fov = minf(cam.fov + 11.0, 100.0)


## Tuck in behind a rival: the bar fills, the wind streaks, and you get hauled along.
func _slipstream(at: Vector2, delta: float) -> void:
	var wake := false
	for r in rivals:
		var ride := r["ride"] as Soapbox
		if RaceRules.in_wake(at, racer.yaw(), Vector2(ride.global_position.x, ride.global_position.z), racer.speed):
			wake = true
	draft = RaceRules.draft_step(draft, wake, delta)
	if draft > 0.3 and racer.grounded_wheels > 0:
		racer.apply_central_force(Vector3(sin(racer.yaw()), 0, cos(racer.yaw())) * racer.mass * 3.2 * draft)
	if draft >= 1.0 and not _drafted:
		_drafted = true
		hud.show_split("SLIPSTREAM!", Color(0.55, 0.92, 1.0))
		Sfx.play_on(racer, "swish", 1.3)
	elif draft <= 0.0:
		_drafted = false


func _pass_gate() -> void:
	var i := gate % RaceRules.GATES
	gate += 1
	splits.append(snappedf(clock, 0.001))
	course.flash_gate(i)
	var total := RaceRules.GATES * RaceRules.LAPS
	Sfx.play_on(racer, "ping", 0.9 + 0.06 * (i + 1))
	FX.burst(self, racer.global_position + Vector3(0, 1.0, 0), RaceCourse.FLAG_COLOURS[gate % 5], 14, 0.09, 4.0, -7.0, "box", 140.0, true)
	if gate - 1 < _ghost_splits.size():
		var diff := clock - float(_ghost_splits[gate - 1])
		hud.show_split("%s  vs your best" % RaceRules.delta_text(diff), Color(0.5, 1.0, 0.5) if diff < 0.0 else Color(1.0, 0.55, 0.45))
	if gate >= total:
		_finish()
		return
	course.show_next_gate(gate % RaceRules.GATES)
	if gate == RaceRules.GATES * (RaceRules.LAPS - 1):
		hud.shout("FINAL LAP!", Color(1.0, 0.85, 0.3), 1.2)
		Sfx.play_on(racer, "happy", 1.2)


func _finish() -> void:
	state = State.FINISHED
	finish_t = 0.0
	var times: Array = []
	for r in rivals:
		times.append(r["time"])
	var place := RaceRules.place_of(times, clock)
	result = RaceRules.book_finish(game.race_record, cup, place, clock, game.day, splits, _rec, game.soap_design)
	result["time"] = clock
	var cash := int(result["cash"])
	if cash > 0:
		game.earn(cash)
	var ordinal: String = ["1st", "2nd", "3rd"][clampi(place - 1, 0, 2)]
	var lines: PackedStringArray = ["%s  -  %s" % [ordinal.to_upper() + " PLACE", RaceRules.format_time(clock)]]
	if bool(result["new_best"]):
		lines.append("New personal best! Your ghost will race you next time.")
	var medal := int(result["medal"])
	if medal > 0:
		lines.append("%s medal" % str(RaceRules.MEDAL_NAMES[medal]).capitalize())
	else:
		lines.append("Bronze needs %s" % RaceRules.format_time(RaceRules.CUPS[cup]["medals"][2]))
	if cash > 0:
		lines.append("Prize money $%d" % cash)
	if bool(result["first_win"]):
		SoapDesign.return_part("spoiler", game)
		lines.append("Gran slips you a Racing Spoiler. It is in your parts bin.")
	if int(result["unlocked_cup"]) >= 0:
		chosen = -1
		lines.append("NEW CUP: %s" % RaceRules.CUPS[int(result["unlocked_cup"])]["name"])
	hud.show_card("\n".join(lines), LINGER)
	hud.top.text = ""
	hud.split.text = ""
	hud.draft.visible = false
	hud.set_wind(0.0)
	course.show_next_gate(-1)
	course.set_lamps(0)
	racer.power_mult = 1.0
	racer.crash_toughness = 0.0
	racer.autopilot = false
	if autopilot:
		racer.in_throttle = 0.0
		racer.in_handbrake = true
	if place == 1:
		Sfx.play_on(racer, "fanfare")
		for k in 6:
			FX.burst(self, racer.global_position + Vector3(randf_range(-2, 2), 2.2 + randf(), randf_range(-2, 2)),
				RaceCourse.FLAG_COLOURS[k % 5], 26, 0.1, 5.0, -6.0, "box", 170.0, true)
	else:
		Sfx.play_on(racer, "chime", 0.8)
	game.say("%s in %s." % [ordinal, RaceRules.format_time(clock)])


func _drive_rival(r: Dictionary, delta: float) -> void:
	var ride := r["ride"] as Soapbox
	if not is_instance_valid(ride):
		return
	var at := Vector2(ride.global_position.x, ride.global_position.z)
	var near := RaceRules.nearest(at, r["s"])
	r["progress"] = float(r["progress"]) + RaceRules.step_s(r["s"], near["s"])
	r["s"] = near["s"]
	var done := float(r["progress"]) >= RaceRules.length() * RaceRules.LAPS
	if done and float(r["time"]) < 0.0:
		r["time"] = clock
		if state == State.RACING:
			hud.show_split("%s has finished!" % r["cfg"]["name"], Color(1.0, 0.75, 0.5))
	var ai := RaceRules.ai_drive(at, ride.yaw(), ride.speed, r["s"], float(r["cfg"]["line"]))
	ride.in_steer = ai["steer"]
	ride.in_throttle = ai["throttle"]
	ride.power_mult = float(r["cfg"]["power"]) * (RaceRules.catch_up(progress - float(r["progress"])) if state == State.RACING else 1.0)
	if done:   # roll gently round on the cool-down
		ride.in_throttle = 0.35 if ride.speed < 3.5 else 0.0
	_boost_pads(ride, at, r["pads"], delta, false)
	r["stuck"] = float(r["stuck"]) + delta if (ride.is_flipped() or (clock > 3.0 and ride.linear_velocity.length() < 0.6) \
		or float(near["dist"]) > RaceRules.HALF_WIDTH + 3.0) else 0.0
	if float(r["stuck"]) > 2.2:
		r["stuck"] = 0.0
		var p := RaceRules.point_at(r["s"])
		ride.place_at(Vector3(p.x, 0.0, p.y), RaceRules.yaw_at(r["s"]))
		FX.burst(self, ride.global_position + Vector3(0, 0.4, 0), Color(0.9, 0.88, 0.8), 14, 0.22, 2.0, 0.5, "sphere", 150.0)


## 1-based running order right now.
func place_now() -> int:
	var place := 1
	for r in rivals:
		if float(r["time"]) >= 0.0 or float(r["progress"]) > progress:
			place += 1
	return place


func _update_hud(_delta: float) -> void:
	if state != State.RACING:
		return
	var lap := mini(gate / RaceRules.GATES + 1, RaceRules.LAPS)
	hud.top.text = "Lap %d/%d     %d%s of %d     %s" % [lap, RaceRules.LAPS, place_now(),
		["st", "nd", "rd"][clampi(place_now() - 1, 0, 2)], rivals.size() + 1, RaceRules.format_time(clock)]
	hud.draft.visible = draft > 0.02
	hud.draft.value = draft
	var boosting := is_instance_valid(racer) and (racer.boosting or racer.speed > 13.0)
	hud.set_wind(maxf(draft, clampf((racer.speed - 10.0) / 6.0, 0.0, 0.8)) if is_instance_valid(racer) else 0.0, boosting)


func _process(delta: float) -> void:
	if state == State.IDLE:
		if hud.visible and not hud.card.visible:
			hud.visible = false
		if game != null and Input.is_action_just_pressed("craft_next"):
			var pl := _player()
			if pl != null and _is_entry(pl.get("target")) and int(game.race_record["unlocked"]) > 0:
				cycle_cup()
		return
	if _ghost != null and is_instance_valid(_ghost) and state == State.RACING:
		var f := RaceRules.ghost_sample(_ghost_frames, clock)
		if not f.is_empty():
			_ghost.global_position = Vector3(f[0], f[1], f[2])
			_ghost.rotation.y = f[3]
			# Hide it while it overlaps you, so it never blocks the view.
			_ghost.visible = is_instance_valid(racer) and _ghost.global_position.distance_to(racer.global_position) > 1.3


## Forfeit: pack everything away. Your own cart stays wherever it is.
func abort() -> void:
	if state == State.IDLE:
		return
	_clear_race()
	if hud != null:
		hud.card.visible = false
		hud.visible = false


func _clear_race() -> void:
	for r in rivals:
		var ride = r["ride"]
		if is_instance_valid(ride):
			if state == State.FINISHED:
				FX.burst(self, ride.global_position + Vector3(0, 0.5, 0), Color(0.92, 0.9, 0.84), 20, 0.3, 2.5, 0.6, "sphere", 160.0)
			ride.queue_free()
			ride.name = "RivalGone"
	rivals = []
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
		_ghost.name = "GhostGone"
	_ghost = null
	if is_instance_valid(racer):
		racer.freeze = false
		racer.autopilot = false
		racer.power_mult = 1.0
		racer.crash_toughness = 0.0
	if course != null:
		course.show_next_gate(-1)
		course.set_lamps(0)
	if hud != null:
		hud.top.text = ""
		hud.split.text = ""
		hud.big.text = ""
		hud.draft.visible = false
		hud.set_wind(0.0)
	state = State.IDLE
