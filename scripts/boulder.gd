class_name Boulder
extends RigidBody3D
## A heavy boulder. Walk into it to roll it (you push from the far side of where you want it to
## go), heave it with E, headbutt it with the goat, and roll it into Gran's Rock Muncher. You can
## crack one open with the pickaxe too, but you get far less that way.

const RADIUS := 0.65
const MASS := 70.0
const PUSH_SPEED := 2.6      ## walking pace of a rolling boulder
const SPRINT_PUSH := 3.7
const GOAT_PUSH := 4.4
const PUSH_ACCEL := 7.0      ## it takes a moment to get going
const HEAVE_SPEED := 4.6
const HEAVE_LIFT := 1.9
const HEAVE_COOLDOWN := 0.8
const HAND_HITS := 6
const KINDS := {
	"stone": {"label": "grey boulder", "vein": Color(0.6, 0.6, 0.65)},
	"copper": {"label": "copper boulder", "vein": Color(0.85, 0.5, 0.28)},
	"glint": {"label": "glinting boulder", "vein": Color(0.4, 0.9, 1.0)},
}

var kind := "stone"
var game: GameState
var hand_hits := 0
var captured := false      ## the crusher has it
var home := Vector3.ZERO   ## where it goes if it is lost in the pond
var heave_cd := 0.0
var _visual: Node3D
var _mat: ShaderMaterial
var _spot: Spot
var _rumble: AudioStreamPlayer
var _prev_vy := 0.0
var _puff := 0.0
var _strain := 0.0
var _rut_from := Vector3.INF
var _done := false
var tow_car: Car = null    ## run 96: chained to the back of the car
var _tow_rope := TowRules.ROPE
var _tow_slack := 0.0
var _tow_taut := false
var _dust_t := 0.0   ## run 128: drag dust timer
var _goat_dist := 0.0   ## run 125: metres hauled behind the goat this hook
var _tow_line: TowLine
var tow_rider: Node = null   ## run 117: chained to the goat you ride


## The E target that rides along with the boulder (stays upright while the rock tumbles).
class Spot extends Interactable:
	var rock: Boulder

	func get_prompt(g: GameState) -> String:
		if rock.tow_rider != null:
			return "[E] Unhook the Tow Chain from the goat"
		if Boulder.goat_rider(rock, g) != null:
			return "[E] Chain the %s to your goat. Gallop slowly, she is not a car" % Boulder.KINDS[rock.kind]["label"]
		if rock.tow_car != null:
			return "[E] Unhook the Tow Chain.  Tow it into Gran's Rock Muncher"
		if g.current_tool != GameState.Tool.PICKAXE and g.count("tow_chain") > 0 and TowLine.free_car(rock, rock.global_position) != null:
			return "[E] Chain the %s to your car, then drive (it rolls along behind)" % Boulder.KINDS[rock.kind]["label"]
		if g.current_tool == GameState.Tool.PICKAXE:
			return "[E] Crack the %s by hand (%d/%d)  -  the Rock Muncher gets much more" % [Boulder.KINDS[rock.kind]["label"], rock.hand_hits, Boulder.HAND_HITS]
		return "[E] Heave!  Or just walk into the %s to roll it" % Boulder.KINDS[rock.kind]["label"]

	func interact(g: GameState) -> void:
		if rock.tow_rider != null:
			rock.unhook_car()
			g.say("Chain off. The goat looks around, then looks relieved.")
			return
		var rd := Boulder.goat_rider(rock, g)
		if rd != null and rock.hook_goat(rd):
			g.say("Clink. One boulder on the goat. She has opinions about this.")
			return
		if rock.tow_car != null:
			rock.unhook_car()
			g.say("Chain off. The boulder rolls to a stop.")
			return
		if g.current_tool != GameState.Tool.PICKAXE and g.count("tow_chain") > 0:
			var c := TowLine.free_car(rock, rock.global_position)
			if c != null and rock.hook_car(c):
				g.say("Clink. One boulder on a lead. It will follow you anywhere, eventually.")
				return
		if g.current_tool == GameState.Tool.PICKAXE:
			rock.crack_by_hand(g)
		else:
			rock.heave(g)


# ---------------------------------------------------------------- pure rules (tested)

