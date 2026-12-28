class_name WoodLog
extends RigidBody3D
## A physical pick-up (log, later stones/ore): pops out of a felled tree, bounces,
## then magnets to the player when close and adds its item to the inventory.

const MAGNET_RANGE := 2.6
const COLLECT_RANGE := 0.75
const ARM_TIME := 0.7   ## seconds before it can be picked up (lets it pop and land)
const LIFETIME := 240.0

var item_id := "wood"
var chunk_color := Color(0, 0, 0, 0)   ## alpha 0 = a wooden log; otherwise a small rock chunk of this colour
var amount := 1
var catch_cm := 0          ## length of a fished-up catch (0 = not from the rod)
var _flop := 0.5
var age := 0.0
var game: GameState
var _collected := false
var carried := false       ## a helpful chicken has it: no physics, no collecting
var _magnet := false
var barrow_cd := 0.0     ## just tipped out of the wheelbarrow: it will not hop back in yet
var tidy_after := 0.0    ## > 0: yours already (fresh off the workbench); pockets itself after this long
var _prev_vy := 0.0
var _trail_t := 0.0
static var combo := 0
static var last_pick := -10.0


## Pure helper (tested): should a pickup at `dist` and `age` be magnetised / collected?
static func state_for(dist: float, age_s: float, magnet_range: float = MAGNET_RANGE) -> String:
	if age_s < ARM_TIME:
		return "wait"
	if dist <= COLLECT_RANGE:
		return "collect"
	if dist <= magnet_range:
		return "magnet"
	return "idle"


## Pure (tested): magnet pull speed. Goods hesitate at the edge of reach, then accelerate hard
## as they close in, so pick-ups feel sucked in rather than dragged (base 7 m/s at mid range).
static func magnet_pull(dist: float, magnet_range: float) -> float:
	var near := 1.0 - clampf(dist / maxf(magnet_range, 0.1), 0.0, 1.0)
	return lerpf(4.5, 11.0, near * near)


## Pure (tested): spin rate (rad/s) of a goods item being sucked in; it winds up as it closes.
static func magnet_spin(dist: float, magnet_range: float) -> float:
	var near := 1.0 - clampf(dist / maxf(magnet_range, 0.1), 0.0, 1.0)
	return lerpf(1.5, 14.0, near * near)


## Pure (tested): seconds between sparkle motes shed by a goods item being sucked in; the nearer
## it is, the faster it sheds, so the pull leaves a comet tail.
static func magnet_trail_gap(dist: float, magnet_range: float) -> float:
	var near := 1.0 - clampf(dist / maxf(magnet_range, 0.1), 0.0, 1.0)
	return lerpf(0.14, 0.035, near)


## Pure (tested): with the axe equipped a plain log waits to be chopped instead of flying to you.
static func wants_chop(id: String, tool: int) -> bool:
	return id == "wood" and tool == GameState.Tool.AXE


## Pure (tested): contact-shadow scale and opacity for a pickup `h` metres above the ground.
static func shadow_for(h: float) -> Vector2:
	var t := clampf(h / 3.0, 0.0, 1.0)
	return Vector2(lerpf(1.0, 0.45, t), lerpf(1.0, 0.25, t))


## Pure (tested): where a dropped item lands; a toss ahead of the player, up a bit.
static func toss_dir(facing_y: float) -> Vector3:
	return Vector3(sin(facing_y), 0.0, cos(facing_y)) * 2.4


var _shadow: MeshInstance3D
var _glint_t := 0.0
var _beam: MeshInstance3D = null
const BEAM_SHADER := preload("res://scripts/shaders/loot_beam.gdshader")


func _ready() -> void:
	add_to_group("pickup")
	_shadow = Critter.blob_shadow(0.3)
	_shadow.top_level = true
	add_child(_shadow)
	mass = 2.0
	linear_damp = 0.4
	angular_damp = 1.2
	var phys := PhysicsMaterial.new()
	phys.bounce = 0.35
	phys.friction = 0.8
	physics_material_override = phys
	if FishModel.has_model(item_id):
		_build_catch()
		return
	if CropModel.is_crop(item_id):
		_build_produce()
		return
	if item_id == "egg":
		_build_egg()
		return
	if item_id == "mayor_coins":
		_build_coin_bag()
		return
	if item_id == "golden_dentures":
		_build_dentures()
		return
	if item_id == "polished_gem":
		chunk_color = Color(0.45, 0.85, 1.0)
	if item_id == ThunderEgg.ID:
		_build_thunder_egg()
		return
	if ThunderEgg.SPECIMENS.has(item_id):
		_build_specimen()
		return
	if item_id == "flour":
		_build_flour_sack()
		return
	if item_id in ["roast_turnip", "roast_carrot", "roast_tomato"]:
		_build_roast_veg()
		return
	if item_id in ["raw_pie", "veggie_pie", "golden_pie"]:
		_build_pie()
		return
	if item_id in ["truffle_omelette", "truffle_souffle"]:
		_build_omelette()
		return
	if item_id.begins_with("stew_"):
		_build_stew_bowl()
		return
	if item_id in ["loaf", "golden_loaf", "charcoal_loaf", "buttered_bread"]:
		_build_loaf()
		return
	if item_id in ["crumbly_cheese", "goat_cheese", "prize_wheel"]:
		_build_wheel()
		return
	if item_id == "butter":
		_build_butter()
		return
	if item_id in ["buttermilk", "cow_milk", "goat_milk", "tomato_juice", "pickled_carrot", "pickled_turnip", "tomato_jam", "tomato_jam_reserve", "carrot_chutney", "carrot_chutney_reserve", "turnip_relish", "turnip_relish_reserve", "tree_sap", "tree_syrup"]:
		_build_bottle()
		return
	if item_id == "hay":
		_build_hay()
		return
	if item_id == "firewood" or item_id == "dry_firewood":
		_build_firewood()
		return
	if item_id == "apple" or item_id == "pinecone":
		_build_fruit()
		return
	if item_id == "honeycomb":
		_build_honeycomb()
		return
	if item_id == "sunmint":
		_build_herb()
		return
	if item_id == "worm":
		_build_worm()
		return
	if item_id == "truffle" or item_id == "golden_truffle":
		_build_truffle()
		return
	if item_id == "boar_bristle":
		_build_bristle()
		return
	if item_id == "plunger_arrow":
		_build_loose_arrow()
		return
	if item_id == "antler":
		_build_antler()
		return
	if item_id == "sporecap" or item_id == "toasted_cap":
		_build_cap_slice()
		return
	if item_id == "glowspore" or item_id == "golden_spore":
		_build_spore()
		return
	if item_id == "deer_hide":
		_build_hide()
		return
	if item_id == "venison" or item_id == "roast_venison":
		_build_drumstick()
		return
	if BuildWorld.PIECES.has(item_id):
		_build_bundle()
		return
	if chunk_color.a > 0.0:
		_build_chunk()
		return
	if item_id == "plank":
		_build_plank()
		return
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.16
	cyl.height = 0.8
	cs.shape = cyl
	add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.17
	cm.height = 0.8
	cm.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Art.WOOD
	mat.roughness = 1.0
	cm.material = mat
	mi.mesh = cm
	add_child(mi)
	# Pale end-cap rings read as cut wood.
	for s in [-1.0, 1.0]:
		var cap := MeshInstance3D.new()
		var d := CylinderMesh.new()
		d.top_radius = 0.15
		d.bottom_radius = 0.15
		d.height = 0.02
		d.radial_segments = 8
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = Art.WOOD.lightened(0.4)
		d.material = m2
		cap.mesh = d
		cap.position.y = 0.4 * s
		add_child(cap)


