class_name RiverFishing
extends Node3D
## What you see and hear when fishing off the raft: fish shadows under the water, the lure and a
## line that sags or sings with the strain, the catch flopping on deck, and Old Whiskers' hole
## downstream (lily pads, a leaning dead tree, bubbles). The rules are in RiverAngler.

const WOBBLER_ID := "whisker_wobbler"
const QUADS := 9

var raft: RiverRaft
var angler := RiverAngler.new()
var held := false                ## the cast / reel button, set by the player
var look := Vector2(0, -1)
var legend_day := 0              ## the day Old Whiskers was last photographed

var _quads: Array = []
var _bobber: Node3D
var _line: MeshInstance3D
var _line_mat: StandardMaterial3D
var _alert: Label3D
var _bubbles: CPUParticles3D
var _splash_in := 0.0
var _reel_in := 0.0
var _jump_in := 5.0
var _t := 0.0
var _rod_shown := false


func _ready() -> void:
	name = "RiverFishing"
	angler.rng.seed = 90210
	_build_visuals()
	_build_pool()


func game() -> GameState:
	return raft.game if raft != null else null


func _sync_gear() -> void:
	var g := game()
	if g == null:
		return
	angler.wobbler = g.count(WOBBLER_ID) > 0
	angler.rod = g.count("springy_rod") > 0
	angler.catches = Fishing.total_catches(g.fish_log)
	angler.legend_ready = RiverAngler.legend_back(g.day, legend_day)


## Called by the raft just before it moves, so a hooked fish can drag it.
func step(delta: float, brace: bool, bump: float) -> Array:
	_sync_gear()
	var events := angler.step(raft.boat, held, look, brace, bump, delta)
	for e in events:
		_on_event(e)
	if angler.on_line():
		_reel_in -= delta
		if held and _reel_in <= 0.0:
			_reel_in = 0.09
			Sfx.play_on(raft, "blip", 0.55 + angler.fight.tension * 1.1)   # the reel climbs as the line tightens
		_splash_in -= delta
		if _splash_in <= 0.0:
			_splash_in = 0.16 if angler.fight.surging else 0.5
			raft._splash(angler.fish_pos, 0.8 if angler.fight.surging else 0.15)
		if angler.fight.surging and held and angler.fight.tension > 0.7 and game() != null:
			game().shake.emit(0.05)
	return events


## The rider has gone: wind everything in.
func reset() -> void:
	held = false
	angler.cancel()
	_show_rod(false)


func _player():
	return get_tree().get_first_node_in_group("player") if is_inside_tree() else null


func _say(text: String) -> void:
	if game() != null:
		game().say(text)


func _on_event(e: String) -> void:
	var g := game()
	var p = _player()
	match e:
		"cast":
			_show_rod(true)
			if p != null:
				p.rod_cast()
			Sfx.play_on(raft, "swish", 1.25)
		"plop":
			raft._splash(angler.lure, 0.4)
			Sfx.play_on(raft, "drip", 0.9)
		"bite":
			raft._splash(angler.lure, 0.9)
			Sfx.play_on(raft, "splash", 1.7)
			if g != null:
				g.shake.emit(0.14)
		"snub":
			_say("A VERY large shadow eyes your hook, then looks away. He wants something shiny (workbench: Whisker Wobbler).")
		"missed":
			_say("Too slow. It spat the hook out and judged you.")
		"hooked":
			var s: Dictionary = angler.hooked
			if s["species"] == RiverAngler.LEGEND:
				_say("IT'S HIM. OLD WHISKERS. HOLD ON TO SOMETHING!")
				Sfx.play_on(raft, "moo", 0.55)
			else:
				_say("Hooked something %s! Here we go." % ("BIG" if int(s["cm"]) > 40 else "wriggly"))
			Sfx.play_on(raft, "splash", 0.9)
			if g != null:
				g.shake.emit(0.3)
			if is_inside_tree():
				FX.hit_stop(get_tree(), 0.5)
		"run":
			raft._splash(angler.fish_pos, 1.6)
			Sfx.play_on(raft, "creak", 1.5)
			if g != null:
				g.shake.emit(0.16)
		"jerk":
			Sfx.play_on(raft, "zap", 1.4)
		"snapped":
			_say("TWANG! The line gave up. Let go while it runs.")
			Sfx.play_on(raft, "zap", 0.7)
			if g != null:
				g.shake.emit(0.3)
		"escaped":
			_say("It wriggled free. Reel while it rests, and dig your paddle in when it runs.")
		"landed":
			_land()


