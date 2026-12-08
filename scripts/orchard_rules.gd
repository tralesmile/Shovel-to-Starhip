class_name OrchardRules
extends RefCounted
## Pure rules (tested) for growing your own trees from pinecones and apples.

const SEEDS := {"pinecone": "pine", "apple": "apple"}
const GROWN := 5              ## growth points at which the sapling becomes a real tree
const COMPOST_BOOST := 2
const TREE_GAP := 3.2         ## elbow room between trunks
const THING_GAP := 2.4        ## and from stations, doors and other things you use
const STOMP_SPEED := 2.5      ## fall this fast onto a fresh mound to pack it
const MAX_PLANTINGS := 24
const STAGE_NAMES := ["seed", "sprout", "sapling", "young tree", "grown"]


## 0 mound, 1 sprout, 2 sapling, 3 young tree, 4 grown.
static func stage_for(points: int) -> int:
	if points >= GROWN:
		return 4
	if points >= 4:
		return 3
	if points >= 2:
		return 2
	return 1 if points >= 1 else 0


## One night. Water (can or rain) adds a point, and a well-stomped seed gets a head start.
static func night(points: int, watered: bool, stomped: bool) -> int:
	var gain := 1
	if watered:
		gain += 1
	if stomped and points == 0:
		gain += 1
	return mini(GROWN, points + gain)


## Apples are the posh seed: crouch to choose one while you also carry pinecones.
static func pick_seed(pinecones: int, apples: int, crouching: bool) -> String:
	if apples > 0 and (crouching or pinecones <= 0):
		return "apple"
	return "pinecone" if pinecones > 0 else ""


static func has_room(at: Vector2, trees: Array, things: Array) -> bool:
	for t in trees:
		if at.distance_to(t) < TREE_GAP:
			return false
	for t in things:
		if at.distance_to(t) < THING_GAP:
			return false
	return true


## A bendy stem: x/z tilt (radians) and their speeds. `push` shoves the top over, it springs back.
static func bend_step(tilt: Vector2, vel: Vector2, push: Vector2, delta: float) -> Array:
	var dt := minf(delta, 0.04)
	var v := vel + (push * 60.0 - tilt * 90.0) * dt
	v *= exp(-4.5 * dt)
	var t := tilt + v * dt
	return [t.limit_length(0.9), v]
