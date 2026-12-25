class_name Player
extends CharacterBody3D
## Third-person farmer: WASD to walk, Shift to run, Space to jump,
## mouse to look, E / left click to use the selected tool.

const WALK_SPEED := 5.0
const RUN_SPEED := 8.5
const CROUCH_SPEED := 2.6
var crouching: bool = false
var in_cover: bool = false   ## crouched in tall grass: rabbits and the constable struggle to see you
var skidding: bool = false
var _skid_puff := 0.0
var _face_prev := 0.0
var _lean := Vector2.ZERO    ## x = forward pitch, y = roll
const JUMP_VELOCITY := 5.0
const MOUSE_SENS := 0.0035

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var target: Interactable = null
var gravity_scale := 1.0      ## below 1 on the Moon
var _bubble: Node3D

const PAD_LOOK_SPEED := 2.6
var _yaw: float = 0.0
var _pitch: float = -0.45
var _zoom: float = 7.0
var talk_partner: Node3D = null   ## who the conversation camera frames
var _chat_cam := 0.0
var _chat_frame := {}
var _pivot: Node3D
var _arm: SpringArm3D
var camera: Camera3D
var _model: Node3D
var vehicle: Car = null
var soapbox: Soapbox = null   ## the home-built contraption you are sitting in
var _ride_from := Vector3.ZERO
var _model_home := Transform3D.IDENTITY
var mount: Critter = null
var stump: BackStump = null   ## run 101: the old stump you have hold of
var _arm_ik: ArmReach = null   ## run 108: hands on the stump
var _rumble_t := 0.0
var _sweat_t := 0.0
var held_pet: Critter = null   ## a chicken riding on your head
var floating := false          ## chicken-parachuting right now
var barrow: Barrow = null      ## the wheelbarrow in your hands
var bike: Bicycle = null       ## Gran's Bone-Shaker, while you are on it
var _barrow_bumper: CollisionShape3D
var _push_from := Vector3.ZERO
var hauling: FelledTrunk = null   ## a whole trunk you are dragging
var _haul_from := Vector3.ZERO


## Which way the farmer faces (the dragged trunk trails behind this).
var face_yaw: float:
	get:
		return _model.rotation.y if _model != null else rotation.y
const HELD_HEIGHT := 1.6
var _lunge := 0.0
var tow_pace := 1.0           ## run 117: a boulder chained to the goat holds her pace down (set by the Boulder)
var _ram_cd := 0.0
var _ram_done := {}
var _mount_lean := 0.0
var _mount_squash := 0.0     ## landing dip on the mount's springs
var _flutter_t := 0.0
var hurdle_combo := 0        ## show jumps cleared in a row
var last_takeoff := 0        ## grade of the last leap at a fence (2 = perfect)
var _whistle_cd := 0.0
var _hoof_t: float = 0.0
var _shape: CollisionShape3D


func _ready() -> void:
	_barrow_bumper = Barrow.bumper()
	add_child(_barrow_bumper)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	shape.shape = cap
	shape.position.y = 0.85
	add_child(shape)
	_shape = shape
	collision_mask |= Buildings.CEILING_LAYER
	floor_max_angle = deg_to_rad(52.0)   # built stairs are steep
	floor_constant_speed = true          # and should not feel like wading
	_build_model()

	_pivot = Node3D.new()
	_pivot.top_level = true
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.spring_length = _zoom
	_arm.margin = 0.3
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 65
	_arm.add_child(camera)
	camera.current = true
	_dust = FX.emitter(self, Color(0.78, 0.7, 0.55), 16, 0.6, 0.14, Vector3(0.15, 0.02, 0.15), Vector3(0, 0.6, 0), false, "sphere")
	_dust.position = Vector3(0, 0.05, 0)
	_dust.emitting = false
	add_to_group("player")
	Game.shake.connect(func(a: float): _trauma = min(1.0, _trauma + a))
	Game.tool_changed.connect(_on_tool_changed)
	Game.inventory_changed.connect(_refresh_hoe_model)
	_on_tool_changed(Game.current_tool)
	_refresh_hoe_model()


const MODEL_SCALE := 0.72
const LOOPS := ["Idle", "Walking_A", "Running_A", "Jump_Idle"]

var _anim: AnimationPlayer
var _hand: Node3D
var _action_time: float = 0.0
var _hand_items: Dictionary = {}
var _dust: CPUParticles3D
var _trauma: float = 0.0
var _coyote: float = 0.0
var _jump_buf: float = 0.0
var stamina: float = FX.STAMINA_MAX
var _drench_t := 0.0   ## shelter ray + drip timers
var _drench_sheltered := false
var _drip_t := 0.0
var _umbrella: Node3D
var _aura_t := 0.0   ## well-fed sparkle timer
var winded: bool = false
var _was_floor: bool = true
var _last_vy: float = 0.0
var _squash: float = 1.0



func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var body := Models.put(_model, Models.CHAR + "Barbarian.glb", Vector3.ZERO, MODEL_SCALE)
	_anim = body.find_children("*", "AnimationPlayer", true, false)[0]
	Models.set_loops(_anim, LOOPS)
	_anim.play("Idle")
	# Put away the barbarian's weapons; he's a farmer now.
	for n in ["1H_Axe_Offhand", "Barbarian_Round_Shield", "2H_Axe", "Mug"]:
		var node := body.find_child(n, true, false)
		if node:
			node.visible = false
	_hand = body.find_child("handslot_r", true, false)
	_hand_items[GameState.Tool.AXE] = body.find_child("1H_Axe", true, false)
	_hand_items[GameState.Tool.HOE] = _make_hoe()
	_hoe_node = _hand_items[GameState.Tool.HOE]
	_scythe_node = _make_scythe()
	_scythe_node.visible = false
	_hand_items[GameState.Tool.PICKAXE] = _make_pickaxe()
	_hand_items[GameState.Tool.BUILD] = _make_hammer()
	_hand_items[GameState.Tool.SLINGSHOT] = _make_slingshot()
	_hand_items[GameState.Tool.SHOVEL] = _make_shovel()
	_hand_items[GameState.Tool.BOW] = _make_hand_bow()
	_hand_items[GameState.Tool.WATER] = Models.put(_hand, Models.MED + "bucket_water.gltf", Vector3(0, -0.05, 0), 3.2)
	_hand_items[GameState.Tool.SEEDS] = Models.put(_hand, Models.MED + "sack.gltf", Vector3(0, 0, 0), 3.0)


var _hoe_node: Node3D
var _scythe_node: Node3D


## Run 95: true while the farmer is walking about (not riding, driving, rafting or swinging).
func on_foot() -> bool:
	return mount == null and vehicle == null and bike == null and soapbox == null and raft == null and swing == null and stump == null


var _shoulder_bone := -2


## Run 95: where a robin sits. The farmer is chibi-shaped (his big head and beard hide his
## shoulders), so she perches on the crown of his head, the way robins sit on a spade handle.
func shoulder_point() -> Vector3:
	if _shoulder_bone == -2:
		_shoulder_bone = -1
		var sk0 := _skeleton()
		if sk0 != null:
			_shoulder_bone = sk0.find_bone("head")
	var yaw := Basis(Vector3.UP, face_yaw)
	var sk := _skeleton() if _shoulder_bone >= 0 else null
	if sk != null:
		var at := sk.global_transform * sk.get_bone_global_pose(_shoulder_bone).origin
		return at + Vector3(0, HEAD_PERCH, 0) + yaw * Vector3(0.0, 0, 0.04)
	return global_position + Vector3(0, 0.87 + HEAD_PERCH, 0)


const HEAD_PERCH := 0.78   ## neck bone to the crown of the farmer's head, metres


func _make_scythe() -> Node3D:
	var s := Node3D.new()
	_hand.add_child(s)
	var handle := Art.cylinder(0.035, 0.035, 1.5, Art.WOOD, 6)
	handle.position.y = 0.4
	s.add_child(handle)
	# A curved blade made of three tapering steel segments.
	for k in 3:
		var seg := Art.box(Vector3(0.05, 0.14 - 0.03 * k, 0.3), Color(0.82, 0.86, 0.92))
		seg.position = Vector3(0, 1.14 - 0.07 * k * k, 0.14 + 0.25 * k)
		seg.rotation.x = 0.28 * k
		s.add_child(seg)
	var grip := Art.box(Vector3(0.22, 0.05, 0.05), Art.WOOD.darkened(0.2))
	grip.position = Vector3(0.1, 0.35, 0)
	s.add_child(grip)
	return s


var _net: Node3D


## Whoosh the Bug Net through the air: the net pops into your hand for the swing.
func swing_net() -> void:
	if zipping() or sail_mill != null:
		return
	if soapbox != null:
		return
	if mount != null or vehicle != null:
		return
	if _net == null:
		_net = _make_net()
	_net.visible = true
	var held: Node3D = _hand_items.get(Game.current_tool)
	if held != null:
		held.visible = false
	play_action("1H_Melee_Attack_Slice_Horizontal", 0.55)
	Sfx.play_on(self, "swish", 1.5)
	_sweep_arc(1.7, 150.0)
	get_tree().create_timer(0.6).timeout.connect(func():
		_net.visible = false
		_on_tool_changed(Game.current_tool))


func _make_net() -> Node3D:
	var n := Node3D.new()
	_hand.add_child(n)
	var handle := Art.cylinder(0.03, 0.03, 1.4, Art.WOOD, 6)
	handle.position.y = 0.45
	n.add_child(handle)
	var hoop := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.34
	tm.rings = 16
	tm.ring_segments = 6
	hoop.mesh = tm
	hoop.material_override = Art.mat(Color(0.82, 0.62, 0.3))
	hoop.rotation.z = PI * 0.5
	hoop.position.y = 1.45
	n.add_child(hoop)
	var bag := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.29
	cone.height = 0.55
	cone.radial_segments = 10
	cone.cap_bottom = false
	bag.mesh = cone
	var bm := StandardMaterial3D.new()
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(1, 1, 1, 0.38)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bag.material_override = bm
	bag.rotation.z = PI * 0.5
	bag.position = Vector3(-0.27, 1.45, 0)
	n.add_child(bag)
	return n


## Owning the Scythe swaps it in for the hoe model (the hoe still tills farm plots).
func _refresh_hoe_model() -> void:
	var scythe := Game.count("scythe") > 0
	var want: Node3D = _scythe_node if scythe else _hoe_node
	if _hand_items.get(GameState.Tool.HOE) == want:
		return
	_hand_items[GameState.Tool.HOE] = want
	_hoe_node.visible = false
	_scythe_node.visible = false
	want.visible = Game.current_tool == GameState.Tool.HOE


func meadow() -> Meadow:
	return get_tree().get_first_node_in_group("meadow") as Meadow


## Hoe swing through wild grass: a short chop, or a full spinning sweep with the Scythe.
func swing_grass() -> int:
	if soapbox != null:
		return 0
	var md := meadow()
	if md == null or Game.current_tool != GameState.Tool.HOE or _action_time > 0.0 or mount != null:
		return 0
	var scythe := Game.count("scythe") > 0
	var sw := Meadow.swing_for(scythe)
	var ids := md.targets(global_position, _model.rotation.y, sw["radius"], sw["arc"])
	if ids.is_empty():
		return 0
	play_action("2H_Melee_Attack_Spin" if scythe else "1H_Melee_Attack_Slice_Horizontal", 0.5)
	Sfx.play_on(self, "swish", 0.85 if scythe else 1.2)
	var n := md.cut(ids, global_position)
	_sweep_arc(float(sw["radius"]), float(sw["arc"]))
	Game.shake.emit(0.08 + minf(n, 30) * 0.004)
	if n >= 8:
		FX.hit_stop(get_tree(), 0.35)
	return n


## A pale crescent that flashes along the cutting edge and fades.
func _sweep_arc(radius: float, arc_deg: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 28
	var half := deg_to_rad(arc_deg * 0.5)
	for i in steps:
		var a0 := -half + 2.0 * half * i / steps
		var a1 := -half + 2.0 * half * (i + 1) / steps
		var quad := []
		for a in [a0, a1]:
			var d := Vector3(sin(a), 0, cos(a))
			var fade := float(i) / steps   # brightest at the leading edge
			quad.append([d * radius * 0.62, Color(1, 1, 0.85, 0.0)])
			quad.append([d * radius, Color(1, 1, 0.85, 0.8 * fade * fade)])   # transparent tail, bright head
		for k in [0, 1, 2, 2, 1, 3]:
			st.set_color(quad[k][1])
			st.add_vertex(quad[k][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	mi.global_position = global_position + Vector3(0, 0.5, 0)
	mi.rotation.y = _model.rotation.y - 0.9
	mi.scale = Vector3.ONE * 0.7
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.06, 0.2)
	tw.tween_property(mi, "rotation:y", _model.rotation.y + 0.5, 0.2)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.24).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


func _make_pickaxe() -> Node3D:
	var pick := Node3D.new()
	_hand.add_child(pick)
	var handle := Art.cylinder(0.035, 0.035, 1.2, Art.WOOD, 6)
	handle.position.y = 0.3
	pick.add_child(handle)
	var head := Art.box(Vector3(0.07, 0.09, 0.7), Color(0.62, 0.64, 0.7))
	head.position = Vector3(0, 0.9, 0)
	pick.add_child(head)
	return pick


func _make_hammer() -> Node3D:
	var h := Node3D.new()
	_hand.add_child(h)
	var handle := Art.cylinder(0.035, 0.035, 0.9, Art.WOOD, 6)
	handle.position.y = 0.2
	h.add_child(handle)
	var head := Art.box(Vector3(0.12, 0.14, 0.34), Color(0.5, 0.52, 0.58))
	head.position = Vector3(0, 0.68, 0)
	h.add_child(head)
	return h


func _make_slingshot() -> Node3D:
	var s := Node3D.new()
	_hand.add_child(s)
	var grip := Art.box(Vector3(0.07, 0.4, 0.07), Art.WOOD)
	grip.position.y = 0.15
	s.add_child(grip)
	for sx in [-1.0, 1.0]:
		var arm := Art.box(Vector3(0.06, 0.3, 0.06), Art.WOOD)
		arm.position = Vector3(sx * 0.12, 0.42, 0)
		arm.rotation.z = -sx * 0.4
		s.add_child(arm)
	var band := Art.box(Vector3(0.26, 0.022, 0.022), Color(0.85, 0.25, 0.2))
	band.position = Vector3(0, 0.55, 0)
	s.add_child(band)
	return s


func _make_hand_bow() -> Node3D:
	var holder := Node3D.new()
	_hand.add_child(holder)
	var bow := BowModel.new()
	bow.set_draw(0.0, false)
	bow.rotation = Vector3(0.5, PI * 0.5, 0)
	bow.position = Vector3(0, 0.25, 0)
	holder.add_child(bow)
	return holder


# ---------------------------------------------------------------- Gran's Bonk Bow

const BOW_ZOOM := 3.8
const BOW_FOV := 52.0
const BOW_SHOULDER := 0.85
const BOW_WALK := 0.45        ## walking pace while the string is back

var _bow_held := -1.0         ## < 0 not drawing, else seconds on the string
var _bow_rig: BowModel
var _aim_arc: AimArc
var _aim_w := 0.0             ## 0..1 blend into the over-the-shoulder camera
var _bow_cd := 0.0
var _bow_creak := 0


func bow_drawing() -> bool:
	return _bow_held >= 0.0


func bow_power() -> float:
	return PlungerArrow.draw_power(maxf(_bow_held, 0.0), Game.count("longshot_string") > 0)


func bow_prompt() -> String:
	var n := Game.count("plunger_arrow")
	if bow_drawing():
		return "Release to loose  -  {crouch} lets the string down  (%d arrows)" % n
	if n <= 0:
		return "No arrows! Craft more at the workbench, or pluck up the ones you shot."
	return "Hold {use} to draw the bow  (%d arrows)" % n


func start_draw() -> bool:
	if soapbox != null:
		return false
	if bow_drawing() or _bow_cd > 0.0 or vehicle != null or mount != null:
		return false
	if Game.count("plunger_arrow") <= 0:
		Game.say("No arrows! Craft Plunger Arrows at the workbench (1 wood + 1 stone).")
		return false
	_bow_held = 0.0
	_bow_creak = 0
	Sfx.play_on(self, "creak", 1.5)
	return true


func cancel_draw() -> void:
	_bow_held = -1.0


## The aim, including the wobble of tired arms.
func _bow_aim() -> Array:
	var longshot := Game.count("longshot_string") > 0
	var sw := PlungerArrow.sway(maxf(_bow_held, 0.0), longshot)
	var yaw := _yaw + sw.x
	var v := PlungerArrow.launch_velocity(yaw, _pitch + sw.y, bow_power(), longshot)
	var flat := Vector3(v.x, 0, v.z).normalized()
	var right := Vector3(-flat.z, 0, flat.x)
	var start := global_position + Vector3(0, 1.3, 0) + flat * 0.7 + right * 0.2
	return [start, v, flat]


## Let go of the string. Returns the arrow, or null if it was only a twitch.
func loose_arrow() -> PlungerArrow:
	if not bow_drawing():
		return null
	var longshot := Game.count("longshot_string") > 0
	if not PlungerArrow.looses(_bow_held, longshot) or not Game.remove_item("plunger_arrow", 1):
		_bow_held = -1.0
		return null
	var aim := _bow_aim()
	var power := bow_power()
	_bow_held = -1.0
	_bow_cd = 0.35
	var arrow := PlungerArrow.new()
	arrow.game = Game
	arrow.shooter = self
	arrow.vel = aim[1]
	get_parent().add_child(arrow)
	arrow.global_position = aim[0]
	arrow._point()
	Game.shake.emit(0.05 + 0.12 * power)
	Sfx.play_on(self, "swish", 1.3 + 0.4 * power)
	Sfx.play_on(self, "boing", 2.1)
	play_action("Throw", 0.3)
	_squash = 0.93
	return arrow


func _bow_tick(delta: float) -> void:
	_bow_cd = maxf(0.0, _bow_cd - delta)
	if bow_drawing():
		if Game.current_tool != GameState.Tool.BOW or vehicle != null or mount != null or Game.talking or Game.in_closet or _blast_time > 0.0:
			cancel_draw()
		elif Input.is_action_pressed("crouch") and Input.is_action_just_pressed("crouch"):
			cancel_draw()
		elif not _bow_input_held():
			loose_arrow()
		else:
			_bow_held += delta
			var p := bow_power()
			var stage := int(p * 3.0)
			if stage > _bow_creak:
				_bow_creak = stage
				if stage >= 3:
					Sfx.play_on(self, "tick", 1.7)
					FX.burst(self, global_position + Vector3(0, 1.9, 0), Color(0.8, 1.0, 0.6), 6, 0.05, 1.4, -1.0, "sphere", 180.0)
				else:
					Sfx.play_on(self, "creak", 1.5 + 0.25 * stage)
	var drawing := bow_drawing()
	_aim_w = move_toward(_aim_w, 1.0 if drawing else 0.0, delta * 5.0)
	if drawing:
		if _bow_rig == null:
			_bow_rig = BowModel.new()
			_model.add_child(_bow_rig)
			_aim_arc = AimArc.new()
			add_child(_aim_arc)
		var aim := _bow_aim()
		var v: Vector3 = aim[1]
		_model.rotation.y = atan2(v.x, v.z)
		_bow_rig.visible = true
		# Model space is scaled and turned with the farmer: the bow sits out in front, tipped to the aim.
		_bow_rig.position = Vector3(-0.72, 1.16, 0.45)
		_bow_rig.scale = Vector3.ONE * 1.2
		_bow_rig.rotation = Vector3(-atan2(v.y, Vector2(v.x, v.z).length()), 0, -0.22)
		_bow_rig.set_draw(bow_power(), true)
		_aim_arc.show_arc(aim[0], v, bow_power(), [get_rid()], delta)
		var held: Node3D = _hand_items.get(GameState.Tool.BOW)
		if held != null:
			held.visible = false
	elif _bow_rig != null and _bow_rig.visible:
		_bow_rig.visible = false
		_aim_arc.hide_arc()
		_on_tool_changed(Game.current_tool)


## Scripted runs and tests can hold the string without a real button.
var bow_scripted := false


func _bow_input_held() -> bool:
	return bow_scripted or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("interact") \
		or Input.is_action_pressed("interact_click")


# ---------------------------------------------------------------- tossed by a boar

var _flip := 0.0


var muddy_time := 0.0        ## coated in wallow mud: animals can hardly smell you
var _mud_coat: Node3D


func coat_in_mud(line: String = "SQUELCH. You are one with the wallow. Animals can barely smell you for a while.") -> void:
	muddy_time = Wind.MUD_TIME
	if _mud_coat == null:
		_mud_coat = Node3D.new()
		_model.add_child(_mud_coat)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/shaders/mud.gdshader")
		for k in 16:
			var a := k * 2.39996
			var y := 0.25 + fposmod(k * 0.317, 1.0) * 1.15
			var blot := Art.sphere(0.07 + 0.035 * (k % 3), Color(0.3, 0.19, 0.1), 4, 8)
			var r := 0.32 if y < 1.1 else 0.39
			blot.position = Vector3(cos(a) * r, y, sin(a) * r)
			blot.basis = Basis(Vector3.UP, PI * 0.5 - a) * Basis.from_scale(Vector3(1.0, 0.8, 0.32))
			_mud_coat.add_child(blot)
	_mud_coat.visible = true
	if is_inside_tree():
		FX.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.34, 0.21, 0.11), 26, 0.12, 3.6, -8.0, "sphere", 150.0)
		Sfx.play_on(self, "splash", 0.7)
	Game.shake.emit(0.12)
	Game.say(line)


