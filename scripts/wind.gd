class_name Wind
extends RefCounted
## The breeze over the meadow. It picks a direction each morning, bends the grass that way,
## and carries your smell downwind to anything with a good nose.
## Directions are on the ground plane: Vector2(x, z), and always point where the wind blows TO.

const SCENT_REACH := 17.0     ## metres your smell carries downwind
const SCENT_BASE := 1.1       ## half-width of the plume right beside you
const SCENT_SPREAD := 0.34    ## extra half-width per metre downwind
const CLOSE_SNIFF := 2.6      ## this close, they smell you from any side
const MUD_MASK := 0.22        ## how much smell gets through a good coat of wallow mud
const MUD_TIME := 90.0        ## seconds a coat of mud lasts
const WALLOW_REACH := 2.4
const COMPASS := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]


## Pure (tested): the day's wind. Steps by an awkward angle so no two mornings match.
static func dir_for(day: int) -> Vector2:
	var a := fposmod(day * 2.39996 + 0.7, TAU)
	return Vector2(sin(a), -cos(a))


## Pure (tested): compass word for the way the wind blows to (-Z is north).
static func compass(dir: Vector2) -> String:
	var a := fposmod(atan2(dir.x, -dir.y), TAU)
	return COMPASS[int(roundf(a / (TAU / 8.0))) % 8]


## Pure (tested): half-width of the scent plume `along` metres downwind.
static func plume_half_width(along: float) -> float:
	return SCENT_BASE + maxf(along, 0.0) * SCENT_SPREAD


## Pure (tested): how strongly something at `nose` smells someone at `source`, 0..1.
## `mask` scales it down (mud), which also shortens how far it carries.
static func scent_at(source: Vector3, nose: Vector3, dir: Vector2, mask: float = 1.0) -> float:
	var rel := Vector2(nose.x - source.x, nose.z - source.z)
	if rel.length() <= CLOSE_SNIFF * mask:
		return 0.6 * mask
	var along := rel.dot(dir)
	var reach := SCENT_REACH * lerpf(0.4, 1.0, mask)
	if along <= 0.0 or along > reach:
		return 0.0
	var across := absf(rel.x * dir.y - rel.y * dir.x)
	var half := plume_half_width(along)
	if across > half:
		return 0.0
	var edge := across / half
	return clampf((1.0 - 0.6 * along / reach) * (1.0 - 0.55 * edge * edge), 0.0, 1.0) * mask


## Pure (tested): crouching in the boar's wallow coats you (again, once most of it has worn off).
static func can_roll_in_mud(at: Vector3, lair: Vector2, crouched: bool, left: float) -> bool:
	return crouched and left < MUD_TIME * 0.75 and Vector2(at.x - lair.x, at.z - lair.y).length() < WALLOW_REACH