func _land() -> void:
	var g := game()
	var species: String = angler.fight.species
	var cm: int = int(angler.hooked.get("cm", 30))
	var legend := species == RiverAngler.LEGEND
	var from := Vector3(angler.fish_pos.x, Terrain.WATER_LEVEL, angler.fish_pos.y)
	if g != null:
		var rec := Fishing.log_catch(g.fish_log, species, cm)
		if legend:
			legend_day = g.day
			g.earn(RiverAngler.LEGEND_PRIZE)
			g.say("OLD WHISKERS, %d cm! You pose, the Gazette pays $%d, and back he goes, grumbling." % [cm, RiverAngler.LEGEND_PRIZE])
		else:
			g.add_item(species)
			var line := "Aboard: %s, %d cm!" % [g.item_name(species), cm]
			if rec == "new":
				line += "  NEW in the Fish Journal (%d/%d)" % [g.fish_log.size(), Fishing.SIZES.size()]
			elif rec == "best":
				line += "  Personal best!"
			g.say(line)
		g.shake.emit(0.4 if legend else 0.2)
	if is_inside_tree():
		Sfx.play_on(raft, "fanfare" if legend else "happy", 1.1)
		raft._splash(angler.fish_pos, 2.5 if legend else 1.2)
		_leap(species, cm, from, legend)
	var p = _player()
	if p != null:
		p.play_action("Cheer", 0.9)
	raft._roll.y += 1.4 if legend else 0.6


