class_name EaveRunoff
extends Node3D
## Rain runs off the roofs you build: lines of drops fall from the eaves and patter on the ground,
## and keep dripping for a while after the sky clears. Stand a Rain Barrel under an eave and a
## copper gutter reaches out to it, filling it far faster.

const EAVE_X := 1.2               ## eave edge, metres out from the tile centre along the slope
const EAVE_DROP := -0.05
const GUTTER_REACH := 1.1         ## how far a barrel may stand from an eave and still be fed
const BARREL_TOP := 1.15
const BOOST := 3.0                ## a guttered barrel fills this many times faster
const SOAK_SECONDS := 3.0
const DRY_SECONDS := 20.0
const MAX_EAVES := 24             ## nearest eaves that get particles (performance budget)
const COPPER := Color(0.82, 0.5, 0.28)

var game: GameState
var world: BuildWorld
var roof_wet := 0.0
var _eaves := {}                  ## key -> {a, b, drip, patter}
var _gutters := {}                ## barrel instance id -> Node3D
var _scan := 0.0


## Pure (tested): which sides of a roof tile are eaves, as local x offsets. shape = [index, count, ..].
static func eave_offsets(shape: Array) -> Array:
	var out: Array = []
	if int(shape[0]) == 0:
		out.append(-EAVE_X)
	if int(shape[0]) == int(shape[1]) - 1:
		out.append(EAVE_X)
	return out


## Pure (tested): roofs soak quickly in rain and drain slowly after it.
static func wet_step(w: float, raining: bool, delta: float) -> float:
	if raining:
		return minf(1.0, w + delta / SOAK_SECONDS)
	return maxf(0.0, w - delta / DRY_SECONDS)


