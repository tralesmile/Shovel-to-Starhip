class_name WeathervaneSpot
extends Interactable
## Gran's Weathervane: a tin rooster on a post that swings to face the wind on a springy,
## overshooting pivot. Gusts shove it about, sprinting past nudges it, [E] gives it a spin and
## reads you the wind and tomorrow's sky.

const STIFFNESS := 9.0      ## pull towards the wind
const DAMPING := 1.6        ## low on purpose: it should overshoot and settle
const SPIN_KICK := 11.0     ## rad/s from a spin
const MAX_SPEED := 14.0
const TOP_Y := 1.75

var angle := 0.0            ## current heading (rad about Y)
var speed := 0.0
var _t := 0.0
var _squeak_t := 0.0
var _arm: Node3D
var _cup_spin := 0.0
var _cups: Node3D
var _ghosts: Array = []     ## two fading copies of the rooster trailing behind a fast spin
var _drip_t := 0.0
var _glint: MeshInstance3D
var _sun: DirectionalLight3D
var glint_now := 0.0


## Pure (tested): heading the rooster wants. It faces INTO the wind, so it looks where the wind
## comes from; `gust` (-1..1) wobbles it a little.
static func target_angle(wind: Vector2, gust: float) -> float:
	if wind.length() < 0.01:
		return 0.0
	return atan2(wind.x, wind.y) + gust * 0.35


## Pure (tested): one spring step; returns [angle, speed]. Angle takes the short way round.
static func step(a: float, v: float, target: float, delta: float) -> Array:
	var err := wrapf(target - a, -PI, PI)
	v += (err * STIFFNESS - v * DAMPING) * delta
	v = clampf(v, -MAX_SPEED, MAX_SPEED)
	return [wrapf(a + v * delta, -PI, PI), v]


## Pure (tested): shove from something passing at `rel` (vector from vane to it) with `vel`.
static func nudge(rel: Vector2, vel: Vector2) -> float:
	if rel.length() > 2.2 or vel.length() < 3.0:
		return 0.0
	return clampf(rel.x * vel.y - rel.y * vel.x, -1.0, 1.0) * -1.6 * (vel.length() / 8.0)


## Pure (tested): kick for one [E] spin. A fresh spin picks a random side (`coin` 0..1); a spin
## while it is still turning pushes the SAME way and adds more, so quick taps wind it up.
static func spin_kick(cur: float, coin: float) -> float:
	if absf(cur) > 2.0:
		return signf(cur) * SPIN_KICK * 0.7
	return SPIN_KICK * (1.0 if coin < 0.5 else -1.0)


## Pure (tested): creak pitch rises with how fast it is whirling.
static func creak_pitch(spd: float) -> float:
	return clampf(1.4 + absf(spd) * 0.06, 1.4, 2.4)


## Pure (tested): how visible the blur ghosts are (0..1); none below a lazy swing.
static func blur_amount(spd: float) -> float:
	return clampf((absf(spd) - 3.0) / 8.0, 0.0, 1.0)


## Pure (tested): 0..1 flash off the flat tin tail. The plate faces sideways from the rooster
## (local X), so it throws a flash when that face points at the sun (`sun` = ground-plane
## direction towards the sun, either side counts). Needs daylight and no rain.
static func glint_amount(a: float, sun: Vector2, daylight: float, wet: bool) -> float:
	if wet or daylight <= 0.05 or sun.length() < 0.01:
		return 0.0
	var n := Vector2(cos(a), -sin(a))
	var d := absf(n.dot(sun.normalized()))
	return clampf((d - 0.9) / 0.1, 0.0, 1.0) * clampf(daylight, 0.0, 1.0)


## Pure (tested): the "ping" sound pitch/volume gate: only on the rising edge of a bright flash.
static func glint_ping(prev: float, cur: float) -> bool:
	return prev < 0.6 and cur >= 0.6