## What comes out of the Rock Muncher. r1 and r2 are 0..1 rolls.
static func haul(k: String, jaws: bool, sieve: bool, r1: float, r2: float) -> Array:
	var out: Array = []
	var stones := 5 if k == "stone" else 3
	if jaws:
		stones += 2
	for i in stones:
		out.append("stone")
	match k:
		"stone":
			if r1 < 0.5:
				out.append("copper_ore")
		"copper":
			for i in (4 if jaws else 3):
				out.append("copper_ore")
			if r2 < 0.15:
				out.append("gem")
		"glint":
			out.append("copper_ore")
			out.append("gem")
			if r2 < 0.35:
				out.append("gem")
	if sieve:
		out.append("copper_ore")
		if r1 < 0.3:
			out.append("gem")
	return out


## The poor haul from cracking one with a pickaxe.
static func hand_haul(k: String, r: float) -> Array:
	var out: Array = ["stone", "stone", "stone"]
	if k == "copper":
		out.append("copper_ore")
	elif k == "glint" and r < 0.4:
		out.append("gem")
	return out


## Which kind turns up, from a 0..1 roll.
static func kind_for(r: float) -> String:
	if r < 0.5:
		return "stone"
	return "copper" if r < 0.85 else "glint"


## The direction a push sends it: mostly "away from the pusher", nudged by where you walk,
## so you can steer by choosing which side to lean on. Zero if you are not pushing into it.
static func push_dir(pusher: Vector2, rock: Vector2, walk: Vector2) -> Vector2:
	var away := (rock - pusher).normalized()
	var w := walk.normalized()
	if walk.length() < 0.3 or away.dot(w) < 0.35:
		return Vector2.ZERO
	return (away * 0.6 + w * 0.4).normalized()


static func push_speed_for(sprinting: bool, mounted: bool) -> float:
	if mounted:
		return GOAT_PUSH
	return SPRINT_PUSH if sprinting else PUSH_SPEED


## One step of a shove: speed builds toward `target` along `dir`; sideways drift is damped.
static func push_step(vel: Vector2, dir: Vector2, target: float, delta: float) -> Vector2:
	var along := vel.dot(dir)
	var side := vel - dir * along
	if along < target:
		along = move_toward(along, target, PUSH_ACCEL * delta)
	side = side.move_toward(Vector2.ZERO, PUSH_ACCEL * delta)
	return dir * along + side


static func heave_velocity(dir: Vector2) -> Vector3:
	var d := dir.normalized() if dir.length() > 0.01 else Vector2(0, 1)
	return Vector3(d.x * HEAVE_SPEED, HEAVE_LIFT, d.y * HEAVE_SPEED)


## Loudness (linear 0..1) of the rolling rumble.
static func rumble_volume(speed: float, grounded: bool, dist: float) -> float:
	if not grounded or speed < 0.35:
		return 0.0
	return clampf(speed / 4.5, 0.0, 1.0) * clampf(1.0 - dist / 22.0, 0.0, 1.0) * 0.8


# ---------------------------------------------------------------- node

func _ready() -> void:
	add_to_group("boulder")
	mass = MASS
	linear_damp = 0.35
	angular_damp = 1.4
	continuous_cd = true
	var phys := PhysicsMaterial.new()
	phys.friction = 1.0
	phys.bounce = 0.15
	physics_material_override = phys
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = RADIUS
	cs.shape = sh
	add_child(cs)
	_visual = Node3D.new()
	add_child(_visual)
	_build_visual()
	_spot = Spot.new()
	_spot.rock = self
	_spot.interact_radius = 1.7
	add_child(_spot)


