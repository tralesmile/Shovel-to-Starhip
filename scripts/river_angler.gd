class_name RiverAngler
extends RefCounted
## Pure rules for fishing off Gran's Raft (tested): the shadows in the Long River, the cast,
## the bite, and the sleigh ride that follows, where a hooked fish tows the raft behind it.
## Positions are Vector2(x, z), like RaftRules. The tug-of-war itself is a FishFight.

enum Phase { IDLE, CHARGING, FLYING, WAITING, BITE, FIGHT }

const DAILY := 8                 ## bites the river will give you in a day
const SHOAL := 5                 ## shadows swimming about at once
const CAST_MIN := 3.0
const CAST_MAX := 11.0
const FLIGHT := 0.6
const BITE_WINDOW := 1.2
const LAND_DIST := 1.8           ## line length when the fish is alongside
const SPOOK_SPEED := 1.7         ## paddling faster than this nearby scatters them
const SPOOK_RANGE := 3.6
const NOTICE := 5.0              ## how far off a fish spots a plain hook
const WOBBLER_NOTICE := 7.5
const BRACE_GAIN := 0.09         ## digging the paddle in against a run wins line back
const BUMP_STRAIN := 0.22        ## hitting a rock mid-fight jerks the line

const LEGEND := "old_whiskers"
const POOL_Z := -62.0            ## Old Whiskers' hole, a good paddle downstream
const LEGEND_REST := 3           ## days he sulks after being photographed
const LEGEND_PRIZE := 250

## Acceleration the fish can put on the raft (m/s^2) when running flat out.
const TOW := {"river_perch": 0.5, "carp": 0.9, "pike": 1.7, "boot": 0.0, "old_whiskers": 3.2}

var phase: int = Phase.IDLE
var shadows: Array = []          ## {pos, ang, species, cm, spook, turn}
var lure := Vector2.ZERO
var from := Vector2.ZERO
var charge := 0.0
var timer := 0.0
var fight: FishFight = null
var hooked := {}                 ## the shadow on the line
var fish_pos := Vector2.ZERO
var line_len := 0.0
var max_len := 0.0
var run_sign := -1.0
var wobbler := false
var rod := false
var catches := 99                ## lifetime catches, for beginner's luck
var bites := 0                   ## bites used up today
var legend_ready := true
var rng := RandomNumberGenerator.new()

var _held := false
var _suitor := {}                ## the shadow nosing up to the lure
var _spawn_in := 0.0
var _t := 0.0


static func pool() -> Vector2:
	return Vector2(RaftRules.centre_x(POOL_Z), POOL_Z)


static func legend_back(day: int, caught_day: int) -> bool:
	return caught_day <= 0 or day - caught_day >= LEGEND_REST


## What the river holds. A wobbler turns up more of the big stuff.
static func roll_species(roll: float, has_wobbler: bool) -> String:
	var pike := 0.4 if has_wobbler else 0.18
	if roll < 0.05:
		return "boot"
	if roll < 0.05 + pike:
		return "pike"
	if roll < 0.05 + pike + 0.2:
		return "carp"
	return "river_perch"


static func cast_distance(power: float) -> float:
	return lerpf(CAST_MIN, CAST_MAX, clampf(power, 0.0, 1.0))


## Where the lure comes down: along `dir`, pulled back towards the raft if that is dry land.
static func landing(at: Vector2, dir: Vector2, power: float) -> Vector2:
	var d := dir.normalized() if dir.length() > 0.01 else Vector2(0, -1)
	var dist := cast_distance(power)
	while dist > 0.5:
		var p := at + d * dist
		if RaftRules.floats(p):
			return p
		dist -= 0.5
	return Vector2(RaftRules.centre_x(at.y), at.y)


## Size on the shadow shader, in metres.
static func shadow_length(species: String, cm: int) -> float:
	return 2.6 if species == LEGEND else clampf(0.45 + cm / 90.0, 0.5, 1.6)


func busy() -> bool:
	return phase != Phase.IDLE


func on_line() -> bool:
	return phase == Phase.FIGHT


func cancel() -> void:
	phase = Phase.IDLE
	fight = null
	hooked = {}
	_suitor = {}
	_held = false