## A fished-up catch: the real shape, sized by its length.
func _build_catch() -> void:
	mass = 0.7
	angular_damp = 2.5
	var sc := FishModel.scale_for(catch_cm if catch_cm > 0 else Fishing.size_for(item_id, 0.5))
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.55, 0.26, 0.2) * sc
	cs.shape = bx
	add_child(cs)
	var model := FishModel.build(item_id)
	model.scale = Vector3.ONE * sc
	add_child(model)


## Pure (tested): only living fish flop; boots and hats just sit there dripping.
static func flops(id: String) -> bool:
	return FishModel.has_model(id) and not id in Fishing.JUNK


## A fish out of water slaps about every half second.
func _flop_tick(delta: float) -> void:
	_flop -= delta
	if _flop > 0.0 or age < 0.2 or absf(linear_velocity.y) > 0.35:
		return
	_flop = randf_range(0.35, 0.75)
	apply_central_impulse(Vector3(randf_range(-0.5, 0.5), randf_range(1.8, 2.8), randf_range(-0.5, 0.5)) * mass)
	apply_torque_impulse((global_basis.x * randf_range(-1.0, 1.0) + Vector3.UP * randf_range(-0.5, 0.5)) * 0.16)
	FX.burst(self, global_position, Color(0.75, 0.92, 1.0), 4, 0.04, 1.6, -7.0, "sphere", 70.0)
	Sfx.play_on(self, "step_wood", randf_range(1.5, 2.1))


## ---- Wriggly Worm (run 92): a live pick-up from the Compost Bin. It crawls off,
## away from you if you come close, and burrows back into the soil if you leave it too long.
const WORM_SPEED := 0.22        ## m/s inching along the ground
const WORM_FLEE := 0.42         ## m/s when it feels footsteps
const WORM_SHY := 4.5           ## metres: closer than this and it heads away from you
const WORM_ESCAPE := 24.0       ## seconds lying about before it burrows off for good
const WORM_SHADER := preload("res://scripts/shaders/worm.gdshader")
var _worm_mat: ShaderMaterial = null
var _worm_rest := 0.0
var _worm_turn := 0.0
var _worm_dir := Vector3.FORWARD
var _worm_sink := -1.0


## Pure (tested): what a loose worm does. `dist` to the farmer, `rest` seconds on the ground.
static func worm_action(dist: float, rest: float) -> String:
	if rest >= WORM_ESCAPE:
		return "burrow"
	if dist < WORM_SHY:
		return "flee"
	return "crawl"


## Pure (tested): direction a worm crawls; away from the farmer when fleeing.
static func worm_heading(action: String, from_farmer: Vector3, wander: Vector3) -> Vector3:
	var flat := Vector3(from_farmer.x, 0.0, from_farmer.z)
	if action == "flee" and flat.length() > 0.01:
		return (flat.normalized() * 0.8 + Vector3(wander.x, 0, wander.z) * 0.2).normalized()
	var w := Vector3(wander.x, 0, wander.z)
	return w.normalized() if w.length() > 0.01 else Vector3.FORWARD


func _build_worm() -> void:
	mass = 0.15
	angular_damp = 4.0
	linear_damp = 1.2
	continuous_cd = true          # thin and light: don't let it slip through the ground
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.1, 0.1, 0.3)
	cs.shape = bx
	add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.026
	cm.bottom_radius = 0.026
	cm.height = 0.34
	cm.radial_segments = 8
	cm.rings = 24
	mi.mesh = cm
	_worm_mat = ShaderMaterial.new()
	_worm_mat.shader = WORM_SHADER
	_worm_mat.set_shader_parameter("seed", randf())
	_worm_mat.set_shader_parameter("length_m", 0.34)
	mi.material_override = _worm_mat
	mi.rotation.x = PI * 0.5      # body along +Z, head forward
	mi.position.y = -0.005
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var a := randf() * TAU
	_worm_dir = Vector3(sin(a), 0, cos(a))


## Settled on the ground: inch along, flee footsteps, or burrow away for good.
func _worm_tick(delta: float, to_farmer: Vector3) -> void:
	if _worm_sink >= 0.0:
		_worm_sink += delta
		freeze = true
		global_position.y -= delta * 0.18
		if _worm_mat != null:
			_worm_mat.set_shader_parameter("wiggle", 2.2)
		if _worm_sink > 1.1:
			queue_free()
		return
	if absf(linear_velocity.y) > 0.6 or age < ARM_TIME:
		return
	if not lock_rotation:          # lie flat once landed, so it crawls instead of tumbling
		lock_rotation = true
		angular_velocity = Vector3.ZERO
	_worm_rest += delta
	_worm_turn -= delta
	if _worm_turn <= 0.0:
		_worm_turn = randf_range(1.2, 2.6)
		var a := randf_range(-0.9, 0.9)
		_worm_dir = _worm_dir.rotated(Vector3.UP, a)
	var act := worm_action(to_farmer.length(), _worm_rest)
	if act == "burrow":
		_worm_sink = 0.0
		FX.burst(self, global_position, Color(0.32, 0.22, 0.12), 8, 0.05, 1.2, -6.0, "box", 60.0)
		Sfx.play_on(self, "rustle", 1.7)
		return
	var dir := worm_heading(act, -to_farmer, _worm_dir)
	_worm_dir = _worm_dir.lerp(dir, minf(1.0, delta * 3.0)).normalized()
	var spd := WORM_FLEE if act == "flee" else WORM_SPEED
	# inchworm pulses: the speed comes in squeezes, matching the shader's ring wave
	spd *= 0.55 + 0.45 * absf(sin(age * 5.0))
	linear_velocity.x = _worm_dir.x * spd
	linear_velocity.z = _worm_dir.z * spd
	rotation = Vector3(0, atan2(_worm_dir.x, _worm_dir.z), 0)
	if _worm_mat != null:
		_worm_mat.set_shader_parameter("wiggle", 1.6 if act == "flee" else 1.0)


## A real vegetable you can see lying on the ground.
func _build_produce() -> void:
	mass = 0.6
	angular_damp = 3.5
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.34, 0.3, 0.34)
	cs.shape = bx
	add_child(cs)
	var veg := CropModel.produce(item_id)
	veg.scale = Vector3.ONE * 0.85
	add_child(veg)


## A fallen build piece: its timbers (or stones) tied into a bundle you can carry off.
func _build_bundle() -> void:
	mass = 2.5
	angular_damp = 2.5
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.7, 0.28, 0.42)
	cs.shape = bx
	add_child(cs)
	var stone := item_id == "stone_wall"
	for k in 6:
		var at := Vector3(0.02 * (k % 3) - 0.02, -0.06 if k < 3 else 0.06, (k % 3 - 1) * 0.13)
		BuildKit.board(self, Vector3(0.7 - 0.05 * (k % 2), 0.11, 0.12), at, chunk_color.lightened(0.09 * (k % 3) - 0.06), BuildKit.STONE_SURFACE if stone else BuildKit.WOOD_SURFACE)
	for x in [-0.2, 0.2]:
		add_child(Art.box(Vector3(0.05, 0.27, 0.43), Color(0.85, 0.72, 0.45)))
		(get_child(get_child_count() - 1) as Node3D).position.x = x


## A real egg: speckled, egg-shaped, and it wobbles about as it rolls.
func _build_egg() -> void:
	mass = 0.2
	angular_damp = 2.2
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.095
	cap.height = 0.26
	cs.shape = cap
	add_child(cs)
	add_child(NestSpot.egg_mesh(1.4))