## The catch flies out of the river, flops about on deck (or, for the legend, over your head
## and back in).
func _leap(species: String, cm: int, from: Vector3, legend: bool) -> void:
	var fish := FishModel.build(species)
	fish.scale = Vector3.ONE * (clampf(cm / 55.0, 0.6, 3.4))
	add_child(fish)
	fish.position = from
	var deck := raft.seat() + Vector3(0.45, 0.15, 0.4)
	var over := Vector3(raft.boat["pos"].x * 2.0 - from.x, Terrain.WATER_LEVEL - 0.8, raft.boat["pos"].y * 2.0 - from.z)
	var end := over if legend else deck
	var up := 4.2 if legend else 2.0
	var tw := fish.create_tween()
	tw.tween_method(func(u: float):
		fish.position = from.lerp(end, u) + Vector3(0, sin(u * PI) * up, 0)
		fish.rotation = Vector3(u * TAU * (0.5 if legend else 1.0), atan2(-(end.z - from.z), end.x - from.x), cos(u * PI) * 0.9)
	, 0.0, 1.0, 1.5 if legend else 0.7)
	if legend:
		tw.tween_callback(func(): raft._splash(Vector2(over.x, over.z), 3.0))
	else:
		for i in 5:
			tw.tween_callback(Sfx.play_on.bind(raft, "step_wood", 1.4))
			tw.tween_property(fish, "position", deck + Vector3(0, 0.45 - 0.07 * i, 0), 0.13).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(fish, "rotation:z", 1.2 if i % 2 == 0 else -1.2, 0.13)
			tw.tween_property(fish, "position", deck, 0.12).set_ease(Tween.EASE_IN)
		tw.tween_property(fish, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(fish.queue_free)


func _show_rod(on: bool) -> void:
	if on == _rod_shown:
		return
	_rod_shown = on
	var p = _player()
	if p != null:
		p.set_rod(on)
		if not on and p.raft != null:
			p._hang_pose(true)       # still no tools in hand aboard


## HUD lines while aboard.
func hud_text() -> String:
	match angler.phase:
		RiverAngler.Phase.CHARGING:
			return "Let go to cast!  [%s]" % _bar(Fishing.cast_power(angler.charge))
		RiverAngler.Phase.WAITING:
			return "Waiting... drift quietly. [{interact_click}] reels in."
		RiverAngler.Phase.BITE:
			return "[{interact_click}] NOW!! Something is pulling!"
		RiverAngler.Phase.FIGHT:
			var f := angler.fight
			var what := "IT RUNS! LET GO, hold [{move_back}] to dig in" if f.surging else "it rests: HOLD [{interact_click}] to reel"
			return "%s\nreeled [%s]   strain [%s]" % [what, _bar(f.progress), _bar(f.tension)]
	return ""


static func _bar(v: float) -> String:
	var n := clampi(int(round(v * 12.0)), 0, 12)
	return "|".repeat(n) + ".".repeat(12 - n)


func _process(delta: float) -> void:
	_t += delta
	var aboard := raft != null and raft.rider != null
	_draw_shadows(aboard)
	_draw_line(aboard)
	var g := game()
	if _bubbles != null:
		_bubbles.emitting = g != null and RiverAngler.legend_back(g.day, legend_day) and not angler.on_line()
	if not aboard:
		return
	if not angler.busy() and _rod_shown:
		_show_rod(false)
	if _rod_shown:
		var p = _player()
		if p != null:
			if angler.phase == RiverAngler.Phase.CHARGING:
				p.rod_windup(Fishing.cast_power(angler.charge))
			elif angler.on_line():
				p.rod_bend(0.3 + angler.fight.tension * 0.7)
				p.face_point(Vector3(angler.fish_pos.x, p.global_position.y, angler.fish_pos.y))
	elif angler.phase == RiverAngler.Phase.CHARGING:
		_show_rod(true)
	# Now and then something jumps, just to show off.
	_jump_in -= delta
	if _jump_in <= 0.0:
		_jump_in = randf_range(5.0, 11.0)
		if not angler.shadows.is_empty() and not angler.busy():
			var s: Dictionary = angler.shadows[randi() % angler.shadows.size()]
			if s["species"] != "boot" and s["species"] != RiverAngler.LEGEND:
				_jump(s)


func _jump(s: Dictionary) -> void:
	var at: Vector2 = s["pos"]
	var to := at + Vector2.from_angle(float(s["ang"])) * 1.3
	if not RaftRules.floats(to):
		return
	var fish := FishModel.build(s["species"])
	fish.scale = Vector3.ONE * FishModel.scale_for(int(s["cm"]))
	add_child(fish)
	var a := Vector3(at.x, Terrain.WATER_LEVEL - 0.15, at.y)
	var b := Vector3(to.x, Terrain.WATER_LEVEL - 0.15, to.y)
	fish.position = a
	raft._splash(at, 0.5)
	var tw := fish.create_tween()
	tw.tween_method(func(u: float):
		fish.position = a.lerp(b, u) + Vector3(0, sin(u * PI) * 1.2, 0)
		fish.rotation = Vector3(0, atan2(-(b.z - a.z), b.x - a.x), cos(u * PI) * 1.1)
	, 0.0, 1.0, 0.75)
	tw.tween_callback(func():
		raft._splash(to, 0.8)
		Sfx.play_on(raft, "splosh", 1.3)
		fish.queue_free())


func _draw_shadows(aboard: bool) -> void:
	var list: Array = []
	if aboard:
		list = angler.shadows.duplicate()
		if angler.on_line():
			var h: Dictionary = angler.hooked.duplicate()
			var away: Vector2 = angler.fish_pos - (raft.boat["pos"] as Vector2)
			h["pos"] = angler.fish_pos
			h["ang"] = away.angle() + sin(_t * (13.0 if angler.fight.surging else 4.0)) * 0.35
			h["spook"] = 1.0
			list.append(h)
	elif game() != null and RiverAngler.legend_back(game().day, legend_day):
		# You can spot him circling from the bank.
		var a := _t * 0.27
		list = [{"pos": RiverAngler.pool() + Vector2.from_angle(a) * 3.0, "ang": a + PI * 0.5, "species": RiverAngler.LEGEND, "cm": 180, "spook": 0.0}]
	for i in _quads.size():
		var q: MeshInstance3D = _quads[i]
		q.visible = i < list.size()
		if not q.visible:
			continue
		var s: Dictionary = list[i]
		var at: Vector2 = s["pos"]
		var len := RiverAngler.shadow_length(s["species"], int(s["cm"]))
		q.position = Vector3(at.x, Terrain.WATER_LEVEL + 0.075 + RaftRules.wave_height(at, raft._t), at.y)
		q.rotation = Vector3(0, -float(s["ang"]), 0)
		q.scale = Vector3(len, 1.0, len * 0.62)
		var m: ShaderMaterial = q.material_override
		m.set_shader_parameter("whiskers", 1.0 if s["species"] == RiverAngler.LEGEND else 0.0)
		m.set_shader_parameter("beat", 11.0 if float(s["spook"]) > 0.0 else (3.0 if len > 2.0 else 5.5))
		m.set_shader_parameter("phase", i * 1.7)
		m.set_shader_parameter("strength", 0.2 if s["species"] == "boot" else 0.72)


func _draw_line(aboard: bool) -> void:
	var ph := angler.phase
	var out := aboard and ph >= RiverAngler.Phase.FLYING
	_bobber.visible = out and ph != RiverAngler.Phase.FIGHT
	_line.visible = out
	_alert.visible = out and ph == RiverAngler.Phase.BITE
	var m := _line.mesh as ImmediateMesh
	m.clear_surfaces()
	if not out:
		return
	var p = _player()
	var tip: Vector3 = p.rod_tip() if p != null else raft.seat() + Vector3(0, 1.6, 0)
	var end := Vector3(angler.lure.x, Terrain.WATER_LEVEL + 0.1, angler.lure.y)
	var slack := 0.35
	var col := Color(0.16, 0.17, 0.26)        # dark reads against the bright water
	var hum := 0.0
	if ph == RiverAngler.Phase.FLYING:
		var u := clampf(angler.timer / RiverAngler.FLIGHT, 0.0, 1.0)
		end = tip.lerp(end, u) + Vector3(0, sin(u * PI) * 2.0, 0)
		slack = 0.1
	elif ph == RiverAngler.Phase.FIGHT:
		end = Vector3(angler.fish_pos.x, Terrain.WATER_LEVEL + 0.05, angler.fish_pos.y)
		var t := angler.fight.tension
		slack = 0.6 * (1.0 - t)
		col = col.lerp(Color(1.0, 0.18, 0.1), clampf((t - 0.45) * 2.0, 0.0, 1.0))
		hum = maxf(0.0, t - 0.6) * 0.12
	elif ph == RiverAngler.Phase.BITE:
		end.y -= 0.16 + sin(_t * 30.0) * 0.05
	else:
		end.y += RaftRules.wave_height(angler.lure, raft._t) + sin(_t * 3.0) * 0.02
	_bobber.position = end
	_alert.position = end + Vector3(0, 0.9 + sin(_t * 12.0) * 0.08, 0)
	_line_mat.albedo_color = col
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 15:
		var u := i / 14.0
		var at := tip.lerp(end, u) + Vector3(0, -sin(u * PI) * slack + sin(u * 40.0 + _t * 60.0) * hum * sin(u * PI), 0)
		var side := Vector3(0.016, 0, 0)
		if cam != null:
			side = (end - tip).cross(cam.global_position - at).normalized() * 0.016
		m.surface_add_vertex(at + side)
		m.surface_add_vertex(at - side)
	m.surface_end()


func _build_visuals() -> void:
	var shader: Shader = load("res://scripts/shaders/river_fish_shadow.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(1, 1)
	for i in QUADS:
		var q := MeshInstance3D.new()
		q.mesh = plane
		var m := ShaderMaterial.new()
		m.shader = shader
		m.render_priority = 1      # over the see-through water, like the wake
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		add_child(q)
		_quads.append(q)
	_bobber = Node3D.new()
	var top := Art.sphere(0.12, Color(0.95, 0.2, 0.15), 5, 10)
	top.position.y = 0.05
	_bobber.add_child(top)
	var bottom := Art.sphere(0.105, Color(0.95, 0.72, 0.28), 5, 10)
	bottom.position.y = -0.04
	_bobber.add_child(bottom)
	_bobber.visible = false
	add_child(_bobber)
	_line = MeshInstance3D.new()
	_line.mesh = ImmediateMesh.new()
	_line_mat = StandardMaterial3D.new()
	_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_line.material_override = _line_mat
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_alert = Art.label("!", 160, Color(1.0, 0.85, 0.15))
	_alert.visible = false
	add_child(_alert)


## Old Whiskers' hole: somewhere to sail to.
func _build_pool() -> void:
	var c := RiverAngler.pool()
	var bank := c
	while bank.x > c.x - 22.0 and Terrain.height_at(bank.x, bank.y) < Terrain.WATER_LEVEL + 0.3:
		bank.x -= 0.4      # the west bank is the steep, dry one here
	var base := Vector3(bank.x - 0.4, Terrain.height_at(bank.x - 0.4, bank.y), bank.y)
	var dead := Node3D.new()
	dead.position = base
	dead.rotation.z = -0.55     # leaning out over the water
	add_child(dead)
	var bark := Color(0.45, 0.4, 0.37)
	var trunk := Art.cylinder(0.16, 0.36, 4.2, bark, 7)
	trunk.position.y = 2.0
	dead.add_child(trunk)
	for br in [[2.3, 0.9, 1.7], [3.1, -0.8, 1.4], [3.8, 0.4, 1.1], [1.6, -1.2, 0.9]]:
		var b := Node3D.new()
		b.position.y = br[0]
		b.rotation = Vector3(float(br[1]) * 0.4, 0, br[1])
		dead.add_child(b)
		var limb := Art.cylinder(0.04, 0.1, br[2], bark.darkened(0.1), 5)
		limb.position.y = float(br[2]) * 0.5
		b.add_child(limb)
	# A sign nailed up by somebody who lost.
	var post := Art.box(Vector3(0.12, 1.2, 0.12), Color(0.5, 0.34, 0.2))
	post.position = Vector3(base.x - 0.2, Terrain.height_at(base.x - 0.2, base.z + 2.0) + 0.5, base.z + 2.0)
	add_child(post)
	var words := Art.label("OLD WHISKERS' HOLE\n(he has your lure already)", 40, Color(1.0, 0.92, 0.7))
	words.position = post.position + Vector3(0, 1.05, 0)
	add_child(words)
	# Lily pads round the edge of the pool.
	var pads: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 160:
		var at := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.6, 7.5)
		if RaftRules.floats(at) and pads.size() < 46:
			pads.append(at)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := PlaneMesh.new()
	quad.size = Vector2(1, 1)
	mm.mesh = quad
	mm.instance_count = pads.size()
	for i in pads.size():
		var at: Vector2 = pads[i]
		var s := rng.randf_range(0.45, 1.05)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1.0, s)), Vector3(at.x, Terrain.WATER_LEVEL + 0.1, at.y)))
		mm.set_instance_custom_data(i, Color(rng.randf(), 1.0 if i % 6 == 0 else 0.0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var pm := ShaderMaterial.new()
	pm.shader = load("res://scripts/shaders/lily_pad.gdshader")
	pm.render_priority = 2
	mmi.material_override = pm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_bubbles = FX.emitter(self, Color(0.85, 0.97, 1.0), 10, 1.3, 0.09, Vector3(1.6, 0.02, 1.6), Vector3(0, 0.25, 0), false, "sphere")
	_bubbles.position = Vector3(c.x, Terrain.WATER_LEVEL + 0.04, c.y)