## Pure (tested): seconds between rain drips off the tail; 0 means none (dry weather).
static func drip_interval(wet: bool, spd: float) -> float:
	if not wet:
		return 0.0
	return clampf(0.9 - absf(spd) * 0.06, 0.25, 0.9)


## Pure (tested): the line [E] reads out.
static func report(wind: Vector2, tomorrow: String) -> String:
	var sky := "a clear day"
	if tomorrow == Weather.STORM:
		sky = "a STORM. Tie down the goat"
	elif tomorrow == Weather.RAIN:
		sky = "rain. The crops will drink for free"
	return "Wind blows to the %s. Tomorrow: %s." % [Wind.compass(wind), sky]


func _ready() -> void:
	var tin := Color(0.62, 0.66, 0.72)
	var post := Art.box(Vector3(0.08, TOP_Y, 0.08), Color(0.4, 0.29, 0.18))
	post.position.y = TOP_Y * 0.5
	add_child(post)
	for i in 4:
		var rod := Art.box(Vector3(0.5, 0.025, 0.025), Color(0.3, 0.32, 0.36))
		rod.position.y = TOP_Y - 0.4
		rod.rotation.y = i * PI * 0.25
		add_child(rod)
	_arm = Node3D.new()
	_arm.position.y = TOP_Y
	add_child(_arm)
	var shaft := Art.box(Vector3(0.04, 0.04, 0.7), tin.darkened(0.2))
	_arm.add_child(shaft)
	var body := Art.sphere(0.13, Color(0.85, 0.28, 0.2), 5, 8)
	body.scale = Vector3(0.7, 0.85, 1.35)
	body.position = Vector3(0, 0.14, -0.1)
	_arm.add_child(body)
	var head := Art.sphere(0.07, Color(0.85, 0.28, 0.2), 5, 8)
	head.position = Vector3(0, 0.3, -0.24)
	_arm.add_child(head)
	var beak := Art.box(Vector3(0.025, 0.025, 0.09), Color(0.95, 0.75, 0.2))
	beak.position = Vector3(0, 0.29, -0.33)
	_arm.add_child(beak)
	var comb := Art.box(Vector3(0.02, 0.06, 0.07), Color(0.95, 0.15, 0.12))
	comb.position = Vector3(0, 0.38, -0.24)
	_arm.add_child(comb)
	var tail := Art.box(Vector3(0.025, 0.3, 0.2), tin)
	tail.position = Vector3(0, 0.2, 0.3)
	tail.rotation.x = -0.4
	_arm.add_child(tail)
	var arrow := Art.box(Vector3(0.03, 0.12, 0.12), tin)
	arrow.position = Vector3(0, 0, 0.38)
	_arm.add_child(arrow)
	for gi in 2:
		var gh := _arm.duplicate() as Node3D
		add_child(gh)
		gh.visible = false
		for m in gh.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).transparency = 0.55 + gi * 0.25
		_ghosts.append(gh)
	_glint = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	_glint.mesh = q
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.albedo_texture = _star_tex()
	gm.albedo_color = Color(1, 0.97, 0.85)
	_glint.material_override = gm
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.position = Vector3(0, 0.2, 0.3)
	_glint.visible = false
	_arm.add_child(_glint)
	_cups = Node3D.new()
	_cups.position.y = TOP_Y - 0.4
	add_child(_cups)
	for i in 3:
		var cup := Art.sphere(0.06, Color(0.9, 0.82, 0.45), 4, 6)
		var a := i * TAU / 3.0
		cup.position = Vector3(cos(a) * 0.26, 0.0, sin(a) * 0.26)
		_cups.add_child(cup)


## A little 4-point sparkle drawn in code (no asset): bright core, thin cross rays.
static func _star_tex() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx := (x + 0.5) / n * 2.0 - 1.0
			var dy := (y + 0.5) / n * 2.0 - 1.0
			var core := exp(-(dx * dx + dy * dy) * 18.0)
			var ray := exp(-absf(dx) * 22.0) * exp(-absf(dy) * 2.2) + exp(-absf(dy) * 22.0) * exp(-absf(dx) * 2.2)
			var v := clampf(core + ray * 0.8, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, v))
	return ImageTexture.create_from_image(img)


