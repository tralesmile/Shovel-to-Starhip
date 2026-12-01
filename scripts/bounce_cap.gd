class_name BounceCap
extends StaticBody3D
## A giant mushroom cap you can bounce on. Land on it and it flings you back up; hold Jump to
## go higher each time, crouch to simply stand there. Chains of bounces climb a musical scale.

const MIN_FALL := 1.0
const SOFT_MIN := 6.5
const SOFT_MAX := 10.0
const PUMP_MIN := 11.0
const PUMP_MAX := 14.6
const CHAIN_NOTES := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]

var radius := 1.6
var dome := 0.5
var kind := "red"
var stem_height := 0.0
var _cap: MeshInstance3D


## Pure (tested): upward speed after landing on a cap at `fall` m/s. 0 = no bounce (crouching or
## stepping on gently).
static func bounce_vy(fall: float, holding_jump: bool, crouched: bool) -> float:
	if crouched or fall < MIN_FALL:
		return 0.0
	if holding_jump:
		return clampf(fall * 1.08 + 4.0, PUMP_MIN, PUMP_MAX)
	return clampf(fall * 0.75, SOFT_MIN, SOFT_MAX)


## Pure (tested): how high a launch at `vy` carries you.
static func rise(vy: float, gravity: float = 9.8) -> float:
	return vy * vy / (2.0 * gravity)


## Pure (tested): the pitch of bounce number `chain` (0 = first).
static func note(chain: int) -> float:
	return CHAIN_NOTES[clampi(chain, 0, CHAIN_NOTES.size() - 1)]


static func make(cap_kind: String, r: float, top_y: float, stem_r: float) -> BounceCap:
	var c := BounceCap.new()
	c.kind = cap_kind
	c.radius = r
	c.dome = r * 0.24
	c.stem_height = maxf(top_y - c.dome, 0.2)
	c.set_meta("stem_r", stem_r)
	return c


## Height of the standing surface above this node's origin (the foot of the stem).
func top_height() -> float:
	return stem_height + dome


func _ready() -> void:
	add_to_group("bounce_cap")
	var stem_r := float(get_meta("stem_r", radius * 0.24))
	var trunk := ShroomKit.stem(stem_r, stem_height + 0.05)
	add_child(trunk)
	_cap = ShroomKit.cap(kind, radius, dome, 36)
	_cap.position.y = stem_height
	add_child(_cap)
	var top := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = ShroomKit.cap_hull(radius, dome)
	top.shape = hull
	top.position.y = stem_height
	add_child(top)
	if stem_height > 1.0:
		var post := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = stem_r * 0.95
		cyl.height = stem_height
		post.shape = cyl
		post.position.y = stem_height * 0.5
		add_child(post)
	# Loose pick-ups and rolling things get a bit of the spring too.
	var bouncy := PhysicsMaterial.new()
	bouncy.bounce = 0.85
	physics_material_override = bouncy


## Squash down and spring back, with a ripple through the cap and a puff of spores off the lip.
func squish(up: float) -> void:
	var k := clampf(up / PUMP_MAX, 0.2, 1.0)
	ShroomKit.wobble(_cap, k)
	if not is_inside_tree():
		return
	var home := stem_height
	var tw := _cap.create_tween()
	tw.tween_property(_cap, "scale", Vector3(1.0 + 0.14 * k, 1.0 - 0.38 * k, 1.0 + 0.14 * k), 0.07)
	tw.parallel().tween_property(_cap, "position:y", home - 0.28 * k, 0.07)
	tw.tween_property(_cap, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cap, "position:y", home, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var glow: Color = ShroomKit.KINDS[kind][2]
	for i in 6:
		var a := TAU * i / 6.0 + randf()
		FX.burst(self, global_position + Vector3(cos(a) * radius * 0.85, stem_height + 0.1, sin(a) * radius * 0.85), glow, 3, 0.09, 1.8, -1.2, "sphere", 70.0, true)
