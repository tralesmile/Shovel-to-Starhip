class_name DeerHerd
extends Node3D
## Three deer (a stag and two does) who pick a quiet glade each morning. They share their
## nerves: spook one and all of them bound away. Also owns the wind you can see while stalking.

const GLADES := [Vector2(-12, -41), Vector2(16, -45), Vector2(-45, -9), Vector2(44, -7)]
const SIZE := 3
const HINT_RANGE := 24.0

var game: GameState
var glade := Vector2.ZERO
var deer: Array[Deer] = []
var wisps: WindWisps
var _day := -999
var _told := false
var _explained := ""


## Pure (tested): today's glade, never within shouting distance of the boar's wallow.
static func glade_index(day: int) -> int:
	var lair: Vector2 = Boar.LAIRS[Boar.lair_index(day)]
	for k in GLADES.size():
		var i := posmod(day * 3 + k, GLADES.size())
		if (GLADES[i] as Vector2).distance_to(lair) >= 20.0:
			return i
	return 0


func _ready() -> void:
	name = "DeerHerd"
	add_to_group("deer_herd")
	for i in SIZE:
		var d := Deer.new()
		d.herd = self
		d.game = game
		d.index = i
		d.stag = i == 0
		d.name = "Deer_%d" % i
		add_child(d)
		deer.append(d)
	wisps = WindWisps.new()
	wisps.game = game
	wisps.herd = self
	add_child(wisps)
	refresh_day()


## A new morning (or a New Game): the herd gathers in today's glade, minus any you already got.
func refresh_day() -> void:
	if game == null:
		return
	if game.deer_day != game.day:
		game.deer_day = game.day
		game.deer_taken = []
	_day = game.day
	_explained = ""
	glade = GLADES[glade_index(game.day)]
	var rng := RandomNumberGenerator.new()
	rng.seed = game.day * 53 + 9
	for i in deer.size():
		var a := i * TAU / SIZE + rng.randf_range(-0.4, 0.4)
		var r := rng.randf_range(1.8, 3.6)
		deer[i].reset(Vector3(glade.x + cos(a) * r, 0, glade.y + sin(a) * r), rng.randf_range(-PI, PI))
		if game.deer_taken.has(i):
			deer[i].hide_away()


func taken(i: int) -> void:
	if not game.deer_taken.has(i):
		game.deer_taken.append(i)


func spook(threat: Vector3, except: Deer = null) -> void:
	var bolted := false
	for d in deer:
		if d != except and d.can_be_hit():
			var fresh := d.state != "flee"
			d.startle(threat)
			bolted = bolted or fresh
	if bolted:
		Sfx.play_on(self, "honk", 1.55)


## Say what gave you away, so the next stalk goes better.
func explain(why: String) -> void:
	if why == _explained or game == null:
		return
	_explained = why
	var tip: String = {
		"smell": "They SMELT you! Come at them with the wind in your face (watch the drifting seeds).",
		"hear": "They HEARD you! Crouch to move without a sound.",
		"see": "They SAW you! Creep while their heads are down and freeze when they look up.",
	}.get(why, "")
	if tip != "":
		game.say(tip)


func any_near(at: Vector3, reach: float) -> bool:
	for d in deer:
		if d.visible and d.position.distance_to(at) < reach:
			return true
	return false


func _process(delta: float) -> void:
	if game == null:
		return
	if game.day != _day or game.deer_day != game.day:
		refresh_day()
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if not _told and pl != null and any_near(pl.global_position, HINT_RANGE):
		_told = true
		game.say("Deer! The breeze is blowing %s. Sneak up from downwind." % Wind.compass(Wind.dir_for(game.day)))
	for d in deer:
		d.step(delta, pl)