func _build_visual() -> void:
	var seed_value := 3 + kind.length() * 17 + (get_index() % 7) * 31
	_mat = MineRock.rock_material("geode" if kind == "glint" else "", kind == "copper", kind == "stone")
	if kind == "glint":
		_mat.set_shader_parameter("veins", 1.0)
		_mat.set_shader_parameter("glint", 1.0)
	_mat.set_shader_parameter("spot_on", 0.0)
	_mat.set_shader_parameter("crack", 0.0)
	var mi := MeshInstance3D.new()
	# Lumps average out a touch under the collision ball, so it never looks like it floats.
	mi.mesh = RockMesh.lump_mesh(Vector3.ONE * RADIUS * 0.99, Vector3.ZERO, seed_value, 2, RockMesh.UV_SKIN)
	mi.material_override = _mat
	_visual.add_child(mi)
	if Toon.enabled and Toon.outlines:
		var skin := PackedVector3Array()
		var ico := RockMesh.icosphere(2)
		for tri in ico[1]:
			for k in 3:
				var d: Vector3 = ico[0][tri[k]]
				skin.append(d * RADIUS * 0.99 * RockMesh.lump(d, seed_value))
		var shell := MeshInstance3D.new()
		shell.mesh = RockMesh.shell_mesh(skin, Vector3.ZERO)
		shell.material_override = Toon.outline_material(0.0)
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(shell)
	# Chunky knobs so you can see it turning. Metal kinds get visible nuggets.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 7:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var knob: MeshInstance3D
		if kind == "stone":
			knob = MeshInstance3D.new()
			knob.mesh = RockMesh.lump_mesh(Vector3(0.17, 0.13, 0.17), Vector3.ZERO, seed_value + i, 0, RockMesh.UV_SKIN)
			knob.material_override = _mat
		else:
			knob = MeshInstance3D.new()
			knob.mesh = RockMesh.lump_mesh(Vector3(0.14, 0.14, 0.14), Vector3.ZERO, seed_value + i, 0, RockMesh.UV_SKIN)
			knob.material_override = Art.mat(KINDS[kind]["vein"], kind == "glint")
		knob.position = d * RADIUS * 0.9
		_visual.add_child(knob)


# ---------------------------------------------------------------- towing (run 96)

## The player, if mounted on a goat within reach of this rock with a Tow Chain and no tool in hand.
static func goat_rider(rock: Boulder, g: GameState) -> Node:
	if g.current_tool == GameState.Tool.PICKAXE or g.count("tow_chain") <= 0 or rock.captured or rock._done or rock.tow_car != null or rock.tow_rider != null:
		return null
	var p = rock.get_tree().get_first_node_in_group("player") if rock.is_inside_tree() else null
	if p == null or p.mount == null or p.mount.kind != Critter.Kind.GOAT:
		return null
	if Vector2(p.global_position.x - rock.global_position.x, p.global_position.z - rock.global_position.z).length() > TowRules.HOOK_REACH:
		return null
	return p


func goat_anchor() -> Vector3:
	return TowRules.goat_hitch(tow_rider.global_position, tow_rider.mount.rotation.y if tow_rider.mount != null else tow_rider.rotation.y)


func hook_goat(p: Node) -> bool:
	if p == null or captured or _done or tow_car != null or tow_rider != null:
		return false
	tow_rider = p
	_tow_rope = maxf(TowRules.ROPE, Vector2(goat_anchor().x - global_position.x, goat_anchor().z - global_position.z).length())
	_tow_slack = 1.0
	_tow_taut = false
	_goat_dist = 0.0
	sleeping = false
	Sfx.play_on(self, "clang", 0.75)
	if _tow_line == null:
		_tow_line = TowLine.new()
		add_child(_tow_line)
	return true


## Hauled behind a ridden goat: same rolling rock as the car tow, but she feels every take-up.
func _goat_tick(delta: float) -> void:
	var p = tow_rider
	if not is_instance_valid(p) or p.mount == null:
		unhook_car()
		return
	sleeping = false
	_tow_rope = move_toward(_tow_rope, TowRules.ROPE, 1.2 * delta)
	var h := goat_anchor()
	var r := TowRules.roll_step(global_position, linear_velocity, h, p.velocity, _tow_rope)
	_tow_taut = r["stretch"] > 0.0
	p.tow_pace = TowRules.goat_pace(p.tow_pace, _tow_taut, delta)
	if TowRules.goat_pops(r["stretch"]):
		unhook_car()
		if is_inside_tree():
			Sfx.play_on(self, "boing", 0.6)
		if game != null:
			game.say("PING! The boulder would not come and the hook flew off the goat.")
		return
	var j: float = r["jerk"] if _tow_slack >= TowRules.SLACK_TIME else 0.0
	_tow_slack = 0.0 if _tow_taut else _tow_slack + delta
	var v: Vector3 = r["vel"]
	linear_velocity = v
	if _tow_taut:
		var spd := Vector2(v.x, v.z).length()
		_goat_dist += spd * delta
		_dust_t -= delta
		var gap := TowRules.drag_dust_gap(spd, true)
		if gap > 0.0 and _dust_t <= 0.0 and is_inside_tree():
			_dust_t = gap
			var back := -Vector3(v.x, 0.0, v.z).normalized()
			FX.burst(self, global_position + Vector3(0, -RADIUS + 0.12, 0) + back * RADIUS * 0.8, Color(0.72, 0.62, 0.46, 0.8), 3, 0.2, 1.1, -0.6, "sphere", 60.0)
	angular_velocity = angular_velocity.lerp(Vector3(v.z, 0.0, -v.x) / RADIUS, minf(1.0, 10.0 * delta))
	if j > TowRules.JERK_FREE:
		p.tow_pace = minf(p.tow_pace, 0.3)   # yanked back mid-stride
		linear_velocity.y += minf(2.5, j * 0.2)
		_strain = 0.3
		if is_inside_tree():
			Sfx.play_on(self, "clang", clampf(1.2 - j * 0.03, 0.8, 1.2))
			Sfx.play_on(p.mount, "blip", 0.7)
			FX.burst(self, global_position + Vector3(0, -RADIUS + 0.1, 0), Color(0.75, 0.65, 0.48), int(clampf(j * 1.5, 4.0, 16.0)), 0.16, 2.4, -2.0, "sphere", 85.0)
		if game != null:
			game.shake.emit(clampf(j * 0.025, 0.04, 0.25))
		if p.has_method("tow_rumble"):
			p.tow_rumble(j)