## A fat little hessian sack of flour with a tied neck (shared sack shader with a puff of dust).
## A fat little sack with gold peeking out of the top.
func _build_coin_bag() -> void:
	angular_damp = 4.0
	physics_material_override.bounce = 0.15
	var col := CollisionShape3D.new()
	var s := BoxShape3D.new()   # a sack slumps where it lands, it does not roll to the next county
	s.size = Vector3(0.28, 0.3, 0.28)
	col.shape = s
	add_child(col)
	var bag := Art.sphere(0.17, Color(0.7, 0.55, 0.32))
	bag.scale = Vector3(1.0, 0.92, 1.0)
	add_child(bag)
	var neck := Art.cylinder(0.09, 0.05, 0.09, Color(0.62, 0.46, 0.26))
	neck.position.y = 0.18
	add_child(neck)
	var tie := Art.cylinder(0.065, 0.065, 0.025, Color(0.7, 0.12, 0.15))
	tie.position.y = 0.15
	add_child(tie)
	for i in 3:
		var coin := Art.cylinder(0.055, 0.055, 0.016, Color(1.0, 0.82, 0.2))
		coin.material_override = Art.mat(Color(1.0, 0.82, 0.2), true)
		coin.position = Vector3(-0.045 + i * 0.045, 0.235 + 0.012 * (i % 2), 0.0)
		coin.rotation = Vector3(1.2, i * 0.9, 0.2)
		add_child(coin)


## The Mayor's spare smile: two golden gum lines and far too many teeth.
func _build_dentures() -> void:
	var col := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.34, 0.22, 0.26)
	col.shape = s
	add_child(col)
	for up: float in [-1.0, 1.0]:
		var gum := Art.box(Vector3(0.3, 0.05, 0.2), Color(0.9, 0.42, 0.5))
		gum.position.y = up * 0.075
		add_child(gum)
		for i in 5:
			var a := -1.1 + i * 0.55
			var tooth := Art.box(Vector3(0.055, 0.065, 0.045), Color(1.0, 0.84, 0.25))
			tooth.material_override = Art.mat(Color(1.0, 0.84, 0.25), true)
			tooth.position = Vector3(sin(a) * 0.14, up * 0.035, cos(a) * 0.09)
			tooth.rotation.y = a
			add_child(tooth)


## Stolen goods will not jump into pockets that are already full.
static func pockets_full(id: String, g: GameState) -> bool:
	return g != null and bool(GameState.ITEMS.get(id, {}).get("loot", false)) and not g.can_carry()


func _build_flour_sack() -> void:
	mass = 0.7
	angular_damp = 2.6
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.34, 0.38, 0.24)
	cs.shape = bx
	add_child(cs)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/shaders/flour_sack.gdshader")
	var body := Art.sphere(0.2, Color.WHITE, 8, 12)
	body.material_override = m
	body.scale = Vector3(1.0, 1.05, 0.72)
	add_child(body)
	var neck := Art.cylinder(0.05, 0.1, 0.14, Color(0.8, 0.68, 0.46), 6)
	neck.position = Vector3(0, 0.2, 0)
	add_child(neck)
	var tie := Art.cylinder(0.06, 0.06, 0.03, Color(0.72, 0.2, 0.22), 6)
	tie.position = Vector3(0, 0.19, 0)
	add_child(tie)
	var ear := Art.sphere(0.05, Color(0.84, 0.72, 0.5), 4, 6)
	ear.position = Vector3(0, 0.3, 0)
	ear.scale = Vector3(1.4, 0.9, 1.0)
	add_child(ear)


## A round cheese wheel: rolls, with a rind band and (for the prize one) a gold rosette.
func _build_wheel() -> void:
	mass = 1.2
	angular_damp = 0.6
	var col := WoodLog.drop_color(item_id)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.22
	cy.height = 0.16
	cs.shape = cy
	add_child(cs)
	var rind := Art.cylinder(0.22, 0.22, 0.15, col.darkened(0.25), 16)
	add_child(rind)
	var top := Art.cylinder(0.2, 0.2, 0.162, col, 16)
	add_child(top)
	if item_id == "crumbly_cheese":
		for k in 5:
			var h := Art.sphere(0.035, col.darkened(0.45), 3, 6)
			h.position = Vector3(0.12 * cos(k * 1.3), 0.08, 0.12 * sin(k * 1.3))
			add_child(h)
	if item_id == "prize_wheel":
		var rose := Art.sphere(0.06, Color(0.9, 0.2, 0.25), 4, 8)
		rose.position = Vector3(0, 0.1, 0)
		rose.scale = Vector3(1, 0.5, 1)
		add_child(rose)


## A golden brick of butter on a square of paper.
func _build_butter() -> void:
	mass = 0.3
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.28, 0.14, 0.18)
	cs.shape = bx
	add_child(cs)
	var paper := Art.box(Vector3(0.34, 0.015, 0.24), Color(0.96, 0.95, 0.9))
	paper.position.y = -0.062
	add_child(paper)
	var pat := Art.box(Vector3(0.26, 0.11, 0.16), WoodLog.drop_color("butter"))
	add_child(pat)
	var curl := Art.box(Vector3(0.1, 0.03, 0.12), WoodLog.drop_color("butter").lightened(0.25))
	curl.position = Vector3(0.04, 0.067, 0)
	curl.rotation.z = 0.18
	add_child(curl)


## A corked glass bottle or jar of pickles: tinted glass, bright liquid, a cork that rattles.
func _build_bottle() -> void:
	mass = 0.5
	angular_damp = 1.8
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.1
	cy.height = 0.34
	cs.shape = cy
	add_child(cs)
	var col := WoodLog.drop_color(item_id)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.95, 1.0, 0.35)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	var body := Art.cylinder(0.1, 0.1, 0.26, col, 10)
	body.material_override = glass
	add_child(body)
	var liq := Art.cylinder(0.085, 0.085, 0.19, col, 10)
	liq.position = Vector3(0, -0.02, 0)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = col
	lm.emission_enabled = true
	lm.emission = col
	lm.emission_energy_multiplier = 0.25
	liq.material_override = lm
	add_child(liq)
	var neck := Art.cylinder(0.04, 0.06, 0.1, Color(0.8, 0.95, 1.0), 8)
	neck.position = Vector3(0, 0.17, 0)
	neck.material_override = glass
	add_child(neck)
	var cork := Art.cylinder(0.045, 0.04, 0.05, Color(0.8, 0.6, 0.38), 6)
	cork.position = Vector3(0, 0.23, 0)
	add_child(cork)
	var label := Art.box(Vector3(0.12, 0.09, 0.02), Color(0.98, 0.92, 0.75))
	label.position = Vector3(0, 0, 0.1)
	add_child(label)


## An apple with a stalk and leaf, or a stacked-scale pinecone (also hung in tree canopies).
static func fruit_model(id: String) -> Node3D:
	var root := Node3D.new()
	if id == "apple":
		var red := Art.sphere(0.13, Color(0.9, 0.16, 0.12), 8, 12)
		red.scale.y = 0.92
		root.add_child(red)
		var stalk := Art.cylinder(0.012, 0.012, 0.09, Art.WOOD.darkened(0.3), 5)
		stalk.position.y = 0.14
		root.add_child(stalk)
		var leaf := Art.sphere(0.05, Color(0.35, 0.72, 0.25), 3, 6)
		leaf.scale = Vector3(1.4, 0.25, 0.7)
		leaf.position = Vector3(0.06, 0.15, 0)
		root.add_child(leaf)
		return root
	var brown := Color(0.52, 0.32, 0.17)
	for k in 5:
		var tier := Art.cylinder(0.03 + 0.012 * k if k < 4 else 0.05, 0.1 - 0.008 * absf(k - 3.0), 0.07, brown.lightened(0.08 * (k % 2)), 7)
		tier.position.y = 0.13 - 0.055 * k
		tier.rotation.y = k * 0.45
		root.add_child(tier)
	return root


