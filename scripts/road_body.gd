class_name RoadBody
extends StaticBody3D
## Solid ground for the town road (the road model itself has no collision, so people, logs and
## wheelbarrows used to wade through it). Ramped kerbs let feet and wheels roll up and over.
## Cars ignore it: they already lift their own bodies onto the road surface.

const RAMP := 0.8        ## how far the outer kerb slope reaches past the road edge
const KERB_INNER := 4.1  ## flat top of the kerb starts here (distance from the centre line)


## Pure (tested): the cross-section of one kerb as (distance from centre line, height).
static func kerb_profile() -> Array:
	return [Vector2(CarPhysics.ROAD_HALF + RAMP, 0.0), Vector2(CarPhysics.ROAD_HALF, CarPhysics.CURB_Y),
		Vector2(KERB_INNER, CarPhysics.CURB_Y), Vector2(CarPhysics.ROAD_ASPHALT_HALF, CarPhysics.ASPHALT_Y),
		Vector2(CarPhysics.ROAD_ASPHALT_HALF, 0.0)]


func _ready() -> void:
	name = "RoadBody"
	add_to_group("road")
	# The asphalt slab.
	var mid := CarPhysics.ROAD_ASPHALT_HALF + 0.01
	_prism([Vector2(-mid, 0.0), Vector2(-mid, CarPhysics.ASPHALT_Y), Vector2(mid, CarPhysics.ASPHALT_Y), Vector2(mid, 0.0)])
	for side: float in [-1.0, 1.0]:
		_prism(kerb_profile().map(func(v): return Vector2(v.x * side, v.y)))


## A convex bar running the length of the road. The ends slope too.
func _prism(profile: Array) -> void:
	var pts := PackedVector3Array()
	for v in profile:
		var end := CarPhysics.ROAD_HALF_LENGTH + (RAMP if v.y <= 0.0 else 0.0)
		for sx: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * end, v.y - (0.02 if v.y <= 0.0 else 0.0), CarPhysics.ROAD_Z + v.x))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	add_child(cs)


## Vehicles call this so the road never blocks or lifts their collision boxes.
static func ignore(body: PhysicsBody3D) -> void:
	if not body.is_inside_tree():
		return
	for r in body.get_tree().get_nodes_in_group("road"):
		body.add_collision_exception_with(r)