## Rain soaks you, roofs and fires dry you; an Umbrella pops open overhead in the rain.
func _drench_tick(delta: float) -> void:
	var raining := Weather.is_wet(Game.weather())
	_drench_t -= delta
	if _drench_t <= 0.0:
		_drench_t = 0.5
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.6, 0), global_position + Vector3(0, 8.0, 0))
		q.collide_with_areas = false
		q.exclude = [get_rid()]
		_drench_sheltered = not get_world_3d().direct_space_state.intersect_ray(q).is_empty() or Police.is_hidden(global_position)
	var has_brolly := Game.count("umbrella") > 0
	var before := Game.drench
	var fire := Drench.near_fire(global_position, get_tree().get_nodes_in_group("warm_fires"))
	Game.drench = Drench.step(before, raining, _drench_sheltered, fire, has_brolly, delta)
	_umbrella_show(has_brolly and raining and not _drench_sheltered and mount == null)
	if Drench.shake_trigger(before, Game.drench):
		FX.burst(self, global_position + Vector3(0, 1.0, 0), Color(0.6, 0.8, 1.0), 16, 0.06, 3.5, -9.0, "sphere", 180.0)
		_squash = 0.8
		Sfx.play_on(self, "splash")
		Game.say("Shake shake shake. Bone dry-ish. Sort of.")
	var gap := Drench.drip_gap(Game.drench)
	if gap > 0.0 and not _drench_sheltered or (gap > 0.0 and fire):
		_drip_t -= delta
		if _drip_t <= 0.0:
			_drip_t = gap
			FX.burst(self, global_position + Vector3(randf_range(-0.3, 0.3), 0.3 + randf() * 1.1, randf_range(-0.3, 0.3)), Color(0.55, 0.75, 1.0), 1, 0.05, 0.3, -9.0, "sphere", 20.0)
			if fire:
				FX.burst(self, global_position + Vector3(0, 1.0, 0), Color(0.9, 0.95, 1.0), 1, 0.12, 0.6, 1.5, "sphere", 30.0)


func _umbrella_show(on: bool) -> void:
	if on and _umbrella == null:
		_umbrella = Node3D.new()
		var top := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.75
		cone.height = 0.3
		top.mesh = cone
		top.material_override = Toon.color(Color(0.95, 0.35, 0.3))
		top.position = Vector3(0, 2.3, 0)
		_umbrella.add_child(top)
		var pole := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.02
		cyl.bottom_radius = 0.02
		cyl.height = 1.1
		pole.mesh = cyl
		pole.material_override = Toon.color(Color(0.45, 0.3, 0.2))
		pole.position = Vector3(0, 1.75, 0)
		_umbrella.add_child(pole)
		add_child(_umbrella)
	if _umbrella != null:
		_umbrella.visible = on


func _mud_tick(delta: float) -> void:
	if muddy_time > 0.0:
		muddy_time = maxf(0.0, muddy_time - delta)
		if muddy_time <= 0.0:
			_mud_coat.visible = false
			Game.say("The last of the mud flakes off. You smell like you again.")
	var boar := get_parent().get_node_or_null("Boar") as Boar
	if boar != null and boar.state in ["gone", "root"] and Wind.can_roll_in_mud(global_position, boar.lair, crouching, muddy_time):
		coat_in_mud()


## Sir Snortsalot got you: up and over you go. Something falls out of your pockets.
func boar_toss(v: Vector3) -> void:
	if bike != null:
		leave_bike(false)   # knocked clean off
	end_belly_slide(false)
	_belly_w = 0.0
	if _model != null:
		_model.position = Vector3.ZERO
	if soapbox != null:
		return
	cancel_draw()
	blast_knock(v, false)
	_blast_time = 0.7
	_flip = TAU
	Game.shake.emit(0.6)
	FX.hit_stop(get_tree(), 0.7)
	Sfx.play_on(self, "boing", 0.6)
	FX.burst(self, global_position + Vector3(0, 0.8, 0), Color(1.0, 0.9, 0.3), 10, 0.1, 4.0, -5.0, "box", 160.0)
	var loose: Array = []
	for id in ["truffle", "turnip", "carrot", "tomato", "wood", "stone", "hay", "egg", "rabbit_meat", "plank"]:
		if Game.count(id) > 0:
			loose.append(id)
	if loose.is_empty():
		Game.say("WHEEEE! Sir Snortsalot is very pleased with himself.")
		return
	var lost: String = loose[randi() % loose.size()]
	Game.remove_item(lost, 1)
	var item := WoodLog.new()
	item.game = Game
	item.item_id = lost
	item.chunk_color = Color(0, 0, 0, 0) if lost == "wood" else WoodLog.drop_color(lost)
	get_parent().add_child(item)
	# It must not collide with you on the way out, or it pins you to the grass.
	item.add_collision_exception_with(self)
	item.global_position = global_position + Vector3(0, 1.6, 0)
	item.pop()
	Game.say("WHEEEE! %s flies out of your pocket." % Game.item_name(lost))


var _shovel_blade_mat: StandardMaterial3D


func _make_shovel() -> Node3D:
	var shovel := Node3D.new()
	_hand.add_child(shovel)
	var handle := Art.cylinder(0.035, 0.035, 1.1, Art.WOOD, 6)
	handle.position.y = 0.3
	shovel.add_child(handle)
	var grip := Art.box(Vector3(0.24, 0.06, 0.06), Art.WOOD.darkened(0.2))
	grip.position.y = -0.25
	shovel.add_child(grip)
	_shovel_blade_mat = StandardMaterial3D.new()
	_shovel_blade_mat.albedo_color = Color(0.62, 0.65, 0.72)
	_shovel_blade_mat.metallic = 0.5
	_shovel_blade_mat.roughness = 0.4
	var blade := Art.box(Vector3(0.3, 0.34, 0.05), Color.WHITE)
	blade.position.y = 0.98
	blade.material_override = _shovel_blade_mat
	shovel.add_child(blade)
	var tip := Art.prism(Vector3(0.3, 0.16, 0.05), Color.WHITE)
	tip.position.y = 1.23
	tip.material_override = _shovel_blade_mat
	shovel.add_child(tip)
	return shovel


## True when the farmer is standing about with empty-enough hands (not riding, driving or hauling).
func is_on_foot_and_free() -> bool:
	if stump != null or zipping() or sail_mill != null or swing != null or wheel != null or raft != null or deep != null or bike != null:
		return false
	return soapbox == null and vehicle == null and mount == null and barrow == null and hauling == null and held_pet == null and not _rod_out


func _make_hoe() -> Node3D:
	var hoe := Node3D.new()
	_hand.add_child(hoe)
	var handle := Art.cylinder(0.035, 0.035, 1.3, Art.WOOD, 6)
	handle.position.y = 0.35
	hoe.add_child(handle)
	var blade := Art.box(Vector3(0.08, 0.1, 0.32), Color(0.65, 0.66, 0.7))
	blade.position = Vector3(0, 0.95, 0.14)
	hoe.add_child(blade)
	return hoe


func _on_tool_changed(index: int) -> void:
	if _shovel_blade_mat != null:
		_shovel_blade_mat.albedo_color = Color(1.0, 0.78, 0.22) if Game.count("golden_shovel") > 0 else Color(0.62, 0.65, 0.72)
	for k in _hand_items.keys():
		if _hand_items[k]:
			_hand_items[k].visible = (k == index) and not _rod_out and mount == null and held_pet == null and barrow == null and hauling == null


const ROD_SEGMENTS := 4
const ROD_SEG := 0.42
var _rod: Node3D
var _rod_joints: Array[Node3D] = []
var _rod_end: Node3D
var _rod_out := false
var _rod_pitch := 0.0     ## added to the resting angle: negative = cocked back
var _rod_tween: Tween


## A jointed rod held out in front, so it can visibly wind up, whip and bend.
func _make_rod() -> void:
	_rod = Node3D.new()
	_rod.position = Vector3(-0.28, 0.85, 0.28)
	_model.add_child(_rod)
	var parent: Node3D = _rod
	for i in ROD_SEGMENTS:
		var joint := Node3D.new()
		joint.position.y = 0.0 if i == 0 else ROD_SEG
		parent.add_child(joint)
		var r := 0.032 - 0.006 * i
		var seg := Art.cylinder(r - 0.005, r, ROD_SEG, Art.WOOD.lightened(0.07 * i), 6)
		seg.position.y = ROD_SEG * 0.5
		joint.add_child(seg)
		_rod_joints.append(joint)
		parent = joint
	_rod_end = Node3D.new()
	_rod_end.position.y = ROD_SEG
	parent.add_child(_rod_end)
	var reel := Art.cylinder(0.08, 0.08, 0.07, Color(0.82, 0.62, 0.25), 10)
	reel.position = Vector3(0, 0.18, -0.07)
	reel.rotation.z = PI / 2.0
	_rod_joints[0].add_child(reel)
	rod_bend(0.0)


func set_rod(out: bool) -> void:
	if out and _rod == null:
		_make_rod()
	_rod_out = out
	if _rod != null:
		_rod.visible = out
	if not out:
		_rod_pitch = 0.0
	_on_tool_changed(Game.current_tool)


## bend 0..1 curls the upper joints toward the water.
func rod_bend(bend: float) -> void:
	if not _rod_out and _rod != null:
		return
	if _rod == null:
		return
	for i in _rod_joints.size():
		var base := 0.75 + _rod_pitch if i == 0 else 0.0
		_rod_joints[i].rotation.x = base + bend * 0.17 * i


func rod_windup(power: float) -> void:
	set_rod(true)
	if _rod_tween != null:
		_rod_tween.kill()
	_rod_pitch = -1.7 * power
	rod_bend(0.0)


## The forward whip of a cast.
func rod_cast() -> void:
	set_rod(true)
	if _rod_tween != null:
		_rod_tween.kill()
	_rod_tween = create_tween()
	_rod_tween.tween_method(_set_rod_pitch, _rod_pitch, 0.55, 0.14)
	_rod_tween.tween_method(_set_rod_pitch, 0.55, 0.0, 0.3)
	play_action("Throw", 0.45)
	_squash = 0.88


func _set_rod_pitch(v: float) -> void:
	_rod_pitch = v
	rod_bend(0.0)


func rod_tip() -> Vector3:
	if _rod_end != null and _rod_out:
		return _rod_end.global_position
	return global_position + Vector3(0, 1.6, 0)


func face_point(at: Vector3) -> void:
	var to := at - global_position
	_model.rotation.y = atan2(to.x, to.z)


func play_action(anim_name: String, duration: float) -> void:
	if _anim.has_animation(anim_name):
		_anim.play(anim_name, 0.1)
		_anim.speed_scale = 1.6
		_action_time = duration


func _update_animation(delta: float) -> void:
	if _action_time > 0.0:
		_action_time -= delta
		return
	_anim.speed_scale = 1.0
	var flat := Vector2(velocity.x, velocity.z).length()
	var want := "Idle"
	if mount != null:
		want = "Idle"   # seated; the goat does the leg work
	elif belly or not is_on_floor():
		want = "Jump_Idle"
	elif flat > 6.0:
		want = "Running_A"
	elif flat > 0.3:
		want = "Walking_A"
	if _anim.current_animation != want:
		_anim.play(want, 0.15)


func _unhandled_input(event: InputEvent) -> void:
	if Game.building or Game.map_open:
		return   # the garage editor (or Gran's map) has the controls
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		_yaw -= event.relative.x * MOUSE_SENS
		_pitch = clamp(_pitch - event.relative.y * MOUSE_SENS, -1.2, 0.25)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = max(3.0, _zoom - 0.6)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = min(14.0, _zoom + 0.6)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if not captured:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_viewport().set_input_as_handled()
			elif deep != null:
				deep.swing()
			elif bike != null:
				bike.ring()
			elif stump != null or soapbox != null or zipping() or sail_mill != null or swing != null or wheel != null or raft != null or deep != null:
				pass   # no accidental bail-outs
			elif mount != null:
				headbutt()
			elif barrow != null:
				barrow.tip(Game, barrow.near_bin())
			else:
				_use()
	elif Game.talking:
		return   # the talk box has the floor
	elif event.is_action_pressed("interact"):
		if stump == null:   # while gripping, [E] is the heave itself (read in _ride_stump)
			_use()
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif bike != null and event.is_action_pressed("whistle"):
		bike.ring()
	elif stump != null or zipping() or sail_mill != null or swing != null or wheel != null or raft != null or deep != null or bike != null:
		return   # both hands are busy hanging on
	elif event.is_action_pressed("drop_item"):
		if mount != null and _cart() != null and _cart().saddle_action(Game, mount):
			pass
		elif barrow != null:
			barrow.tip(Game, barrow.near_bin())
		else:
			drop_item()
	elif event.is_action_pressed("throw_bomb"):
		throw_bomb()
	elif event.is_action_pressed("throw_decoy"):
		throw_decoy()
	elif event.is_action_pressed("eat_food"):
		eat_food()
	elif event.is_action_pressed("whistle"):
		whistle()
	elif event is InputEventJoypadButton and event.is_action_pressed("interact_click") and mount != null:
		headbutt()
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in 7:
		if event.is_action_pressed("tool_%d" % (i + 1)):
			Game.press_tool(i)


## G: toss the heaviest droppable item from your pockets onto the ground as a physics pickup.
## It cannot be re-collected for a couple of seconds, so you can actually leave it (e.g. to dodge the carry limit).
## A falling tree landed on you: shoved sideways, squashed flat, winded for a moment.
func timber_bonk(side: Vector3) -> void:
	if bike != null:
		leave_bike(false)   # knocked clean off
	if soapbox != null:
		return
	if barrow != null:
		barrow.spill(3, 1.0)
		release_barrow()
	release_trunk()
	var sgn := 1.0 if randf() < 0.5 else -1.0
	velocity += side * 6.0 * sgn + Vector3(0, 3.0, 0)
	_squash = 0.55
	stamina = 0.0
	winded = true
	_trauma = minf(1.0, _trauma + 0.8)
	FX.burst(self, global_position + Vector3(0, 0.3, 0), Color(1.0, 0.9, 0.3), 8, 0.1, 3.5, -4.0, "box")  # cartoon stars


## One of the hive's tenants got you: hop, squash and a red puff. Nothing worse.
func bee_sting(from: Vector3) -> void:
	var away := global_position - from
	away.y = 0.0
	velocity += away.normalized() * 3.0 + Vector3(0, 4.0, 0)
	_squash = 0.7
	_trauma = minf(1.0, _trauma + 0.4)
	Sfx.play_on(self, "squeak", 1.2)
	FX.burst(self, global_position + Vector3(0, 1.5, 0), Color(1.0, 0.3, 0.25), 8, 0.08, 3.0, -4.0)


func _cart() -> GoatCart:
	return get_tree().get_first_node_in_group("goat_cart") as GoatCart


## Take the wheelbarrow by the handles. False if your hands (or legs) are busy.
func grab_barrow(b: Barrow) -> bool:
	if soapbox != null:
		return false
	if hauling != null or barrow != null or b == null or not b.visible or vehicle != null or mount != null or held_pet != null or Game.in_closet:
		return false
	barrow = b
	b.start_push(self)
	# Step round behind the handles, facing the wheel.
	var stand := b.global_position - b.forward() * Barrow.OFFSET
	global_position = Vector3(stand.x, maxf(global_position.y, b.global_position.y), stand.z)
	_model.rotation.y = b.heading
	_push_from = global_position
	velocity = Vector3.ZERO
	_sling_charge = -1.0
	_place_bumper()
	_barrow_bumper.disabled = false
	set_rod(false)
	_on_tool_changed(Game.current_tool)
	Sfx.play_on(self, "step_wood", 0.7)
	return true


## Take one end of a felled trunk and drag it (FelledTrunk.interact).
func grab_trunk(t: FelledTrunk) -> bool:
	if soapbox != null:
		return false
	if hauling != null or barrow != null or mount != null or vehicle != null or held_pet != null or gravity_scale < 1.0:
		return false
	# Turn your back on the end you take, so it trails behind from the start.
	var held := t.end_point(FelledTrunk.nearer_end(t.body.global_position, t.axis(), global_position))
	var far := t.body.global_position * 2.0 - held
	var away := held - far
	if _model != null and Vector2(away.x, away.z).length() > 0.1:
		_model.rotation.y = atan2(away.x, away.z)
	if not t.start_haul(self):
		return false
	hauling = t
	_haul_from = global_position
	_on_tool_changed(Game.current_tool)   # both hands are on the trunk
	grunt()
	Game.say("Hup! Drag it to Gran's Sawmill. Swing wide round the trees. [E] lets go.")
	return true


func release_trunk() -> void:
	if hauling == null:
		return
	var t := hauling
	hauling = null
	_on_tool_changed(Game.current_tool)
	if is_instance_valid(t):
		t.stop_haul()


func release_barrow() -> void:
	if barrow == null:
		return
	var b := barrow
	barrow = null
	_barrow_bumper.set_deferred("disabled", true)
	if is_instance_valid(b):
		b.stop_push()
	_on_tool_changed(Game.current_tool)
	Sfx.play_on(self, "thud", 1.1)


func _place_bumper() -> void:
	var f := barrow.forward()
	_barrow_bumper.position = f * (Barrow.OFFSET + 0.2) + Vector3(0, 0.62, 0)
	_barrow_bumper.rotation.y = barrow.heading


func drop_item() -> bool:
	if soapbox != null:
		return false
	if vehicle != null:
		return false
	var id := Game.drop_candidate()
	if id == "":
		Game.say("Nothing droppable. Your pockets are suspiciously light.")
		return false
	if not Game.remove_item(id, 1):
		return false
	var cart := _cart()
	if cart != null and not cart.hitched() and cart.accepts(id) and cart.global_position.distance_to(global_position) < GoatCart.TOSS_RANGE:
		cart.load_item(id)
		Sfx.play_on(cart, "thud", 1.45)
		Game.say("Tossed %s into the cart (%d/%d kg)." % [GameState.ITEMS.get(id, {}).get("name", id), int(round(cart.load_kg())), int(CartPhysics.capacity(cart.has_rails()))])
		return true
	var br := get_tree().get_first_node_in_group("barrow") as Barrow
	if br != null and br.accepts(id) and br.global_position.distance_to(global_position) < Barrow.TOSS_RANGE:
		br.load_item(id)
		Sfx.play_on(br, "thud", 1.45)
		Game.say("Tossed %s into the barrow (%d/%d kg)." % [GameState.ITEMS.get(id, {}).get("name", id), int(round(br.load_kg())), int(BarrowPhysics.capacity(br.has_boards()))])
		return true
	var p := WoodLog.new()
	p.item_id = id
	if id != "wood" and id != "plank":
		p.chunk_color = WoodLog.drop_color(id)
	p.game = Game
	p.age = -1.6   # long arm delay (ARM_TIME 0.7 + 1.6) so it does not magnet straight back
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 1.1, 0)
	var dir := WoodLog.toss_dir(_model.rotation.y if _model != null else 0.0)
	p.pop(dir)
	Sfx.play_on(p, "thud", 1.45)
	Game.say("Dropped %s" % GameState.ITEMS.get(id, {}).get("name", id))
	return true


var _bomb_cd := 0.0


## B: lob a Boom Turnip along the camera heading. Returns the thrown bomb (null if none).
func throw_bomb() -> BoomTurnip:
	if soapbox != null:
		return null
	if vehicle != null or Game.in_closet:
		return null
	if not BoomTurnip.can_throw(Game.count("boom_turnip"), _bomb_cd):
		if Game.count("boom_turnip") <= 0:
			Game.say("No Boom Turnips. Workbench: 1 turnip + 2 stone + 1 copper ore.")
		return null
	Game.remove_item("boom_turnip", 1)
	_bomb_cd = BoomTurnip.COOLDOWN
	var v := BoomTurnip.throw_velocity(_yaw, _pitch)
	_model.rotation.y = atan2(v.x, v.z)
	play_action("Throw", 0.4)
	var b := BoomTurnip.new()
	b.game = Game
	get_parent().add_child(b)
	b.global_position = global_position + Vector3(0, 1.5, 0) + Vector3(v.x, 0, v.z).normalized() * 0.6
	b.linear_velocity = v + Vector3(velocity.x, 0, velocity.z) * 0.5
	b.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
	b.add_collision_exception_with(self)
	Sfx.play_on(self, "sizzle", 1.2)
	return b


