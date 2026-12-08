class_name TreeGoods
extends RefCounted
## Pure rules (tested) for what a standing tree is good for: pushing it like a swing until
## something drops out (apples, pinecones, a beehive) and hanging a Sap Tap on it.

const PERIOD := 1.25           ## seconds for one full sway
const OMEGA := TAU / PERIOD
const DAMP := 0.35
const PUSH := 0.22             ## rad/s added by a well-timed shove
const DROP_AMP := 0.085        ## swing this far (radians) and the goods let go
const SAP_CAP := 2
const SHAPES := {"apples": "apple", "pinecones": "pinecone", "hive": "honeycomb", "wood": "wood"}


## One physics step of the swaying trunk. x = angle (+ is away from the pusher), y = angular speed.
static func sway_step(s: Vector2, delta: float) -> Vector2:
	var dt := minf(delta, 0.05)
	var v := (s.y - OMEGA * OMEGA * s.x * dt) * exp(-DAMP * dt)
	return Vector2(s.x + v * dt, v)


## A good shove goes with the swing (the trunk is still, or already heading away from you).
static func good_time(s: Vector2) -> bool:
	return s.y > -0.06


## Shove it. Pushing against a trunk that is coming back at you just stops it.
static func push(s: Vector2) -> Vector2:
	if good_time(s):
		var amp := amplitude(s)
		if amp < 0.004:
			return Vector2(s.x, PUSH)
		# The swing grows by the same amount wherever in the good half you catch it.
		return s * ((amp + PUSH / OMEGA) / amp)
	return Vector2(s.x, s.y * 0.4)


static func amplitude(s: Vector2) -> float:
	return sqrt(s.x * s.x + (s.y / OMEGA) * (s.y / OMEGA))


## What is hanging in this tree today (the same all day, so you can see it before you shake).
static func goods_for(tree_name: String, day: int, species: String = "pine") -> Dictionary:
	var h := absi(hash("goods-%s-%d" % [tree_name, day]))
	var r := h % 20
	var n := 2 + (h / 20) % 2
	if r < 3:
		return {"kind": "hive", "n": 2}
	if species == "apple":   # a home-grown apple tree always bears apples (or bees)
		return {"kind": "apples", "n": n + 1}
	if r < 10:
		return {"kind": "apples", "n": n}
	if r < 17:
		return {"kind": "pinecones", "n": n}
	return {"kind": "wood", "n": 1}


## Measured from the two pine models (in model units, multiply by the tree's size):
## how far the branches reach at height h. Both have a low, wide skirt.
static func canopy_radius(variant: String, h: float) -> float:
	if variant == "R":   # the code-built round apple tree
		if h < 0.4:
			return 0.36
		return 0.41 * sqrt(clampf(1.0 - pow((h - 0.66) / 0.42, 2.0), 0.0, 1.0))
	if variant == "A":
		if h < 0.48:
			return lerpf(0.30, 0.14, clampf((h - 0.2) / 0.3, 0.0, 1.0))
		return lerpf(0.24, 0.0, clampf((h - 0.48) / 0.62, 0.0, 1.0))
	if h < 0.6:
		return lerpf(0.355, 0.27, clampf((h - 0.2) / 0.38, 0.0, 1.0))
	return lerpf(0.29, 0.0, clampf((h - 0.62) / 0.5, 0.0, 1.0))


static func sap_after_night(sap: int) -> int:
	return mini(SAP_CAP, sap + 1)