func hook_car(c: Car) -> bool:
	if c == null or captured or _done or tow_car != null:
		return false
	tow_car = c
	var h := c.hitch_pos()
	_tow_rope = maxf(TowRules.ROPE, Vector2(h.x - global_position.x, h.z - global_position.z).length())
	_tow_slack = 1.0
	_tow_taut = false
	sleeping = false
	TowLine.attach(c, self, self, TowRules.tow_top("boulder", 1, c.has_part("spring_hitch")))
	if _tow_line == null:
		_tow_line = TowLine.new()
		add_child(_tow_line)
	return true


func unhook_car() -> void:
	if tow_rider != null:
		if is_instance_valid(tow_rider):
			tow_rider.tow_pace = 1.0
		tow_rider = null
		if _tow_line != null:
			_tow_line.visible = false
	if tow_car == null:
		return
	TowLine.detach(tow_car, self, self)
	tow_car = null
	if _tow_line != null:
		_tow_line.visible = false


## The chain hauls the boulder in once it is tight; it rolls along behind, spinning to match.
func _tow_tick(delta: float) -> void:
	if not is_instance_valid(tow_car) or tow_car.towing != self:
		if is_instance_valid(tow_car):
			TowLine.detach(tow_car, self, self)
		tow_car = null   # the car went away (or took another load): just drop the chain
		if _tow_line != null:
			_tow_line.visible = false
		return
	sleeping = false
	var spring := tow_car.has_part("spring_hitch")
	_tow_rope = move_toward(_tow_rope, TowRules.ROPE, 1.2 * delta)
	var h := tow_car.hitch_pos()
	var r := TowRules.roll_step(global_position, linear_velocity, h, tow_car.velocity, _tow_rope)
	_tow_taut = r["stretch"] > 0.0
	if TowRules.pops(r["stretch"], spring):
		var c := tow_car
		unhook_car()
		c.yank(6.0 * (0.5 if spring else 1.0))
		if is_inside_tree():
			Sfx.play_on(self, "boing", 0.6)
		if game != null:
			game.say("PING! The boulder would not come and the hook flew off. Chain it again.")
		return
	var j: float = r["jerk"] if _tow_slack >= TowRules.SLACK_TIME else 0.0
	_tow_slack = 0.0 if _tow_taut else _tow_slack + delta
	var v: Vector3 = r["vel"]
	linear_velocity = v
	var roll := Vector3(v.z, 0.0, -v.x) / RADIUS
	angular_velocity = angular_velocity.lerp(roll, minf(1.0, 10.0 * delta))
	if j > TowRules.JERK_FREE:
		tow_car.yank(TowRules.felt(j, spring))
		linear_velocity.y += minf(3.0, j * 0.25)
		_strain = 0.3
		if is_inside_tree():
			Sfx.play_on(self, "clang", clampf(1.2 - j * 0.03, 0.8, 1.2))
			FX.burst(self, global_position + Vector3(0, -RADIUS + 0.1, 0), Color(0.75, 0.65, 0.48), int(clampf(j * 1.5, 4.0, 16.0)), 0.16, 2.4, -2.0, "sphere", 85.0)
		if game != null:
			game.shake.emit(clampf(j * 0.03, 0.05, 0.3))


