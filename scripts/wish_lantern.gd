class_name WishLantern
extends Node3D
## Gran's wish lantern (paper, hay and a chip of fallen star). Set it down, hold [E] to warm it
## until it swells and tugs, then let go. It rises, leans with the day's wind and swings under
## itself; after dark, high up, it carries your wish to a passing star.

const ITEM := "wish_lantern"
const SHADER := preload("res://scripts/shaders/paper_lantern.gdshader")
const WARM_TIME := 2.4       ## seconds of holding to fill it
const READY := 0.9           ## heat at which letting go works
const HOLD_LIMIT := 1.3      ## seconds past full before it wrenches itself free
const WALK_OFF := 3.5        ## walk this far away and you pack it up again
const RISE_SPEED := 1.5
const DRIFT_SPEED := 1.3
const WISH_AT := 9.0         ## seconds into the flight
const LIFE := 45.0
const WISHES := [
	{"kind": "speed", "line": "Your wish: quicker boots. Your legs agree."},
	{"kind": "spring", "line": "Your wish: to be a bit nearer the Moon. Your knees take it literally."},
	{"kind": "stamina", "line": "Your wish: to never get puffed out. Granted, for a bit."},
	{"kind": "nose", "line": "Your wish: finders keepers. Loose things lean your way."},
]
const WISH_SECS := 240.0

var game: GameState
var player: Node3D           ## the farmer (untyped on purpose: tests load this before the Game autoload)
var starfall: StarFall
var heat := 0.0
var over := 0.0              ## seconds held past full
var flying := false
var age := 0.0
var vel := Vector3.ZERO
var tilt := Vector2.ZERO     ## pendulum lean (x, z)
var tilt_vel := Vector2.ZERO
var wished := false
var _idle := 0.0
var _body: Node3D
var _paper: ShaderMaterial
var _flame: MeshInstance3D
var _light: OmniLight3D


## Pure (tested): heat after `delta` seconds; drizzle makes it sluggish, letting go cools it.
static func heat_step(h: float, holding: bool, rain: bool, delta: float) -> float:
	var rate := 1.0 / WARM_TIME * (0.6 if rain else 1.0) if holding else -0.3
	return clampf(h + rate * delta, 0.0, 1.0)


## Pure (tested): upward speed eases towards a gentle climb that fades as the flame dies.
static func rise_step(vy: float, age_s: float, delta: float) -> float:
	var want := RISE_SPEED * clampf((LIFE - age_s) / 15.0, 0.25, 1.0)
	return move_toward(vy, want, 1.1 * delta)


## Pure (tested): the lantern's lean is a lightly damped pendulum. Returns [tilt, tilt_vel].
static func sway_step(t: Vector2, v: Vector2, delta: float) -> Array:
	v += (-t * 5.5 - v * 0.55) * delta
	return [t + v * delta, v]


## Pure (tested): each day has its own wish.
static func wish_for(day: int) -> Dictionary:
	return WISHES[posmod(day, WISHES.size())]


func _ready() -> void:
	_body = Node3D.new()
	_body.position.y = 0.36
	add_child(_body)
	var shell := CylinderMesh.new()
	shell.top_radius = 0.34
	shell.bottom_radius = 0.22
	shell.height = 0.62
	shell.radial_segments = 24
	shell.rings = 10
	shell.cap_bottom = false
	var paper := MeshInstance3D.new()
	paper.mesh = shell
	_paper = ShaderMaterial.new()
	_paper.shader = SHADER
	paper.material_override = _paper
	_body.add_child(paper)
	var hoop := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.205
	torus.outer_radius = 0.24
	hoop.mesh = torus
	hoop.material_override = Art.mat(Color(0.45, 0.3, 0.16))
	hoop.position.y = -0.31
	_body.add_child(hoop)
	_flame = Art.sphere(0.075, Color(1.0, 0.82, 0.35))
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.86, 0.4)
	_flame.material_override = fm
	_flame.position.y = -0.27
	_body.add_child(_flame)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.68, 0.32)
	_light.omni_range = 7.0
	_light.position.y = -0.15
	_body.add_child(_light)
	_apply_look()


func _process(delta: float) -> void:
	if game == null:
		return
	var holding: bool = player != null and not game.talking and not game.map_open and bool(player.call("_stump_held"))
	tick(delta, holding, player.global_position if player != null else global_position)