## V: toss the Squeaky Chicken along the camera heading. One in flight per chicken owned.
## Eat the best meal in the pack for its buff. Returns the item id eaten ("" if nothing).
func eat_food() -> String:
	if vehicle != null or soapbox != null or Game.talking or Game.building or _action_time > 0.0:
		return ""
	var id := FoodBuffs.pick_food(Game.inventory, Game.buffs)
	if id == "":
		if Game.count("charcoal_loaf") > 0:
			id = "charcoal_loaf"   # desperate
		else:
			Game.say("Nothing to eat. Bake bread, roast veg or make a pie, then press [Y].")
			return ""
	Game.remove_item(id, 1)
	var f: Dictionary = FoodBuffs.FOODS[id]
	Game.buffs = FoodBuffs.add_buff(Game.buffs, f["kind"], f["secs"])
	if str(f.get("kind2", "")) != "":
		Game.buffs = FoodBuffs.add_buff(Game.buffs, str(f["kind2"]), f["secs"])
	Game.say("%s: %s" % [f["name"], f["line"]])
	_squash = 1.18   # big gulp
	Sfx.play_on(self, "squeak" if f["kind"] == "" else "chime", 1.0 + randf() * 0.2)
	var col := Color(0.9, 0.7, 0.35) if f["kind"] != "" else Color(0.2, 0.18, 0.18)
	var head := global_position + Vector3(0, 1.5, 0)
	FX.burst(self, head, col, 10, 0.07, 2.2, -6.0, "box", 50.0)
	if f["kind"] != "":
		FX.burst(self, global_position + Vector3(0, 0.3, 0), Color(1.0, 0.95, 0.6), 18, 0.09, 3.0, 1.5, "sphere", 180.0, true)
	return id


## Crouch + [E]: stand a wish lantern on the ground in front of you (not under a roof).
func set_wish_lantern() -> WishLantern:
	if not is_on_floor() or vehicle != null or mount != null or Game.in_closet or gravity_scale < 1.0:
		return null
	var fwd := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var at := global_position + fwd * 0.9
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at + Vector3(0, 30, 0))
	q.exclude = [get_rid()]
	if MineCave.inside(at) or MineRun.inside(at) or not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		Game.say("Not under a roof. It needs open sky.")
		return null
	var l := WishLantern.new()
	l.game = Game
	l.player = self
	l.starfall = get_parent().get_node_or_null("StarFall") as StarFall
	l.add_to_group("wish_lantern")
	get_parent().add_child(l)
	l.global_position = at
	Sfx.play_on(self, "swish", 1.5)
	Game.say("Hold [E] to warm it. Let go when it tugs.")
	return l


func throw_decoy() -> Decoy:
	if soapbox != null:
		return null
	if vehicle != null or Game.in_closet or _action_time > 0.0:
		return null
	if Game.count(Decoy.ITEM) <= 0:
		Game.say("No Squeaky Chicken. Workbench: 3 hay + 1 plank.")
		return null
	Game.remove_item(Decoy.ITEM, 1)
	var v := Decoy.throw_velocity(_yaw, _pitch)
	_model.rotation.y = atan2(v.x, v.z)
	play_action("Throw", 0.4)
	_squash = 0.9
	var d := Decoy.new()
	d.game = Game
	get_parent().add_child(d)
	d.global_position = global_position + Vector3(0, 1.35, 0) + Vector3(v.x, 0, v.z).normalized() * 0.6
	d.linear_velocity = v + Vector3(velocity.x, 0, velocity.z) * 0.3
	d.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-4, 4), randf_range(-7, 7))
	d.add_collision_exception_with(self)
	Sfx.play_on(self, "swish", 1.3)
	return d


var _blast_time := 0.0


## Caught in your own blast: launched, eyebrows singed. No damage.
func blast_knock(v: Vector3, singe: bool = true) -> void:
	if bike != null:
		leave_bike(false)   # knocked clean off
	end_belly_slide(false)
	_belly_w = 0.0
	if _model != null:
		_model.position = Vector3.ZERO
	if soapbox != null:
		return
	if barrow != null:
		barrow.spill(5, 1.0 if randf() < 0.5 else -1.0)
		release_barrow()
	release_trunk()
	if vehicle != null:
		return
	release_pet()
	if mount != null:
		dismount()
	velocity = v
	_blast_time = 0.45
	_coyote = 0.0
	if singe and v.length() > 7.0:
		Game.say("You have been rapidly relocated. Eyebrows: singed.")


var _helmet: Node3D
var _helmet_light: OmniLight3D


## The Miner's Helmet sits on the head bone; its lamp switches on in the dark.
func set_helmet(owned: bool, lamp_on: bool) -> void:
	if not owned:
		if _helmet != null:
			_helmet.visible = false
			_helmet_light.visible = false
		return
	if _helmet == null:
		var skel: Skeleton3D = null
		var found := _model.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			skel = found[0]
		var holder: Node3D = _model
		var lift := 1.75
		if skel != null and skel.find_bone("head") >= 0:
			var ba := BoneAttachment3D.new()
			ba.bone_name = "head"
			skel.add_child(ba)
			holder = ba
			lift = 0.92
		_helmet = Node3D.new()
		_helmet.position.y = lift
		holder.add_child(_helmet)
		var dome := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.56
		hm.height = 0.56
		hm.is_hemisphere = true
		hm.radial_segments = 12
		hm.rings = 5
		dome.mesh = hm
		dome.material_override = Art.mat(Color(1.0, 0.78, 0.12))
		_helmet.add_child(dome)
		var brim := Art.cylinder(0.66, 0.66, 0.07, Color(0.95, 0.68, 0.08), 14)
		_helmet.add_child(brim)
		var lamp := Art.box(Vector3(0.22, 0.2, 0.14), Color(1.0, 0.97, 0.75))
		lamp.material_override = Art.mat(Color(1.0, 0.97, 0.75), true)
		lamp.position = Vector3(0, 0.22, 0.54)
		_helmet.add_child(lamp)
		_helmet_light = OmniLight3D.new()
		_helmet_light.light_color = Color(1.0, 0.93, 0.75)
		_helmet_light.light_energy = 2.0
		_helmet_light.omni_range = 9.0
		add_child(_helmet_light)
	_helmet.visible = true
	_helmet_light.visible = lamp_on
	var ahead := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	_helmet_light.position = Vector3(0, 2.4, 0) + ahead * 1.6


## Show/hide the character model (hidden while in a wardrobe or driving).
func set_view(yaw: float, pitch: float, zoom: float) -> void:
	_yaw = yaw
	_pitch = pitch
	_zoom = zoom
	_pivot.global_position = global_position + Vector3(0, 1.4, 0)


## Moon mode: floaty gravity and a goldfish-bowl helmet.
func set_space(on: bool) -> void:
	gravity_scale = Moon.GRAVITY_SCALE if on else 1.0
	velocity = Vector3.ZERO
	if on and _bubble == null:
		_bubble = Node3D.new()
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.7, 0.9, 1.0, 0.16)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.05
		glass.rim_enabled = true
		glass.rim = 1.0
		var ball := Art.sphere(0.56, Color.WHITE, 12, 20)
		ball.material_override = glass
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bubble.add_child(ball)
		var glint := Art.sphere(0.06, Color.WHITE, 4, 8)
		glint.material_override = Art.mat(Color.WHITE, true)
		glint.scale = Vector3(1.0, 1.7, 0.4)
		glint.position = Vector3(-0.27, 0.22, 0.43)
		_bubble.add_child(glint)
		var collar := Art.cylinder(0.36, 0.4, 0.12, Color(0.85, 0.87, 0.92), 16)
		collar.position.y = -0.46
		_bubble.add_child(collar)
		_bubble.position.y = 1.5
		_model.add_child(_bubble)
	if _bubble != null:
		_bubble.visible = on


func set_model_shown(shown: bool) -> void:
	if _model != null:
		_model.visible = shown


## Hoist a friendly chicken overhead.
func pickup_pet(c: Critter) -> bool:
	if zipping() or sail_mill != null:
		return false
	if soapbox != null:
		return false
	if barrow != null or hauling != null or held_pet != null or mount != null or vehicle != null or Game.in_closet or c == null or not c.can_be_carried():
		return false
	held_pet = c
	c.set_held(true)
	_on_tool_changed(Game.current_tool)   # both hands are full of chicken
	_squash = 0.82
	play_action("PickUp", 0.4)
	FX.burst(self, global_position + Vector3(0, 1.7, 0), Color(1, 0.98, 0.92), 8, 0.07, 2.0, -2.0, "box", 120.0)
	Game.say("Chicken acquired. Hold Jump in the air to float. E throws.")
	return true


## Lob it. It flaps down on its own, entirely unharmed and mildly thrilled.
func throw_pet() -> Critter:
	if held_pet == null:
		return null
	var c := held_pet
	held_pet = null
	_on_tool_changed(Game.current_tool)
	floating = false
	var v := Critter.toss_velocity(_yaw, velocity)
	_model.rotation.y = atan2(v.x, v.z)
	play_action("Throw", 0.4)
	_squash = 0.9
	c.throw_from(global_position + Vector3(0, HELD_HEIGHT, 0) + Vector3(v.x, 0, v.z).normalized() * 0.55, v)
	Sfx.play_on(self, "swish", 1.25)
	Game.shake.emit(0.06)
	return c


## Set it down beside you (also used when a car, saddle or wardrobe needs your hands).
func release_pet() -> void:
	if held_pet == null:
		return
	var c := held_pet
	held_pet = null
	_on_tool_changed(Game.current_tool)
	floating = false
	var side := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var at := global_position + side * 0.8
	if at.x < 300.0:
		at.y = maxf(Critter.ground_y(at.x, at.z), global_position.y - 0.2)
	c.set_down(at)


## Leaving the ground on a mount: timing against the nearest show jump ahead matters.
func _mount_takeoff() -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var f := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var best: HurdleSpot = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("hurdle"):
		var h := node as HurdleSpot
		if h == null:
			continue
		var at := h.to_local(global_position)
		var go := h.global_transform.basis.inverse() * f
		if absf(at.x) > JumpRules.HALF_WIDTH + 0.6 or go.z * signf(at.z) > -0.6:
			continue
		if absf(at.z) < best_d and absf(at.z) < 14.0:
			best = h
			best_d = absf(at.z)
	FX.burst(get_parent(), global_position + Vector3(0, 0.1, 0) - f * 0.6, Color(0.78, 0.7, 0.55), 9, 0.14, 2.6, -2.0, "sphere", 70.0)
	Sfx.play_on(self, "swish", 0.75)
	_mount_squash = 0.55
	if best == null:
		return
	var grade := JumpRules.grade(best_d, speed, Critter.mount_jump(mount.kind), gravity * gravity_scale)
	last_takeoff = grade
	velocity.y *= JumpRules.boost(grade)
	if grade == 2:
		best.flash()
		_float_text("PERFECT LEAP!", Color(1.0, 0.85, 0.25))
		Sfx.play_on(self, "chime", 1.25)
		FX.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(1.0, 0.82, 0.25), 18, 0.08, 3.6, -5.0, "box", 160.0, true)
		Game.shake.emit(0.18)
	elif grade == 1:
		_float_text("Nice!", Color(0.95, 0.97, 1.0))


## Four (or two) feet hit the turf: the body dips on its springs and throws up a ring of dust.
func _mount_landing(fall: float) -> void:
	_mount_squash = clampf(fall / 11.0, 0.45, 1.0)
	for k in 10:
		var a := TAU * k / 10.0
		FX.burst(get_parent(), global_position + Vector3(cos(a) * 0.8, 0.08, sin(a) * 0.8), Color(0.82, 0.74, 0.58), 2, 0.17, 1.4, -0.6, "sphere", 60.0)
	Sfx.play_on(self, "thud", 1.1)
	Game.shake.emit(clampf(fall * 0.022, 0.1, 0.24))


## A show jump was cleared (or clattered) under us.
func cleared_hurdle(h: HurdleSpot, clean: bool) -> void:
	hurdle_combo = JumpRules.combo_after(hurdle_combo, clean)
	if clean:
		var word := "CLEAR!" if hurdle_combo < 2 else "CLEAR x%d!" % hurdle_combo
		_float_text(word, Color(0.55, 1.0, 0.55))
		Sfx.play_on(self, "happy", 1.0 + 0.12 * mini(hurdle_combo, 6))
		FX.burst(get_parent(), h.global_position + Vector3(0, float(JumpRules.HEIGHTS[h.level]) + 0.2, 0), Color.from_hsv(fmod(hurdle_combo * 0.17, 1.0), 0.6, 1.0), 14, 0.07, 3.0, -5.0, "box", 180.0, true)
	else:
		_float_text("CLONK!", Color(1.0, 0.5, 0.35))
		Game.shake.emit(0.22)
	if h.course != null and mount != null:
		h.course.jumped(Game, h.course_index, clean)


func _float_text(text: String, col: Color) -> void:
	if not is_inside_tree():
		return
	var l := Art.label(text, 110, col)
	l.no_depth_test = true
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(0, 3.0, 0)
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y + 0.8, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


## Goat headbutt: a short head-down lunge that wrecks what it meets.
func headbutt() -> bool:
	if zipping() or sail_mill != null:
		return false
	if soapbox != null:
		return false
	if mount == null or _ram_cd > 0.0:
		return false
	_lunge = GoatRam.LUNGE_TIME
	_ram_cd = GoatRam.COOLDOWN
	_ram_done.clear()
	var f := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	velocity.x = f.x * GoatRam.LUNGE_SPEED
	velocity.z = f.z * GoatRam.LUNGE_SPEED
	if is_on_floor():
		velocity.y = 2.2
	Sfx.play_on(self, "bleat", 1.3)
	Sfx.play_on(self, "swish", 0.7)
	return true


## R: blow the Goat Whistle and every friend comes running. Returns how many answered.
func whistle() -> int:
	if soapbox != null:
		return 0
	if gravity_scale < 1.0:
		Game.say("In space, no goat can hear you whistle.")
		return 0
	if vehicle != null or mount != null or Game.in_closet or _whistle_cd > 0.0:
		return 0
	var herd := get_tree().get_first_node_in_group("cow_herd") as CowHerd
	if herd != null and Game.count("cowbell") > 0:
		var cows := herd.ring(global_position)
		if Game.count("goat_whistle") <= 0:
			_whistle_cd = 3.0
			play_action("Cheer", 0.5)
			Game.say("CLONK CLONK! %d cow%s coming. Lead them into the paddock." % [cows, "" if cows == 1 else "s"] if cows > 0 else "CLONK CLONK! ...no loose cows in earshot.")
			return cows
	if Game.count("goat_whistle") <= 0:
		Game.say("No whistle yet. Workbench: 3 wood + 1 sunmint.")
		return 0
	_whistle_cd = 3.0
	play_action("Cheer", 0.5)
	Sfx.play_on(self, "whistle")
	get_tree().create_timer(0.22).timeout.connect(func(): Sfx.play_on(self, "whistle", 1.35))
	for i in 3:
		_music_note(i)
	var behind := Vector3(sin(_yaw), 0, cos(_yaw))   # toward the camera, so arrivals run into view
	var n := 0
	for group in ["flock_goat", "flock_ostrich", "flock"]:
		for node in get_tree().get_nodes_in_group(group):
			var c := node as Critter
			if c != null and c.call_to(global_position, behind):
				n += 1
	Game.say("Tweeeet! %d friend%s on the way." % [n, "" if n == 1 else "s"] if n > 0 else "Tweeeet! ...nobody. Befriend some animals first (feed them veg).")
	return n


func _music_note(i: int) -> void:
	var l := Art.label("\u266a" if i % 2 == 0 else "\u266b", 96, Color(1.0, 0.92, 0.35))
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(-0.5 + i * 0.5, 1.7 + i * 0.12, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position", l.position + Vector3((i - 1) * 0.5, 1.4, 0), 1.1).set_delay(i * 0.12)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(i * 0.12).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)


## While charging: hit what is ahead, with the crunch to match.
func _ram_tick(speed: float) -> void:
	var lunging := _lunge > 0.0
	if not GoatRam.is_ramming(speed, _lunge):
		_ram_done.clear()
		return
	var n := GoatRam.strike(get_tree(), Game, global_position, _model.rotation.y, speed, mount.hearts, lunging, _ram_done)
	if n <= 0:
		return
	var at := global_position + Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y)) * 1.2 + Vector3(0, 0.9, 0)
	FX.burst(get_parent(), at, Color(1.0, 0.9, 0.3), 10, 0.1, 4.5, -4.0, "box", 180.0)   # cartoon stars
	FX.burst(get_parent(), at, Color(1, 1, 1), 6, 0.2, 2.0, -0.5, "sphere", 180.0)
	Sfx.play_on(self, "crunch", randf_range(1.0, 1.25))
	Game.shake.emit(0.4 if lunging else 0.22)
	if lunging:
		FX.hit_stop(get_tree(), 0.7)
		_lunge = 0.0
		velocity.x *= -0.25   # bonk and rebound
		velocity.z *= -0.25


## Climb into the contraption: the farmer sits in the bathtub and drives the real thing.
func enter_soapbox(ride: Soapbox) -> bool:
	end_belly_slide(false)
	_belly_w = 0.0
	if _model != null:
		_model.position = Vector3.ZERO
	if not is_on_foot_and_free() or ride == null or Game.in_closet or gravity_scale < 1.0 \
			or SoapDesign.count_of(ride.design, "seat") == 0:
		return false
	cancel_draw()
	soapbox = ride
	ride.driven = true
	ride.halt_input()
	_shape.set_deferred("disabled", true)
	_model_home = _model.transform
	_hand.visible = false
	skidding = false
	in_cover = false
	velocity = Vector3.ZERO
	_lean = Vector2.ZERO
	_squash = 1.0
	_yaw = ride.yaw() + PI
	if _anim.has_animation("Sit_Chair_Idle"):
		Models.set_loops(_anim, ["Sit_Chair_Idle"])
		_anim.play("Sit_Chair_Idle", 0.2)
	_ride_sync_soapbox()
	var s := SoapDesign.stats(ride.design)
	var tips: PackedStringArray = ["Chocks away!"]
	if int(s["rockets"]) > 0:
		tips.append("Hold Shift for rockets.")
	if int(s["springs"]) > 0:
		tips.append("Space hops.")
	else:
		tips.append("Space brakes and drifts.")
	Game.say(" ".join(tips))
	Game.hint_event.emit("drive")
	Sfx.play_on(self, "happy", 0.9)
	return true


## Hop (or tumble) out. At speed you keep your momentum, which is its own kind of fun.
func exit_soapbox(move: bool = true) -> void:
	if soapbox == null:
		return
	var ride := soapbox
	soapbox = null
	var flung := Vector3.ZERO
	var side := Vector3(1.3, 0, 0)
	if is_instance_valid(ride):
		ride.driven = false
		ride.halt_input()
		flung = ride.linear_velocity
		var right := -ride.global_transform.basis.x
		side = Vector3(right.x, 0, right.z).normalized() * 1.7
		if move:
			global_position = ride.global_position + side + Vector3(0, 0.6, 0)
	_model.transform = _model_home
	if is_instance_valid(ride):
		_model.rotation.y = ride.yaw()
	_hand.visible = true
	_shape.set_deferred("disabled", false)
	velocity = Vector3.ZERO
	if move and flung.length() > 4.0:
		velocity = flung * 0.7 + Vector3(0, 4.5, 0)
		_blast_time = 0.55
		_flip = TAU
		Sfx.play_on(self, "boing", 0.8)


func _ride_sync_soapbox() -> void:
	var seat := soapbox.seat_transform()
	global_position = seat.origin
	_ride_from = global_position
	var s := _model_home.basis.get_scale()
	_model.global_transform = Transform3D(seat.basis * Basis.from_scale(s), seat.origin + seat.basis.y * -0.06)