## Pure (tested): the point of the eave segment a-b nearest to a barrel at p (flat distances).
static func nearest_on(a: Vector3, b: Vector3, p: Vector3) -> Vector3:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var t := 0.0
	if ab.length_squared() > 0.0001:
		t = clampf(Vector2(p.x - a.x, p.z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return a.lerp(b, t)


static func feeds(a: Vector3, b: Vector3, barrel: Vector3) -> bool:
	var q := nearest_on(a, b, barrel)
	return q.y > barrel.y + BARREL_TOP and Vector2(q.x - barrel.x, q.z - barrel.z).length() <= GUTTER_REACH


func eave_count() -> int:
	return _eaves.size()


func guttered_count() -> int:
	return _gutters.size()


## Match the emitters and gutters to what is built right now.
func rescan() -> void:
	var want := {}
	var near := Vector3.ZERO
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null:
		near = pl.global_position
	var found: Array = []
	for p in world.pieces.values():
		if not is_instance_valid(p) or BuildWorld.PIECES[p.piece_id]["style"] != "roof":
			continue
		for x in eave_offsets(p.roof_shape):
			var a: Vector3 = p.global_transform * Vector3(x, EAVE_DROP, -1.0)
			var b: Vector3 = p.global_transform * Vector3(x, EAVE_DROP, 1.0)
			found.append([a, b])
	found.sort_custom(func(m, n): return near.distance_squared_to(m[0]) < near.distance_squared_to(n[0]))
	for e in found.slice(0, MAX_EAVES):
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var key := "%.1f,%.1f,%.1f,%.1f,%.1f" % [a.x, a.y, a.z, b.x, b.z]
		want[key] = true
		if not _eaves.has(key):
			_eaves[key] = _make_eave(a, b)
	for key in _eaves.keys():
		if not want.has(key):
			(_eaves[key]["drip"] as Node).queue_free()
			(_eaves[key]["patter"] as Node).queue_free()
			_eaves.erase(key)
	_scan_barrels(found)


func _scan_barrels(found: Array) -> void:
	var live := {}
	for n in get_tree().get_nodes_in_group("rainbarrel"):
		var barrel := n as RainBarrelSpot
		var at := barrel.global_position
		var best := Vector3.INF
		for e in found:
			if feeds(e[0], e[1], at):
				var q := nearest_on(e[0], e[1], at)
				if best == Vector3.INF or at.distance_squared_to(q) < at.distance_squared_to(best):
					best = q
		barrel.guttered = best != Vector3.INF
		if not barrel.guttered:
			continue
		var id := barrel.get_instance_id()
		live[id] = true
		if not _gutters.has(id):
			_gutters[id] = _make_gutter(best, at + Vector3(0, BARREL_TOP, 0))
	for id in _gutters.keys():
		if not live.has(id):
			(_gutters[id] as Node).queue_free()
			_gutters.erase(id)


func _make_eave(a: Vector3, b: Vector3) -> Dictionary:
	var mid := (a + b) * 0.5
	var along := (b - a).normalized()
	var ground := Terrain.height_at(mid.x, mid.z)
	var fall := maxf(0.3, mid.y - ground)
	var box := Vector3(absf(along.x) * 1.0 + 0.02, 0.01, absf(along.z) * 1.0 + 0.02)
	var drip := FX.emitter(self, Color(0.72, 0.86, 1.0, 0.85), 22, sqrt(2.0 * fall / 9.8), 0.045, box, Vector3(0, -9.8, 0), true, "sphere")
	drip.position = mid
	drip.direction = Vector3.DOWN
	drip.spread = 0.0
	drip.initial_velocity_min = 0.0
	drip.initial_velocity_max = 0.15
	drip.scale_amount_curve = null
	drip.emitting = false
	var streak := SphereMesh.new()
	streak.radius = 0.018
	streak.height = 0.14
	streak.radial_segments = 5
	streak.rings = 3
	streak.material = (drip.mesh as PrimitiveMesh).material
	drip.mesh = streak
	var patter := FX.emitter(self, Color(0.8, 0.9, 1.0, 0.8), 20, 0.28, 0.03, box, Vector3(0, -9.0, 0), true, "sphere")
	patter.position = Vector3(mid.x, ground + 0.04, mid.z)
	patter.spread = 55.0
	patter.initial_velocity_min = 0.6
	patter.initial_velocity_max = 1.3
	patter.emitting = false
	return {"a": a, "b": b, "drip": drip, "patter": patter}


## A copper gutter chute from the eave down to the mouth of the barrel, with a running stream.
func _make_gutter(from: Vector3, to: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var d := to - from
	var length := maxf(0.2, d.length())
	var up := d / length
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up, side.cross(up))
	var pipe := Art.cylinder(0.055, 0.055, length, COPPER, 8)
	pipe.transform = Transform3D(basis, from + d * 0.5)
	root.add_child(pipe)
	for k in [0.05, 0.95]:
		var collar := Art.cylinder(0.075, 0.075, 0.06, COPPER.darkened(0.25), 8)
		collar.transform = Transform3D(basis, from + d * float(k))
		root.add_child(collar)
	var stream := FX.emitter(root, Color(0.55, 0.78, 1.0, 0.9), 26, 0.3, 0.06, Vector3(0.02, 0.01, 0.02), Vector3(0, -9.0, 0), true, "sphere")
	stream.name = "Stream"
	stream.position = to
	stream.direction = Vector3(up.x, -0.2, up.z).normalized()
	stream.spread = 6.0
	stream.initial_velocity_min = 0.4
	stream.initial_velocity_max = 0.7
	stream.emitting = false
	return root


func _physics_process(delta: float) -> void:
	if game == null or world == null:
		return
	var raining := Weather.is_wet(game.weather())
	roof_wet = wet_step(roof_wet, raining, delta)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.5
		rescan()
	var on := roof_wet > 0.05
	# After the shower only some of the drip lines keep going, thinning to nothing.
	var i := 0
	for e in _eaves.values():
		var lit := on and (raining or float(i % 5) / 5.0 < roof_wet)
		(e["drip"] as CPUParticles3D).emitting = lit
		(e["patter"] as CPUParticles3D).emitting = lit
		i += 1
	for g in _gutters.values():
		(g.get_node("Stream") as CPUParticles3D).emitting = on
	if on and not _gutters.is_empty():
		# Rain fills every barrel by itself; the gutter adds the rest (and the after-drips).
		var extra := delta * ((BOOST - 1.0) if raining else roof_wet)
		for n in get_tree().get_nodes_in_group("rainbarrel"):
			if (n as RainBarrelSpot).guttered:
				(n as RainBarrelSpot).rain_tick(extra)
