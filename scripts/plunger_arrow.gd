class_name PlungerArrow
extends Node3D
## Gran's suction-cup arrows. Stepped by hand on a gravity arc (like the slingshot Pebble),
## they THWOCK onto whatever they hit, twang until they settle, and can be plucked back up.
## Origin = the suction cup (the tip); the shaft trails along +Z, so look_at() aims it.

const MAX_SPEED := 34.0
const MIN_SPEED := 13.0
const GRAVITY := -14.0
const MAX_LIFE := 3.5
const FULL_DRAW := 0.9        ## seconds to a full draw
const LET_DOWN := 0.22        ## release earlier than this and you just relax the string
const STEADY_TIME := 2.2      ## hold a full draw this long and your arms start to shake
const SWAY_MAX := 0.035       ## radians
const LOFT := 0.3             ## the arrow leaves this far above where the camera looks
const RECOVER_REACH := 1.5
const MAX_STUCK := 24
const LENGTH := 0.8

var game: GameState
var vel := Vector3.ZERO
var life := 0.0
var shooter: Node
var stuck := false
var stuck_age := 0.0
var _body: Node3D
var _trail: CPUParticles3D
var _stuck_on: Node3D = null       ## what the cup is clinging to (null = ground or loose)
var _stuck_at := Vector3.ZERO


## Pure (tested): draw 0..1 after holding for `held` seconds. The Longshot String draws quicker.
static func draw_power(held: float, longshot: bool = false) -> float:
	var full := FULL_DRAW * (0.65 if longshot else 1.0)
	return clampf(held / full, 0.0, 1.0)


## Pure (tested): was it held long enough to loose an arrow?
static func looses(held: float, longshot: bool = false) -> bool:
	return draw_power(held, longshot) >= draw_power(LET_DOWN, false) - 0.001


## Pure (tested): arrow speed for a draw.
static func speed_for(power: float, longshot: bool = false) -> float:
	var s := lerpf(MIN_SPEED, MAX_SPEED, clampf(power, 0.0, 1.0))
	return s * (1.18 if longshot else 1.0)


## Pure (tested): aim wobble (yaw, pitch) after holding a full draw too long. Zero while steady.
static func sway(held: float, longshot: bool = false) -> Vector2:
	var over := held - FULL_DRAW * (0.65 if longshot else 1.0) - STEADY_TIME
	if over <= 0.0:
		return Vector2.ZERO
	var k := SWAY_MAX * clampf(over / 1.5, 0.0, 1.0)
	return Vector2(sin(held * 11.0) * k, sin(held * 17.0 + 1.3) * k * 0.7)


## Pure (tested): launch velocity from the camera heading. The preview arc uses the same sums.
static func launch_velocity(yaw: float, pitch: float, power: float, longshot: bool = false) -> Vector3:
	var p := clampf(pitch + LOFT, -1.0, 0.75)
	var fwd := Basis.from_euler(Vector3(p, yaw, 0)) * Vector3(0, 0, -1)
	return fwd.normalized() * speed_for(power, longshot)


## Pure (tested): one Euler step of the arc: [position, velocity].
static func step_arc(pos: Vector3, v: Vector3, dt: float) -> Array:
	var nv := v + Vector3(0, GRAVITY * dt, 0)
	return [pos + nv * dt, nv]


## Pure (tested): points along the flight until it drops below `floor_y` (or time runs out).
static func simulate(start: Vector3, v: Vector3, floor_y: float = 0.0, step: float = 1.0 / 30.0, max_t: float = 3.0) -> PackedVector3Array:
	var out := PackedVector3Array([start])
	var pos := start
	var t := 0.0
	while t < max_t:
		var r := step_arc(pos, v, step)
		pos = r[0]
		v = r[1]
		t += step
		out.append(pos)
		if pos.y < floor_y:
			break
	return out


## Pure (tested): the twang after sticking, in radians.
static func twang(t: float) -> float:
	if t < 0.0 or t > 0.8:
		return 0.0
	return sin(t * 48.0) * 0.22 * exp(-t * 6.0)