## One physics step in the driving seat.
func _ride_soapbox(delta: float) -> void:
	if not is_instance_valid(soapbox):
		exit_soapbox(false)
		return
	if global_position.distance_to(_ride_from) > 2.5:   # teleported away (arrest, launch)
		exit_soapbox(false)
		return
	var ride := soapbox
	var quiet := Game.talking or Game.building or Game.map_open
	if not ride.autopilot:
		ride.in_throttle = 0.0 if quiet else Input.get_axis("move_back", "move_forward")
		ride.in_steer = 0.0 if quiet else Input.get_axis("move_left", "move_right")
	ride.in_handbrake = Input.is_action_pressed("jump") and not quiet
	ride.in_boost = Input.is_action_pressed("sprint") and not quiet
	if Input.is_action_just_pressed("jump") and not quiet:
		if ride.is_flipped():
			ride.flip_upright()
		else:
			ride.request_hop()
	_ride_sync_soapbox()
	velocity = Vector3.ZERO
	var fast := ride.linear_velocity.length()
	if Vector2(ride.linear_velocity.x, ride.linear_velocity.z).length() > 2.0 and ride.global_transform.basis.y.y > 0.5:
		_yaw = lerp_angle(_yaw, ride.yaw() + PI, 2.2 * delta)
	if ride.boosting:
		Game.shake.emit(0.06)
	_zoom = clampf(_zoom, 5.0, 14.0)
	camera.fov = lerp(camera.fov, 65.0 + fast * 0.8 + (12.0 if ride.boosting else 0.0), 4.0 * delta)
	_dust.emitting = false
	_update_camera(delta)
	target = null


func enter_car(car: Car) -> void:
	end_belly_slide(false)
	_belly_w = 0.0
	if _model != null:
		_model.position = Vector3.ZERO
	if soapbox != null:
		return
	if vehicle != null:
		return
	release_pet()
	release_trunk()
	vehicle = car
	if not car.bumped.is_connected(_on_car_bump):
		car.bumped.connect(_on_car_bump)
		car.bumped_prop.connect(func(): Game.shake.emit(0.14))
		car.smoke_started.connect(func(stage: int): Game.say("Your car is making soup noises." if stage == 1 else "Black smoke! The car would like a Repair Kit."))
	car.driven = true
	_shape.set_deferred("disabled", true)
	_model.visible = false
	skidding = false
	in_cover = false
	velocity = Vector3.ZERO
	_yaw = car.heading + PI
	Game.say("Vroom. Hold Space while steering to drift; let go for a turbo.")
	Game.hint_event.emit("drive")


## Climb onto a saddled, tamed goat (Critter.interact). Returns false if something blocks it.
func mount_critter(c: Critter) -> bool:
	end_belly_slide(false)
	_belly_w = 0.0
	if _model != null:
		_model.position = Vector3.ZERO
	if soapbox != null:
		return false
	if mount != null or vehicle != null or not Critter.can_mount(c.kind, c.tamed, Game.inventory):
		return false
	release_pet()
	release_trunk()
	_lunge = 0.0
	_ram_done.clear()
	mount = c
	_mount_squash = 0.0
	hurdle_combo = 0
	_on_tool_changed(Game.current_tool)
	c.set_ridden(true)
	global_position = c.global_position
	_model.position.y = Critter.seat_y(c.kind)
	_model.rotation.y = c.rotation.y
	_zoom = maxf(_zoom, 8.0)
	FX.burst(self, global_position + Vector3(0, 0.3, 0), Color(0.85, 0.8, 0.6), 12, 0.14, 2.2, -1.0, "sphere", 120.0)
	Sfx.play_on(self, "happy", 0.8)
	Game.shake.emit(0.15)
	if c.kind == Critter.Kind.OSTRICH:
		Game.say("HONK! Shift to sprint, Space to leap (hold it to flutter), click to PECK, E to hop off.")
	else:
		Game.say("Giddy-up! Shift to gallop, Space to jump, click to HEADBUTT, E to hop off.")
	return true


func dismount() -> void:
	if mount == null:
		return
	_lunge = 0.0
	tow_pace = 1.0
	var was := mount.kind
	mount.rig.position.y = 0.0
	mount.set_ridden(false)
	mount.home = mount.position
	mount = null
	_on_tool_changed(Game.current_tool)
	_model.position = Vector3.ZERO
	FX.burst(self, global_position + Vector3(0, 0.1, 0), Color(0.78, 0.7, 0.55), 8, 0.12, 1.8, -1.0, "sphere", 90.0)
	Game.say("You slide off. The goat looks smug." if was == Critter.Kind.GOAT else "You slide off. Duchess admires herself in your shiny eyes.")


func _on_car_bump() -> void:
	var hit := vehicle.last_impact if vehicle != null else 6.0
	Game.shake.emit(clampf(hit * 0.04, 0.12, 0.6))


func exit_car() -> void:
	if vehicle == null:
		return
	var car := vehicle
	vehicle = null
	car.driven = false
	car.halt()
	global_position = car.exit_position()
	_shape.set_deferred("disabled", false)
	_model.visible = true
	Game.car_pos = [car.global_position.x, car.global_position.y, car.global_position.z, car.heading]


func _use() -> void:
	end_belly_slide()
	if zipping():
		end_zip()
		return
	if sail_mill != null:
		sail_mill.drop_rider()
		return
	if swing != null:
		end_swing(false)
		return
	if wheel != null:
		leave_wheel()
		return
	if raft != null:
		leave_raft()
		return
	if deep != null:
		deep.swing()   # no getting out of a moving cart
		return
	if bike != null:
		leave_bike()
		return
	if gravity_scale < 1.0 and Game.current_tool == GameState.Tool.BUILD and target == null:
		Game.say("No building permit has ever reached the Moon.")
		return
	if soapbox != null:
		exit_soapbox()
		return
	if vehicle != null:
		exit_car()
		return
	if mount != null:
		dismount()
		return
	if barrow != null:
		release_barrow()
		return
	if hauling != null:
		release_trunk()
		return
	if held_pet != null:
		if crouching:
			release_pet()
		else:
			throw_pet()
		return
	var fs := get_tree().get_first_node_in_group("fishing_spot") as FishingSpot
	if fs != null and fs.is_busy():
		fs.interact(Game)   # the rod has your hands: never swallow the hook-set, never swing a tool
		return
	var lit := get_tree().get_first_node_in_group("wish_lantern") as WishLantern
	if lit != null and not lit.flying and lit.global_position.distance_to(global_position) < 2.5:
		return   # [E] is warming the lantern (read by the lantern itself)
	if crouching and target == null and Game.count(WishLantern.ITEM) > 0 and lit == null:
		set_wish_lantern()
		return
	if Game.current_tool == GameState.Tool.BUILD:
		var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
		if bw != null and _action_time <= 0.0:
			var a := bw.use(self)
			if a != "":
				play_action(a, 0.45)
		return
	if Game.current_tool == GameState.Tool.BOW and target == null:
		start_draw()
		return
	if Game.current_tool == GameState.Tool.SLINGSHOT:
		if _sling_charge < 0.0 and Pebble.can_fire(Game.count("slingshot"), Game.count("stone"), _sling_cd):
			_sling_charge = 0.0   # start drawing; release fires
		else:
			_fire_slingshot(0.0)
		return
	if target == null and _action_time <= 0.0 and _smash_tool():
		var cr := _crate_ahead()
		if cr != null:
			var tc := cr.global_position - global_position
			_model.rotation.y = atan2(tc.x, tc.z)
			play_action("1H_Melee_Attack_Chop", 0.55)
			cr.game = Game
			if cr.smash_hit():
				Game.shake.emit(0.3)
			else:
				Game.shake.emit(0.12)
			return
	# A goose in front of you comes before whatever crop she is standing over.
	if _action_time <= 0.0 and Game.current_tool != GameState.Tool.BUILD:
		var gs := _goose_ahead()
		if gs != null:
			var tg := gs.global_position - global_position
			_model.rotation.y = atan2(tg.x, tg.z)
			play_action("1H_Melee_Attack_Chop", 0.5)
			gs.bonk(Game)
			FX.hit_stop(get_tree(), 0.55)
			return
	if _action_time <= 0.0 and Game.current_tool != GameState.Tool.BUILD:
		var hog := _boar_ahead()
		if hog != null:
			var th := hog.global_position - global_position
			_model.rotation.y = atan2(th.x, th.z)
			play_action("1H_Melee_Attack_Chop", 0.55)
			if hog.take_hit(Game, "swing", th) > 0:
				FX.hit_stop(get_tree(), 0.55)
				Game.shake.emit(0.3)
			return
	if _action_time <= 0.0 and Game.current_tool != GameState.Tool.BUILD:
		var deer := _deer_ahead()
		if deer != null:
			var td := deer.global_position - global_position
			_model.rotation.y = atan2(td.x, td.z)
			play_action("1H_Melee_Attack_Chop", 0.55)
			deer.take_hit(Game, "swing", td)
			return
	if target == null and _action_time <= 0.0:
		var rb := _rabbit_ahead()
		if rb != null:
			var tr := rb.global_position - global_position
			_model.rotation.y = atan2(tr.x, tr.z)
			play_action("1H_Melee_Attack_Chop", 0.5)
			rb.bonk(Game)
			Game.shake.emit(0.2)
			FX.hit_stop(get_tree(), 0.5)
			return
	if target == null and Game.current_tool == GameState.Tool.AXE and _action_time <= 0.0:
		var lg := _log_ahead()
		if lg != null:
			var tl := lg.global_position - global_position
			_model.rotation.y = atan2(tl.x, tl.z)
			play_action("1H_Melee_Attack_Chop", 0.55)
			lg.chop_into_planks()
			Game.shake.emit(0.1)
			FX.hit_stop(get_tree(), 0.4)
		return
	if target == null and Game.current_tool == GameState.Tool.SHOVEL:
		var hunt := get_tree().get_first_node_in_group("treasure") as TreasureHunt
		var orchard := get_tree().get_first_node_in_group("orchard") as Orchard
		if hunt != null and _action_time <= 0.0:
			var rw := get_tree().get_first_node_in_group("robin_watch") as RobinWatch
			if rw != null:
				rw.dig_noticed()   # run 95: a friendly robin comes to watch the spade
			if orchard == null or not orchard.try_plant(self, Game, crouching):
				hunt.dig(self)
		return
	if target == null and swing_grass() > 0:
		return
	if target == null or _action_time > 0.0:
		return
	var anim := "Interact"
	if target is GiantCrop:
		anim = "PickUp"
	elif target is GiantBall.Spot and Game.current_tool == GameState.Tool.AXE:
		anim = "1H_Melee_Attack_Chop"
	elif ((target is ChoppableTree or target is FelledTrunk) and Game.current_tool == GameState.Tool.AXE) or (target is MineRock and Game.current_tool == GameState.Tool.PICKAXE):
		anim = "1H_Melee_Attack_Chop"
	elif target is FarmPlot:
		if (target as FarmPlot).is_ripe():
			anim = "PickUp"
		elif Game.current_tool == GameState.Tool.HOE:
			anim = "1H_Melee_Attack_Chop"
		elif Game.current_tool == GameState.Tool.WATER:
			anim = "Use_Item"
	elif target is Station and (target as Station).kind == Station.Kind.SELL_BIN:
		anim = "Cheer"
	# Face what we're using.
	var to := target.global_position - global_position
	_model.rotation.y = atan2(to.x, to.z)
	play_action(anim, 0.55)
	target.interact(Game)


var _sling_cd := 0.0
var _sling_charge := -1.0   ## <0 = not drawing; else seconds held


## Slingshot: costs 1 stone, lobs a Pebble along the camera heading; missed stones can be picked up again.
func _fire_slingshot(held: float = 0.0) -> void:
	if not Pebble.can_fire(Game.count("slingshot"), Game.count("stone"), _sling_cd):
		if Game.count("stone") <= 0:
			Game.say("Out of pebbles! Mine some stone.")
		return
	Game.remove_item("stone", 1)
	_sling_cd = Pebble.COOLDOWN
	var power := Pebble.charge_power(held)
	var v := Pebble.launch_velocity(_yaw, _pitch, power)
	_model.rotation.y = atan2(v.x, v.z)
	play_action("Throw", 0.35)
	var pb := Pebble.new()
	pb.game = Game
	pb.shooter = self
	pb.vel = v
	get_parent().add_child(pb)
	pb.global_position = global_position + Vector3(0, 1.3, 0) + Vector3(v.x, 0, v.z).normalized() * 0.5
	Game.shake.emit(0.03 + 0.07 * power)
	Sfx.play_on(self, "boing", 1.5 + 0.6 * power)
	var hs: Node3D = _hand_items.get(GameState.Tool.SLINGSHOT)
	if hs != null:
		var tw := create_tween()
		tw.tween_property(hs, "scale", Vector3(1, 1.35, 1), 0.06)
		tw.tween_property(hs, "scale", Vector3.ONE, 0.18)


func _smash_tool() -> bool:
	return Game.current_tool == GameState.Tool.AXE or Game.current_tool == GameState.Tool.PICKAXE


var _strain := 0.0      ## > 0 while leaning into something heavy
var _strain_puff := 0.0


var _haul_step := 0.0


## Heels dig in and he puffs while he drags.
func _haul_effects(delta: float, speed: float) -> void:
	_haul_step -= delta
	if speed > 0.5 and _haul_step <= 0.0:
		_haul_step = 0.28
		var back := -Vector3(sin(face_yaw), 0, cos(face_yaw))
		FX.burst(self, global_position + back * 0.1 + Vector3(0, 0.05, 0), Color(0.76, 0.66, 0.48), 3, 0.09, 1.3, -2.0, "sphere", 75.0)
		_squash = 0.95
		grunt()


## Lean into a boulder and it rolls. `intent` is the walk velocity before the rock stopped you.
func _push_boulders(intent: Vector2, sprinting: bool, delta: float) -> void:
	_strain = maxf(0.0, _strain - delta)
	_strain_puff -= delta
	if intent.length() < 0.5 or barrow != null:
		return
	for i in get_slide_collision_count():
		var rock := get_slide_collision(i).get_collider() as Boulder
		if rock == null:
			continue
		var me := Vector2(global_position.x, global_position.z)
		var dir := Boulder.push_dir(me, Vector2(rock.global_position.x, rock.global_position.z), intent)
		if dir == Vector2.ZERO:
			continue
		rock.shove(dir, Boulder.push_speed_for(sprinting, mount != null), delta)
		if _strain <= 0.0 and mount == null:
			grunt()
		_strain = 0.35
		if _strain_puff <= 0.0:
			_strain_puff = 0.2
			var feet := global_position - Vector3(dir.x, 0, dir.y) * 0.25 + Vector3(0, 0.06, 0)
			FX.burst(self, feet, Color(0.76, 0.66, 0.48), 4, 0.1, 1.5, -2.0, "sphere", 75.0)
		return


var _grunt_cd := 0.0


## A little effort noise with a squash.
func grunt() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _grunt_cd:
		return
	_grunt_cd = now + 1.3
	_squash = 0.9
	Sfx.play_on(self, "step_wood", randf_range(0.42, 0.52))


## Shove physics props you walk into (crates, barrels, loose logs).
func _push_bodies() -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd < 0.5:
		return
	for i in get_slide_collision_count():
		var rb := get_slide_collision(i).get_collider() as RigidBody3D
		if rb == null or rb is Boulder:
			continue
		var dir := Vector3(velocity.x, 0, velocity.z).normalized()
		rb.apply_central_impulse(dir * PropCrate.push_strength(rb.mass, spd) * rb.mass * 0.35)


## Nearest smashable crate/barrel in front of you.
func _crate_ahead() -> PropCrate:
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var probe := global_position + forward * 0.9
	var best: PropCrate = null
	var best_d := 1.5
	for n in get_tree().get_nodes_in_group("smashable"):
		var c := n as PropCrate
		if c == null:
			continue
		var d := Vector2(probe.x - c.global_position.x, probe.z - c.global_position.z).length()
		if d < best_d:
			best = c
			best_d = d
	return best


## Sir Snortsalot, if his bulk is within swinging reach in front of you.
func _boar_ahead() -> Boar:
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var probe := global_position + forward * 1.0
	for n in get_tree().get_nodes_in_group("boar"):
		var b := n as Boar
		if b.can_be_hit() and Vector2(probe.x - b.global_position.x, probe.z - b.global_position.z).length() < 1.4:
			return b
	return null


## A deer within swinging reach in front of you (you have to be very sneaky).
func _deer_ahead() -> Deer:
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var probe := global_position + forward * 0.9
	for n in get_tree().get_nodes_in_group("deer"):
		var d := n as Deer
		if d.can_be_hit() and Vector2(probe.x - d.global_position.x, probe.z - d.global_position.z).length() < 1.35:
			return d
	return null


## The goose, if she is on the ground within swatting reach in front of you.
func _goose_ahead() -> Goose:
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var probe := global_position + forward * 0.9
	for n in get_tree().get_nodes_in_group("goose"):
		var g := n as Goose
		if g.bonkable() and Vector2(probe.x - g.global_position.x, probe.z - g.global_position.z).length() < 1.5:
			return g
	return null


## Nearest huntable rabbit within bonking reach in front of you (any tool but the builder).
func _rabbit_ahead() -> Critter:
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var probe := global_position + forward * 0.9
	var best: Critter = null
	var best_d := 1.5
	for n in get_tree().get_nodes_in_group("huntable"):
		var c := n as Critter
		if c == null or not c.visible:
			continue
		var d := Vector2(probe.x - c.global_position.x, probe.z - c.global_position.z).length()
		if d < best_d:
			best = c
			best_d = d
	return best


## Nearest loose log in front of you (axe chops it into planks).
func _log_ahead() -> WoodLog:
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var probe := global_position + forward * 0.9
	var best: WoodLog = null
	var best_d := 1.6
	for n in get_tree().get_nodes_in_group("pickup"):
		var l := n as WoodLog
		if l == null or l.item_id != "wood" or l.chunk_color.a > 0.0 or l.age < WoodLog.ARM_TIME:
			continue
		var d := Vector2(probe.x - l.global_position.x, probe.z - l.global_position.z).length()
		if d < best_d:
			best = l
			best_d = d
	return best


var _wing: Node3D


## Pelt wings fan out from the back while gliding; a little wind puff when they open.
func _set_glider_wing(on: bool) -> void:
	if _wing == null:
		_wing = Node3D.new()
		for sx in [-1.0, 1.0]:
			var w := Art.box(Vector3(0.9, 0.04, 0.55), Color(0.78, 0.62, 0.45))
			w.position = Vector3(0.55 * sx, 1.15, -0.25)
			w.rotation.z = -0.25 * sx
			_wing.add_child(w)
		_wing.visible = false
		_model.add_child(_wing)
	if on and not _wing.visible:
		FX.burst(self, global_position + Vector3(0, 1.2, 0), Color(1, 1, 1, 0.6), 6, 0.1, 2.0, -0.5, "sphere", 120.0)
	_wing.visible = on
	_wing.scale = _wing.scale.lerp(Vector3.ONE if on else Vector3(0.3, 1, 0.3), 0.3)


func _drive(delta: float) -> void:
	var throttle := 0.0 if Game.map_open else Input.get_axis("move_back", "move_forward")
	var steer := 0.0 if Game.map_open else Input.get_axis("move_left", "move_right")
	vehicle.drive(delta, throttle, steer, Input.is_action_pressed("jump") and not Game.map_open, Input.is_action_pressed("sprint") and not Game.map_open)
	Game.car_damage = vehicle.damage
	if vehicle.boosting:
		Game.shake.emit(0.06)
	global_position = vehicle.global_position
	# Chase camera drifts behind the car unless the mouse is being used.
	_yaw = lerp_angle(_yaw, vehicle.heading + PI, 2.0 * delta)
	_zoom = max(_zoom, 8.0)
	camera.fov = lerp(camera.fov, 65.0 + absf(vehicle.speed) * 0.6 + (10.0 if vehicle.boosting or vehicle.turbo_time > 0.0 else 0.0), 4.0 * delta)
	_dust.emitting = false
	_update_camera(delta)
	target = null


## Smoke gets in your lungs: you double over for a moment and lose some puff.
func cough(level: float) -> void:
	_squash = 0.82
	stamina = maxf(0.0, stamina - 12.0 * level)
	velocity.x *= 0.4
	velocity.z *= 0.4