func _build_fruit() -> void:
	mass = 0.3
	angular_damp = 1.4
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.12
	cs.shape = sh
	add_child(cs)
	add_child(WoodLog.fruit_model(item_id))


## A dripping slab of comb: golden block with rows of hex cells.
func _build_honeycomb() -> void:
	mass = 0.4
	angular_damp = 2.6
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.34, 0.12, 0.28)
	cs.shape = bx
	add_child(cs)
	add_child(Art.box(Vector3(0.32, 0.1, 0.26), Color(0.98, 0.7, 0.14)))
	for x in 4:
		for z in 3:
			var cell := Art.cylinder(0.036, 0.036, 0.012, Color(0.72, 0.42, 0.05), 6)
			cell.position = Vector3(-0.11 + x * 0.073, 0.053, -0.075 + z * 0.072 + 0.018 * (x % 2))
			add_child(cell)


## A crusty oval loaf with three slashes.
func _build_loaf() -> void:
	mass = 0.4
	angular_damp = 2.6
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.44, 0.2, 0.26)
	cs.shape = bx
	add_child(cs)
	var crust := Color(0.78, 0.5, 0.22)
	if item_id == "golden_loaf":
		crust = Color(0.98, 0.72, 0.2)
	elif item_id == "charcoal_loaf":
		crust = Color(0.12, 0.1, 0.1)
	var body := Art.sphere(0.2, crust, 6, 10)
	body.scale = Vector3(1.15, 0.6, 0.72)
	add_child(body)
	for k in 3:
		var slash := Art.box(Vector3(0.02, 0.012, 0.15), Color(0.95, 0.82, 0.55))
		slash.position = Vector3(-0.1 + 0.1 * k, 0.116 - 0.01 * absf(k - 1.0), 0)
		slash.rotation.y = 0.5
		add_child(slash)


## A tied sheaf of straw.
func _build_hay() -> void:
	mass = 0.5
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.48, 0.2, 0.22)
	cs.shape = bx
	add_child(cs)
	for k in 7:
		var straw := Art.box(Vector3(0.52 - 0.03 * (k % 3), 0.06, 0.06), chunk_color.lightened(0.12 * (k % 3) - 0.08))
		var a := k * TAU / 6.0
		straw.position = Vector3(0.015 * (k % 2), sin(a) * 0.065, cos(a) * 0.07) if k < 6 else Vector3.ZERO
		straw.rotation = Vector3(0, 0.1 * sin(k * 2.1), 0.07 * cos(k * 1.7))
		add_child(straw)
	add_child(Art.box(Vector3(0.07, 0.23, 0.25), Color(0.78, 0.3, 0.22)))


## A split log: a three-sided wedge, bark on the curve, pale grain on the cut face.
func _build_firewood() -> void:
	mass = 0.6
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.11
	cyl.height = 0.5
	cs.shape = cyl
	add_child(cs)
	# A proper split billet: bark, torn face, ringed ends (seasoned ones are tan and cracked).
	var billet := SplitWood.piece(0.5, PI * 0.75, 1.0 if item_id == "dry_firewood" else 0.0, int(get_instance_id() % 3))
	billet.scale = Vector3(0.65, 1.0, 0.65)
	billet.position.z = -0.08
	add_child(billet)


## A sprig of Sunmint: a fan of leaves with a sunny bud.
func _build_herb() -> void:
	mass = 0.3
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.34, 0.14, 0.34)
	cs.shape = bx
	add_child(cs)
	for k in 5:
		var a := k * TAU / 5.0
		var leaf := Art.sphere(0.1, chunk_color.darkened(0.12 * (k % 2)), 3, 6)
		leaf.scale = Vector3(1.6, 0.3, 0.8)
		leaf.position = Vector3(cos(a), 0.15, sin(a)) * 0.13
		leaf.rotation = Vector3(0, -a, 0.35)
		add_child(leaf)
	var bud := Art.sphere(0.07, Color(1.0, 0.86, 0.2), 4, 7)
	bud.material_override = Art.mat(Color(1.0, 0.86, 0.2), true)
	bud.position.y = 0.09
	add_child(bud)


## A knobbly truffle: a cluster of warty lumps (the golden one glows).
func _build_truffle() -> void:
	mass = 0.4
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.15
	cs.shape = ball
	add_child(cs)
	var gold := item_id == "golden_truffle"
	for k in 7:
		var a := k * 2.39
		var lump := Art.sphere(0.13 if k == 0 else 0.07, drop_color(item_id).lightened(0.12 * (k % 3)), 4, 7)
		if gold:
			lump.material_override = Art.mat(drop_color(item_id).lightened(0.1 * (k % 3)), true)
		lump.position = Vector3.ZERO if k == 0 else Vector3(cos(a) * 0.09, sin(k * 1.9) * 0.08, sin(a) * 0.09)
		add_child(lump)


## A thick wedge of toadstool, spots and gills and all.
func _build_cap_slice() -> void:
	mass = 0.5
	angular_damp = 2.4
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.2
	cyl.height = 0.15
	cs.shape = cyl
	add_child(cs)
	var cap := ShroomKit.cap("red" if item_id == "sporecap" else "orange", 0.23, 0.15, 16)
	if item_id == "toasted_cap":
		var m := cap.material_override as ShaderMaterial
		m.set_shader_parameter("cap_color", Color(0.55, 0.3, 0.13))
		m.set_shader_parameter("spot_color", Color(0.86, 0.62, 0.3))
	cap.position.y = -0.05
	add_child(cap)


## A floaty glowing seed with a few wisps round it.
func _build_spore() -> void:
	mass = 0.15
	angular_damp = 2.0
	linear_damp = 1.2
	gravity_scale = 0.6
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.15
	cs.shape = ball
	add_child(cs)
	var col := drop_color(item_id)
	var core := Art.sphere(0.12, col, 6, 10)
	core.material_override = Art.mat(col, true)
	add_child(core)
	for k in 5:
		var a := k * TAU / 5.0
		var wisp := Art.sphere(0.04, col.lightened(0.45), 3, 6)
		wisp.material_override = Art.mat(col.lightened(0.45), true)
		wisp.position = Vector3(cos(a) * 0.17, sin(k * 2.2) * 0.08, sin(a) * 0.17)
		add_child(wisp)


## A shed antler: a curved beam with three tines.
func _build_antler() -> void:
	mass = 0.35
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.5, 0.12, 0.3)
	cs.shape = bx
	add_child(cs)
	var c := drop_color(item_id)
	var path := [Vector3(-0.24, 0, -0.04), Vector3(-0.08, 0, 0.02), Vector3(0.09, 0, 0.03), Vector3(0.24, 0.01, -0.03)]
	for k in 3:
		add_child(_horn(path[k], path[k + 1], 0.035 - k * 0.008, 0.03 - k * 0.008, c.darkened(0.14 - k * 0.07)))
	for k in 3:
		var from: Vector3 = path[k + 1] if k < 2 else path[1]
		add_child(_horn(from, from + Vector3(0.05, 0.03, 0.15 - k * 0.025), 0.022, 0.004, c.lightened(0.15)))


