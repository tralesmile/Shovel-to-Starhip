class_name WormFiddleSpot
extends Interactable
## Run 94: GRAN'S WORM FIDDLE (build piece). The real worm grunters of the Florida panhandle
## drive a wooden stake (a "stob") into the ground and rub a flat iron bar (a "rooping iron")
## across its top. The low buzz runs through the soil, the worms take it for a digging mole
## and come wriggling up to escape. So: plant the stake on grass, then tap [E] in time with
## the iron's stroke. Strokes on the beat build up a hum you can see (soil rings roll out
## and the stake shivers); scrape off the beat and it squeals and the hum fades. Once the
## ground is humming, worms nose up around you, faster the stronger the hum and the wetter
## the soil. It works on dry days too (slower), which is the point: bait without rain.
## A fiddling session draws a robin: she perches on the stob and waits for worms, then
## nips down to pinch one (Robin, RobinWatch). Gran's notes: "Robins are worse than hens."
## Sources: https://www.smithsonianmag.com/travel/in-this-tiny-town-in-floridas-panhandle-fishermen-are-hooked-on-worm-grunting-and-the-worms-are-still-taking-the-bait-180988579/ ,
## https://www.popsci.com/science/worm-grunters-florida/ , https://en.wikipedia.org/wiki/Worm_charming
## Saved on the build entry: entry["fd"] day, entry["fg"] worms given that day.

const BEAT := 0.8              ## seconds per stroke of the iron
const WINDOW := 0.17           ## seconds either side of the beat that count as "on it"
const GOOD_GAIN := 0.2
const BAD_GAIN := 0.03
const DECAY := 0.1             ## hum lost per second
const SURFACE_AT := 0.5        ## hum needed before worms come up
const DAILY_CAP := 8           ## worms one stob brings up per day
const RING_MIN := 2.4          ## metres: worms come up between these from the stake
const RING_MAX := 4.6

var entry := {}
var hum := 0.0
var given_today := 0
var day_of_count := -1
var _beat_t := -1.0            ## <0 = not fiddling; else seconds since the first stroke
var _surface_t := 0.0
var _stake: Node3D
var _iron: Node3D
var _cue_mat: StandardMaterial3D
var _stroke := 0.0             ## 1 -> 0 animation of the last stroke
var _told := false


## Pure (tested): distance in seconds from the nearest beat for a stroke `t` seconds after
## the first one.
static func off_beat(t: float) -> float:
	var ph := fposmod(t, BEAT)
	return minf(ph, BEAT - ph)


## Pure (tested): hum after one stroke. The first stroke (beat clock not started) sets the beat.
static func stroke(h: float, t: float, started: bool) -> float:
	if not started:
		return clampf(h + GOOD_GAIN * 0.5, 0.0, 1.0)
	return clampf(h + (GOOD_GAIN if off_beat(t) <= WINDOW else BAD_GAIN), 0.0, 1.0)


## Pure (tested): seconds between worms at this hum (INF = none yet). Dry soil is half as
## quick, soaked soil a quarter quicker.
static func surface_interval(h: float, wet: float) -> float:
	if h < SURFACE_AT:
		return INF
	var base := lerpf(3.4, 1.5, clampf((h - SURFACE_AT) / (1.0 - SURFACE_AT), 0.0, 1.0))
	if wet < WormCharm.MIN_WET:
		base *= 2.0
	elif wet >= 0.6:
		base *= 0.75
	return base


## Pure (tested): worms this stob can still give today.
static func left_today(given: int) -> int:
	return maxi(0, DAILY_CAP - given)


## Pure (tested): the stob only sings in soil (grass); roads, floors, the mine and the Moon are too hard.
static func can_fiddle(surface: String, in_water: bool) -> bool:
	return surface == "grass" and not in_water


func _ready() -> void:
	add_to_group("worm_fiddle")
	add_to_group("daily")
	interact_radius = 1.7
	_build()


func set_entry(d: Dictionary) -> void:
	entry = d
	day_of_count = int(d.get("fd", -1))
	given_today = int(d.get("fg", 0))
	var g := _game()
	if g != null and day_of_count != g.day:
		given_today = 0   # a new day since this stob was last played


func _game() -> GameState:
	return get_node_or_null("/root/Game") as GameState


