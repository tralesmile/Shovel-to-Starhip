class_name HurdleSpot
extends Interactable
## A show jump: two striped posts and loose rails. Gallop a saddled friend at it, leave the
## ground on Gran's chalk mark, and clear it; clip it and the rails clatter off as real
## physics, then hop back into their cups once you have gone. Also a build piece.
## Local X runs along the rails; you jump across local Z.

const MARK := preload("res://scripts/shaders/takeoff_mark.gdshader")
const RESET_AFTER := 4.0
const RESET_CLEAR := 3.0       ## rails wait until you are this far off

var level := 1
var entry := {}                ## the saved build entry (empty for Gran's own course)
var course_index := -1         ## >= 0: one of the fences in Gran's paddock course
var course: JumpCourse = null
var rails: Array[Node3D] = []
var debris: Array[RigidBody3D] = []
var down: Array = []
var last_result := ""          ## "", "clean" or "knock" (tests)
var _rail_root: Node3D
var _mark: MeshInstance3D
var _mark_mat: ShaderMaterial
var _prev := Vector3.INF
var _down_t := 0.0
var _flash := 0.0


func _ready() -> void:
	add_to_group("hurdle")
	interact_radius = 1.5
	_build_posts()
	_rail_root = Node3D.new()
	add_child(_rail_root)
	_build_rails()
	_mark = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.2, 1.5)
	_mark.mesh = pm
	_mark_mat = ShaderMaterial.new()
	_mark_mat.shader = MARK
	_mark.material_override = _mark_mat
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)


func _build_posts() -> void:
	for sx in [-1.0, 1.0]:
		var x: float = sx * HURDLE_POST_X
		for k in 9:
			var seg := Art.cylinder(0.075, 0.075, 0.2, Color(0.96, 0.94, 0.88) if k % 2 == 0 else Color(0.84, 0.2, 0.16), 10)
			seg.position = Vector3(x, 0.1 + k * 0.2, 0)
			add_child(seg)
		var knob := Art.sphere(0.11, Color(1.0, 0.8, 0.2), 6, 10)
		knob.position = Vector3(x, 1.88, 0)
		add_child(knob)
		var foot := Art.box(Vector3(0.16, 0.08, 0.7), Color(0.55, 0.36, 0.2))
		foot.position = Vector3(x, 0.04, 0)
		add_child(foot)
		var pennant := Art.box(Vector3(0.02, 0.16, 0.26), Color(0.2, 0.45, 0.85) if sx < 0.0 else Color(0.85, 0.2, 0.18))
		pennant.position = Vector3(x, 1.7, 0.16)
		add_child(pennant)


const HURDLE_POST_X := 1.2


## One rail: a striped pole lying along X.
func _make_rail() -> Node3D:
	var rail := Node3D.new()
	for k in 6:
		var seg := Art.cylinder(0.055, 0.055, 0.38, Color(0.96, 0.94, 0.88) if k % 2 == 0 else Color(0.16, 0.4, 0.8), 8)
		seg.rotation.z = PI * 0.5
		seg.position.x = -0.95 + k * 0.38
		rail.add_child(seg)
	return rail


func _build_rails() -> void:
	for r in rails:
		r.queue_free()
	rails.clear()
	_clear_debris()
	down.clear()
	for y in JumpRules.rail_heights(level):
		var rail := _make_rail()
		rail.position.y = float(y) - 0.055
		_rail_root.add_child(rail)
		rails.append(rail)


func set_level(v: int) -> void:
	level = clampi(v, 0, JumpRules.HEIGHTS.size() - 1)
	if not entry.is_empty():
		entry["h"] = level
	_build_rails()


func get_prompt(_game: GameState) -> String:
	if not _on_foot():
		return ""
	if not down.is_empty():
		return "[E] Put the rails back"
	return "[E] Show Jump: %s (change the height)" % JumpRules.NAMES[level]


func interact(game: GameState) -> void:
	if not down.is_empty():
		reset_rails()
		return
	set_level((level + 1) % JumpRules.HEIGHTS.size())
	Sfx.play_on(self, "blip", 0.8 + 0.25 * level)
	FX.burst(self, global_position + Vector3(0, float(JumpRules.HEIGHTS[level]), 0), Color(1.0, 0.95, 0.7), 8, 0.06, 1.6, -3.0, "box", 160.0)
	game.say("Show Jump set to %s." % JumpRules.NAMES[level])