## Pure (tested): can a farmer at `who` (feet) pluck an arrow stuck at `at`?
static func can_pluck(who: Vector3, at: Vector3, age_s: float) -> bool:
	return age_s > 0.6 and Vector2(who.x - at.x, who.z - at.z).length() < RECOVER_REACH \
		and at.y - who.y < 3.2 and at.y - who.y > -1.2


## The visible arrow: red suction cup, pale shaft, two coloured feathers.
static func model() -> Node3D:
	var n := Node3D.new()
	var cup := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.085
	cm.height = 0.09
	cm.radial_segments = 12
	cup.mesh = cm
	cup.material_override = AnimalRig.coat(Color(0.92, 0.16, 0.14), Color.WHITE, 0.0, 1.0, 0.0, false)
	cup.rotation.x = PI * 0.5      # the wide mouth faces -Z
	cup.position.z = 0.045
	n.add_child(cup)
	var shaft := Art.cylinder(0.018, 0.018, LENGTH - 0.08, Color(0.92, 0.76, 0.48), 6)
	shaft.rotation.x = PI * 0.5
	shaft.position.z = 0.08 + (LENGTH - 0.08) * 0.5
	n.add_child(shaft)
	for k in 3:
		var holder := Node3D.new()
		holder.position.z = LENGTH - 0.1
		holder.rotation.z = k * TAU / 3.0
		var fl := Art.box(Vector3(0.006, 0.085, 0.18), Color(1.0, 0.97, 0.9) if k > 0 else Color(0.2, 0.62, 0.95))
		fl.position.y = 0.055
		holder.add_child(fl)
		n.add_child(holder)
	return n


func _ready() -> void:
	add_to_group("arrow")
	_body = model()
	add_child(_body)
	_trail = CPUParticles3D.new()
	_trail.amount = 20
	_trail.lifetime = 0.22
	_trail.local_coords = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_color = Color(1, 1, 1, 0.55)
	tm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = tm
	_trail.mesh = qm
	_trail.gravity = Vector3.ZERO
	_trail.position.z = LENGTH
	add_child(_trail)
	_point()


func _point() -> void:
	if vel.length_squared() > 0.01 and is_inside_tree():
		var up := Vector3.UP if absf(vel.normalized().y) < 0.98 else Vector3.RIGHT
		look_at(global_position + vel, up)


func _physics_process(delta: float) -> void:
	if stuck:
		_stuck_tick(delta)
		return
	life += delta
	var start := global_position
	var r := step_arc(start, vel, delta)
	var end: Vector3 = r[0]
	vel = r[1]
	if _hit_creature(start, end):
		return
	var q := PhysicsRayQueryParameters3D.create(start, end)
	if shooter is CollisionObject3D:
		q.exclude = [(shooter as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		_strike(hit["collider"], hit["position"])
		return
	global_position = end
	_point()
	if life > MAX_LIFE or end.y < -5.0:
		queue_free()


## Animals have no colliders: test points along this step's segment.
func _hit_creature(a: Vector3, b: Vector3) -> bool:
	var steps := maxi(1, int(a.distance_to(b) / 0.3))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		for n in get_tree().get_nodes_in_group("boar"):
			var boar := n as Boar
			if boar.can_be_hit() and boar.hit_by(p):
				boar.take_hit(game, "arrow", vel)
				_cup_pop(p)
				_drop_spent(p)
				return true
		for n in get_tree().get_nodes_in_group("deer"):
			var deer := n as Deer
			if deer.can_be_hit() and deer.hit_by(p):
				deer.take_hit(game, "arrow", vel)
				_cup_pop(p)
				_drop_spent(p)
				return true
		for n in get_tree().get_nodes_in_group("huntable"):
			var c := n as Critter
			if c != null and c.visible and Pebble.hits_target(p, c.global_position, 0.6):
				c.bonk(game)
				_cup_pop(p)
				_drop_spent(p)
				return true
		for n in get_tree().get_nodes_in_group("goose"):
			var goose := n as Goose
			if goose.bonkable() and Pebble.hits_target(p, goose.global_position, Goose.HIT_RADIUS):
				goose.bonk(game)
				_cup_pop(p)
				_drop_spent(p)
				return true
	return false


func _cup_pop(p: Vector3) -> void:
	FX.hit_stop(get_tree(), 0.4)
	if game != null:
		game.shake.emit(0.14)
	FX.burst(get_parent(), p, Color(1.0, 0.9, 0.3), 8, 0.09, 3.2, -4.0, "box", 160.0)
	Sfx.play_on(self, "boing", 1.7)


## An arrow that bounced off something clatters down where you can pluck it up. The ray
## finds floors indoors and on the Moon; open meadow falls back to the terrain height.
func _drop_spent(p: Vector3) -> void:
	_stuck_on = null
	var y := Critter.ground_y(p.x, p.z)
	if is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.1, 0), p + Vector3(0, -8.0, 0))
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and not hit["collider"] is RigidBody3D and not hit["collider"] is CharacterBody3D:
			y = (hit["position"] as Vector3).y
	global_position = Vector3(p.x, y + 0.04, p.z)
	rotation = Vector3(-1.1, randf() * TAU, 0)
	_settle(false)


