class_name WormCharm
extends Node3D
## Run 93: WORM CHARMING. Real worms come up when the soil is soaked (rain) and when they
## feel thumping through the ground (the old country trick of "worm grunting" or "worm
## fiddling": drum the earth and they pop up, thinking it's a mole). So:
##  - while it rains (or the grass is still soaked) a worm now and then noses up out of the
##    grass near you, with a little soil bump, and lies there wriggling: pick it up before
##    it burrows again or a hen gets it;
##  - jump and land on wet grass to THUMP. Three thumps on the same spot within a few
##    seconds and 1-3 worms burst up around your feet in a spray of soil (wetter = more,
##    a big drop = one more). A soil ring shows the vibration spreading out.
## Gathering stays physical: every worm is a live pick-up that crawls off (WoodLog "worm").
## Sources: https://en.wikipedia.org/wiki/Worm_charming ,
## https://www.snexplores.org/article/grunting-worms ,
## https://www.livescience.com/animals/why-do-worms-come-out-in-the-rain

const MIN_WET := 0.25          ## soil this damp or wetter can be charmed
const THUMPS_NEEDED := 3
const THUMP_WINDOW := 5.0      ## seconds a thump keeps counting
const THUMP_SPOT := 3.0        ## metres: thumps further apart than this start over
const MIN_FALL := 2.5          ## m/s landing speed that counts as a thump (a normal hop is ~5)
const DAILY_CAP := 12          ## worms the ground gives up per day (rain + charming)
const RAIN_CAP_LOOSE := 4      ## rain worms lying about at once
const CHARM_COOLDOWN := 4.0

var game: GameState
var thumps := 0
var since_thump := 99.0
var thump_at := Vector3.INF
var given_today := 0
var _rain_t := 0.0
var _cool := 0.0
var _told := false


## Pure (tested): can worms come up here? Grass only, wet enough, not in water.
static func can_surface(surface: String, wet: float, in_water: bool) -> bool:
	return surface == "grass" and wet >= MIN_WET and not in_water


## Pure (tested): how many worms a finished charm brings up.
static func worms_for(wet: float, fall: float) -> int:
	if wet < MIN_WET:
		return 0
	var n := 1
	if wet >= 0.6:
		n += 1
	if fall >= 7.5:
		n += 1
	return mini(3, n)


## Pure (tested): count one thump. Returns the new thump count; a thump too late or too
## far from the last starts a fresh count at 1.
static func add_thump(count: int, since_last: float, dist_from_last: float) -> int:
	if since_last > THUMP_WINDOW or dist_from_last > THUMP_SPOT:
		return 1
	return count + 1


## Pure (tested): seconds between rain worms (INF = none). Pouring rain is busiest; still-soaked
## grass after a shower gives the odd straggler.
static func rain_interval(raining: bool, wet: float) -> float:
	if raining and wet >= MIN_WET:
		return 14.0
	if wet >= 0.6:
		return 30.0
	return INF


## Pure (tested): chance that tilling a patch turns a worm up (damp soil is livelier).
static func hoe_chance(wet: float) -> float:
	return 0.45 if wet >= MIN_WET else 0.2


## Pure (tested): worms left to give today.
static func allowance(given: int) -> int:
	return maxi(0, DAILY_CAP - given)


func _ready() -> void:
	add_to_group("worm_charm")
	add_to_group("daily")


func on_new_day(_g: GameState) -> void:
	given_today = 0
	thumps = 0


func _g() -> GameState:
	if game == null:
		game = get_node_or_null("/root/Game") as GameState
	return game


func _here_ok(pos: Vector3) -> bool:
	var g := _g()
	var y := Critter.ground_y(pos.x, pos.z)
	var in_water := y < Terrain.WATER_LEVEL + 0.05 or g.water_depth(pos) > 0.15
	var town := absf(pos.z - 16.0) < 6.0 and absf(pos.x) < 62.0   # pavements and shopfronts
	return can_surface(Sfx.surface_at(pos), g.ground_wet, in_water) and not town and pos.x < 300.0 and not Moon.inside(pos)


