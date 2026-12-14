class_name JumpCourse
extends Node3D
## Gran's Paddock Jumps: three show jumps in a row in the east meadow, Low, Mid and High.
## Clear all three in order without a knock for a clear round; the fastest is remembered.

const SPOT := Vector3(38.0, 0.0, -13.5)
const GAP := 13.0
const COUNT := 3
const TIME_LIMIT := 20.0

var fences: Array[HurdleSpot] = []
var next := 0
var elapsed := 0.0
var dir := 0          ## +1 riding east, -1 riding back west


func _ready() -> void:
	add_to_group("jump_course")
	position = SPOT
	for i in COUNT:
		var h := HurdleSpot.new()
		h.level = i
		h.course = self
		h.course_index = i
		h.position = Vector3(i * GAP, 0, 0)
		h.position.y = Critter.ground_y(SPOT.x + i * GAP, SPOT.z) - SPOT.y
		h.rotation.y = PI * 0.5
		add_child(h)
		fences.append(h)
	var sign := Art.label("GRAN'S PADDOCK JUMPS\nsaddle up, leave the ground on the chalk", 48, Color(1, 0.95, 0.75))
	sign.position = Vector3(-3.0, 2.4, -2.6)
	add_child(sign)
	var post := Art.box(Vector3(0.14, 2.0, 0.14), Color(0.5, 0.33, 0.18))
	post.position = Vector3(-3.0, 1.0, -2.6)
	add_child(post)


func _process(delta: float) -> void:
	if next > 0:
		elapsed += delta
		if elapsed > TIME_LIMIT:
			next = 0


## Pure (tested): the course state after jumping fence `index` while expecting `expect`.
## Returns {"next", "dir", "done", "start"}.
static func advance(expect: int, direction: int, index: int, clean: bool) -> Dictionary:
	if expect > 0 and clean:
		var want := expect if direction > 0 else COUNT - 1 - expect
		if index == want:
			var n := expect + 1
			return {"next": 0 if n >= COUNT else n, "dir": direction, "done": n >= COUNT, "start": false}
	if clean and (index == 0 or index == COUNT - 1):
		return {"next": 1, "dir": 1 if index == 0 else -1, "done": false, "start": true}
	return {"next": 0, "dir": 0, "done": false, "start": false}


func jumped(game: GameState, index: int, clean: bool) -> void:
	var r := advance(next, dir, index, clean)
	next = int(r["next"])
	dir = int(r["dir"])
	if bool(r["start"]):
		elapsed = 0.0
	if not bool(r["done"]):
		return
	var best := game.best_round <= 0.0 or elapsed < game.best_round
	if best:
		game.best_round = elapsed
	var prize := 40 if best else 10
	game.earn(prize)
	Sfx.play_on(self, "chime", 1.3)
	for f in fences:
		FX.burst(self, f.global_position + Vector3(0, 2.0, 0), Color.from_hsv(randf(), 0.7, 1.0), 26, 0.09, 4.0, -6.0, "box", 180.0, true)
	game.say("CLEAR ROUND in %.1f s!%s Gran tosses you %d coins." % [elapsed, " A new best!" if best else "", prize])