func _strike(col: Object, at: Vector3) -> void:
	var dir := vel.normalized()
	global_position = at - dir * 0.02
	_point()
	if col is PropCrate:
		(col as PropCrate).game = game
		(col as PropCrate).smash_hit()
		FX.hit_stop(get_tree(), 0.3)
		if game != null:
			game.shake.emit(0.1)
		_drop_spent(at)
		return
	if col is RigidBody3D:
		# Loose things get shoved; the arrow clatters off so it can never be lost with them.
		var rb := col as RigidBody3D
		rb.sleeping = false
		rb.apply_impulse(dir * speed_push(vel.length()), at - rb.global_position)
		Sfx.play_on(self, "clack", 1.1)
		_drop_spent(at)
		return
	if col is CharacterBody3D:
		Sfx.play_on(self, "boing", 1.2)
		_drop_spent(at)
		return
	if col is Node3D and not col is Terrain:
		_stuck_on = col as Node3D
		_stuck_at = _stuck_on.global_position
	if col is Node and (col as Node).get_parent() is ChoppableTree:
		((col as Node).get_parent() as ChoppableTree).twang_hit()
	FX.burst(get_tree().current_scene if get_tree().current_scene != null else get_parent(), at, Color(0.8, 0.72, 0.55), 6, 0.07, 2.0, -6.0, "box", 80.0)
	Sfx.play_on(self, "clack", 0.75)
	_settle(true)


## Pure (tested): the shove an arrow gives a loose body.
static func speed_push(speed: float) -> float:
	return clampf(speed * 0.09, 0.8, 3.2)


func _settle(wobble: bool) -> void:
	stuck = true
	stuck_age = 0.0 if wobble else 0.8
	vel = Vector3.ZERO
	if _trail != null:
		_trail.emitting = false
	add_to_group("arrow_stuck")
	var all := get_tree().get_nodes_in_group("arrow_stuck")
	if all.size() > MAX_STUCK:
		(all[0] as Node).queue_free()


func _stuck_tick(delta: float) -> void:
	stuck_age += delta
	if _stuck_on != null:
		# A door opened, a car drove off, a wall came down: the cup lets go.
		if not is_instance_valid(_stuck_on) or _stuck_on.global_position.distance_to(_stuck_at) > 0.2:
			_drop_spent(global_position)
			return
	var w := twang(stuck_age)
	# Pivot at the cup so only the tail quivers.
	_body.rotation = Vector3(w, w * 0.6, 0)
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and game != null and stuck_age > 0.6 and can_pluck(pl.global_position, global_position, stuck_age):
		pluck()


## Back in the quiver it goes.
func pluck() -> void:
	if is_queued_for_deletion():
		return
	game.add_item("plunger_arrow", 1)
	FX.burst(get_tree().current_scene if get_tree().current_scene != null else get_parent(), global_position, Color(1, 1, 1, 0.8), 4, 0.05, 1.4, -2.0, "sphere", 120.0)
	Sfx.play_on(get_tree().get_first_node_in_group("player"), "blip", 1.5)
	remove_from_group("arrow_stuck")
	queue_free()