## The player landed. Returns true when this landing counted as a thump.
func landed(pos: Vector3, fall: float) -> bool:
	if fall < MIN_FALL or _cool > 0.0 or not _here_ok(pos):
		return false
	var g := _g()
	var dist := INF if thump_at == Vector3.INF else Vector2(pos.x - thump_at.x, pos.z - thump_at.z).length()
	thumps = add_thump(thumps, since_thump, dist)
	since_thump = 0.0
	thump_at = pos
	var host := _host()
	var ground := Vector3(pos.x, Critter.ground_y(pos.x, pos.z) + 0.04, pos.z)
	# The vibration: a soil-coloured ring rolls out, bigger each thump.
	FX.shock_ring(host, ground, Color(0.42, 0.3, 0.18, 0.8), 1.2 + 0.7 * thumps, 0.55)
	FX.burst(host, ground, Color(0.35, 0.25, 0.14), 6 + thumps * 3, 0.06, 1.6, -7.0, "box", 70.0)
	Sfx.play_on(host, "thud", 0.75 + 0.12 * thumps)
	if not _told:
		_told = true
		g.say("THUMP. Soggy ground... drum it a few times and the worms think a mole's coming.")
	if thumps >= THUMPS_NEEDED:
		thumps = 0
		_cool = CHARM_COOLDOWN
		var n := mini(worms_for(g.ground_wet, fall), allowance(given_today))
		if n <= 0:
			g.say("Thump thump... nothing. The worms have had enough excitement for today.")
			return true
		for i in n:
			var a := TAU * float(i) / float(n) + randf() * 0.8
			surface_worm(ground + Vector3(cos(a), 0, sin(a)) * randf_range(2.9, 3.6), 1.0)   # just out of magnet reach: go and grab them
		FX.float_text(host, ground + Vector3(0, 1.6, 0), "Worm charmed! +%d" % n, Color(0.95, 0.55, 0.55))
		g.shake.emit(0.06)
		g.say(["Worms! Up they come, blinking. Well, they would if they had eyes.", "It worked! Grab them before they wriggle back down.", "The ground erupts with deeply confused worms."][randi() % 3])
	return true


## One worm noses up out of the soil at `at`: a little mound and a spray of soil, then a live
## worm pick-up that wriggles free. `pop` 0..1 is how hard it comes up.
## `counted` false = a Worm Fiddle brought it up (the fiddle keeps its own daily count).
func surface_worm(at: Vector3, pop: float = 0.4, counted: bool = true) -> WoodLog:
	var g := _g()
	if counted:
		if allowance(given_today) <= 0:
			return null
		given_today += 1
	var host := _host()
	var ground := Vector3(at.x, Critter.ground_y(at.x, at.z), at.z)
	_mound(host, ground)
	FX.burst(host, ground + Vector3(0, 0.05, 0), Color(0.33, 0.23, 0.13), 8, 0.05, 1.2 + 1.4 * pop, -8.0, "box", 50.0)
	var dir := Vector2(randf() - 0.5, randf() - 0.5).normalized() * (0.4 + 0.8 * pop)
	var w := Boulder.spawn_ore(host, g, "worm", ground + Vector3(0, 0.12, 0), Vector3(dir.x, 1.6 + 2.0 * pop, dir.y), 0.3)
	w.angular_velocity = Vector3.ZERO
	return w


## A small dome of turned-up soil that sinks back over a few seconds.
func _mound(host: Node, ground: Vector3) -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.14
	sm.radial_segments = 8
	sm.rings = 3
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.21, 0.12)
	mat.roughness = 0.55   # wet soil glistens a little
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(m)
	m.global_position = ground
	m.scale = Vector3(0.2, 0.2, 0.2)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(1.2, 1.0, 1.2), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.5)
	tw.tween_property(m, "scale", Vector3(1.4, 0.05, 1.4), 2.0)
	tw.tween_callback(m.queue_free)


func _host() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null else get_parent()


func _loose_worms() -> int:
	var n := 0
	for w in get_tree().get_nodes_in_group("pickup"):
		if w is WoodLog and w.item_id == "worm" and not w.carried:
			n += 1
	return n


func _process(delta: float) -> void:
	since_thump += delta
	_cool = maxf(0.0, _cool - delta)
	var g := _g()
	if g == null:
		return
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		return
	var every := rain_interval(Weather.is_wet(g.weather()), g.ground_wet)
	if every == INF:
		_rain_t = 0.0
		return
	_rain_t += delta
	if _rain_t < every:
		return
	_rain_t = randf() * every * 0.3
	if _loose_worms() >= RAIN_CAP_LOOSE:
		return
	for tries in 4:
		var a := randf() * TAU
		var at := p.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.5, 7.5)
		if _here_ok(at):
			surface_worm(at, 0.25)
			return
