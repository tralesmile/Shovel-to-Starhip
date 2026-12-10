class_name RobinFriend
extends RefCounted
## Run 95: pure rules for befriending the garden robin. Real robins learn one gardener's
## face and follow that person about the beds for what the spade turns up; here trust grows
## one heart for each day she eats from your Bird Table (max 5).
##   0 hearts: an ordinary thief (run 94 behaviour).
##   1+: she no longer minds you walking up.
##   2+: whenever you dig or hoe she comes and hops along behind you all day.
##   3+: worms she finds she brings to your boots instead of flying off with them.
##   4+: stand still for a moment and she lands on your shoulder and sings.

const MAX_HEARTS := 5
const FOLLOW_AT := 2
const BRING_AT := 3
const SHOULDER_AT := 4
const SHOULDER_STILL := 2.5      ## seconds of standing still before she hops up
const BORED := 150.0             ## seconds without digging or worms before a follower goes home


## Trust after a meal at the table: one heart a day, never above the cap.
static func after_meal(hearts: int, fed_day: int, day: int) -> int:
	if fed_day == day:
		return hearts
	return mini(MAX_HEARTS, hearts + 1)


static func follows(hearts: int) -> bool:
	return hearts >= FOLLOW_AT


static func brings_worms(hearts: int) -> bool:
	return hearts >= BRING_AT


static func may_shoulder(hearts: int, still_for: float, on_foot: bool) -> bool:
	return hearts >= SHOULDER_AT and on_foot and still_for >= SHOULDER_STILL


## How close you can come before she flies. A friend (1+ hearts) only scatters from a sprint
## right on top of her, and even then just hops aside rather than leaving.
static func flee_distance(hearts: int, perched: bool, player_speed: float) -> float:
	if hearts <= 0:
		return Robin.flee_distance(perched, player_speed)
	if perched:
		return 0.0
	return 1.1 if player_speed > 6.5 else 0.0


## Where a follower wants to be: `gap` metres behind the farmer, on the side she is already on.
static func follow_point(player_pos: Vector3, robin_pos: Vector3, gap: float) -> Vector3:
	var d := Vector3(robin_pos.x - player_pos.x, 0, robin_pos.z - player_pos.z)
	d = d.normalized() if d.length() > 0.05 else Vector3.BACK
	return player_pos + d * gap


## Follower's move: 0 = stay, 1 = hop closer, 2 = fly to catch up.
static func follow_move(dist: float) -> int:
	if dist > 7.0:
		return 2
	if dist > 2.6:
		return 1
	return 0


## A line for the heart count after she eats from the table.
static func meal_line(hearts: int) -> String:
	match hearts:
		1:
			return "The robin eats from your Bird Table. She gives you a long, beady look. (1 heart)"
		2:
			return "The robin knows your face now. Dig or hoe and she'll come to help. (2 hearts)"
		3:
			return "The robin sings at you from the table. She'll share the worms she finds. (3 hearts)"
		4:
			return "The robin bobs her head at you. Stand still and she might perch on your shoulder. (4 hearts)"
		5:
			return "Your robin is your best friend. Gran would be so jealous. (5 hearts)"
	return "The robin eats from your Bird Table."