static func _horn(a: Vector3, b: Vector3, ra: float, rb: float, col: Color) -> MeshInstance3D:
	var mi := Art.cylinder(rb, ra, a.distance_to(b), col, 7)
	var y := (b - a).normalized()
	var z := (Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).cross(y).normalized()
	mi.transform = Transform3D(Basis(y.cross(z).normalized(), y, z), (a + b) * 0.5)
	return mi


## A soft rolled-up hide, spots on the outside, tied with twine.
func _build_hide() -> void:
	mass = 0.5
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.46, 0.22, 0.22)
	cs.shape = bx
	add_child(cs)
	var roll := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.11
	cm.bottom_radius = 0.11
	cm.height = 0.44
	cm.radial_segments = 14
	roll.mesh = cm
	roll.material_override = AnimalRig.coat(drop_color(item_id), Color(1.0, 0.95, 0.82), 0.22, 17.0, 6.0)
	roll.rotation.z = PI * 0.5
	add_child(roll)
	for sx in [-0.221, 0.221]:
		var end := Art.cylinder(0.075, 0.075, 0.006, Color(0.96, 0.84, 0.66), 12)
		end.rotation.z = PI * 0.5
		end.position.x = sx
		add_child(end)
		var tie := Art.cylinder(0.117, 0.117, 0.03, Color(0.52, 0.34, 0.16), 14)
		tie.rotation.z = PI * 0.5
		tie.position.x = sx * 0.55
		add_child(tie)


## A cartoon drumstick: a plump cut on a white bone.
func _build_drumstick() -> void:
	mass = 0.35
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.15
	cs.shape = ball
	add_child(cs)
	var meat := Art.sphere(0.15, drop_color(item_id), 8, 12)
	meat.scale = Vector3(1.25, 0.95, 0.95)
	add_child(meat)
	var bone := Color(0.98, 0.95, 0.86)
	add_child(_horn(Vector3(0.12, 0, 0), Vector3(0.3, 0, 0), 0.035, 0.03, bone))
	for sz2 in [-0.035, 0.035]:
		var knob := Art.sphere(0.045, bone, 5, 8)
		knob.position = Vector3(0.31, 0, sz2)
		add_child(knob)


## A little tuft of stiff boar hair tied with red twine.
func _build_bristle() -> void:
	mass = 0.25
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.36, 0.14, 0.2)
	cs.shape = bx
	add_child(cs)
	for k in 9:
		var hair := Art.cylinder(0.004, 0.022, 0.36, drop_color(item_id).lightened(0.1 * (k % 3)), 4)
		hair.rotation = Vector3(0, 0.16 * (k % 3 - 1), PI * 0.5 + 0.2 * (k / 3 - 1))
		hair.position = Vector3(0.03, 0.02 * (k / 3 - 1), 0.03 * (k % 3 - 1))
		add_child(hair)
	var tie := Art.box(Vector3(0.05, 0.11, 0.13), Color(0.85, 0.2, 0.18))
	tie.position.x = -0.1
	add_child(tie)


## A dropped arrow lies there looking like an arrow.
func _build_loose_arrow() -> void:
	mass = 0.15
	angular_damp = 4.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.14, 0.14, PlungerArrow.LENGTH)
	cs.shape = bx
	add_child(cs)
	var m := PlungerArrow.model()
	m.position.z = -PlungerArrow.LENGTH * 0.5
	add_child(m)


## A pale board that tumbles out when a log is chopped.
func _build_plank() -> void:
	mass = 0.8
	var sz := Vector3(0.7, 0.07, 0.2)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	add_child(cs)
	BuildKit.board(self, sz, Vector3.ZERO, Art.WOOD.lightened(0.35))


## Pure (tested): how many planks a chopped log yields, and the pickup item.
const PLANKS_PER_LOG := 2


## Splits this log into plank pickups with sawdust + chop juice. Returns planks spawned.
func chop_into_planks() -> int:
	if _collected or item_id != "wood" or chunk_color.a > 0.0:
		return 0
	_collected = true
	var host := get_parent()
	var pos := global_position
	FX.burst(host, pos + Vector3(0, 0.2, 0), Color(0.9, 0.78, 0.5), 14, 0.06, 2.6, -5.0, "sphere", 120.0)
	Sfx.play_on(self, "chop", 1.15)
	for i in PLANKS_PER_LOG:
		var pl := WoodLog.new()
		pl.item_id = "plank"
		pl.game = game
		host.add_child(pl)
		pl.global_position = pos + Vector3(randf_range(-0.2, 0.2), 0.3 + i * 0.1, randf_range(-0.2, 0.2))
		pl.pop()
	queue_free()
	return PLANKS_PER_LOG


## Pure (tested): chunk colour for a drop item (alpha 0 = plain log).
static func drop_color(id: String) -> Color:
	if ThunderEgg.SPECIMENS.has(id):
		return ThunderEgg.SPECIMENS[id]["color"]
	if id == ThunderEgg.ID:
		return Color(0.5, 0.4, 0.32)
	if id.begins_with("stew_"):
		return StewPot.stew_color(id)
	match id:
		"apple": return Color(0.9, 0.16, 0.12)
		"pinecone": return Color(0.52, 0.32, 0.17)
		"honeycomb": return Color(0.98, 0.7, 0.14)
		"tree_sap": return Color(0.95, 0.58, 0.1)
		"tree_syrup": return Color(0.55, 0.24, 0.05)
		"honey_flapjack": return Color(0.9, 0.62, 0.18)
		"rabbit_meat": return Color(0.9, 0.42, 0.45)
		"rabbit_pelt": return Color(0.78, 0.7, 0.6)
		"hay": return Color(0.93, 0.78, 0.3)
		"sunmint": return Color(0.45, 0.95, 0.65)
		"goose_feather": return Color(0.97, 0.96, 0.92)
		"venison": return Color(0.78, 0.26, 0.28)
		"roast_venison": return Color(0.55, 0.28, 0.14)
		"raw_pie": return Color(0.9, 0.82, 0.62)
		"veggie_pie": return Color(0.82, 0.58, 0.28)
		"golden_pie": return Color(0.96, 0.74, 0.22)
		"truffle_omelette": return Color(1.0, 0.86, 0.35)
		"truffle_souffle": return Color(1.0, 0.78, 0.25)
		"deer_hide": return Color(0.7, 0.47, 0.25)
		"antler": return Color(0.93, 0.86, 0.68)
		"sporecap": return Color(0.88, 0.24, 0.26)
		"toasted_cap": return Color(0.6, 0.34, 0.15)
		"glowspore": return Color(0.4, 1.0, 0.85)
		"golden_spore": return Color(1.0, 0.82, 0.25)
		"truffle": return Color(0.3, 0.2, 0.16)
		"golden_truffle": return Color(1.0, 0.78, 0.2)
		"boar_bristle": return Color(0.24, 0.14, 0.1)
		"plunger_arrow": return Color(0.92, 0.16, 0.14)
		"turnip_seed": return Color(0.7, 0.55, 0.3)
		"egg":
			return Color(0.98, 0.95, 0.85)
		"egg": return Color(0.98, 0.95, 0.85)
		"cooked_meat", "rabbit_stew": return Color(0.6, 0.32, 0.18)
		"carrot": return Color(1.0, 0.55, 0.1)
		"copper_ore": return Color(0.85, 0.5, 0.28)
		"iron_ore": return Color(0.74, 0.4, 0.26)
		"gem": return Color(0.4, 0.9, 1.0)
		"star_shard": return Color(1.0, 0.86, 0.45)
		"glow_crystal": return Color(0.55, 0.95, 0.9)
		"copper_ingot": return Color(0.95, 0.62, 0.32)
		"turnip": return Color(0.92, 0.85, 0.95)
		"flour": return Color(0.97, 0.95, 0.9)
		"loaf": return Color(0.78, 0.5, 0.22)
		"golden_loaf": return Color(0.98, 0.72, 0.2)
		"roast_turnip": return Color(0.75, 0.55, 0.38)
		"roast_carrot": return Color(0.85, 0.42, 0.1)
		"roast_tomato": return Color(0.7, 0.14, 0.1)
		"charcoal_loaf": return Color(0.15, 0.13, 0.13)
		"goat_milk", "cow_milk": return Color(0.97, 0.97, 0.93)
		"butter": return Color(1.0, 0.86, 0.32)
		"buttermilk": return Color(1.0, 0.95, 0.74)
		"buttered_bread": return Color(0.95, 0.68, 0.24)
		"crumbly_cheese": return Color(0.9, 0.82, 0.55)
		"goat_cheese": return Color(0.98, 0.9, 0.5)
		"prize_wheel": return Color(1.0, 0.82, 0.25)
		"tomato_juice": return Color(0.88, 0.2, 0.15)
		"pickled_carrot": return Color(0.95, 0.55, 0.15)
		"pickled_turnip": return Color(0.85, 0.75, 0.9)
		"tomato_jam": return Color(0.75, 0.12, 0.14)
		"tomato_jam_reserve": return Color(0.95, 0.2, 0.2)
		"carrot_chutney": return Color(0.8, 0.4, 0.1)
		"carrot_chutney_reserve": return Color(1.0, 0.6, 0.15)
		"turnip_relish": return Color(0.7, 0.6, 0.78)
		"turnip_relish_reserve": return Color(0.9, 0.8, 1.0)
		"tomato": return Color(0.9, 0.2, 0.15)
		"charcoal": return Color(0.12, 0.1, 0.1)
	return Color(0.6, 0.6, 0.62)


