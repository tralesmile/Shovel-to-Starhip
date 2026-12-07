class_name BeeHive
extends RigidBody3D
## A paper hive on its way down. It bursts on the grass: honeycomb for you, bees for you too.

var game: GameState
var honey := 2
var _age := 0.0
var _burst := false


static func model() -> Node3D:
	var root := Node3D.new()
	var gold := Color(0.93, 0.66, 0.2)
	var rings := [[0.14, 0.2], [0.22, 0.09], [0.25, -0.02], [0.22, -0.13], [0.13, -0.22]]
	for k in rings.size():
		var s := Art.sphere(rings[k][0], gold.darkened(0.13 * (k % 2)), 6, 12)
		s.scale = Vector3(1.0, 0.55, 1.0)
		s.position.y = rings[k][1]
		root.add_child(s)
	var hole := Art.sphere(0.06, Color(0.16, 0.09, 0.03), 4, 8)
	hole.position = Vector3(0, -0.05, 0.22)
	root.add_child(hole)
	var twig := Art.cylinder(0.025, 0.025, 0.2, Art.WOOD.darkened(0.2), 5)
	twig.position.y = 0.32
	root.add_child(twig)
	return root


func _ready() -> void:
	mass = 1.5
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.24
	cs.shape = sh
	add_child(cs)
	add_child(model())
	angular_velocity = Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))


func _physics_process(delta: float) -> void:
	_age += delta
	var floor_y := Terrain.height_at(global_position.x, global_position.z)
	if global_position.y <= floor_y + 0.34 or _age > 3.0:
		burst()


func burst() -> void:
	if _burst or get_parent() == null:
		return
	_burst = true
	var at := global_position
	FX.burst(get_parent(), at, Color(1.0, 0.72, 0.15), 24, 0.1, 4.0, -9.0)
	Sfx.play_on(self, "crunch", 1.5)
	for k in honey:
		var p := WoodLog.new()
		p.game = game
		p.item_id = "honeycomb"
		p.chunk_color = WoodLog.drop_color("honeycomb")
		get_parent().add_child(p)
		p.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3))
		p.pop()
	var swarm := get_tree().get_first_node_in_group("bees") as BeeSwarm
	if swarm == null or swarm.leaving > 0.0:
		swarm = BeeSwarm.new()
		swarm.game = game
		get_parent().add_child(swarm)
		swarm.global_position = at + Vector3(0, 0.5, 0)
	else:
		swarm.anger = BeeSwarm.ANGER
	if game != null:
		game.say("BZZZZZ. RUN! (pond, campfire smoke or a good sprint will shake them)")
	queue_free()