func reset_rails() -> void:
	_clear_debris()
	for i in down:
		var rail: Node3D = rails[i]
		rail.visible = true
		var home := float(JumpRules.rail_heights(level)[i]) - 0.055
		rail.position.y = home + 0.5
		if is_inside_tree():
			create_tween().tween_property(rail, "position:y", home, 0.3 + 0.06 * int(i)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			rail.position.y = home
	if not down.is_empty():
		Sfx.play_on(self, "blip", 1.3)
	down.clear()


func _clear_debris() -> void:
	for d in debris:
		if is_instance_valid(d):
			d.queue_free()
	debris.clear()


func _on_foot() -> bool:
	var pl = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	return pl == null or pl.mount == null


func _physics_process(delta: float) -> void:
	var pl = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	# While riding, E means "hop off": never steal it.
	interact_radius = 0.0 if pl.mount != null else 1.5
	_flash = move_toward(_flash, 0.0, delta * 2.5)
	var at := to_local(pl.global_position)
	if not down.is_empty():
		_down_t += delta
		if _down_t >= RESET_AFTER and Vector2(at.x, at.z).length() > RESET_CLEAR:
			reset_rails()
	_update_mark(pl, at)
	var prev := _prev
	_prev = at
	if prev == Vector3.INF or pl.vehicle != null or pl.soapbox != null or prev.distance_to(at) > 2.0:
		return
	var k := JumpRules.crossing(Vector2(prev.x, prev.z), Vector2(at.x, at.z))
	if k >= 0.0:
		pass_over(pl, lerpf(prev.y, at.y, k), Vector3(at.x - prev.x, 0, at.z - prev.z) / maxf(delta, 0.001))


## Something went through between the posts with its feet `feet` above the ground.
func pass_over(pl, feet: float, vel_local: Vector3) -> void:
	var standing: Array = []
	for i in rails.size():
		if not down.has(i):
			standing.append(float(JumpRules.rail_heights(level)[i]))
		else:
			standing.append(-1.0)
	var hit := JumpRules.knocked(standing, feet)
	if hit.is_empty():
		if pl.mount != null and down.is_empty():
			last_result = "clean"
			pl.cleared_hurdle(self, true)
		return
	last_result = "knock"
	_down_t = 0.0
	var world_vel := global_transform.basis * vel_local
	for i in hit:
		down.append(i)
		rails[i].visible = false
		_drop_rail(rails[i], world_vel)
	Sfx.play_on(self, "crunch", 1.5)
	Sfx.play_on(self, "thud", 1.6)
	FX.burst(self, global_position + Vector3(0, feet + 0.2, 0), Color(0.96, 0.94, 0.88), 10, 0.07, 3.0, -9.0, "box", 110.0)
	pl.cleared_hurdle(self, false)


func _drop_rail(rail: Node3D, vel: Vector3) -> void:
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = 1.2
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.25, 0.11, 0.11)
	col.shape = box
	body.add_child(col)
	body.add_child(_make_rail())
	add_child(body)
	body.global_transform = rail.global_transform
	body.linear_velocity = vel * randf_range(0.35, 0.65) + Vector3(0, randf_range(1.5, 3.2), 0)
	body.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-5, 5), randf_range(-3, 3))
	debris.append(body)


## The chalk mark sits at the take-off spot on the rider's side and lights up as you reach it.
func _update_mark(pl, at: Vector3) -> void:
	var vel: Vector3 = pl.velocity
	var speed := Vector2(vel.x, vel.z).length()
	var side := signf(at.z) if at.z != 0.0 else 1.0
	var local_vel: Vector3 = global_transform.basis.inverse() * vel
	var coming: bool = local_vel.z * side < -1.0
	var near: bool = pl.mount != null and absf(at.x) < 3.0 and absf(at.z) < 18.0 and (coming or _flash > 0.0)
	_mark.visible = near
	if not near:
		return
	var v: float = Critter.mount_jump(pl.mount.kind)
	var g: float = pl.gravity * pl.gravity_scale
	var ideal := JumpRules.ideal_takeoff(speed, v, g)
	var mz := side * ideal
	if _flash <= 0.0:
		_mark.position = Vector3(0, _local_ground(Vector3(0, 0, mz)) + 0.04, mz)
		_mark.rotation.y = 0.0 if side > 0.0 else PI
	var inside: bool = absf(absf(at.z) - ideal) <= JumpRules.window(speed) and pl.is_on_floor()
	_mark_mat.set_shader_parameter("hot", 1.0 if inside or _flash > 0.0 else 0.0)
	_mark_mat.set_shader_parameter("flash", _flash * 0.6)


func _local_ground(local: Vector3) -> float:
	var w := to_global(local)
	return Critter.ground_y(w.x, w.z) - global_position.y


## The player just took off with this grade at this fence.
func flash() -> void:
	_flash = 1.0