## Organic drops (meat, pelts, carrots) do not shimmer like ore.
static func is_organic(id: String) -> bool:
	return id in ["buttermilk", "buttered_bread", "cow_milk", "butter", "goat_milk", "crumbly_cheese", "goat_cheese", "prize_wheel", "rabbit_meat", "rabbit_pelt", "carrot", "cooked_meat", "egg", "rabbit_stew", "turnip", "tomato", "flour", "loaf", "golden_loaf", "charcoal_loaf", "roast_turnip", "roast_carrot", "roast_tomato", "raw_pie", "veggie_pie", "golden_pie", "truffle_omelette", "truffle_souffle", "tomato_juice", "pickled_carrot", "pickled_turnip", "tomato_jam", "tomato_jam_reserve", "carrot_chutney", "carrot_chutney_reserve", "turnip_relish", "turnip_relish_reserve", "hay", "sunmint", "turnip_seed", "goose_feather", "truffle", "golden_truffle", "boar_bristle", "plunger_arrow", "venison", "roast_venison", "deer_hide", "antler", "sporecap", "toasted_cap", "glowspore", "golden_spore", "stew_speed_speed", "stew_speed_stamina", "stew_speed_spring", "stew_speed_nose", "stew_stamina_stamina", "stew_stamina_spring", "stew_stamina_nose", "stew_spring_spring", "stew_spring_nose", "stew_nose_nose", "stew_sludge"]


## Roast veg: a squat charred-skin body with a glossy glaze highlight and a steam wisp.
## Pie: a round tin, a puffed crust ring, a lattice of strips; golden ones glaze and gleam.
func _build_pie() -> void:
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.2
	sh.height = 0.14
	cs.shape = sh
	add_child(cs)
	var col := drop_color(item_id)
	add_child(Art.cylinder(0.2, 0.17, 0.08, Color(0.62, 0.62, 0.66), 12))
	var crust := Art.cylinder(0.18, 0.2, 0.09, col, 12)
	crust.position.y = 0.03
	add_child(crust)
	if item_id != "raw_pie":
		for k in 3:
			var strip := Art.box(Vector3(0.36, 0.015, 0.035), col.darkened(0.18))
			strip.position.y = 0.085
			strip.rotation.y = k * PI / 3.0
			add_child(strip)
	if item_id == "golden_pie":
		var gl := Art.sphere(0.035, Color(1.0, 0.95, 0.65), 4, 6)
		gl.position = Vector3(-0.07, 0.1, 0.05)
		add_child(gl)


## A plate with a folded omelette dotted with black truffle shavings; the souffle is a tall golden puff.
func _build_omelette() -> void:
	mass = 0.45
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.2
	sh.height = 0.14
	cs.shape = sh
	add_child(cs)
	var col := drop_color(item_id)
	add_child(Art.cylinder(0.21, 0.18, 0.04, Color(0.95, 0.95, 0.98), 14))
	var puff := item_id == "truffle_souffle"
	var body := Art.sphere(0.17, col, 6, 12)
	body.scale = Vector3(1.0, 0.95 if puff else 0.42, 0.7 if not puff else 1.0)
	body.position.y = 0.1 if puff else 0.05
	add_child(body)
	for k in 5:
		var a := k * 2.4
		var shave := Art.box(Vector3(0.05, 0.012, 0.03), Color(0.14, 0.1, 0.09))
		shave.position = Vector3(cos(a) * 0.07, 0.17 if puff else 0.095, sin(a) * 0.05)
		shave.rotation.y = a
		add_child(shave)
	if puff:
		var gl := Art.sphere(0.035, Color(1.0, 0.97, 0.7), 4, 6)
		gl.position = Vector3(-0.07, 0.2, 0.05)
		add_child(gl)


## A clay bowl of stew: a coloured surface, a few floating veg bits and a steam wisp. Sludge is black and lumpy.
func _build_stew_bowl() -> void:
	mass = 0.5
	angular_damp = 3.0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.2
	sh.height = 0.16
	cs.shape = sh
	add_child(cs)
	var col := drop_color(item_id)
	var bowl := Art.cylinder(0.2, 0.12, 0.14, Color(0.72, 0.5, 0.34), 14)
	bowl.position.y = 0.07
	add_child(bowl)
	var soup := Art.cylinder(0.17, 0.17, 0.02, col, 14)
	soup.position.y = 0.145
	add_child(soup)
	for k in 4:
		var a := k * 1.7 + 0.4
		var bit := Art.sphere(0.03, col.lightened(0.3) if item_id != "stew_sludge" else Color(0.05, 0.05, 0.05), 4, 6)
		bit.position = Vector3(cos(a) * 0.09, 0.16, sin(a) * 0.09)
		add_child(bit)
	if item_id != "stew_sludge":
		var steam := FX.emitter(self, Color(1, 1, 1, 0.35), 5, 1.0, 0.05, Vector3(0.06, 0.01, 0.06), Vector3(0, 0.6, 0), true, "sphere")
		steam.position = Vector3(0, 0.2, 0)


func _build_roast_veg() -> void:
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.17
	cs.shape = sh
	add_child(cs)
	var col := drop_color(item_id)
	var body := Art.sphere(0.17, col, 6, 10)
	body.scale = Vector3(1.0, 0.85 if item_id != "roast_carrot" else 0.6, 1.0 if item_id != "roast_carrot" else 1.5)
	add_child(body)
	for k in 3:
		var scorch := Art.sphere(0.05, col.darkened(0.6), 4, 6)
		scorch.position = Vector3(cos(k * 2.1) * 0.12, 0.05 + 0.03 * k, sin(k * 2.1) * 0.12)
		add_child(scorch)
	var glaze := Art.sphere(0.04, Color(1.0, 0.9, 0.6), 4, 6)
	glaze.position = Vector3(-0.06, 0.12, 0.06)
	add_child(glaze)


