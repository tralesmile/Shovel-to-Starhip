class_name SplashFx
extends RefCounted
## Water flying about: footstep plips, cannonball crowns, spray sheets, and everyone nearby
## getting soaked (crops love it, neighbours do not).

const WATER := Color(0.36, 0.62, 0.92)
const FOAM := Color(0.82, 0.93, 1.0)
const MUDDY := Color(0.42, 0.31, 0.2)
const NPC_COOLDOWN := 6000   ## msec between complaints from the same neighbour
const SOAK_LINES := [
	"%s: \"My ONLY dry socks!\"",
	"%s: \"I had a bath already. In 1998.\"",
	"%s: \"Oh, lovely. Pond couture.\"",
	"%s: \"Do that again and I'm telling your gran!\"",
]

static var _soaked := {}     ## npc instance id -> msec of the last complaint
static var _lines := 0


## Droplets are unshaded (so they sparkle), so dim them by hand after dark.
static var night_dim := 0.0


static func lit(c: Color) -> Color:
	return c.darkened(0.6 * night_dim)


## A ring spreading on the water.
static func ring(parent: Node, at: Vector3, radius: float, seconds: float = 0.6) -> MeshInstance3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * radius * 2.0
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/shaders/splash_ring.gdshader")
	m.set_shader_parameter("tint", lit(Color(0.85, 0.93, 1.0)))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var host: Node = parent.get_tree().current_scene
	if host == null:
		host = parent
	host.add_child(mi)
	mi.global_position = at + Vector3(0, 0.04, 0)
	var tw := mi.create_tween()
	tw.tween_method(func(a: float): m.set_shader_parameter("age", a), 0.0, 1.0, seconds)
	tw.tween_callback(mi.queue_free)
	return mi


## A footstep in a puddle.
static func plip(parent: Node, at: Vector3, speed: float) -> void:
	var k := clampf(speed / 8.5, 0.3, 1.0)
	FX.burst(parent, at + Vector3(0, 0.05, 0), lit(WATER), int(4 + 7 * k), 0.07, 1.4 + 1.8 * k, -11.0, "sphere", 55.0, true)
	ring(parent, at, 0.35 + 0.35 * k, 0.45)


## The big one: a crown of water, droplets flung wide and two rings.
static func crown(parent: Node, at: Vector3, power: float) -> void:
	FX.burst(parent, at + Vector3(0, 0.1, 0), lit(WATER), int(18 + 40 * power), 0.11, 3.0 + 4.5 * power, -12.0, "sphere", 62.0, true)
	FX.burst(parent, at + Vector3(0, 0.15, 0), lit(FOAM), int(8 + 18 * power), 0.07, 4.0 + 4.0 * power, -12.0, "sphere", 28.0, true)
	FX.burst(parent, at + Vector3(0, 0.05, 0), MUDDY, int(6 + 10 * power), 0.09, 1.8 + 2.0 * power, -10.0, "sphere", 85.0)
	var reach := Wet.splash_reach(power)
	ring(parent, at, reach, 0.75)
	ring(parent, at, reach * 0.55, 0.5)


## A sheet of water thrown sideways by something fast (a belly, a tyre).
static func sheet(parent: Node, at: Vector3, speed: float, in_water: bool) -> void:
	var k := clampf(speed / 12.0, 0.2, 1.0)
	FX.burst(parent, at + Vector3(0, 0.08, 0), lit(WATER if in_water else FOAM), int((10 if in_water else 4) * k) + 2,
		0.1 if in_water else 0.06, 2.0 + 3.0 * k, -11.0, "sphere", 68.0, true)
	if not in_water:
		FX.burst(parent, at + Vector3(0, 0.05, 0), Color(0.36, 0.52, 0.22), 3, 0.06, 2.0, -9.0, "box", 70.0)


## Water lands on whatever is within `reach`. Returns {"plots", "npcs"} counts.
static func soak(tree: SceneTree, game: GameState, at: Vector3, reach: float) -> Dictionary:
	var out := {"plots": 0, "npcs": 0}
	if tree == null:
		return out
	for n in tree.get_nodes_in_group("farmplot"):
		var p := n as FarmPlot
		if p.state == FarmPlot.State.GRASS or p.watered:
			continue
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= reach:
			p.watered = true
			p._apply_soil(true)
			out["plots"] += 1
	for n in tree.get_nodes_in_group("npc"):
		var who := n as Npc
		if who == null or not who.visible or who.is_asleep() or who.global_position.distance_to(at) > reach + 0.4:
			continue
		var now := Time.get_ticks_msec()
		if now - int(_soaked.get(who.get_instance_id(), -NPC_COOLDOWN)) < NPC_COOLDOWN:
			continue
		_soaked[who.get_instance_id()] = now
		who.react("hate")
		Sfx.play_on(who, "squeak", 0.7)
		if game != null:
			game.say(SOAK_LINES[_lines % SOAK_LINES.size()] % who.npc_name)
		_lines += 1
		out["npcs"] += 1
	return out