func _physics_process(delta: float) -> void:
	_strain_bleat_cd = maxf(0.0, _strain_bleat_cd - delta)
	_sling_cd = maxf(0.0, _sling_cd - delta)
	_bow_tick(delta)
	_bomb_cd = maxf(0.0, _bomb_cd - delta)
	_blast_time = maxf(0.0, _blast_time - delta)
	_ram_cd = maxf(0.0, _ram_cd - delta)
	_lunge = maxf(0.0, _lunge - delta)
	_whistle_cd = maxf(0.0, _whistle_cd - delta)
	if held_pet != null and (not is_instance_valid(held_pet) or Game.in_closet):
		release_pet()
	if _sling_charge >= 0.0:
		if Game.current_tool != GameState.Tool.SLINGSHOT or vehicle != null or mount != null:
			_sling_charge = -1.0
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("interact"):
			_sling_charge += delta
			var hs: Node3D = _hand_items.get(GameState.Tool.SLINGSHOT)
			if hs != null:   # band stretches back as you draw
				var p := Pebble.charge_power(_sling_charge)
				hs.scale = Vector3(1.0, 1.0, 1.0 + 0.5 * p)
		else:
			var hs2: Node3D = _hand_items.get(GameState.Tool.SLINGSHOT)
			if hs2 != null:
				hs2.scale = Vector3.ONE
			var held := _sling_charge
			_sling_charge = -1.0
			_fire_slingshot(held)
	var look := Input.get_vector("look_left", "look_right", "look_down", "look_up")
	if look.length() > 0.0:
		_yaw -= look.x * PAD_LOOK_SPEED * delta
		_pitch = clamp(_pitch + look.y * PAD_LOOK_SPEED * 0.6 * delta, -1.2, 0.25)
	if zipping():
		_ride_zip(delta)
		return
	if sail_mill != null:
		_ride_sail(delta)
		return
	if stump != null:
		_ride_stump(delta)
		return
	if swing != null:
		_ride_swing(delta)
		return
	if wheel != null:
		_ride_wheel(delta)
		return
	if raft != null:
		_ride_raft(delta)
		return
	if deep != null:
		_ride_cart(delta)
		return
	if vehicle != null:
		_drive(delta)
		return
	if soapbox != null:
		_ride_soapbox(delta)
		return
	if bike != null:
		_ride_bike(delta)
		return
	if barrow != null and (not is_instance_valid(barrow) or not barrow.visible or Game.in_closet or gravity_scale < 1.0 \
			or global_position.distance_to(_push_from) > 3.0):
		release_barrow()   # teleported (arrest, launch) or otherwise let go
	if hauling != null and (not is_instance_valid(hauling) or hauling.hauler != self or Game.in_closet or gravity_scale < 1.0 \
			or global_position.distance_to(_haul_from) > 3.0):
		release_trunk()
	var jr := FX.jump_step(is_on_floor(), Input.is_action_just_pressed("jump") and barrow == null and hauling == null and not Game.talking and not Game.building and not Game.map_open, _coyote, _jump_buf, delta)
	_coyote = jr["coyote"]
	_jump_buf = jr["buffer"]
	if not is_on_floor():
		velocity.y -= gravity * gravity_scale * delta * (JumpRules.mount_gravity(velocity.y) if mount != null else 1.0)
	if jr["jump"]:
		var boots := Game.count("spring_boots") > 0
		velocity.y = GameState.jump_speed(boots, mount != null, Critter.mount_jump(mount.kind) if mount != null else 0.0) * FoodBuffs.jump_mult(Game.buffs)
		if mount != null:
			_mount_takeoff()
		if boots and mount == null:
			Sfx.play_on(self, "boing", 0.9 + randf() * 0.3)
			FX.burst(self, global_position + Vector3(0, 0.1, 0), Color(0.72, 0.64, 0.5), 6, 0.1, 2.2, -2.0, "sphere", 90.0)

	var gliding := false
	if mount == null and gravity_scale >= 1.0 and Game.count("glider") > 0:   # no air on the Moon
		velocity.y = FX.glide_vy(velocity.y, true, Input.is_action_pressed("jump"), not is_on_floor())
		gliding = not is_on_floor() and Input.is_action_pressed("jump") and velocity.y <= FX.GLIDE_FALL + 0.01
	_set_glider_wing(gliding)
	# Chicken parachute: she flaps like mad, you drift down.
	floating = held_pet != null and Input.is_action_pressed("jump") and not is_on_floor() and velocity.y < 0.0
	if floating:
		velocity.y = maxf(velocity.y, -Critter.CARRY_FALL)

	if mount != null:   # ostrich: hold Jump on the way down and flap for your life
		mount.fluttering = mount.kind == Critter.Kind.OSTRICH and not is_on_floor() and velocity.y < 0.0 and Input.is_action_pressed("jump")
		if mount.fluttering:
			velocity.y = maxf(velocity.y, -Critter.FLUTTER_FALL)
			_flutter_t -= delta
			if _flutter_t <= 0.0:
				_flutter_t = 0.22
				Sfx.play_on(self, "flap", randf_range(0.75, 0.9))
				FX.burst(get_parent(), global_position + Vector3(0, 1.1, 0), Color(0.98, 0.97, 0.93), 2, 0.07, 1.0, -1.2, "box", 150.0)

	var input := Vector2.ZERO if Game.talking or Game.building or Game.map_open else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_yaw := Basis(Vector3.UP, _yaw)
	var dir := (basis_yaw * Vector3(input.x, 0, input.y))
	if Input.is_action_just_pressed("crouch"):
		start_belly_slide()
	if belly and (jr["jump"] or Game.talking or Game.building):
		end_belly_slide()
	crouching = Input.is_action_pressed("crouch") and is_on_floor() and mount == null and barrow == null and hauling == null and not belly
	_mud_tick(delta)
	_drench_tick(delta)
	var sr := FX.stamina_step(stamina, Input.is_action_pressed("sprint") and not crouching, dir.length() > 0.01, winded, delta)
	var st0 := stamina
	stamina = FX.rested_stamina(st0, sr["stamina"], Game.rested)
	if stamina < st0:
		stamina = st0 - (st0 - stamina) * FoodBuffs.stamina_drain_mult(Game.buffs) * Drench.stamina_mult(Game.drench)
	stamina = CosyRules.boosted_stamina(st0, stamina, Game.buffs, FX.STAMINA_MAX)
	if sr["winded"] and not winded:
		Game.say("Huff... puff... turnips are heavy.")
	winded = sr["winded"]
	var speed := CROUCH_SPEED if crouching else (RUN_SPEED if sr["sprinting"] else WALK_SPEED)
	if mount != null:
		speed = Critter.mount_speed(sr["sprinting"], FX.carry_speed_mult(Game.carry_weight(), Game.carry_free()), mount.kind)
		if _cart() != null:
			speed *= _cart().speed_mult_for(mount)
		speed *= tow_pace
	else:
		speed *= FX.carry_speed_mult(Game.carry_weight(), Game.carry_free())
	if hauling != null:
		speed *= FelledTrunk.haul_speed_mult(hauling.sections)
	if bow_drawing():
		speed *= BOW_WALK
	speed *= FoodBuffs.speed_mult(Game.buffs) * Drench.speed_mult(Game.drench)
	if not Game.buffs.is_empty():
		_aura_t -= delta
		if _aura_t <= 0.0:   # well-fed sparkles drift up off the shoulders
			_aura_t = 0.35
			var c := Color(1.0, 0.85, 0.4) if Game.buffs.has("stamina") else (Color(1.0, 0.45, 0.3) if Game.buffs.has("speed") else (Color(0.75, 0.55, 0.3) if Game.buffs.has("nose") else Color(0.6, 0.9, 1.0)))
			FX.burst(self, global_position + Vector3(randf_range(-0.3, 0.3), 0.6 + randf() * 0.8, randf_range(-0.3, 0.3)), c, 1, 0.06, 0.4, 2.0, "sphere", 30.0, true)
	_squash = lerpf(_squash, 1.0, 10.0 * delta)
	_model.scale.y = lerpf(_model.scale.y, (0.7 if crouching else 1.0) * _squash, 12.0 * delta)
	speed *= Critter.CARRY_DRIFT if floating else FX.glide_speed_mult(gliding)
	if global_position.y < Terrain.WATER_LEVEL + 0.2:
		speed *= 0.45   # wading through the pond
	var flat_now := Vector2(velocity.x, velocity.z)
	var wish := Vector2.ZERO
	if dir.length() > 0.01:
		dir = dir.normalized()
		wish = Vector2(dir.x, dir.z) * speed
	var was_skid := skidding
	skidding = is_on_floor() and mount == null and FX.is_skid(flat_now, wish)
	_mount_lean = 0.0
	if belly:
		skidding = false
		var steer := Vector2(dir.x, dir.z) if wish.length() > 0.01 else Vector2.ZERO
		var slid := Wet.slide_step(flat_now, steer, slip_here(), delta)
		velocity.x = slid.x
		velocity.z = slid.y
		if slid.length() > 0.3:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(slid.x, slid.y), minf(1.0, 12.0 * delta))
	elif _blast_time > 0.0 or _lunge > 0.0:
		skidding = false   # flying from a blast (or lunging): keep the launch velocity, no steering
	elif mount != null and flat_now.length() > MountSteer.CARVE_SPEED:
		# A goat at speed carves round in arcs; it cannot spin on the spot.
		var st := MountSteer.step(flat_now, wish, delta, is_on_floor(), Critter.agility(mount.kind))
		var carved: Vector2 = st["velocity"]
		velocity.x = carved.x
		velocity.z = carved.y
		_mount_lean = MountSteer.lean(float(st["turn_rate"]), carved.length())
		if carved.length() > 0.3:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(carved.x, carved.y), minf(1.0, 14.0 * delta))
	else:
		var accel := FX.move_accel(flat_now, wish, is_on_floor())
		var next := flat_now.move_toward(wish, accel * delta)
		velocity.x = next.x
		velocity.z = next.y
		if dir.length() > 0.01:
			if not bow_drawing():
				_model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir.x, dir.z), 12.0 * delta)
	_skid_puff = maxf(0.0, _skid_puff - delta)
	if skidding:
		if not was_skid:
			Sfx.play_on(self, "skid", 0.9 + randf() * 0.25)
		if _skid_puff <= 0.0:
			_skid_puff = 0.06
			FX.burst(self, global_position + Vector3(0, 0.08, 0), Color(0.78, 0.7, 0.55), 5, 0.13, 1.8, -1.0, "sphere", 70.0)
	_update_lean(delta, flat_now.length())
	if barrow != null:
		skidding = false
		var wish_dir := Vector2(dir.x, dir.z) if wish.length() > 0.01 else Vector2.ZERO
		var rolled := barrow.drive(wish_dir, bool(sr["sprinting"]), delta)
		velocity.x = rolled.x
		velocity.z = rolled.y
		_model.rotation.y = barrow.heading
		_place_bumper()
	if _action_time > 0.0 and held_pet == null and mount == null:
		velocity.x *= 0.2
		velocity.z *= 0.2
	_last_vy = velocity.y
	var intent := Vector2(velocity.x, velocity.z)
	move_and_slide()
	_push_bodies()
	_push_boulders(intent, bool(sr["sprinting"]), delta)
	if hauling != null:
		_haul_from = global_position
		_haul_effects(delta, Vector2(get_real_velocity().x, get_real_velocity().z).length())
	if barrow != null:
		var real := Vector2(get_real_velocity().x, get_real_velocity().z).length()
		barrow.follow(global_position, real, delta)
		_push_from = global_position
	if is_on_floor() and not _was_floor and _last_vy < -2.5 and mount == null:
		var pile := _leaf_pile_under(-_last_vy)
		if pile != null:
			_last_vy = -pile.dive(Game, -_last_vy, self)   # the leaves eat the landing
			_squash = 1.25
	if is_on_floor() and not _was_floor and _last_vy < -3.0:
		_squash = FX.landing_squash(-_last_vy)
		FX.burst(self, global_position + Vector3(0, 0.05, 0), Color(0.78, 0.7, 0.55), 10, 0.14, 2.2, -1.0, "sphere", 80.0)
		Sfx.play_on(self, "thud")
	if is_on_floor() and not _was_floor and mount != null and _last_vy < -4.0:
		_mount_landing(-_last_vy)
	if is_on_floor() and flying:
		_land_flight()
	if is_on_floor() and not _was_floor:
		var orch := get_tree().get_first_node_in_group("orchard") as Orchard
		if orch != null and mount == null:
			orch.landed(Game, global_position, -_last_vy)
		if _swing_flight_from != Vector3.INF:
			_land_swing_leap()
		if not stomp_puddle(-_last_vy) and mount == null and not belly:
			var wc := get_tree().get_first_node_in_group("worm_charm") as WormCharm
			if wc != null:
				wc.landed(global_position, -_last_vy)
		_try_bounce(-_last_vy)
	_was_floor = is_on_floor()
	var md := meadow()
	in_cover = md != null and mount == null and Meadow.is_cover(crouching, md.tall_count(global_position) if crouching else 0)
	if in_cover and not _cover_told:
		_cover_told = true
		Game.say("Hidden in the tall grass. You are, legally speaking, a shrub.")
	if global_position.y < -20.0:
		global_position = Moon.ground(2.0, 5.0) + Vector3(0, 2, 0) if gravity_scale < 1.0 else Vector3(0, 2, 8)
		velocity = Vector3.ZERO

	_belly_tick(delta)
	_puddle_steps(delta)
	_mud_steps(delta)
	_belly_pose(delta)
	_update_animation(delta)
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	_dust.emitting = is_on_floor() and flat_speed > 6.0 and not belly and not _was_in_water
	var fov_want := 72.0 if flat_speed > 6.0 else 65.0
	if held_pet != null:
		held_pet.hold_tick(delta, global_position + Vector3(0, HELD_HEIGHT * _model.scale.y, 0), _model.rotation.y, floating)
	if mount != null:
		_ride_sync(delta, flat_speed)
		_ram_tick(flat_speed)
		fov_want = 82.0 if flat_speed > 10.0 else 68.0
		_dust.emitting = false
	if _aim_w > 0.0:   # the world narrows as the string comes back
		fov_want = lerpf(fov_want, BOW_FOV - 3.0 * bow_power(), smoothstep(0.0, 1.0, _aim_w))
	camera.fov = lerp(camera.fov, fov_want, (9.0 if _aim_w > 0.0 else 4.0) * delta)
	_update_camera(delta)
	if mount != null or held_pet != null:
		target = null
	elif barrow != null:
		target = barrow   # keeps the push / tip prompt on screen
	elif hauling != null:
		target = hauling
	else:
		_find_target()


var _cover_told := false


# ---------------------------------------------------------------- puddles and belly slides

var belly := false            ## sliding on your tummy
var _belly_w := 0.0           ## 0 upright .. 1 flat out
var _belly_air := 0.0
var _belly_dist := 0.0
var _belly_last := 0.0       ## speed last frame (a sudden stop is a bonk)
var _belly_water := 0.0       ## metres of it through standing water
var _belly_spray := 0.0
var _belly_hit := {}
var _plip_dist := 0.0
var _was_in_water := false
var _slide_told := false


## How slippery it is underfoot (-1 = not at all).
func slip_here() -> float:
	var wd := Game.water_depth(global_position)
	var outdoors := absf(global_position.x) < Wet.MAP_EXTENT * 0.5 and absf(global_position.z) < Wet.MAP_EXTENT * 0.5
	return Wet.friction(Game.ground_wet if outdoors and not Police.is_hidden(global_position) else 0.0, wd)


## Crouch at a run on wet ground: dive onto your tummy.
func start_belly_slide() -> bool:
	var flat := Vector2(velocity.x, velocity.z)
	if belly or mount != null or vehicle != null or soapbox != null or barrow != null or hauling != null or held_pet != null:
		return false
	if not is_on_floor() or Game.talking or Game.building or not Wet.can_slide(flat.length(), slip_here()):
		return false
	belly = true
	_belly_air = 0.0
	_belly_dist = 0.0
	_belly_water = 0.0
	_belly_last = 0.0
	_belly_hit.clear()
	var launch := Wet.slide_launch(flat)
	velocity.x = launch.x
	velocity.z = launch.y
	_squash = 0.7
	_model.rotation.y = atan2(launch.x, launch.y)
	Sfx.play_on(self, "swish", 0.8 + randf() * 0.2)
	Game.shake.emit(0.1)
	SplashFx.sheet(get_parent(), global_position, launch.length(), Game.water_depth(global_position) > 0.05)
	return true


func end_belly_slide(tell: bool = true) -> void:
	if not belly:
		return
	belly = false
	_squash = 0.72   # scramble up
	var best := _belly_dist > Game.best_slide + 0.05
	if _belly_dist >= 5.0:   # it counts even if it ends in a bonk or a hop
		Game.best_slide = maxf(Game.best_slide, _belly_dist)
	if tell and _belly_dist >= 5.0:
		Game.say("Belly slide: %.1f m!%s" % [_belly_dist, " A new family record." if best else "  (best %.1f m)" % Game.best_slide])
	elif tell and not _slide_told:
		_slide_told = true
		Game.say("Wheee! A longer run-up and a puddle go further.")


## While flat out: spray, bowl things over, cover yourself in it.
func _belly_tick(delta: float) -> void:
	if not belly:
		return
	var flat := Vector2(get_real_velocity().x, get_real_velocity().z)
	var speed := flat.length()
	if _belly_last - speed > 4.0 and get_slide_collision_count() > 0:
		# Head first into something solid.
		var nose := global_position + Vector3(sin(_model.rotation.y), 0.4, cos(_model.rotation.y)) * Vector3(0.6, 1, 0.6)
		FX.burst(get_parent(), nose, Color(1.0, 0.92, 0.4), 12, 0.08, 3.0, -6.0, "box", 110.0, true)
		Sfx.play_on(self, "thud", 1.35)
		Game.shake.emit(0.3)
		Game.say("BONK. That was your head's idea, not yours.")
		end_belly_slide(false)
		return
	_belly_last = speed
	_belly_air = 0.0 if is_on_floor() else _belly_air + delta
	if speed < Wet.SLIDE_END or _belly_air > 0.3:
		end_belly_slide()
		return
	_belly_dist += speed * delta
	var wd := Game.water_depth(global_position)
	if wd > 0.2:
		_belly_water += speed * delta
	_belly_spray -= delta
	if _belly_spray <= 0.0 and is_on_floor():
		_belly_spray = 0.07
		var ahead := Vector3(flat.x, 0, flat.y).normalized()
		SplashFx.sheet(get_parent(), global_position + ahead * 0.45, speed, wd > 0.05)
		if wd > 0.05:
			SplashFx.ring(get_parent(), global_position, 0.7, 0.55)
			SplashFx.soak(get_tree(), Game, global_position, 1.5)
	if _belly_water > 2.4 and muddy_time <= 0.0:
		coat_in_mud("SPLORP. Head to toe in mud. On the bright side, animals can barely smell you.")
	# Skittles: street furniture does not stand a chance.
	for n in get_tree().get_nodes_in_group("knockable"):
		var prop := n as KnockProp
		if prop == null or _belly_hit.has(prop) or prop.global_position.distance_to(global_position + Vector3(0, 0.4, 0)) > 1.15:
			continue
		_belly_hit[prop] = true
		var out := Vector3(flat.x, 0, flat.y) * 1.15 + Vector3(0, 2.5 + speed * 0.2, 0)
		if prop.knock(out, null):
			prop.add_collision_exception_with(self)
			Game.shake.emit(0.18)


## Tip the farmer flat, head first, and back up again.
func _belly_pose(delta: float) -> void:
	if _belly_w <= 0.0 and not belly:
		return
	_belly_w = move_toward(_belly_w, 1.0 if belly else 0.0, delta * (9.0 if belly else 6.0))
	if _flip > 0.0 or mount != null or vehicle != null or soapbox != null:
		return
	var w := smoothstep(0.0, 1.0, _belly_w)
	_model.rotation.x = lerpf(_model.rotation.x, 1.42, w)
	_model.rotation.z += sin(Time.get_ticks_msec() * 0.013) * 0.07 * w
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	_model.position = Vector3(0, 0.42 * w, 0) - forward * 0.72 * w