func on_new_day(_g: GameState) -> void:
	given_today = 0
	if not entry.is_empty():
		entry["fg"] = 0


func fiddling() -> bool:
	return _beat_t >= 0.0


func soil_ok() -> bool:
	var g := _game()
	var p := global_position
	var y := Critter.ground_y(p.x, p.z)
	var wet_feet := y < Terrain.WATER_LEVEL + 0.05 or (g != null and g.water_depth(p) > 0.15)
	return can_fiddle(Sfx.surface_at(p), wet_feet) and not Moon.inside(p)


## True while the iron is close enough to the beat that a stroke now counts as good.
func on_beat_now() -> bool:
	return fiddling() and off_beat(_beat_t) <= WINDOW


func get_prompt(game: GameState) -> String:
	if not soil_ok():
		return "Worm Fiddle: the stob won't sing in hard ground. Plant it on grass."
	if left_today(given_today) <= 0:
		return "Worm Fiddle: the worms round here have heard enough fiddling for today."
	if not fiddling():
		return "[E] Rub the iron on the stob (keep tapping in time)"
	var bar := "#".repeat(int(round(hum * 10.0))) + ".".repeat(10 - int(round(hum * 10.0)))
	var wet := "" if game.ground_wet >= WormCharm.MIN_WET else "  (dry soil: slow)"
	return ("[E] RUB NOW!  " if on_beat_now() else "[E] ...wait for it...  ") + "Hum [" + bar + "]" + wet


func interact(game: GameState) -> void:
	if not soil_ok():
		game.say("You scrape the iron on the stob. It clonks. Worms live in soil, not in that.")
		Sfx.play_on(self, "clack", 0.8)
		return
	if left_today(given_today) <= 0:
		game.say("Bzzzz... nothing. Even worms need a day off. Try again tomorrow.")
		return
	var started := fiddling()
	var good := not started or off_beat(_beat_t) <= WINDOW
	hum = stroke(hum, _beat_t, started)
	if not started:
		_beat_t = 0.0
		_surface_t = 0.0
	_stroke = 1.0
	var host := _host()
	var ground := Vector3(global_position.x, Critter.ground_y(global_position.x, global_position.z) + 0.03, global_position.z)
	if good:
		Sfx.play_on(self, "buzz", 0.7 + 0.6 * hum)
		FX.shock_ring(host, ground, Color(0.42, 0.3, 0.18, 0.75), 1.0 + 3.2 * hum, 0.6)
		FX.burst(host, ground + Vector3(0, 0.05, 0), Color(0.36, 0.26, 0.15), 3 + int(hum * 6.0), 0.04, 0.9 + hum, -7.0, "box", 80.0)
	else:
		Sfx.play_on(self, "squeak", 0.7)
		FX.float_text(host, global_position + Vector3(0, 1.3, 0), "screeech", Color(0.85, 0.85, 0.8))
	if not _told:
		_told = true
		game.say("Bzzzzzrrrr. Keep the strokes even: the worms think it's a mole digging and come up to escape.")


func _host() -> Node:
	var cs := get_tree().current_scene if is_inside_tree() else null
	return cs if cs != null else get_parent()


## One worm comes up somewhere on the ring around the stake. Returns it (or null).
func surface_one() -> WoodLog:
	var wc := get_tree().get_first_node_in_group("worm_charm") as WormCharm
	if wc == null or left_today(given_today) <= 0:
		return null
	for tries in 6:
		var a := randf() * TAU
		var at := global_position + Vector3(cos(a), 0, sin(a)) * randf_range(RING_MIN, RING_MAX)
		if Sfx.surface_at(at) != "grass" or Critter.ground_y(at.x, at.z) < Terrain.WATER_LEVEL + 0.05:
			continue
		var w := wc.surface_worm(at, 0.35 + 0.4 * hum, false)
		if w != null:
			given_today += 1
			var g := _game()
			if g != null:
				day_of_count = g.day
			if not entry.is_empty():
				entry["fg"] = given_today
				entry["fd"] = day_of_count
			return w
	return null