## Pure (tested): things that come out of a rock and look like it.
static func is_mineral(id: String) -> bool:
	return id in ["stone", "iron_ore", "copper_ore", "gem", "glow_crystal", "moon_rock", "star_shard"]


## What lies on the ground: a faceted stone, a nugget streaked with ore, or a little crystal cluster.
static func nugget(id: String, color: Color, size: float) -> Node3D:
	var seed_value := absi(hash(id)) + randi() % 90
	if id in ["gem", "glow_crystal", "star_shard"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var cluster := MineCave.crystal_cluster(color, 3, size * 1.5, rng)
		cluster.position.y = -size * 0.5
		var holder := Node3D.new()
		holder.add_child(cluster)
		return holder
	var mi := MeshInstance3D.new()
	mi.mesh = RockMesh.lump_mesh(Vector3(0.62, 0.5, 0.56) * size * 1.15, Vector3.ZERO, seed_value, 1, RockMesh.UV_BREAK if id == "stone" else RockMesh.UV_SKIN)
	var m := MineRock.rock_material("", id == "copper_ore", false)
	if id == "copper_ore":
		m.set_shader_parameter("albedo_color", Color(0.46, 0.37, 0.34))
		m.set_shader_parameter("veins", 1.0)
		m.set_shader_parameter("glint", 1.0)
	elif id == "iron_ore":
		m.set_shader_parameter("albedo_color", Color(0.3, 0.27, 0.32))
		m.set_shader_parameter("veins", 1.0)
		m.set_shader_parameter("vein_color", color)
		m.set_shader_parameter("glint", 0.8)
	elif id == "moon_rock":
		m.set_shader_parameter("albedo_color", color)
	mi.material_override = m
	return mi


## Stone / ore / gem chunk: a small tumbling rock.
func _build_chunk() -> void:
	mass = 1.0
	if item_id == "moon_cheese":
		_build_cheese()
		return
	var sz := 0.3 if item_id == "stone" else 0.22
	if is_organic(item_id):
		sz = 0.26
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3.ONE * sz
	cs.shape = bx
	add_child(cs)
	if is_mineral(item_id):
		add_child(nugget(item_id, chunk_color, sz))
	else:
		var mi := Art.box(Vector3.ONE * sz, chunk_color)
		if not is_organic(item_id):
			mi.material_override = Art.mat(chunk_color, true)   # ingots and other treasures shimmer
		if item_id == "goose_feather":
			# A long flat vane with a pale quill poking out of one end.
			mi.scale = Vector3(0.45, 0.12, 1.35)
			var quill := Art.box(Vector3(0.018, 0.022, sz * 1.9), Color(0.85, 0.72, 0.45))
			quill.position.z = -0.03
			add_child(quill)
		if item_id == "rabbit_pelt":
			mi.scale = Vector3(1.3, 0.35, 1.3)   # a flat furry rug
		add_child(mi)
	if item_id != "stone" and not is_organic(item_id):
		var sp := FX.emitter(self, chunk_color.lightened(0.5), 4, 0.9, 0.05, Vector3(0.15, 0.1, 0.15), Vector3(0, 0.4, 0), true, "sphere")
		sp.emitting = true
	if item_id in ["gem", "glow_crystal", "star_shard"]:
		var glow := OmniLight3D.new()
		glow.light_color = chunk_color
		glow.light_energy = 0.8
		glow.omni_range = 2.5
		add_child(glow)


## A Thunder Egg: a heavy round knobbly stone that really rolls.
func _build_thunder_egg() -> void:
	mass = 3.0
	angular_damp = 0.25
	linear_damp = 0.1
	var cs := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	cs.shape = ball
	add_child(cs)
	add_child(ThunderEgg.whole_model(0.22, 3 + randi() % 60))


## A cracked-out specimen: its own crystals (or sock), a sparkle and a small light.
func _build_specimen() -> void:
	mass = 0.6
	angular_damp = 2.0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3.ONE * 0.24
	cs.shape = bx
	add_child(cs)
	add_child(ThunderEgg.specimen_model(item_id, 0.26))
	var c: Color = ThunderEgg.SPECIMENS[item_id]["color"]
	chunk_color = c
	var sp := FX.emitter(self, c.lightened(0.5), 4, 0.9, 0.04, Vector3(0.14, 0.12, 0.14), Vector3(0, 0.4, 0), true, "sphere")
	sp.emitting = true


## A holey wedge of Moon cheese.
func _build_cheese() -> void:
	angular_damp = 2.5
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.38, 0.24, 0.3)
	cs.shape = bx
	add_child(cs)
	var wedge := Art.prism(Vector3(0.42, 0.26, 0.3), chunk_color)
	(wedge.mesh as PrismMesh).left_to_right = 0.0
	add_child(wedge)
	for k in 4:
		var h := Art.sphere(0.04 + 0.012 * (k % 2), chunk_color.darkened(0.4), 3, 6)
		h.position = Vector3(-0.13 + 0.07 * k, -0.07 + 0.03 * (k % 3), 0.15 if k % 2 == 0 else -0.15)
		add_child(h)


## Keeps the soft contact shadow glued to the ground below, shrinking and fading as the item flies.
func _update_shadow() -> void:
	if _shadow == null:
		return
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0, -6, 0))
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		_shadow.visible = false
		return
	_shadow.visible = true
	var h: float = global_position.y - (hit["position"] as Vector3).y
	_shadow.global_position = (hit["position"] as Vector3) + Vector3(0, 0.03, 0)
	_shadow.global_rotation = Vector3.ZERO
	var sh := shadow_for(h)
	_shadow.scale = Vector3(sh.x, 1.0, sh.x)
	(_shadow.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, sh.y)


## Pop out with a small random hop.
func set_carried(on: bool) -> void:
	carried = on
	freeze = on
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).disabled = on
	if _shadow != null:
		_shadow.visible = not on
	if not on:
		sleeping = false
		linear_velocity = Vector3.ZERO


func pop(dir: Vector3 = Vector3.ZERO) -> void:
	apply_central_impulse((Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.6 + dir + Vector3.UP * 4.2) * mass)
	apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 1.5)