## One step. Returns false once the lantern is gone.
func tick(delta: float, holding: bool, farmer: Vector3) -> bool:
	if flying:
		return _fly(delta)
	if Vector2(farmer.x - global_position.x, farmer.z - global_position.z).length() > WALK_OFF:
		game.say("You fold the wish lantern back into your pocket.")
		return _gone()
	var was := heat
	heat = heat_step(heat, holding, Weather.is_wet(game.weather()), delta)
	if was < READY and heat >= READY:
		game.say("It tugs at your fingers. Let go!")
		Sfx.play_on(self, "chime", 1.3)
	if heat >= READY and not holding:
		lift_off()
	elif heat >= 1.0:
		over += delta
		if over >= HOLD_LIMIT:
			lift_off()
	else:
		over = 0.0
	if not flying:
		_idle = 0.0 if holding or heat > 0.0 else _idle + delta
		if _idle > 30.0:
			return _gone()
		# Nearly full, it floats off the grass and jiggles.
		var k := smoothstep(0.6, 1.0, heat)
		_body.position.y = 0.36 + k * 0.45 + (sin(Time.get_ticks_msec() * 0.011) * 0.025 * k)
		_body.rotation.z = sin(Time.get_ticks_msec() * 0.007) * 0.09 * k
		_apply_look()
	return true


func lift_off() -> void:
	if flying or not game.remove_item(ITEM, 1):
		return
	flying = true
	age = 0.0
	# A lantern let go just as it tugs goes up cleanly; one that tore free swings wildly.
	var snatched := over >= HOLD_LIMIT
	vel = Vector3(0, 0.3 if snatched else 1.0, 0)
	tilt_vel = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * (1.6 if snatched else 0.45)
	heat = 1.0
	_apply_look()
	FX.burst(self, global_position + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.45), 14, 0.06, 2.0, -2.0, "sphere", 180.0, true)
	var sparks := FX.emitter(_body, Color(1.0, 0.65, 0.2), 16, 1.4, 0.035, Vector3(0.08, 0.02, 0.08), Vector3(0, -0.6, 0), true, "sphere")
	sparks.position.y = -0.3
	sparks.emitting = true
	Sfx.play_on(self, "swish", 0.7)
	game.say("Up it goes...")


func _fly(delta: float) -> bool:
	age += delta
	var wind := Wind.dir_for(game.day)
	var drift := Vector3(wind.x, 0, wind.y) * DRIFT_SPEED * clampf(position.y * 0.15 + 0.2, 0.2, 1.0)
	vel.x = move_toward(vel.x, drift.x, 0.5 * delta)
	vel.z = move_toward(vel.z, drift.z, 0.5 * delta)
	vel.y = rise_step(vel.y, age, delta)
	position += vel * delta
	var s := sway_step(tilt, tilt_vel, delta)
	tilt = s[0]
	tilt_vel = s[1]
	# gusts keep nudging it
	tilt_vel += Vector2(sin(age * 1.7), cos(age * 1.3)) * 0.25 * delta
	_body.rotation = Vector3(tilt.y + vel.z * 0.08, age * 0.35, -tilt.x - vel.x * 0.08)
	_apply_look()
	if not wished and age >= WISH_AT:
		grant()
	if age >= LIFE:
		return _gone()
	return true


func grant() -> void:
	wished = true
	if not StarFall.is_dark(game.time_of_day):
		game.say("A lovely lantern. Wishes only work after dark, mind.")
		return
	var w := wish_for(game.day)
	var secs := LanternFestival.wish_secs(WISH_SECS, game.day, game.time_of_day)
	game.buffs = FoodBuffs.add_buff(game.buffs, w["kind"], secs)
	if starfall != null:
		starfall.streak_now()
	FX.burst(self, global_position + Vector3(0, 0.8, 0), Color(1.0, 0.95, 0.7), 26, 0.14, 3.5, 0.0, "sphere", 180.0, true)
	game.say(w["line"] + (" Lantern night doubles it!" if secs > WISH_SECS else ""))


func _apply_look() -> void:
	var glow := clampf(heat, 0.0, 1.0) * (clampf((LIFE - age) / 8.0, 0.0, 1.0) if flying else 1.0)
	_paper.set_shader_parameter("glow", glow)
	_paper.set_shader_parameter("slack", clampf(1.0 - heat * 1.15, 0.0, 1.0))
	_flame.visible = glow > 0.02
	_flame.scale = Vector3.ONE * lerpf(0.4, 1.0, glow) * Vector3(1.0, 1.5, 1.0)
	_light.light_energy = glow * 2.6


func _gone() -> bool:
	queue_free()
	set_process(false)
	return false