func _find_sun() -> void:
	var l := get_tree().root.find_children("*", "DirectionalLight3D", true, false)
	if not l.is_empty():
		_sun = l[0] as DirectionalLight3D


func get_prompt(_game: GameState) -> String:
	return "[E] Spin the weathervane"


func interact(game: GameState) -> void:
	speed = clampf(speed + spin_kick(speed, randf()), -MAX_SPEED, MAX_SPEED)
	Sfx.play_on(self, "creak", creak_pitch(speed))
	if absf(speed) > MAX_SPEED * 0.9:
		game.say("WHIRL! The rooster is a blur.")
		return
	game.say(report(Wind.dir_for(game.day), Weather.for_day(game.day + 1)))


func _process(delta: float) -> void:
	var g := get_node_or_null("/root/Game") as GameState
	if g == null:
		return
	_t += delta
	var wind := Wind.dir_for(g.day)
	var gust := sin(_t * 0.7 + position.x) * sin(_t * 1.9 + position.z * 0.5)
	if Weather.is_wet(g.weather()):
		gust *= 2.2
	var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if pl != null:
		var rel := Vector2(pl.global_position.x - global_position.x, pl.global_position.z - global_position.z)
		speed += nudge(rel, Vector2(pl.velocity.x, pl.velocity.z)) * delta * 20.0
	var before := speed
	var r := step(angle, speed, target_angle(wind, gust), delta)
	angle = r[0]
	speed = r[1]
	_arm.rotation.y = angle
	_arm.rotation.z = clampf(speed * 0.012, -0.12, 0.12)
	var blur := blur_amount(speed)
	for gi in _ghosts.size():
		var gh := _ghosts[gi] as Node3D
		gh.visible = blur > 0.0
		gh.position.y = TOP_Y
		gh.rotation.y = angle - signf(speed) * 0.07 * (gi + 1) * (0.4 + blur)
		gh.rotation.z = _arm.rotation.z
	var wet := Weather.is_wet(g.weather())
	var every := drip_interval(wet, speed)
	if every > 0.0:
		_drip_t -= delta
		if _drip_t <= 0.0:
			_drip_t = every * randf_range(0.8, 1.3)
			_drip()
	_cup_spin += delta * (2.0 + 5.0 * (1.0 + gust) + absf(speed))
	_cups.rotation.y = _cup_spin
	if _sun == null or not is_instance_valid(_sun):
		_find_sun()
	if _sun != null:
		var to_sun := _sun.global_transform.basis.z
		var gl := glint_amount(angle, Vector2(to_sun.x, to_sun.z), g.sun_amount(), Weather.is_wet(g.weather()))
		if glint_ping(glint_now, gl):
			Sfx.play_on(self, "blip", 2.2)
		glint_now = gl
		_glint.visible = gl > 0.02
		_glint.scale = Vector3.ONE * (0.4 + gl * 0.9)
		(_glint.material_override as StandardMaterial3D).albedo_color.a = gl
	_squeak_t -= delta
	if absf(speed) > 6.0 and absf(before) <= 6.0 and _squeak_t <= 0.0:
		_squeak_t = 0.8
		Sfx.play_on(self, "creak", randf_range(1.7, 2.1))


func _drip() -> void:
	## A bead of rain gathers on the tail and falls to the ground.
	var tip := _arm.to_global(Vector3(0, 0.05, 0.4))
	var d := Art.sphere(0.018, Color(0.7, 0.85, 1.0), 4, 6)
	d.top_level = true
	add_child(d)
	d.global_position = tip
	var tw := d.create_tween()
	tw.tween_property(d, "global_position:y", global_position.y + 0.02, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(d.queue_free)