func _process(delta: float) -> void:
	_animate(delta)
	if not fiddling():
		return
	_beat_t += delta
	hum = maxf(0.0, hum - DECAY * delta)
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if hum <= 0.0 or (p != null and p.global_position.distance_to(global_position) > interact_radius + 1.5):
		_beat_t = -1.0   # walked off or let it die away: the next stroke starts a new beat
		hum = 0.0
		return
	var g := _game()
	var every := surface_interval(hum, g.ground_wet if g != null else 0.0)
	if every == INF:
		_surface_t = 0.0
		return
	_surface_t += delta
	if _surface_t >= every:
		_surface_t = 0.0
		if surface_one() != null and g != null and given_today == 1:
			g.say("There's one! Up it comes, fleeing a mole that isn't there.")


func _animate(delta: float) -> void:
	if _stake == null:
		return
	_stroke = maxf(0.0, _stroke - delta * 3.0)
	# The stob shivers with the hum (fast, tiny), the iron sweeps down on each stroke.
	var t := Time.get_ticks_msec() * 0.001
	_stake.position.x = sin(t * 71.0) * 0.012 * hum
	_stake.position.z = cos(t * 53.0) * 0.008 * hum
	if fiddling():
		var e := 1.0 - _stroke
		_iron.position = Vector3(0.0, 0.82 - 0.06 * sin(e * PI), 0.0)
		_iron.rotation = Vector3(0.0, -0.6 + 1.2 * e, 0.0)
	else:
		_iron.position = Vector3(0.12, 0.33, 0.08)
		_iron.rotation = Vector3(0.0, 0.3, 1.25)   # leaning against the stake
	# Beat cue: a warm gleam on the worn top that flares on the beat.
	var glow := 0.0
	if fiddling():
		glow = clampf(1.0 - off_beat(_beat_t) / (WINDOW * 1.6), 0.0, 1.0)
	_cue_mat.emission_energy_multiplier = 0.15 + 1.8 * glow
	_cue_mat.albedo_color = Color(0.62, 0.46, 0.3).lerp(Color(1.0, 0.8, 0.4), glow)


func _build() -> void:
	_stake = Node3D.new()
	add_child(_stake)
	var oak := Color(0.4, 0.29, 0.18)
	var post := Art.cylinder(0.055, 0.075, 0.8, oak, 9)
	post.position.y = 0.4
	_stake.add_child(post)
	# Bark rings and a couple of axe facets so it reads as a hand-cut stob, not a pipe.
	for i in 3:
		var ring := Art.cylinder(0.08, 0.08, 0.03, oak.darkened(0.25), 9)
		ring.position.y = 0.12 + i * 0.22
		_stake.add_child(ring)
	var facet := Art.box(Vector3(0.02, 0.22, 0.09), oak.lightened(0.25))
	facet.position = Vector3(0.06, 0.55, 0.0)
	facet.rotation.z = 0.08
	_stake.add_child(facet)
	# The worn, shiny top where the iron rubs: it gleams on the beat.
	var top := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.058
	cm.bottom_radius = 0.058
	cm.height = 0.03
	cm.radial_segments = 10
	top.mesh = cm
	_cue_mat = StandardMaterial3D.new()
	_cue_mat.albedo_color = Color(0.62, 0.46, 0.3)
	_cue_mat.roughness = 0.35
	_cue_mat.emission_enabled = true
	_cue_mat.emission = Color(1.0, 0.7, 0.3)
	_cue_mat.emission_energy_multiplier = 0.15
	top.material_override = _cue_mat
	top.position.y = 0.815
	_stake.add_child(top)
	# Turned-up soil collar where it was driven in.
	var collar := Art.cylinder(0.16, 0.22, 0.05, Color(0.3, 0.21, 0.12), 10)
	collar.position.y = 0.02
	add_child(collar)
	# The rooping iron: a flat, rusty leaf-spring bar with a rag-wrapped grip.
	_iron = Node3D.new()
	add_child(_iron)
	var bar := Art.box(Vector3(0.62, 0.012, 0.05), Color(0.36, 0.3, 0.27))
	bar.position = Vector3(0.0, 0.0, 0.0)
	_iron.add_child(bar)
	var rust := Art.box(Vector3(0.2, 0.014, 0.052), Color(0.55, 0.3, 0.16))
	rust.position = Vector3(-0.16, 0.0, 0.0)
	_iron.add_child(rust)
	var grip := Art.box(Vector3(0.14, 0.03, 0.065), Color(0.78, 0.7, 0.55))
	grip.position = Vector3(0.27, 0.0, 0.0)
	_iron.add_child(grip)
	_animate(0.0)