func _process(delta: float) -> void:
	if tow_rider != null and is_instance_valid(tow_rider) and _tow_line != null:
		var gb := global_position
		var ga := goat_anchor()
		var tg := ga - gb
		tg.y = 0.0
		gb += tg.normalized() * RADIUS * 0.85 if tg.length() > 0.01 else Vector3.ZERO
		_tow_line.draw(ga + Vector3(0, 0.5, 0), gb, _tow_rope, global_position.y - RADIUS + 0.06, _tow_taut, delta)
	elif tow_car != null and is_instance_valid(tow_car) and _tow_line != null:
		var b := global_position
		var floor_y := b.y - RADIUS + 0.06
		var to_car := tow_car.hitch_pos() - b
		to_car.y = 0.0
		b += to_car.normalized() * RADIUS * 0.85 if to_car.length() > 0.01 else Vector3.ZERO
		_tow_line.draw(tow_car.hitch_pos(), b, _tow_rope, floor_y, _tow_taut, delta)


## Run 125: the goat is paid for a long haul: coins, a bleat, a hop and hearts.
func _goat_tip(tip: int, goat) -> void:
	if game != null:
		game.earn(tip)
		game.say("Delivered by goat! She earned a $%d tip and wants everyone to know." % tip)
	if is_inside_tree() and goat != null and is_instance_valid(goat):
		Sfx.play_on(goat, "blip", 1.3)
		if goat.has_method("_hearts_burst"):
			goat._hearts_burst(3)
		if goat.has_method("pride"):
			goat.pride()
		if game != null:
			game.shake.emit(0.08)
	_goat_dist = 0.0


## The crusher takes it: no physics, no prompt.
func capture() -> void:
	var tip := TowRules.goat_haul_tip(_goat_dist) if tow_rider != null else 0
	var goat = tow_rider.mount if tip > 0 and is_instance_valid(tow_rider) else null
	unhook_car()
	if tip > 0:
		_goat_tip(tip, goat)
	captured = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	if _spot != null:
		_spot.visible = false
	_stop_rumble()


## The jaws squeeze it: shrink the picture (never the body).
func squeeze(amount: float) -> void:
	if _visual != null:
		_visual.scale = Vector3.ONE * clampf(amount, 0.05, 1.0)


## Called every physics frame the player (or goat) leans on it.
func shove(dir: Vector2, target: float, delta: float) -> void:
	if captured or dir == Vector2.ZERO:
		return
	sleeping = false
	var v := push_step(Vector2(linear_velocity.x, linear_velocity.z), dir, target, delta)
	linear_velocity.x = v.x
	linear_velocity.z = v.y
	var roll := Vector3(v.y, 0.0, -v.x) / RADIUS
	angular_velocity = angular_velocity.lerp(roll, minf(1.0, 8.0 * delta))
	_strain = 0.15


func heave(g: GameState) -> void:
	if captured or _done or heave_cd > 0.0:
		return
	heave_cd = HEAVE_COOLDOWN
	var pl: Node3D = get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	var dir := Vector2(0, 1)
	if pl != null:
		dir = Vector2(global_position.x - pl.global_position.x, global_position.z - pl.global_position.z)
	var v := heave_velocity(dir)
	sleeping = false
	linear_velocity = v
	angular_velocity = Vector3(v.z, 0.0, -v.x) / RADIUS
	g.shake.emit(0.18)
	if is_inside_tree():
		Sfx.play_on(self, "thud", 0.7)
		FX.burst(self, global_position + Vector3(0, -RADIUS + 0.1, 0), Color(0.75, 0.65, 0.48), 12, 0.18, 2.2, -2.0, "sphere", 85.0)
		if pl != null and pl.has_method("grunt"):
			pl.grunt()


func crack_by_hand(g: GameState) -> bool:
	if captured or _done:
		return false
	hand_hits += 1
	if _mat != null:
		_mat.set_shader_parameter("crack", float(hand_hits) / float(HAND_HITS))
		_mat.set_shader_parameter("crack_origin", Vector3(0, RADIUS, 0))
	g.shake.emit(0.12)
	if is_inside_tree():
		FX.hit_stop(get_tree(), 0.3)
		Sfx.play_on(self, "crack", 0.8 + 0.07 * hand_hits)
		FX.stone_chips(self, global_position + Vector3(0, 0.4, 0), Vector3.BACK, mini(hand_hits, 4), 4, Color(0.62, 0.62, 0.66))
	if hand_hits < HAND_HITS:
		return false
	_done = true
	var loot := hand_haul(kind, randf())
	var host := get_parent()
	for i in loot.size():
		var a := TAU * float(i) / float(loot.size())
		spawn_ore(host, g, loot[i], global_position + Vector3(cos(a) * 0.45, 0.15, sin(a) * 0.45), Vector3(cos(a) * 1.8, 3.0, sin(a) * 1.8))
	if is_inside_tree():
		FX.burst(host, global_position, Color(0.65, 0.64, 0.62), 26, 0.16, 4.5, -9.0)
		Sfx.play_on(host, "crunch", 1.0)
	g.say("Cracked it by hand. Gran's Rock Muncher would have got a LOT more out of that.")
	queue_free()
	return true