func add_shadow(at: Vector2, species: String, cm: int) -> Dictionary:
	var s := {"pos": at, "ang": rng.randf() * TAU, "species": species, "cm": cm, "spook": 0.0, "turn": 0.0}
	shadows.append(s)
	return s


func has_legend() -> bool:
	return shadows.any(func(s): return s["species"] == LEGEND)


func _stock(at: Vector2, delta: float) -> void:
	for i in range(shadows.size() - 1, -1, -1):
		var s: Dictionary = shadows[i]
		if (s["pos"] as Vector2).distance_to(at) > 40.0 and not is_same(s, _suitor):
			shadows.remove_at(i)
	if legend_ready and not has_legend() and hooked.get("species", "") != LEGEND and at.distance_to(pool()) < 28.0:
		add_shadow(pool(), LEGEND, Fishing.size_for(LEGEND, rng.randf()))
	_spawn_in -= delta
	if _spawn_in > 0.0 or bites >= DAILY:
		return
	var small := shadows.filter(func(s): return s["species"] != LEGEND).size()
	if small >= SHOAL:
		return
	_spawn_in = 0.5
	for attempt in 8:
		var z := at.y + rng.randf_range(5.0, 18.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p := Vector2(RaftRules.centre_x(z) + rng.randf_range(-5.0, 5.0), z)
		if RaftRules.floats(p):
			var species := roll_species(rng.randf(), wobbler)
			add_shadow(p, species, Fishing.size_for(species, rng.randf()))
			return


func _swim(b: Dictionary, delta: float, events: Array) -> void:
	var at: Vector2 = b["pos"]
	var noisy := (b["vel"] as Vector2).length() > SPOOK_SPEED
	for s in shadows:
		var p: Vector2 = s["pos"]
		var ang: float = s["ang"]
		s["spook"] = maxf(0.0, float(s["spook"]) - delta)
		if noisy and p.distance_to(at) < SPOOK_RANGE and s["species"] != LEGEND:
			s["spook"] = 2.0
			if is_same(s, _suitor):
				_suitor = {}
		var speed := 0.55
		if float(s["spook"]) > 0.0:
			ang = (p - at).angle()
			speed = 3.2
		elif is_same(s, _suitor) and phase == Phase.WAITING:
			ang = (lure - p).angle()
			speed = 1.3 if s["species"] != LEGEND else 1.9
		elif s["species"] == LEGEND:
			# He circles his hole like he owns it.
			var out := p - pool()
			ang = out.angle() + PI * 0.5 + clampf((out.length() - 3.0) * 0.4, -1.0, 1.0)
			speed = 0.8
		else:
			s["turn"] = float(s["turn"]) - delta
			if float(s["turn"]) <= 0.0:
				s["turn"] = rng.randf_range(0.8, 2.6)
				ang += rng.randf_range(-1.2, 1.2)
		var next := p + Vector2.from_angle(ang) * speed * delta
		if RaftRules.floats(next):
			s["pos"] = next
		else:
			ang = (Vector2(RaftRules.centre_x(p.y), p.y) - p).angle()
		s["ang"] = ang
	if phase == Phase.WAITING:
		if _suitor.is_empty():
			var reach := WOBBLER_NOTICE if wobbler else NOTICE
			for s in shadows:
				if float(s["spook"]) > 0.0 or (s["pos"] as Vector2).distance_to(lure) > reach:
					continue
				if s["species"] == LEGEND and not wobbler:
					if not s.get("snubbed", false):
						s["snubbed"] = true
						events.append("snub")
					continue
				_suitor = s
				if s["species"] == LEGEND:
					break
		elif (_suitor["pos"] as Vector2).distance_to(lure) < 0.4:
			phase = Phase.BITE
			timer = 0.0
			events.append("bite")


## One step with someone aboard. `b` is the raft (RaftRules dictionary): a hooked fish tugs it.
## `held` is the cast/reel button, `look` where the angler faces, `brace` the paddle held back,
## `bump` how hard the raft just hit something. Returns a list of event names.
func step(b: Dictionary, held: bool, look: Vector2, brace: bool, bump: float, delta: float) -> Array:
	var events: Array = []
	var at: Vector2 = b["pos"]
	var pressed := held and not _held
	var released := _held and not held
	_held = held
	_t += delta
	_stock(at, delta)
	if phase != Phase.FIGHT:
		_swim(b, delta, events)
	match phase:
		Phase.IDLE:
			if pressed:
				phase = Phase.CHARGING
				charge = 0.0
		Phase.CHARGING:
			charge += delta
			if released:
				from = at
				lure = landing(at, look, Fishing.cast_power(charge))
				phase = Phase.FLYING
				timer = 0.0
				events.append("cast")
		Phase.FLYING:
			timer += delta
			if timer >= FLIGHT:
				phase = Phase.WAITING
				_suitor = {}
				events.append("plop")
		Phase.WAITING:
			var drifted := lure + RaftRules.current_at(lure) * delta     # the line rides the current with you
			if RaftRules.floats(drifted):
				lure = drifted
			if pressed or lure.distance_to(at) > CAST_MAX + 4.0:
				cancel()
				_held = held
				events.append("reel_in")
		Phase.BITE:
			timer += delta
			if pressed:
				_hook(b, events)
			elif timer >= BITE_WINDOW:
				_suitor["spook"] = 2.5
				_suitor = {}
				phase = Phase.WAITING
				events.append("missed")
		Phase.FIGHT:
			_tow(b, held, brace, bump, delta, events)
	return events


func _hook(b: Dictionary, events: Array) -> void:
	hooked = _suitor
	_suitor = {}
	shadows.erase(hooked)
	bites += 1
	var species: String = hooked["species"]
	fight = FishFight.new(species, rod, catches, rng.randi())
	var at: Vector2 = b["pos"]
	fish_pos = hooked["pos"]
	max_len = clampf(at.distance_to(fish_pos), 5.0, CAST_MAX) + (7.0 if species == LEGEND else 3.5)
	line_len = lerpf(max_len, LAND_DIST, FishFight.START_PROGRESS)
	run_sign = signf(fish_pos.y - at.y) if absf(fish_pos.y - at.y) > 0.5 else -1.0
	phase = Phase.FIGHT
	events.append("hooked")


func _tow(b: Dictionary, held: bool, brace: bool, bump: float, delta: float, events: Array) -> void:
	var at: Vector2 = b["pos"]
	var species: String = fight.species
	if brace and fight.surging:
		fight.progress = minf(1.0, fight.progress + BRACE_GAIN * delta)
	if bump > 0.0:
		fight.tension = minf(1.0, fight.tension + BUMP_STRAIN * clampf(bump, 0.0, 3.0))
		events.append("jerk")
	var was := fight.surging
	var result := fight.tick(delta, held)
	if fight.surging and not was:
		events.append("run")
		# Turn round before running out of river.
		if absf(fish_pos.y) > RaftRules.Z_LIMIT - 20.0:
			run_sign = -signf(fish_pos.y)
	line_len = lerpf(max_len, LAND_DIST, fight.progress)
	# The fish makes for open water along the channel, zig-zagging as it goes.
	var weave := sin(_t * (2.3 if fight.surging else 0.9)) * (4.5 if fight.surging else 2.5)
	var ahead := fish_pos.y + run_sign * 9.0
	var goal := Vector2(RaftRules.centre_x(ahead) + weave, ahead)
	var want := at + (goal - at).normalized() * line_len
	if not RaftRules.floats(want):
		want = at + (Vector2(RaftRules.centre_x(at.y + run_sign * line_len), at.y + run_sign * line_len) - at).normalized() * line_len
	var next := fish_pos.move_toward(want, (7.0 if fight.surging else 3.5) * delta)
	if RaftRules.floats(next):
		fish_pos = next
	# The line tows the raft: hard on a run, gently otherwise, less if you dig the paddle in.
	var pull: float = TOW.get(species, 0.6)
	pull *= 1.0 if fight.surging else 0.25
	pull *= 0.45 if brace else 1.0
	var to := (fish_pos - at).normalized()
	b["vel"] = (b["vel"] as Vector2) + to * pull * delta
	# The bow swings round to follow, like a dog on a lead in reverse.
	var off := wrapf(atan2(to.x, to.y) - float(b["heading"]), -PI, PI)
	b["yaw_rate"] = float(b["yaw_rate"]) + off * pull * 1.1 * delta
	if result != "":
		events.append(result)
		phase = Phase.IDLE