func _physics_process(delta: float) -> void:
	if _collected or carried:
		return
	age += delta
	if tidy_after > 0.0 and age >= tidy_after:
		collect()
		return
	if age > LIFETIME:
		queue_free()
		return
	if FX.is_hard_landing(_prev_vy, linear_velocity.y) and not _magnet:
		FX.burst(self, global_position + Vector3(0, 0.05, 0), Color(0.72, 0.64, 0.5), 5, 0.14, 1.4, -1.0, "sphere", 80.0)
		var voice := FX.bounce_voice(item_id, absf(_prev_vy))
		if voice["ring"]:
			Sfx.play_on(self, "coin", voice["pitch"] * (0.95 + randf() * 0.1))
		else:
			Sfx.play_on(self, "thud", voice["pitch"] * (0.95 + randf() * 0.3))
	_prev_vy = linear_velocity.y
	_update_shadow()
	_glint_tick(delta)
	barrow_cd = maxf(0.0, barrow_cd - delta)
	if _barrow_tick(delta) or _cart_tick(delta):
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return
	var to := pl.global_position + Vector3(0, 0.8, 0) - global_position
	var basket := pl.get("bike") as Bicycle   # duck-typed: no hard link to the player script
	if basket != null and not basket.has_basket():
		basket = null
	var st := state_for(to.length(), age, GameState.magnet_range(game.count("magnet_gloves") > 0 if game != null else false, game.count("loot_vacuum") > 0 if game != null else false) * (FoodBuffs.magnet_mult(game.buffs) if game != null else 1.0) + (Bicycle.BASKET_REACH if basket != null else 0.0))
	# Axe in hand: loose logs stay put so you can chop them into planks (walk over one to take it whole).
	if st == "magnet" and wants_chop(item_id, game.current_tool if game != null else -1):
		st = "idle"
	if st != "idle" and pockets_full(item_id, game):
		st = "idle"
	match st:
		"collect":
			if basket != null:
				basket.catch_in_basket(item_id, global_position)
			collect()
		"magnet":
			_magnet = true
			if _worm_mat != null:
				_worm_mat.set_shader_parameter("wiggle", 2.6)   # squirms in protest
				lock_rotation = false
			gravity_scale = 0.0
			# a basket has to chase a bicycle, so goods fly after it faster than you ride
			var pull := magnet_pull(to.length(), GameState.magnet_range(false, false)) if basket == null else 7.0 + absf(float(pl.get("bike_speed")))
			var swirl := FX.magnet_swirl(to, GameState.magnet_range(false, false), 1.0 if get_instance_id() % 2 == 0 else -1.0) if basket == null else Vector3.ZERO
			linear_velocity = linear_velocity.lerp(to.normalized() * pull + swirl, min(1.0, delta * 10.0))
			if basket == null and not lock_rotation:
				var spin := magnet_spin(to.length(), GameState.magnet_range(false, false)) * (1.0 if get_instance_id() % 2 == 0 else -1.0)
				angular_velocity = angular_velocity.lerp(Vector3(0.0, spin, 0.0), min(1.0, delta * 8.0))
			_trail_t -= delta
			if _trail_t <= 0.0:
				_trail_t = magnet_trail_gap(to.length(), GameState.magnet_range(false, false))
				var tr := FX.rarity_tier(int(GameState.ITEMS.get(item_id, {}).get("sell", 0)))
				FX.burst(self, global_position, FX.rarity_color(tr).lerp(Color.WHITE, 0.4), 1, 0.05, 0.3, 0.2, "sphere", 20.0, true)
		_:
			if _magnet:
				_magnet = false
				gravity_scale = 1.0
			if flops(item_id):
				_flop_tick(delta)
			elif item_id == "worm":
				_worm_tick(delta, to)


## Idle sparkle on settled goods so loose loot is easy to spot in the grass (Glint Lens: from further).
func _glint_tick(delta: float) -> void:
	if age < ARM_TIME + 0.5 or linear_velocity.length() > 0.6:
		return
	_glint_t -= delta
	if _glint_t > 0.0:
		return
	_glint_t = FX.glint_wait(get_instance_id())
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var near := pl != null and pl.global_position.distance_to(global_position) <= FX.glint_range(game != null and game.count("glint_lens") > 0)
	var tier := FX.rarity_tier(int(GameState.ITEMS.get(item_id, {}).get("sell", 0)))
	_update_beam(tier, near)
	if not near:
		return
	FX.burst(self, global_position + Vector3(0, 0.35, 0), FX.rarity_color(tier), 3 + tier, 0.07, 0.5 + 0.2 * tier, 0.5, "sphere", 25.0, true)


## Tall translucent light beam over rare drops so they can be spotted across the meadow.
func _update_beam(tier: int, near: bool) -> void:
	var want := near and FX.beam_shown(tier, game != null and game.count("prism_lens") > 0)
	if not want:
		if _beam != null:
			_beam.queue_free()
			_beam = null
		return
	if _beam != null:
		return
	var h := FX.beam_height(tier)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.07
	cyl.bottom_radius = 0.17
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.height = h
	cyl.radial_segments = 8
	cyl.rings = 1
	var c := FX.rarity_color(tier)
	var m := ShaderMaterial.new()
	m.shader = BEAM_SHADER
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("height", h)
	cyl.material = m
	_beam = MeshInstance3D.new()
	_beam.mesh = cyl
	_beam.top_level = true
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.global_position = global_position + Vector3(0, h * 0.5, 0)


## Pushing the wheelbarrow, the tray gets first dibs on loose pick-ups. True if it claimed this one.
func _barrow_tick(delta: float) -> bool:
	if barrow_cd > 0.0 or age < ARM_TIME:
		return false
	var br := get_tree().get_first_node_in_group("barrow") as Barrow
	if br == null or br.pusher == null or item_id == "mayor_coins" or not br.accepts(item_id):
		return false
	var to := br.tray_pos() - global_position
	if to.length() > Barrow.SCOOP_RANGE:
		return false
	if to.length() < 0.5:
		br.load_pickup(self)
		return true
	_magnet = true
	gravity_scale = 0.0
	linear_velocity = linear_velocity.lerp(to.normalized() * 8.0 + Vector3(0, 1.5, 0), min(1.0, delta * 12.0))
	return true


## Riding with the Goat Cart, loose goods fly into its bed. True if the cart claimed this one.
func _cart_tick(delta: float) -> bool:
	if barrow_cd > 0.0 or age < ARM_TIME:
		return false
	var cart := get_tree().get_first_node_in_group("goat_cart") as GoatCart
	if cart == null or item_id == "mayor_coins" or not cart.accepts(item_id) or not cart.claims(global_position, get_tree().get_first_node_in_group("player") as Node3D):
		return false
	var to := cart.tray_pos() - global_position
	if to.length() < 0.75:
		cart.load_pickup(self)
		return true
	_magnet = true
	gravity_scale = 0.0
	# Fast enough to catch a galloping cart.
	linear_velocity = linear_velocity.lerp(to.normalized() * (9.0 + cart.speed) + Vector3(0, 1.8, 0), min(1.0, delta * 14.0))
	return true


## Gone into a container rather than your pockets.
func consume() -> void:
	_collected = true
	queue_free()


func collect() -> void:
	if _collected:
		return
	_collected = true
	if game != null:
		if item_id == "mayor_coins":
			game.earn(StrongboxRules.POUCH * amount)   # cash goes straight in the pocket
			Sfx.play_on(self, "coin", 1.0 + randf() * 0.3)
		else:
			game.add_item(item_id, amount)
	var now := Time.get_ticks_msec() / 1000.0
	combo = FX.pickup_combo(combo, now - last_pick)
	last_pick = now
	var tier := FX.rarity_tier(int(GameState.ITEMS.get(item_id, {}).get("sell", 0)))
	Sfx.play_on(self, "blip", FX.combo_pitch(combo) * FX.tier_pitch(tier))
	if FX.pickup_flash_shown(tier, game != null and game.count("chime_charm") > 0):
		Sfx.play_on(self, "coin", 0.9 + 0.1 * tier)
		FX.pickup_flash(self, global_position, tier, str(GameState.ITEMS.get(item_id, {}).get("name", "")))
	else:
		FX.stack_pop(self, global_position, item_id, str(GameState.ITEMS.get(item_id, {}).get("name", item_id)), amount, FX.rarity_color(tier))
	FX.burst(self, global_position, (Art.WOOD.lightened(0.3) if chunk_color.a == 0.0 else chunk_color.lightened(0.3)), 5, 0.07, 2.0, -4.0)
	queue_free()