## Footsteps plip through puddles.
func _puddle_steps(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var wd := Game.water_depth(global_position) if is_on_floor() and mount == null else 0.0
	var inside := wd > 0.15
	if inside and speed > 0.8 and not belly:
		_plip_dist += speed * delta
		if not _was_in_water or _plip_dist >= 1.15:
			_plip_dist = 0.0
			SplashFx.plip(get_parent(), global_position, speed)
			Sfx.play_on(self, "splosh", (0.85 + randf() * 0.35) * (1.25 if crouching else 1.0))
			if speed > 6.0:
				SplashFx.soak(get_tree(), Game, global_position, 1.2)
	_was_in_water = inside


## Boots press prints into soft, rain-wet ground (and squelch when it is really boggy).
var _mud_dist := 0.0
var _mud_foot := 1.0


func _mud_steps(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var outdoors := absf(global_position.x) < Wet.MAP_EXTENT * 0.5 and absf(global_position.z) < Wet.MAP_EXTENT * 0.5
	if not outdoors or mount != null or belly or Police.is_hidden(global_position):
		return
	var soft := MudTracks.softness(Game.ground_wet, CarPhysics.road_height(global_position.x, global_position.z) > 0.0, Game.water_depth(global_position))
	if not MudTracks.leaves_print(soft, speed, not is_on_floor()):
		_mud_dist = 0.0
		return
	_mud_dist += speed * delta
	if _mud_dist < MudTracks.stride(speed):
		return
	_mud_dist = 0.0
	_mud_foot = -_mud_foot
	var yaw := _model.rotation.y
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * 0.14 * _mud_foot
	var at := global_position + side
	at.y = Terrain.height_at(at.x, at.z)
	MudTracks.for_tree(get_tree(), get_parent()).stamp(at, yaw, soft, speed)
	var sq := MudTracks.squelch(soft)
	if sq["loud"]:
		Sfx.play_on(self, "splosh", sq["pitch"])
		if speed > 5.0:
			FX.burst(get_parent(), at + Vector3(0, 0.05, 0), Color(0.3, 0.2, 0.1), 5, 0.07, 2.2, -9.0, "sphere", 70.0)


## Landing in a puddle. Returns true if there was water to stomp.
func stomp_puddle(fall: float) -> bool:
	if Game.water_depth(global_position) <= 0.15 or fall < 2.5:
		return false
	var power := Wet.splash_power(fall, Vector2(velocity.x, velocity.z).length())
	SplashFx.crown(get_parent(), global_position, power)
	Sfx.play_on(self, "splash", 1.25 - 0.55 * power)
	Game.shake.emit(0.08 + 0.2 * power)
	_squash = FX.landing_squash(maxf(fall, 5.0))
	var got := SplashFx.soak(get_tree(), Game, global_position, Wet.splash_reach(power))
	if int(got["plots"]) > 0:
		Game.say("CANNONBALL! Watered %d plot(s) the fun way." % got["plots"])
	return true


## Lean into turns, pitch into a run, rear back in a skid.
func _update_lean(delta: float, speed: float) -> void:
	var turn := wrapf(_model.rotation.y - _face_prev, -PI, PI) / maxf(delta, 0.001)
	_face_prev = _model.rotation.y
	var want := Vector2.ZERO
	if mount == null and is_on_floor() and _action_time <= 0.0 and not crouching and not belly:
		want = Vector2(FX.lean_pitch(speed, skidding), FX.lean_roll(turn, speed))
		if _strain > 0.0:
			want = Vector2(0.38, 0.0)   # shoulder into it
		if hauling != null and speed > 0.4:
			want = Vector2(0.34, want.y * 0.5)   # hauling: lean into the weight
	_lean = _lean.lerp(want, minf(1.0, 10.0 * delta))
	_model.rotation.x = _lean.x
	_model.rotation.z = _lean.y
	if _flip > 0.0 and mount == null:
		# A full somersault about his middle while airborne from a toss.
		_flip = maxf(0.0, _flip - delta * 8.5)
		var spin := TAU - _flip
		_model.rotation.x += spin
		var pivot := Vector3(0, 0.75, 0)
		_model.position = pivot - Basis.from_euler(Vector3(spin, _model.rotation.y, 0)) * pivot
		if _flip <= 0.0:
			_model.position = Vector3.ZERO


## Landed on something springy? Boing. Hay bales, crafted Spring Cap pads and the giant caps.
## A leaf pile right where we came down (a real drop, not walking in).
func _leaf_pile_under(fall: float) -> LeafPile:
	for n in get_tree().get_nodes_in_group("leaf_pile"):
		var lp := n as LeafPile
		if lp != null and LeafPile.is_dive(global_position - lp.global_position, fall):
			return lp
	return null


func _try_bounce(fall: float) -> bool:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if col.get_normal().y < 0.6:
			continue
		var cap := col.get_collider() as BounceCap
		var piece := col.get_collider() as BuildPiece
		var spring := piece != null and piece.piece_id == "spring_cap"
		if cap == null and not spring and (piece == null or piece.piece_id != "hay_bale"):
			continue
		var holding := Input.is_action_pressed("jump")
		var up := 0.0
		if cap != null or spring:
			up = BounceCap.bounce_vy(fall, holding, Input.is_action_pressed("crouch"))
		else:
			up = FX.bounce_vy(fall, holding)
		if up <= 0.0:
			return false
		velocity.y = up
		_coyote = 0.0
		_squash = 1.3
		if cap != null:
			cap.squish(up)
		else:
			piece.squish(up)
		if cap != null or spring:
			Sfx.play_on(self, "boing", 0.62 * BounceCap.note(bounce_chain))
			bounce_chain += 1
			if up > BounceCap.SOFT_MAX:
				_flip = TAU if bounce_chain % 3 == 0 else _flip   # showing off on every third big one
			Game.shake.emit(0.04 + up * 0.007)
		else:
			Sfx.play_on(self, "boing", 0.7 + up * 0.04)
			FX.burst(self, global_position + Vector3(0, 0.05, 0), Color(0.95, 0.82, 0.35), 14, 0.07, 3.2, -6.0, "box", 120.0)
			Game.shake.emit(0.05 + up * 0.008)
		play_action("Jump_Full_Short", 0.3)
		return true
	bounce_chain = 0   # solid ground: the tune starts over
	return false


var bounce_chain := 0


## Keep the goat under the rider, gallop its legs, and fling hoof clods behind it.
func _ride_sync(delta: float, flat_speed: float) -> void:
	mount.global_position = global_position
	mount.rotation.y = _model.rotation.y
	mount.ride_tick(delta, flat_speed, is_on_floor(), _lunge > 0.0, _mount_lean, velocity.y)
	_mount_squash = move_toward(_mount_squash, 0.0, delta * 3.2)
	var dip := sin(_mount_squash * PI) * _mount_squash * 0.3
	mount.rig.position.y = -dip
	var sb := Critter.seat_back(mount.kind)
	_model.position = Vector3(-sin(_model.rotation.y) * sb, Critter.seat_y(mount.kind) - dip * Critter.mount_scale(mount.kind), -cos(_model.rotation.y) * sb)
	_model.rotation.z = lerpf(_model.rotation.z, _mount_lean, minf(1.0, 7.0 * delta))
	var iv := Critter.hoof_interval(flat_speed)
	if iv > 0.0 and is_on_floor():
		_hoof_t -= delta
		if _hoof_t <= 0.0:
			_hoof_t = iv
			var back := -Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
			var fast := flat_speed > Critter.MOUNT_WALK + 1.0
			FX.burst(self, global_position + back * 0.7 + Vector3(0, 0.08, 0), Color(0.5, 0.38, 0.24) if fast else Color(0.78, 0.7, 0.55),
				7 if fast else 3, 0.1 if fast else 0.14, 3.2 if fast else 1.4, -9.0 if fast else -1.0, "box" if fast else "sphere", 50.0)
			if fast:
				Sfx.play_on(self, "thud", 1.9)
	else:
		_hoof_t = 0.0


func _update_camera(delta: float) -> void:
	# In a conversation the camera swings round to frame both of you above the talk box.
	var other: Node3D = talk_partner
	if other != null and (not Game.talking or not is_instance_valid(other)):
		talk_partner = null
		other = null
	_chat_cam = move_toward(_chat_cam, 1.0 if other != null else 0.0, delta * 2.6)
	if other != null:
		_chat_frame = TalkBox.chat_frame(global_position, other.global_position, _yaw)
	var w := smoothstep(0.0, 1.0, _chat_cam)
	var focus := global_position + Vector3(0, 1.4, 0)
	var yaw := _yaw
	var pitch := _pitch
	var zoom := Closet.camera_zoom(Game.in_closet, _zoom)
	if w > 0.0 and not _chat_frame.is_empty():
		focus = focus.lerp(_chat_frame["focus"], w)
		yaw = lerp_angle(_yaw, _chat_frame["yaw"], w)
		pitch = lerpf(_pitch, CHAT_PITCH, w)
		zoom = lerpf(zoom, CHAT_ZOOM, w)
	_pivot.global_position = _pivot.global_position.lerp(focus, 12.0 * delta)
	_pivot.rotation = Vector3(pitch, yaw, 0)
	var aim := smoothstep(0.0, 1.0, _aim_w)
	zoom = lerpf(zoom, BOW_ZOOM, aim)
	_arm.position.x = BOW_SHOULDER * aim
	_arm.spring_length = lerp(_arm.spring_length, zoom, 8.0 * delta)
	_trauma = max(0.0, _trauma - delta * 1.5)
	var k := _trauma * _trauma
	var sh := FX.shake_offset(_trauma, Time.get_ticks_msec() / 1000.0)
	camera.h_offset = sh.x
	camera.v_offset = sh.y
	camera.rotation.z = sh.z


const CHAT_PITCH := -0.2
const CHAT_ZOOM := 4.3


## Face a townsperson and let the camera frame you both until the talk ends.
func frame_talk(who: Node3D) -> void:
	talk_partner = who
	var face := who.global_position - global_position
	_model.rotation.y = atan2(face.x, face.z)


func _find_target() -> void:
	var best: Interactable = null
	var best_d := INF
	var forward := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
	var probe := global_position + forward * 0.9
	for node in get_tree().get_nodes_in_group("interactable"):
		var it := node as Interactable
		if it == null or not it.is_visible_in_tree():
			continue
		if absf(global_position.y - it.global_position.y) > it.height_reach:
			continue
		var d := Vector2(probe.x - it.global_position.x, probe.z - it.global_position.z).length()
		var rank := Bug.target_rank(d, it is Bug)
		if d < it.interact_radius and rank < best_d:
			best = it
			best_d = rank
	target = best if Game.current_tool != GameState.Tool.BUILD else null


# ---------------------------------------------------------------- ziplines and windmill sails

var sail_mill: Windmill = null   ## the windmill whose sail you are hanging from
var sail_pumping := false
var flying := false              ## flung off a sail or leapt from a rope: momentum is kept
var best_fling_from := Vector3.ZERO
var _zip := {}                   ## {a, b, t, v, facing, last}
var _zip_whirr: AudioStreamPlayer3D
var _hop := {}                   ## the little guided step from a sail into the crow's nest
var _hung_at := Vector3.ZERO


func zipping() -> bool:
	return not _zip.is_empty()


func camera_yaw() -> float:
	return _yaw


func _hang_ready() -> bool:
	return not zipping() and sail_mill == null and is_on_foot_and_free() and barrow == null and hauling == null \
		and held_pet == null and not Game.in_closet and gravity_scale >= 1.0


## Hang off a pose: arms-up flail, no dust, no tool in hand.
func _hang_pose(on: bool) -> void:
	for k in _hand_items:
		var n: Node3D = _hand_items[k]
		if n != null:
			n.visible = false
	if not on:
		_on_tool_changed(Game.current_tool)
		_model.rotation.x = 0.0
		_model.rotation.z = 0.0
	_dust.emitting = false
	target = null


var swing: RopeSwing = null   ## the rope swing you are sitting on
var _swing_sign := 1.0        ## which way along the swing you face
var _swing_flight_from := Vector3.INF


func start_swing(s: RopeSwing) -> bool:
	if swing != null or not _hang_ready():
		return false
	end_belly_slide(false)
	cancel_draw()
	flying = false
	_blast_time = 0.0
	_swing_flight_from = Vector3.INF
	swing = s
	s.rider = self
	_swing_sign = 1.0 if s.forward().dot(Vector3(sin(face_yaw), 0, cos(face_yaw))) >= 0.0 else -1.0
	var f := s.forward() * _swing_sign
	_yaw = atan2(-f.x, -f.z)
	_hang_pose(true)
	velocity = Vector3.ZERO
	_squash = 0.85
	Sfx.play_on(self, "tick", 0.5)
	return true


## Hop off, or launch yourself with whatever the swing has given you.
func end_swing(leap: bool) -> void:
	if swing == null:
		return
	var s := swing
	swing = null
	var keep := Vector3.ZERO
	if is_instance_valid(s):
		s.rider = null
		var v := SwingRules.launch(s.angle, s.speed)
		keep = s.forward() * v.x + Vector3(0, v.y, 0)
		s.speed *= 0.6
	_hang_pose(false)
	_model.basis = Basis(Vector3.UP, _model.rotation.y)
	_model.position = Vector3.ZERO
	if leap:
		flying = true
		_blast_time = 2.5
		_swing_flight_from = global_position
		velocity = keep
		_squash = 1.25
		Sfx.play_on(self, "boing", 1.3)
	else:
		velocity = Vector3.ZERO
	_was_floor = false


func _ride_swing(delta: float) -> void:
	if not is_instance_valid(swing) or global_position.distance_to(swing.seat_pos()) > 4.0 or Game.in_closet:
		end_swing(false)
		return
	var free := not Game.map_open and not Game.talking
	if free and Input.is_action_just_pressed("jump"):
		end_swing(true)
		return
	var push := 0.0
	if free:
		push = (Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")) * _swing_sign
	swing_tick(push, delta)
	camera.fov = lerpf(camera.fov, 65.0 + absf(swing.speed) * 7.0, 6.0 * delta)
	_update_camera(delta)


## Move the swing and sit the model on the seat.
func swing_tick(push: float, delta: float) -> void:
	swing.drive(push, delta)
	var was := global_position
	var f := swing.forward() * _swing_sign
	global_position = swing.seat_pos() - Vector3(0, 0.45, 0)
	velocity = (global_position - was) / maxf(delta, 0.001)
	# Lean about the hips, so you stay planted on the plank however high you go.
	var lean := -swing.angle * _swing_sign * 0.6 - push * _swing_sign * 0.2
	_model.basis = Basis(Vector3.UP, atan2(f.x, f.z)) * Basis(Vector3.RIGHT, lean)
	var hips := Vector3(0, 0.5, 0)
	_model.position = hips - _model.basis * hips
	if _anim.current_animation != "Sit_Chair_Idle" and _anim.has_animation("Sit_Chair_Idle"):
		_anim.play("Sit_Chair_Idle", 0.2)


func _land_swing_leap() -> void:
	var d := Vector2(global_position.x - _swing_flight_from.x, global_position.z - _swing_flight_from.z).length()
	_swing_flight_from = Vector3.INF
	_blast_time = 0.0
	if d < 2.0:
		return
	var best := d > Game.best_swing_leap
	Game.best_swing_leap = maxf(Game.best_swing_leap, d)
	Game.say("Swing leap: %.1f m%s" % [d, "  NEW BEST!" if best else ""])
	if best:
		Sfx.play_on(self, "chime", 1.2)
		FX.burst(self, global_position + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.3), 24, 0.08, 4.0, -6.0, "box", 70.0, true)


func start_zip(a: Vector3, b: Vector3, from_a: bool) -> bool:
	if not _hang_ready():
		return false
	end_belly_slide(false)
	cancel_draw()
	flying = false
	_blast_time = 0.0
	var facing := 1 if from_a else -1
	_zip = {"a": a, "b": b, "t": 0.0 if from_a else 1.0, "v": ZipMath.KICK * facing, "facing": facing, "last": 0.0, "time": 0.0}
	_hang_pose(true)
	velocity = Vector3.ZERO
	global_position = ZipMath.point(a, b, _zip["t"]) - Vector3(0, ZipMath.HANG, 0)
	_hung_at = global_position
	if _zip_whirr == null:
		_zip_whirr = AudioStreamPlayer3D.new()
		_zip_whirr.stream = Sfx.make_zip_loop()
		_zip_whirr.volume_db = -12.0
		add_child(_zip_whirr)
	_zip_whirr.play()
	Sfx.play_on(self, "swish", 1.2)
	_squash = 1.18
	Game.say("WHEEE! [W] kick faster, [S] brake, [Space] let go.")
	return true


## Let go: you keep whatever speed the rope gave you.
func end_zip(leap: bool = false) -> void:
	if not zipping():
		return
	var keep := velocity
	if leap:
		keep.y = maxf(keep.y, 0.0) + 4.0
		flying = true
		_blast_time = 3.0
	else:
		keep = Vector3(keep.x * 0.25, 0.0, keep.z * 0.25)
	_zip = {}
	_zip_whirr.stop()
	_hang_pose(false)
	velocity = keep
	_was_floor = false


func _ride_zip(delta: float) -> void:
	if global_position.distance_to(_hung_at) > 3.0 or Game.in_closet or gravity_scale < 1.0:
		end_zip()   # teleported (arrest, launch)
		return
	var free := not Game.map_open and not Game.talking
	if free and Input.is_action_just_pressed("jump"):
		end_zip(true)
		return
	var a: Vector3 = _zip["a"]
	var b: Vector3 = _zip["b"]
	var facing: int = _zip["facing"]
	var push := 0.0
	if free:
		push = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var r := ZipMath.step(a, b, _zip["t"], _zip["v"], facing, push, delta)
	var v: float = r["v"]
	var was := global_position
	var at := ZipMath.point(a, b, r["t"]) - Vector3(0, ZipMath.HANG, 0)
	# Feet tuck up rather than ploughing through the lawn on a low sag.
	at.y = maxf(at.y, Terrain.height_at(at.x, at.z) + 0.08)
	_zip["time"] = float(_zip["time"]) + delta
	if _zip["time"] > 0.35 and _zip_blocked(was, at, r["t"]):
		end_zip()
		velocity = -velocity
		Sfx.play_on(self, "thud", 0.8)
		Game.shake.emit(0.35)
		Game.say("BONK. The rope goes through that. You do not.")
		return
	global_position = at
	_hung_at = at
	velocity = (at - was) / maxf(delta, 0.001)
	_zip["t"] = r["t"]
	_zip["v"] = v
	var speed := absf(v)
	Game.best_zip = maxf(Game.best_zip, speed)
	# Swing like a sack of turnips: lean back under acceleration, sway at speed.
	var along := (b - a) * float(1 if v >= 0.0 else -1)
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(along.x, along.z), minf(1.0, 8.0 * delta))
	var accel := (speed - absf(float(_zip["last"]))) / maxf(delta, 0.001)
	_zip["last"] = v
	_model.rotation.x = lerpf(_model.rotation.x, clampf(-accel * 0.07 - speed * 0.012, -0.55, 0.4), minf(1.0, 3.5 * delta))
	_model.rotation.z = lerpf(_model.rotation.z, sin(float(_zip["time"]) * 3.4) * 0.09 * clampf(speed / 6.0, 0.0, 1.0), minf(1.0, 5.0 * delta))
	_model.scale.y = lerpf(_model.scale.y, 1.0, 10.0 * delta)
	_zip_whirr.pitch_scale = 0.55 + speed * 0.085
	if speed > 7.0 and randf() < delta * speed:
		FX.burst(self, at + Vector3(0, ZipMath.HANG, 0), Color(1.0, 0.82, 0.35), 3, 0.04, 2.6, -9.0, "box", 60.0)
	if speed > 11.0:
		Game.shake.emit(0.05)
	_play_hang()
	camera.fov = lerp(camera.fov, 65.0 + clampf(speed - 3.0, 0.0, 12.0) * 2.0, 4.0 * delta)
	_update_camera(delta)
	if int(r["end"]) != 0:
		_zip_arrive(speed, int(r["end"]))


## Anything solid between where you were and where you are going? (Not the posts at the ends.)
func _zip_blocked(from: Vector3, to: Vector3, t: float) -> bool:
	if t < 0.08 or t > 0.92:
		return false
	var chest := Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from + chest, to + chest + (to - from).normalized() * 0.4)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit["collider"] is StaticBody3D and not hit["collider"] is Terrain


func _zip_arrive(speed: float, end: int) -> void:
	if speed > ZipMath.FAST_ARRIVAL:
		# The rubber bumper throws you back up the line a little way.
		_zip["v"] = -speed * ZipMath.BUMPER_KEEP * end
		_zip["t"] = 0.985 if end > 0 else 0.015
		_zip["facing"] = end
		_squash = 0.75
		Sfx.play_on(self, "boing", 0.8)
		Sfx.play_on(self, "thud", 1.2)
		Game.shake.emit(0.3)
		var top: Vector3 = _zip["b"] if end > 0 else _zip["a"]
		FX.burst(self, top, Color(0.85, 0.7, 0.45), 12, 0.09, 3.0, -6.0, "box", 140.0)
		return
	var a: Vector3 = _zip["a"]
	var b: Vector3 = _zip["b"]
	var top: Vector3 = b if end > 0 else a
	var flat := Vector3(b.x - a.x, 0, b.z - a.z).normalized() * float(end)
	end_zip()
	if top.y - Terrain.height_at(top.x, top.z) > 9.0:
		# Back up in the crow's nest: step in beside the mast.
		var mill := get_tree().get_first_node_in_group("windmill") as Windmill
		if mill != null:
			global_position = Windmill.to_world(Vector3(0, Windmill.DECK_Y + 0.1, 0.4))
			velocity = Vector3.ZERO
			return
	velocity = flat * -0.6
	_squash = 0.85


func start_sail(mill: Windmill) -> bool:
	if not _hang_ready():
		return false
	end_belly_slide(false)
	cancel_draw()
	flying = false
	_blast_time = 0.0
	sail_mill = mill
	sail_pumping = false
	_hop = {}
	_hang_pose(true)
	velocity = Vector3.ZERO
	_hung_at = global_position
	_squash = 1.2
	return true