## A loose ore piece on the ground. Velocity is set directly: an impulse on a body added this
## frame lands before physics knows its mass.
static func spawn_ore(host: Node, g: GameState, id: String, at: Vector3, vel: Vector3, arm_delay: float = 0.0) -> WoodLog:
	var c := WoodLog.new()
	c.game = g
	c.item_id = id
	c.chunk_color = {"stone": MineRock.STONE_COLOR, "copper_ore": MineRock.ORE_COLOR, "gem": MineRock.GEM_COLOR}.get(id, WoodLog.drop_color(id))
	c.age = -arm_delay
	host.add_child(c)
	c.global_position = at
	c.linear_velocity = vel
	c.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
	return c


func _stop_rumble() -> void:
	if _rumble != null and _rumble.playing:
		_rumble.stop()


func _update_rumble(speed: float, grounded: bool, dist: float) -> void:
	var vol := rumble_volume(speed, grounded, dist)
	if vol <= 0.01:
		_stop_rumble()
		return
	if _rumble == null:
		_rumble = AudioStreamPlayer.new()
		_rumble.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		_rumble.stream = Sfx.make_rumble()
		add_child(_rumble)
	if not _rumble.playing:
		_rumble.play()
	_rumble.volume_db = linear_to_db(vol)
	_rumble.pitch_scale = 0.75 + clampf(speed / 6.0, 0.0, 0.7)


func _physics_process(delta: float) -> void:
	heave_cd = maxf(0.0, heave_cd - delta)
	_strain = maxf(0.0, _strain - delta)
	if _spot != null:
		_spot.global_position = global_position + Vector3(0, -RADIUS, 0)
	if captured or _done:
		return
	if tow_car != null:
		_tow_tick(delta)
	elif tow_rider != null:
		_goat_tick(delta)
	if game != null and GiantBall.lost(global_position, Terrain.is_water(global_position.x, global_position.z)):
		unhook_car()
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_position = home
		game.say("The boulder rolled off for a swim. It has trudged back to the rockfall.")
		return
	var flat := Vector2(linear_velocity.x, linear_velocity.z).length()
	var grounded := absf(linear_velocity.y) < 0.9
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var dist := 99.0 if pl == null else pl.global_position.distance_to(global_position)
	_update_rumble(flat, grounded, dist)
	if FX.is_hard_landing(_prev_vy, linear_velocity.y):
		FX.burst(self, global_position + Vector3(0, -RADIUS, 0), Color(0.75, 0.65, 0.48), 18, 0.2, 3.0, -2.0, "sphere", 85.0)
		Sfx.play_on(self, "thud", 0.55)
		if game != null:
			game.shake.emit(clampf(0.4 - dist * 0.04, 0.0, 0.35))
	_prev_vy = linear_velocity.y
	_puff -= delta
	if flat > 1.0 and grounded and _puff <= 0.0:
		_puff = 0.16
		var back := -Vector3(linear_velocity.x, 0, linear_velocity.z).normalized() * 0.45
		FX.burst(self, global_position + back + Vector3(0, -RADIUS + 0.06, 0), Color(0.74, 0.65, 0.5), 3, 0.16, 1.0, -0.6, "sphere", 80.0)
	_lay_track(flat, grounded)


## A flattened furrow behind it (kept by the yard so it outlives the boulder).
func _lay_track(flat: float, grounded: bool) -> void:
	var yard := get_parent() as BoulderYard
	if yard == null or yard.tracks == null or flat < 0.4 or not grounded:
		_rut_from = Vector3.INF
		return
	var at := global_position + Vector3(0, -RADIUS + 0.03, 0)
	if _rut_from == Vector3.INF:
		_rut_from = at
		return
	if _rut_from.distance_to(at) < 0.32:
		return
	yard.tracks.add_segment(_rut_from, at, Color(0.36, 0.3, 0.17, 0.34))
	_rut_from = at
