class_name ShroomCapBody
extends RigidBody3D
## The cap that breaks off a felled toadstool: a heavy rubbery wheel that rolls, bounces and can be
## shoved about, then bursts into slices and spores once it settles.

const MIN_TIME := 1.4
const MAX_TIME := 4.5
const SETTLE_SPEED := 0.9

var kind := "violet"
var radius := 0.9
var game: GameState
var age := 0.0
var _burst := false
var _prev_vy := 0.0


## Pure (tested): time to fall apart? Not before it has had a good roll, and never longer than MAX_TIME.
static func should_burst(age_s: float, speed: float) -> bool:
	return age_s >= MAX_TIME or (age_s >= MIN_TIME and speed < SETTLE_SPEED)


func _ready() -> void:
	add_to_group("shroom_cap_body")
	mass = 4.0
	angular_damp = 0.5
	var phys := PhysicsMaterial.new()
	phys.bounce = 0.45
	phys.friction = 0.9
	physics_material_override = phys
	var h := radius * 0.55
	var mi := ShroomKit.cap(kind, radius, h)
	mi.position.y = -h * 0.4
	add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius * 0.86
	cyl.height = h * 0.62
	cs.shape = cyl
	add_child(cs)


func _physics_process(delta: float) -> void:
	age += delta
	if FX.is_hard_landing(_prev_vy, linear_velocity.y):
		Sfx.play_on(self, "boing", 0.55 + randf() * 0.15)
		FX.burst(self, global_position + Vector3(0, -0.2, 0), ShroomKit.KINDS[kind][2], 8, 0.08, 1.8, -2.0, "sphere", 90.0, true)
	_prev_vy = linear_velocity.y
	if should_burst(age, linear_velocity.length()):
		burst()


func burst() -> void:
	if _burst:
		return
	_burst = true
	var at := global_position + Vector3(0, 0.3, 0)
	var host := get_parent()
	if host != null and game != null:
		var loot := TallShroom.cap_yield(kind)
		for item in loot:
			for i in int(loot[item]):
				var p := WoodLog.new()
				p.game = game
				p.item_id = item
				p.chunk_color = WoodLog.drop_color(item)
				host.add_child(p)
				p.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.1 * i, randf_range(-0.3, 0.3))
				p.pop()
		game.shake.emit(0.12)
	FX.burst(self, at, ShroomKit.KINDS[kind][0], 22, 0.14, 3.8, -8.0)
	FX.burst(self, at, ShroomKit.KINDS[kind][2], 26, 0.08, 2.4, -1.0, "sphere", 180.0, true)
	Sfx.play_on(self, "crunch", 1.3)
	queue_free()