## Called by the windmill when it drops you, or by [E].
func end_sail() -> void:
	if sail_mill == null:
		return
	var mill := sail_mill
	sail_mill = null
	sail_pumping = false
	_hop = {}
	if mill.rider == self:
		mill.rider = null
	_hang_pose(false)
	velocity = Vector3.ZERO
	_was_floor = false


## Let go mid-swing: the sail's own speed throws you.
func fling_from_sail() -> void:
	if sail_mill == null:
		return
	var mill := sail_mill
	var v := Basis(Vector3.UP, Windmill.yaw()) * Windmill.fling_local(mill.rider_angle(), mill.spin)
	end_sail()
	velocity = v
	flying = true
	best_fling_from = global_position
	_blast_time = 6.0
	_flip = TAU if v.length() > 8.0 else 0.0
	_squash = 1.35
	Sfx.play_on(self, "boing", 0.75)
	Sfx.play_on(self, "swish", 0.7)
	Game.shake.emit(0.25)


func _land_flight() -> void:
	flying = false
	_blast_time = 0.0
	_flip = 0.0
	_model.position = Vector3.ZERO
	if best_fling_from == Vector3.ZERO:
		return
	var far := Vector2(global_position.x - best_fling_from.x, global_position.z - best_fling_from.z).length()
	best_fling_from = Vector3.ZERO
	if far < 6.0:
		return
	FX.burst(self, global_position + Vector3(0, 0.1, 0), Color(0.78, 0.7, 0.55), 18, 0.18, 3.4, -2.0, "sphere", 100.0)
	Game.shake.emit(0.3)
	if far > Game.best_fling:
		Game.best_fling = far
		Game.say("%.1f METRES! A new best fling. Gran pretends not to be impressed." % far)
		Sfx.play_on(self, "coin")
	else:
		Game.say("Flung %.1f metres. Best: %.1f." % [far, Game.best_fling])


func _play_hang() -> void:
	if _anim.current_animation != "Jump_Idle":
		_anim.play("Jump_Idle", 0.15)


func _ride_sail(delta: float) -> void:
	var mill := sail_mill
	if not is_instance_valid(mill) or global_position.distance_to(_hung_at) > 4.0 or Game.in_closet or gravity_scale < 1.0:
		end_sail()
		return
	var free := not Game.map_open and not Game.talking
	_play_hang()
	if not _hop.is_empty():
		# The step across into the crow's nest: a short arc.
		_hop["t"] = minf(1.0, float(_hop["t"]) + delta / 0.55)
		var k: float = _hop["t"]
		var at: Vector3 = (_hop["from"] as Vector3).lerp(_hop["to"], k)
		at.y += sin(k * PI) * 0.8
		global_position = at
		_hung_at = at
		if k >= 1.0:
			end_sail()
			_squash = 0.75
			Sfx.play_on(self, "thud", 1.1)
			Game.say("The crow's nest! The spyglass fills in your map; the zipline takes you home.")
		_update_camera(delta)
		return
	sail_pumping = free and Input.is_action_pressed("sprint")
	var a := mill.rider_angle()
	var target_at := Windmill.to_world(Windmill.feet_local(a))
	var at := global_position.lerp(target_at, minf(1.0, 14.0 * delta))
	global_position = at
	_hung_at = at
	if free and Input.is_action_just_pressed("jump"):
		fling_from_sail()
		return
	_model.rotation.y = lerp_angle(_model.rotation.y, Windmill.yaw() + PI, minf(1.0, 8.0 * delta))
	_model.rotation.z = lerpf(_model.rotation.z, cos(a) * mill.spin * 0.35, minf(1.0, 6.0 * delta))
	_model.rotation.x = lerpf(_model.rotation.x, 0.0, minf(1.0, 6.0 * delta))
	_model.scale.y = lerpf(_model.scale.y, _squash, 10.0 * delta)
	_squash = lerpf(_squash, 1.0, 6.0 * delta)
	if not sail_pumping and a >= Windmill.HOP_FROM and a < PI * 0.5 + 0.25:
		_hop = {"t": 0.0, "from": global_position, "to": Windmill.to_world(Vector3(0.0, Windmill.DECK_Y + 0.05, 1.1))}
	# The camera pulls out so you can see the whole swing.
	_zoom = maxf(_zoom, 11.0)
	camera.fov = lerp(camera.fov, 65.0 + (mill.spin - 0.55) * 16.0, 4.0 * delta)
	_update_camera(delta)
	target = null


var wheel: GoatDrill = null   ## the treadwheel you are running in


func enter_wheel(d: GoatDrill) -> bool:
	if wheel != null or not _hang_ready():
		return false
	end_belly_slide(false)
	cancel_draw()
	flying = false
	_blast_time = 0.0
	wheel = d
	d.set_runner(self)
	_hang_pose(true)
	velocity = Vector3.ZERO
	_squash = 0.85
	var side := d.global_transform.basis.x   # watch from the open side of the wheel
	_yaw = atan2(side.x, side.z) - 0.3
	_pitch = -0.2
	_zoom = maxf(_zoom, 6.5)
	Sfx.play_on(self, "clack", 0.7)
	return true


## Climb out, or get flung out by a runaway wheel. `place` is false when something else has
## already moved us (an arrest, a launch), so we don't drag the farmer back to the drill.
func leave_wheel(fling: bool = false, place: bool = true) -> void:
	if wheel == null:
		return
	var d := wheel
	wheel = null
	_hang_pose(false)
	_model.basis = Basis(Vector3.UP, _model.rotation.y)
	_model.position = Vector3.ZERO
	_anim.speed_scale = 1.0
	velocity = Vector3.ZERO
	if is_instance_valid(d):
		d.set_runner(null)
	if place and is_instance_valid(d):
		var side := d.global_transform.basis.x
		var out := d.global_position + side * 1.5
		out.y = Critter.ground_y(out.x, out.z) + 0.15
		global_position = out
		if fling:
			global_position = out + Vector3(0, 1.2, 0)
			flying = true
			_blast_time = 2.0
			velocity = side * 4.5 + Vector3(0, 7.5, 0) - d.global_transform.basis.z * 2.0
			_squash = 1.35
			Sfx.play_on(self, "boing", 0.85)
			Game.shake.emit(0.45)
			Game.say("The wheel spits you out. Gran did mention that.")
	_was_floor = false


## The drill tells us the wheel has run away, or is letting go.
func wheel_event(what: String) -> void:
	if what == "tumble":
		Sfx.play_on(self, "whistle", 0.8)
		Game.say("WHOA. WHOA. WHOOOOA!")
	elif what == "fling":
		leave_wheel(true)


func _ride_wheel(delta: float) -> void:
	if not is_instance_valid(wheel) or global_position.distance_to(wheel.global_position) > 5.0 or Game.in_closet:
		leave_wheel(false, false)
		return
	var free := not Game.map_open and not Game.talking
	if free and Input.is_action_just_pressed("jump") and wheel.tumble_t <= 0.0:
		leave_wheel()
		return
	var push := 0.0
	var fast := false
	if free:
		push = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
		fast = push > 0.0 and Input.is_action_pressed("sprint")
	wheel_tick(push, fast, delta)
	camera.fov = lerpf(camera.fov, 65.0 + wheel.spin * 3.5, 4.0 * delta)
	_update_camera(delta)


## Feed the wheel your legs and stand on its floor.
func wheel_tick(push: float, fast: bool, delta: float) -> void:
	var sr := FX.stamina_step(stamina, fast, push > 0.0, winded, delta)
	stamina = sr["stamina"]
	winded = sr["winded"]
	wheel.push = push
	wheel.sprint = fast and not winded
	var pose := wheel.runner_pose()
	global_position = pose[0]
	var a: float = pose[1]
	var yaw := wheel.global_rotation.y
	_model.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -a)
	_model.position = Vector3.ZERO
	var speed := wheel.spin * DrillRules.RADIUS
	var want := "Idle"
	if wheel.tumble_t > 0.0:
		want = "Jump_Idle"
	elif speed > 3.0:
		want = "Running_A"
	elif speed > 0.4:
		want = "Walking_A"
	if _anim.current_animation != want:
		_anim.play(want, 0.15)
	_anim.speed_scale = clampf(speed / (3.6 if want == "Running_A" else 1.8), 0.7, 1.7) if want != "Idle" else 1.0
	face_yaw = yaw


var raft: RiverRaft = null   ## the river raft you are standing on


func board_raft(r: RiverRaft) -> bool:
	if raft != null or not _hang_ready():
		return false
	end_belly_slide(false)
	cancel_draw()
	flying = false
	_blast_time = 0.0
	raft = r
	r.set_rider(self)
	_hang_pose(true)
	velocity = Vector3.ZERO
	_squash = 0.8
	_yaw = float(r.boat["heading"]) + PI
	_pitch = -0.52
	_zoom = maxf(_zoom, 9.0)
	global_position = r.seat()
	Sfx.play_on(self, "creak", 1.1)
	return true


## Step ashore. `place` is false when something else is moving us (a load, an arrest).
## Returns false (and stays aboard) if the bank is too far to jump.
func leave_raft(place: bool = true) -> bool:
	if raft == null:
		return false
	var r := raft
	var shore := r.shore_spot() if is_instance_valid(r) else Vector3.INF
	if place and shore == Vector3.INF and is_instance_valid(r):
		Game.say("Too far to jump. Paddle nearer the bank.")
		return false
	raft = null
	if is_instance_valid(r):
		r.fishing.reset()
	_hang_pose(false)
	_model.basis = Basis(Vector3.UP, _model.rotation.y)
	_model.position = Vector3.ZERO
	velocity = Vector3.ZERO
	if is_instance_valid(r):
		r.set_rider(null)
	if place and shore != Vector3.INF:
		global_position = shore
		_squash = 0.75
		Sfx.play_on(self, "step_wood", 0.8)
	_was_floor = false
	return true


func _ride_raft(delta: float) -> void:
	if not is_instance_valid(raft) or global_position.distance_to(raft.seat()) > 5.0 or Game.in_closet:
		leave_raft(false)
		return
	var free := not Game.map_open and not Game.talking
	var helm := Vector2.ZERO
	var dig := false
	if free:
		helm = Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
			Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
		dig = Input.is_action_pressed("sprint")
		if Input.is_action_just_pressed("jump"):
			raft.toggle_sail()
	raft.fishing.held = free and Input.is_action_pressed("interact_click")
	raft.fishing.look = Vector2(-sin(_yaw), -cos(_yaw))
	raft_tick(helm, dig, delta)
	# The camera drifts round behind you while you are under way, or swings to follow a hooked fish.
	if raft.fishing.angler.on_line():
		var to: Vector2 = raft.fishing.angler.fish_pos - (raft.boat["pos"] as Vector2)
		_yaw = lerp_angle(_yaw, atan2(-to.x, -to.y), minf(1.0, 1.3 * delta))
	elif raft.fishing.angler.busy():
		pass
	elif raft.speed() > 0.6 and helm != Vector2.ZERO or raft.sail_up:
		_yaw = lerp_angle(_yaw, float(raft.boat["heading"]) + PI, minf(1.0, 1.1 * delta))
	camera.fov = lerpf(camera.fov, 65.0 + clampf(raft.speed() - 1.5, 0.0, 4.0) * 3.0, 3.0 * delta)
	_update_camera(delta)


## Work the paddle and stand on the deck. Tests call this directly.
func raft_tick(helm: Vector2, dig: bool, delta: float) -> void:
	var working := dig and helm != Vector2.ZERO
	var sr := FX.stamina_step(stamina, working, helm != Vector2.ZERO, winded, delta)
	stamina = sr["stamina"]
	winded = sr["winded"]
	raft.helm = helm
	raft.hard = working and not winded
	raft.step(delta)
	global_position = raft.seat()
	var yaw: float = raft.boat["heading"]
	var t: float = raft.boat["stroke"]
	var lean := 0.0
	var twist := 0.0
	if t >= 0.0:
		var u := t / RaftRules.stroke_len(raft.boat["hard"])
		lean = sin(clampf(u / 0.65, 0.0, 1.0) * PI) * (0.32 if raft.boat["hard"] else 0.18)
		twist = float(raft.boat["side"]) * lerpf(0.5, -0.25, clampf(u / 0.65, 0.0, 1.0))
	var a := raft.fishing.angler
	if a.busy():
		var aim: Vector2 = (a.fish_pos if a.on_line() else a.lure) - (raft.boat["pos"] as Vector2)
		if a.phase == RiverAngler.Phase.CHARGING:
			aim = raft.fishing.look
		twist = atan2(aim.x, aim.y) - yaw
		lean = -0.25 * a.fight.tension if a.on_line() else 0.0     # lean back against the pull
	_model.basis = Basis(Vector3.UP, yaw + twist) * Basis(Vector3.RIGHT, lean)
	_model.position = Vector3.ZERO
	_model.scale = Vector3(1.0, _squash, 1.0)
	_squash = lerpf(_squash, 1.0, minf(1.0, 6.0 * delta))
	if _anim.current_animation != "Idle":
		_anim.play("Idle", 0.2)
	face_yaw = yaw


var deep: MineRun = null   ## Gran's mine cart you are riding


func board_cart(line: MineRun) -> bool:
	if deep != null or not _hang_ready():
		return false
	end_belly_slide(false)
	cancel_draw()
	flying = false
	_blast_time = 0.0
	deep = line
	line.set_rider(self)
	_hang_pose(true)
	velocity = Vector3.ZERO
	_yaw = line.heading() + PI
	_pitch = -0.36
	_zoom = clampf(_zoom, 6.0, 8.0)
	global_position = line.seat()
	_pivot.global_position = global_position + Vector3(0, 1.4, 0)
	Sfx.play_on(self, "creak", 0.9)
	return true


## `place` is true at the bottom of the line; false when something else is moving us.
func leave_cart(place: bool = true) -> void:
	if deep == null:
		return
	var line := deep
	deep = null
	_hang_pose(false)
	_model.basis = Basis(Vector3.UP, _model.rotation.y)
	_model.position = Vector3.ZERO
	_model.scale = Vector3.ONE
	velocity = Vector3.ZERO
	if is_instance_valid(line):
		line.set_rider(null)
		if place:
			var side := Vector3(-cos(line.heading()), 0, sin(line.heading()))
			global_position = line.seat() - side * 1.8 + Vector3(0, 0.1, 0)
			_squash = 0.75
	_was_floor = false


func _ride_cart(delta: float) -> void:
	if not is_instance_valid(deep) or global_position.distance_to(deep.seat()) > 6.0 or Game.in_closet:
		leave_cart(false)
		return
	var free := not Game.map_open and not Game.talking
	var helm := Vector2.ZERO
	var duck := false
	if free:
		helm = Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
			Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
		duck = Input.is_action_pressed("crouch")
		if Input.is_action_just_pressed("jump"):
			deep.jump()
	cart_tick(helm, duck, delta)
	if deep == null:
		_update_camera(delta)
		return
	_yaw = lerp_angle(_yaw, deep.heading() + PI, minf(1.0, 3.5 * delta))
	camera.fov = lerpf(camera.fov, 65.0 + clampf(deep.run.v - 4.0, 0.0, 12.0) * 2.2, 4.0 * delta)
	_update_camera(delta)
	camera.rotation.z += deep.run.lean * 0.07 + deep.run.tip * signf(CartRun.sample(deep.run.s)["curve"]) * 0.16


## Ride along: stand in the tub, lean with it, tuck down for beams. Tests call this directly.
func cart_tick(helm: Vector2, duck: bool, delta: float) -> void:
	deep.helm = helm
	deep.ducking = duck
	deep.step(delta)
	if deep == null:
		return   # the bottom of the line put us off
	global_position = deep.seat()
	var yaw: float = deep.heading()
	_model.rotation = Vector3(0.45 if duck else 0.0, yaw, -deep.run.lean * 0.4)
	_model.scale.y = lerpf(_model.scale.y, 0.55 if duck else 1.0, minf(1.0, 18.0 * delta))
	if _anim.current_animation != "Idle":
		_anim.play("Idle", 0.15)


# ---------------------------------------------------------------- Gran's Bone-Shaker

const BIKE_SEAT := Vector3(0.0, 0.33, -0.2)   ## where the farmer's model origin sits on the frame
var bike_speed := 0.0
var bike_heading := 0.0
var bike_scripted := {}        ## tests and screenshots drive with this instead of the keyboard
var wheelie := {}
var wheelie_m := 0.0
var air_time := 0.0
var _hop_charge := -1.0
var _bike_climb := 0.0
var _bike_air := false
var _bike_lean := 0.0
var _bike_pitch := 0.0
var _bike_puff := 0.0
var _skel: Skeleton3D


func mount_bike(b: Bicycle) -> bool:
	if b == null or bike != null or not b.visible or not _hang_ready():
		return false
	end_belly_slide(false)
	_belly_w = 0.0
	cancel_draw()
	flying = false
	_blast_time = 0.0
	_flip = 0.0
	bike = b
	bike_speed = 0.0
	bike_heading = b.heading
	wheelie = BikeRules.new_wheelie()
	wheelie_m = 0.0
	air_time = 0.0
	_hop_charge = -1.0
	_bike_climb = 0.0
	_bike_air = false
	_bike_lean = 0.0
	_bike_pitch = 0.0
	global_position = Vector3(b.global_position.x, global_position.y, b.global_position.z)
	_ride_from = global_position
	velocity = Vector3.ZERO
	skidding = false
	in_cover = false
	_squash = 1.0
	_model.scale = Vector3.ONE
	_hang_pose(true)
	_yaw = bike_heading + PI
	_pitch = -0.34
	_zoom = maxf(_zoom, 7.5)
	if _anim.has_animation("Sit_Chair_Idle"):
		_anim.play("Sit_Chair_Idle")
		_anim.seek(0.0, true)
		_anim.pause()
	b.set_rider(self)
	_bike_place(0.0, 0.0, 0.0)
	Sfx.play_on(self, "creak", 1.5)
	b.ring()
	Game.say("W pedal, Shift stand up, Space hop, C wheelie, click for the bell, E to get off.")
	Game.hint_event.emit("drive")
	return true


## Step off (or be thrown off). `place` is false when something else is moving us.
func leave_bike(place: bool = true, thrown: bool = false) -> void:
	if bike == null:
		return
	var b := bike
	bike = null
	var fwd := Vector3(sin(bike_heading), 0, cos(bike_heading))
	var side := Vector3(fwd.z, 0, -fwd.x)
	_note_wheelie()
	_skel_reset()
	_model.transform = Transform3D(Basis(Vector3.UP, bike_heading), Vector3.ZERO)
	_anim.play("Idle")
	_on_tool_changed(Game.current_tool)
	if is_instance_valid(b) and b.rider == self:   # (a loaded save may have parked it already)
		var at := _ride_from if not place else global_position
		var wet := Game.water_depth(at)
		b.park(at if wet <= 0.01 else Bicycle.HOME, bike_heading)
	if not place:
		velocity = Vector3.ZERO
		return
	if thrown:
		# Over the handlebars: keep going while the bike stops.
		velocity = fwd * maxf(3.0, absf(bike_speed) * 0.55) + Vector3(0, 4.6, 0)
		_blast_time = 0.6
		_flip = TAU
		Sfx.play_on(self, "boing", 0.75)
		Sfx.play_on(self, "crunch", 1.3)
		Game.shake.emit(0.4)
		FX.hit_stop(get_tree(), 0.6)
	else:
		global_position += side * 0.75 + Vector3(0, 0.05, 0)
		velocity = fwd * bike_speed * 0.4
		_squash = 0.82
		Sfx.play_on(self, "step", 0.8)
	bike_speed = 0.0
	_was_floor = false


func _ride_bike(delta: float) -> void:
	if not is_instance_valid(bike) or bike.rider != self or Game.in_closet or gravity_scale < 1.0 or global_position.distance_to(_ride_from) > 2.5:
		leave_bike(false)   # teleported (arrest, launch) or the bike is gone
		return
	var quiet := Game.talking or Game.building or Game.map_open
	var inp := {"pedal": 0.0, "brake": 0.0, "steer": 0.0, "sprint": false, "jump": false, "wheelie": false}
	if not bike_scripted.is_empty():
		inp.merge(bike_scripted, true)
	elif not quiet:
		inp["pedal"] = Input.get_action_strength("move_forward")
		inp["brake"] = Input.get_action_strength("move_back")
		inp["steer"] = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
		inp["sprint"] = Input.is_action_pressed("sprint")
		inp["jump"] = Input.is_action_pressed("jump")
		inp["wheelie"] = Input.is_action_pressed("crouch")
	bike_tick(inp, delta)
	if bike == null:
		return
	if absf(bike_speed) > 1.5:
		_yaw = lerp_angle(_yaw, bike_heading + PI, minf(1.0, (1.0 + absf(bike_speed) * 0.12) * delta))
	var fov_want := 65.0 + clampf(absf(bike_speed) - 5.0, 0.0, 12.0) * 1.7
	camera.fov = lerpf(camera.fov, fov_want, 4.0 * delta)
	_update_camera(delta)
	target = null


## One physics step in the saddle.
func bike_tick(inp: Dictionary, delta: float) -> void:
	var b := bike
	_drench_tick(delta)
	_mud_tick(delta)
	var pedal := float(inp["pedal"])
	var brake := float(inp["brake"])
	var steer := float(inp["steer"])
	var on_floor := is_on_floor()
	var in_wheelie := float(wheelie["angle"]) > 0.02 or bool(inp["wheelie"])
	var sr := FX.stamina_step(stamina, bool(inp["sprint"]), pedal > 0.0, winded, delta)
	stamina = FX.rested_stamina(stamina, sr["stamina"], Game.rested)
	winded = sr["winded"]
	var standing: bool = sr["sprinting"]
	var fwd := Vector3(sin(bike_heading), 0, cos(bike_heading))
	var here := global_position
	var ground := Terrain.height_at(here.x, here.z)
	var slope := 0.0
	if on_floor and absf(here.y - ground) < 0.5:
		var a := here + fwd * 0.9
		var c := here - fwd * 0.9
		slope = BikeRules.grade(Terrain.height_at(a.x, a.z), Terrain.height_at(c.x, c.z), 1.8)
	var on_road := Sfx.surface_at(here) == "road"
	var wet := Game.ground_wet
	if on_floor:
		var load_mult := FX.carry_speed_mult(Game.carry_weight(), Game.carry_free() + (15.0 if b.has_basket() else 0.0))
		bike_speed = BikeRules.step_speed(bike_speed, pedal, brake, standing, slope, on_road, wet,
			load_mult * FoodBuffs.speed_mult(Game.buffs), delta)
	if Game.water_depth(here) > 0.01 or here.y < Terrain.WATER_LEVEL + 0.3:
		bike_speed = move_toward(bike_speed, 0.0, 4.0 * delta)
	var rate := BikeRules.turn_rate(steer, bike_speed) * (1.0 if on_floor else 0.45)
	if float(wheelie["angle"]) > 0.15:
		rate *= 0.4
	bike_heading = wrapf(bike_heading + rate * delta, -PI, PI)
	fwd = Vector3(sin(bike_heading), 0, cos(bike_heading))

	# Bunny hop: hold to crouch over the bars, let go to spring.
	var held := bool(inp["jump"])
	if on_floor:
		if held:
			_hop_charge = maxf(_hop_charge, 0.0) + delta
		elif _hop_charge >= 0.0:
			velocity.y = BikeRules.hop_speed(_hop_charge) * (1.15 if Game.count("spring_boots") > 0 else 1.0)
			_hop_charge = -1.0
			on_floor = false
			_bike_climb = 0.0
			b.bump(-2.5)
			Sfx.play_on(self, "swish", 1.3)
			FX.burst(self, global_position + Vector3(0, 0.08, 0), Color(0.78, 0.7, 0.55), 7, 0.1, 1.8, -2.0, "sphere", 90.0)
	elif not held:
		_hop_charge = -1.0
	if not on_floor:
		velocity.y -= gravity * delta
		if b.has_wings() and held and velocity.y < BikeRules.WING_FALL:
			velocity.y = BikeRules.WING_FALL
	velocity.x = fwd.x * bike_speed
	velocity.z = fwd.z * bike_speed
	var before_y := global_position.y
	var wanted := bike_speed
	move_and_slide()
	_push_bodies()
	_ride_from = global_position

	var landed := is_on_floor()
	if landed:
		var climb := (global_position.y - before_y) / maxf(delta, 0.001)
		_bike_climb = maxf(clampf(climb, 0.0, 4.5), _bike_climb - 7.0 * delta)   # remember the ramp over its rounded lip
	elif not _bike_air and velocity.y <= 0.1:
		var up := BikeRules.launch_speed(_bike_climb)
		if up > 0.0:
			velocity.y = up   # off the lip of the ramp
			Sfx.play_on(self, "swish", 0.9)
		_bike_climb = 0.0
	if not landed:
		air_time += delta
		_bike_air = true
	elif _bike_air:
		_bike_air = false
		_bike_land(delta)
		if bike == null:
			return

	# Walls: a gentle nudge slows you, a proper wallop sends you over the bars.
	if is_on_wall():
		var n := get_wall_normal()
		var into := -Vector3(n.x, 0, n.z).normalized().dot(fwd) * signf(wanted)
		if into > 0.75 and absf(wanted) > BikeRules.CRASH_SPEED:
			leave_bike(true, true)
			Game.say("The bicycle stopped. You did not.")
			return
		if into > 0.3:
			var real := get_real_velocity()
			bike_speed = Vector2(real.x, real.z).dot(Vector2(fwd.x, fwd.z))
			b.bump(absf(wanted - bike_speed))

	# Wheelie: pull the bars, then keep her balanced with pedal and brake.
	var pulling := bool(inp["wheelie"]) and landed and bike_speed > BikeRules.WHEELIE_MIN_SPEED
	var res := BikeRules.wheelie_step(wheelie, pulling, pedal - brake, delta)
	if res == "over":
		_note_wheelie()
		wheelie = BikeRules.new_wheelie()
		leave_bike(true, true)
		velocity = -fwd * 2.0 + Vector3(0, 3.5, 0)
		Game.say("Too far! You sit down at some speed.")
		return
	if float(wheelie["angle"]) > 0.25:
		wheelie_m += absf(bike_speed) * delta
		stamina = minf(FX.STAMINA_MAX, stamina + BikeRules.daring_breath(0.0, absf(bike_speed) * delta))
		_bike_puff -= delta
		if _bike_puff <= 0.0:
			_bike_puff = 0.09
			FX.burst(self, global_position - fwd * 0.5 + Vector3(0, 0.06, 0), Color(1.0, 0.8, 0.35), 4, 0.04, 2.2, -8.0, "box", 50.0, true)
	elif wheelie_m > 0.0 and res == "down":
		_note_wheelie()
		b.bump(2.0)
		Sfx.play_on(self, "thud", 1.5)

	# Skids, grass flicks and the sprint rock from side to side.
	_bike_puff -= delta
	var braking := brake > 0.0 and bike_speed > 5.0 and landed
	if braking and not skidding:
		Sfx.play_on(self, "skid", 1.2)
	skidding = braking
	if landed and _bike_puff <= 0.0 and (braking or absf(bike_speed) > 7.0) and not on_road:
		_bike_puff = 0.07
		FX.burst(self, global_position - fwd * 0.55 + Vector3(0, 0.08, 0), Color(0.5, 0.38, 0.24) if wet > 0.25 else Color(0.78, 0.7, 0.55),
			6 if braking else 2, 0.08, 2.4 if braking else 1.2, -5.0, "box" if wet > 0.25 else "sphere", 60.0)
	_bike_lean = lerpf(_bike_lean, BikeRules.lean(rate, bike_speed), minf(1.0, 9.0 * delta))
	var rock := sin(b.crank_angle) * 0.1 if standing and landed else 0.0
	var tilt := atan(slope) if landed else clampf(velocity.y * 0.05, -0.3, 0.35)
	_bike_pitch = lerpf(_bike_pitch, tilt, minf(1.0, (12.0 if landed else 4.0) * delta))
	b.ride_pose(global_position, bike_heading, _bike_lean + rock, float(wheelie["angle"]), _bike_pitch,
		steer, pedal if landed else 0.0, bike_speed, landed, delta)
	_bike_place(1.0 if standing else 0.0, clampf(_hop_charge / BikeRules.HOP_CHARGE, 0.0, 1.0), steer)
	_dust.emitting = false


func _bike_land(_delta: float) -> void:
	var fall := -_last_vy
	if air_time > 0.2:
		bike.bump(clampf(air_time * 4.0, 1.0, 5.0))
		Sfx.play_on(self, "thud", 0.8)
		FX.burst(self, global_position + Vector3(0, 0.05, 0), Color(0.78, 0.7, 0.55), 14, 0.12, 2.8, -2.0, "sphere", 90.0)
		Game.shake.emit(clampf(air_time * 0.2, 0.08, 0.35))
	if air_time > 0.7:
		stamina = minf(FX.STAMINA_MAX, stamina + BikeRules.daring_breath(air_time, 0.0))
		var record := air_time > bike.best_air
		bike.best_air = maxf(bike.best_air, air_time)
		Game.say("AIR TIME %.1f s%s" % [air_time, "  A new record!" if record else ""])
		Sfx.play_on(self, "happy", 1.2)
	if float(wheelie["angle"]) < 0.05 and fall > 12.0:
		air_time = 0.0
		leave_bike(true, true)
		return
	stomp_puddle(fall)
	air_time = 0.0


func _note_wheelie() -> void:
	if wheelie_m > 3.0 and is_instance_valid(bike if bike != null else get_tree().get_first_node_in_group("bicycle")):
		var b := (bike if bike != null else get_tree().get_first_node_in_group("bicycle")) as Bicycle
		var record := wheelie_m > b.best_wheelie
		b.best_wheelie = maxf(b.best_wheelie, wheelie_m)
		Game.say("Wheelie: %.0f m%s" % [wheelie_m, "  A new record!" if record else ""])
		if record:
			Sfx.play_on(self, "happy", 1.3)
	wheelie_m = 0.0


## Sit the farmer on the frame and put his hands and feet where they belong.
func _bike_place(stand: float, crouch: float, steer: float) -> void:
	if bike == null:
		return
	_last_vy = velocity.y
	var lift := Vector3(0, 0.09 * stand - 0.03 * crouch, 0.07 * stand)
	_model.global_transform = bike.frame.global_transform * Transform3D(Basis(), BIKE_SEAT + lift)
	_skel_pose(lift, 0.42 + 0.22 * stand + 0.25 * crouch, steer)


func _skeleton() -> Skeleton3D:
	if _skel == null:
		var found := _model.find_children("*", "Skeleton3D", true, false)
		_skel = found[0] if not found.is_empty() else null
	return _skel


func _skel_reset() -> void:
	var sk := _skeleton()
	if sk != null:
		sk.reset_bone_poses()


## Point a bone (whose +Y runs along the limb) from `at` toward `to`, in skeleton space.
func _aim_bone(sk: Skeleton3D, bone: int, at: Vector3, to: Vector3) -> void:
	var rest := sk.get_bone_global_rest(bone).basis.orthonormalized()
	var turn := Quaternion(rest.y.normalized(), (to - at).normalized())
	sk.set_bone_global_pose(bone, Transform3D(Basis(turn) * rest, at))


func _skel_pose(lift: Vector3, lean: float, steer: float) -> void:
	var sk := _skeleton()
	if sk == null or bike == null:
		return
	var spine := sk.find_bone("spine")
	if spine < 0:
		return
	var at := sk.get_bone_global_pose(spine).origin
	sk.set_bone_global_pose(spine, Transform3D(Basis(Vector3.RIGHT, lean) * sk.get_bone_global_rest(spine).basis, at))
	var head := sk.find_bone("head")
	if head >= 0:   # eyes on the road
		sk.set_bone_global_pose(head, Transform3D(Basis(Vector3.RIGHT, lean * 0.25), sk.get_bone_global_pose(head).origin))
	# frame space -> skeleton space
	var to_skel := (sk.global_transform.affine_inverse() * bike.frame.global_transform)
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		var a := bike.crank_angle + (0.0 if side == "l" else PI)
		# matches the crank node: +X pedal starts at +Y and turns about X
		var pedal := Bicycle.CRANK + Vector3(0.12 * s, cos(a) * Bicycle.CRANK_R, sin(a) * Bicycle.CRANK_R)
		_reach(sk, "upperleg." + side, "lowerleg." + side, "foot." + side, to_skel * (pedal + Vector3(0, 0.07, -0.02)), Vector3(0.12 * s, 0.1, 1.0))
		var foot := sk.find_bone("foot." + side)
		if foot >= 0:
			sk.set_bone_global_pose(foot, Transform3D(sk.get_bone_global_rest(foot).basis, sk.get_bone_global_pose(foot).origin))
		var grip := Bicycle.BARS + Vector3(Bicycle.GRIP_X * s, 0.01, -0.01 - steer * 0.05 * s)
		_reach(sk, "upperarm." + side, "lowerarm." + side, "hand." + side, to_skel * grip, Vector3(0.8 * s, -1.0, -0.3))


func _reach(sk: Skeleton3D, upper: String, lower: String, end: String, target_pos: Vector3, pole: Vector3) -> void:
	var u := sk.find_bone(upper)
	var l := sk.find_bone(lower)
	var e := sk.find_bone(end)
	if u < 0 or l < 0 or e < 0:
		return
	var len_u := sk.get_bone_global_rest(u).origin.distance_to(sk.get_bone_global_rest(l).origin)
	var len_l := sk.get_bone_global_rest(l).origin.distance_to(sk.get_bone_global_rest(e).origin)
	var root := sk.get_bone_global_pose(u).origin
	var mid := BikeRules.bend_joint(root, target_pos, len_u, len_l, pole)
	_aim_bone(sk, u, root, mid)
	_aim_bone(sk, l, mid, mid + (target_pos - mid).normalized() * len_l)


# ---------------------------------------------------------------- old stumps (run 101)

var stump_scripted := -1      ## screenshot runs and tests: 1 heave, 0 let go, -1 read the buttons
var _lever: Node3D


func _heave_held() -> bool:
	if stump_scripted >= 0:
		return stump_scripted == 1
	return Input.is_action_pressed("interact") or Input.is_action_pressed("interact_click") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func grab_stump(s: BackStump) -> bool:
	if s == null or s.out or stump != null or not is_on_foot_and_free() or Game.in_closet or gravity_scale < 1.0:
		return false
	stump = s
	s.take_hold(global_position)
	velocity = Vector3.ZERO
	var held: Node3D = _hand_items.get(Game.current_tool)
	if held != null:
		held.visible = false
	if Game.count("grub_lever") > 0:
		if _lever == null:
			_lever = _make_lever()
			add_child(_lever)
		_lever.visible = true
	Sfx.play_on(self, "creak", 0.8)
	return true


func release_stump() -> void:
	if stump == null:
		return
	if is_instance_valid(stump):
		stump.heave = StumpRules.fresh()
	stump = null
	if _arm_ik != null:
		_arm_ik.grip = 0.0
	_pad_rumble(Vector2.ZERO, 0.0)
	_model.rotation.x = 0.0
	_model.position = Vector3.ZERO
	if _lever != null:
		_lever.visible = false
	_on_tool_changed(Game.current_tool)


## Gran's Grubbing Lever: an iron-shod pole jammed under the stump, over a stone to pivot on.
func _make_lever() -> Node3D:
	var n := Node3D.new()
	var pole := Art.cylinder(0.045, 0.055, 1.7, Art.WOOD, 7)
	pole.name = "Pole"
	pole.position.z = 0.1
	pole.rotation.x = PI * 0.5
	n.add_child(pole)
	var shoe := Art.cylinder(0.02, 0.075, 0.24, Color(0.82, 0.5, 0.3), 7)
	shoe.position.z = 0.98
	shoe.rotation.x = PI * 0.5
	n.add_child(shoe)
	var rock := Art.sphere(0.14, Color(0.6, 0.6, 0.64), 4, 6)
	rock.position = Vector3(0, -0.14, 0.45)
	n.add_child(rock)
	return n


func _ride_stump(delta: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var s := stump
	if not is_instance_valid(s) or s.out or Game.in_closet or Game.talking or gravity_scale < 1.0 or move.length() > 0.5 \
			or Input.is_action_just_pressed("jump") or global_position.distance_to(s.global_position) > 3.0 or float(s.heave["since"]) > StumpRules.LET_GO:
		release_stump()
		return
	var lever := Game.count("grub_lever") > 0
	var held := _heave_held()
	var ev := s.pull(held, lever, delta)
	if not held:   # get your breath back between heaves
		stamina = FX.stamina_step(stamina, false, false, winded, delta)["stamina"]
	var t: float = s.heave["tension"]
	if held:
		stamina = maxf(0.0, stamina - delta * (9.0 if lever else 18.0) * t * FoodBuffs.stamina_drain_mult(Game.buffs))
	if ev["slipped"] or (held and stamina <= 0.0):
		_stump_slip(s)
		_pad_rumble(Vector2(0.2, 1.0), 0.25)
		return
	if ev["out"]:
		release_stump()
		_squash = 0.7
		_pad_rumble(Vector2(0.6, 1.0), 0.45)
		return
	_stump_hands(s, held, delta)
	if ev["snapped"] >= 0:
		_pad_rumble(Vector2(0.5, 1.0), 0.2)
		_rumble_t = 0.2
	else:
		_rumble_t -= delta
		if _rumble_t <= 0.0:
			_rumble_t = 0.08
			_pad_rumble(StumpRules.rumble(t, s.heave["strain"], held), 0.12)
	# Boots planted, leaning back against it.
	var at := s.stand_point()
	var go := at - global_position
	velocity = Vector3(go.x * 10.0, velocity.y - gravity * delta, go.z * 10.0)
	move_and_slide()
	var face := s.global_position - global_position
	_model.rotation.y = atan2(face.x, face.z)
	_model.rotation.x = lerpf(_model.rotation.x, -0.5 * t + (0.12 if held else 0.18), 12.0 * delta)
	var shiver := sin(Time.get_ticks_msec() * 0.05) * 0.025 * clampf(float(s.heave["strain"]) / StumpRules.SLIP, 0.0, 1.0)
	# Short arms: the body (not the collider) steps in so the hands meet the wood.
	_model.position = global_basis.inverse() * (s.pull_dir * -0.28) + Vector3(shiver, 0, 0)
	_squash = lerpf(_squash, 1.0 - 0.12 * t, 10.0 * delta)
	_model.scale.y = _squash
	if _anim.current_animation != "Idle":
		_anim.play("Idle", 0.15)
	crouching = false
	if _lever != null and _lever.visible:
		_lever.global_position = s.global_position + s.pull_dir * 0.65 + Vector3(0, 0.42 + 0.0, 0)
		_lever.look_at(s.global_position + Vector3(0, 0.12, 0), Vector3.UP, true)
		_lever.rotation.x += t * 0.25


## Run 108: hands stay on the lip of the stump (loosely while it rocks), sweat flies near slipping.
func _stump_hands(s: BackStump, held: bool, delta: float) -> void:
	if _arm_ik == null:
		_arm_ik = ArmReach.on(_model)
	if _arm_ik != null:
		_arm_ik.target_l = s.grip_point(1.0)
		_arm_ik.target_r = s.grip_point(-1.0)
		_arm_ik.grip = move_toward(_arm_ik.grip, 1.0 if held else 0.7, delta * 8.0)
	_sweat_t -= delta
	if held and float(s.heave["strain"]) > 0.25 and _sweat_t <= 0.0:
		_sweat_t = 0.22
		FX.burst(self, global_position + Vector3(0, 1.75, 0), Color(0.65, 0.85, 1.0), 3, 0.05, 2.2, -9.0, "sphere", 80.0)


## run 131: goat-tow yanks buzz the pad (called by the towed boulder, trunk and stump).
func tow_rumble(j: float) -> void:
	_pad_rumble(TowRules.yank_rumble(j), TowRules.yank_rumble_time(j))
	# run 134: the goat complains about a hard yank (not more than once every 1.2 s)
	var pitch := TowRules.strain_bleat(j, _strain_bleat_cd)
	if pitch > 0.0 and mount != null:
		_strain_bleat_cd = 1.2
		Sfx.play_on(mount, "bleat", pitch)


var _strain_bleat_cd := 0.0


func _pad_rumble(amount: Vector2, seconds: float) -> void:
	for pad in Input.get_connected_joypads():
		if amount == Vector2.ZERO:
			Input.stop_joy_vibration(pad)
		else:
			Input.start_joy_vibration(pad, amount.x, amount.y, seconds)


func _stump_slip(s: BackStump) -> void:
	var back := s.pull_dir
	release_stump()
	velocity = back * 4.5 + Vector3(0, 2.5, 0)
	move_and_slide()
	_squash = 0.55
	Sfx.play_on(self, "thud", 1.2)
	FX.burst(self, global_position + Vector3(0, 0.15, 0), Color(0.72, 0.6, 0.42, 0.8), 8, 0.16, 1.8, -1.0, "sphere", 90.0)
	Game.shake.emit(0.2)
	Game.say("Your grip slips. Oof, straight onto your backside. Let go and rock it instead!")
