class_name ChoppableTree
extends Interactable
## A tree. Three axe hits (two with the copper axe) drop 3 wood; the stump regrows after REGROW_DAYS.

const HITS_TO_FELL := 3
const WOOD_DROP := 3


## Pure (tested): hits to fell; the copper axe saves a swing.
static func hits_needed(upgraded: bool) -> int:
	return HITS_TO_FELL - 1 if upgraded else HITS_TO_FELL

const REGROW_DAYS := 2

var hits: int = 0
var felled: bool = false
var days_felled: int = 0

var _trunk: Node3D
var _stump: Node3D
var _wobble: float = 0.0
var _falling: bool = false
var _leaves: CPUParticles3D
var trunk: FelledTrunk = null   ## the fallen trunk waiting to be bucked (the stump waits for it)

var tapped := false          ## a Sap Tap hangs on the bark
var sap := 0                 ## loads waiting in its bucket
var tap_yaw := 0.0
var sway := Vector2.ZERO     ## (angle, speed) while someone is shoving the trunk
var _sway_dir := Vector3.BACK
var _size := 4.0
var _variant := "A"
var _hung: Node3D            ## what is hanging in the canopy today
var _tap: Node3D
var _sap_level: MeshInstance3D
var _drop: MeshInstance3D
var _drip_t := 0.0
var species := "pine"        ## home-grown trees may be round "apple" trees
var swing: RopeSwing
var notch_yaw := 0.0         ## which side the axe has been biting
var _lift := 0.0             ## pines stand on a longer trunk, so you can see where the axe bites
var _notch: Node3D
const CREAK := 0.5           ## the held breath before it goes over


func _ready() -> void:
	add_to_group("daily")
	add_to_group("saveable")
	interact_radius = 1.9
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 2.0
	shape.shape = cyl
	shape.position.y = 1.0
	body.add_child(shape)
	add_child(body)

	var variant := "A" if absi(hash(str(name))) % 2 == 0 else "B"
	var size: float = 3.8 + (absi(hash(str(name))) % 5) * 0.25
	_trunk = Node3D.new()
	add_child(_trunk)
	add_to_group("choppable")
	if species == "apple":
		variant = "R"
		_trunk.add_child(OrchardArt.apple_tree(size))
		_stump = OrchardArt.stump(size)
		add_child(_stump)
	else:
		var yaw := randf() * TAU
		_lift = size * trunk_lift(variant)
		# The extra trunk is the tree's own stump model stretched upwards from its foot.
		var base := Models.put(_trunk, Models.MED + "tree_single_%s_cut.gltf" % variant, Vector3.ZERO, size, yaw)
		var stretch := base_stretch(variant)
		base.scale.y = size * stretch
		base.position.y = 0.1 * size * (stretch - 1.0)
		Models.put(_trunk, Models.MED + "tree_single_%s.gltf" % variant, Vector3(0, _lift, 0), size, yaw)
		_stump = Models.put(self, Models.MED + "tree_single_%s_cut.gltf" % variant, Vector3.ZERO, size)
	_size = size
	_variant = variant
	_leaves = FX.emitter(self, Color(0.45, 0.62, 0.25), 3, 7.0, 0.12, Vector3(1.2, 0.6, 1.2), Vector3(0.3, -0.35, 0.1))
	_leaves.position.y = size * 0.75 + _lift
	_hung = Node3D.new()
	_trunk.add_child(_hung)
	var g := get_node_or_null("/root/Game") as GameState
	_hang_goods(g.day if g != null else 1)
	_refresh()


func _process(delta: float) -> void:
	_drip(delta)
	if sway != Vector2.ZERO and not felled and not _falling:
		_sway_tick(delta)
		return
	if _wobble <= 0.0 and not felled and not _falling:
		# Gentle wind sway, phase offset per tree.
		var t := Time.get_ticks_msec() * 0.001
		_trunk.rotation.z = sin(t * 0.9 + float(absi(hash(str(name))) % 100)) * 0.012
		_trunk.rotation.x = sin(t * 0.7 + float(absi(hash(str(name))) % 37)) * 0.008
	if _wobble > 0.0:
		_wobble = max(0.0, _wobble - delta * 4.0)
		_trunk.rotation.z = sin(_wobble * 20.0) * 0.06 * _wobble


func get_prompt(game: GameState) -> String:
	if felled:
		if has_trunk():
			return "A stump. Buck its trunk with the Axe so it can regrow."
		return "A stump. It'll regrow in %d day(s)." % (REGROW_DAYS - days_felled)
	if game.current_tool == GameState.Tool.AXE:
		return "[E] Chop tree (%d/%d)" % [hits, hits_needed(game.count("copper_axe") > 0)]
	if tapped and sap > 0:
		return "[E] Empty the sap bucket (%d)" % sap
	if not tapped and game.count("sap_tap") > 0:
		return "[E] Hang a Sap Tap"
	if swing == null and game.count("rope_swing") > 0:
		return "[E] Hang the Rope Swing (on the side you stand)"
	if sway != Vector2.ZERO and _shaken_day != game.day:
		return "[E] SHOVE NOW!" if TreeGoods.good_time(sway) else "...let it swing back..."
	if _shaken_day != game.day:
		return "[E] Shake the tree  (Axe [4] for wood)"
	return "A picked-clean tree. Use the Axe [4] for wood."


func pl_dir_to_player() -> Vector3:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return Vector3.BACK
	var d := pl.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.BACK


func interact(game: GameState) -> void:
	if felled:
		game.say("You pat the stump. Emotional support for stumps.")
		return
	if game.current_tool != GameState.Tool.AXE:
		if tapped and sap > 0:
			collect_sap(game)
		elif not tapped and game.count("sap_tap") > 0:
			hang_tap(game)
		elif swing == null and game.count("rope_swing") > 0:
			var d := pl_dir_to_player()
			hang_swing(game, atan2(d.x, d.z))
		else:
			shove(game, -pl_dir_to_player())
		return
	if hits == 0 and is_inside_tree():
		var side := pl_dir_to_player()
		notch_yaw = atan2(side.x, side.z)
	hits += 1
	var need := hits_needed(game.count("copper_axe") > 0)
	_wobble = 1.0
	Sfx.play_on(self, "chop")
	FX.burst(self, global_position + Vector3(0, 0.8, 0), Art.WOOD.lightened(0.25), 10, 0.1, 3.5)
	FX.chips(self, global_position + Vector3(0, 0.9, 0), pl_dir_to_player(), hits, need)
	FX.hit_stop(get_tree(), 0.3 if hits < need else 0.8)
	if hits >= need:
		felled = true
		hits = 0
		days_felled = 0
		game.say("TIMBER! Grab the logs!")
		_drop_tap(game)
		_drop_swing(game)
		_fall(game)
	_refresh()


## An arrow thunked into the bark: a shiver and a few leaves.
func twang_hit() -> void:
	if felled or _falling:
		return
	_wobble = maxf(_wobble, 0.5)
	FX.burst(self, global_position + Vector3(0, 2.8, 0), Color(0.25, 0.7, 0.35), 8, 0.11, 1.4, -2.0, "box", 160.0)


var _shaken_day := -1


## A goat headbutt: leaves rain down, and once a day a dead branch comes with them.
func shake_tree(game: GameState) -> bool:
	if felled or _falling:
		return false
	_wobble = 1.6
	sway = Vector2.ZERO
	Sfx.play_on(self, "rustle", 0.7)
	_leaf_fall(36)
	if _shaken_day != game.day and get_parent() != null:
		_drop_pickup(game, "wood")
		game.say("THUNK. A branch drops out of the tree. Free wood!")
		drop_goods(game)
	return true


## Shove the trunk by hand. Time the shoves like pushing a swing and the canopy lets go.
func shove(game: GameState, dir: Vector3) -> bool:
	if felled or _falling:
		return false
	var good := TreeGoods.good_time(sway)
	if sway == Vector2.ZERO:
		_sway_dir = dir.normalized() if dir.length() > 0.01 else Vector3.BACK
	sway = TreeGoods.push(sway)
	_wobble = 0.0
	Sfx.play_on(self, "thud" if good else "tick", 1.5 if good else 0.8)
	_leaf_fall(6 if good else 2)
	if good:
		game.shake.emit(0.08)
	if _shaken_day != game.day and TreeGoods.amplitude(sway) >= TreeGoods.DROP_AMP:
		_leaf_fall(30)
		drop_goods(game)
	return good


## Whatever is hanging today comes down (once a day).
func drop_goods(game: GameState) -> String:
	if _shaken_day == game.day or get_parent() == null:
		return ""
	_shaken_day = game.day
	var g := goods_today(game.day)
	_hang_goods(game.day)
	match g["kind"]:
		"hive":
			var hive := BeeHive.new()
			hive.game = game
			hive.honey = g["n"]
			get_parent().add_child(hive)
			hive.global_position = global_position + _skirt_spot(_size * 0.4)
			game.say("Something papery and ANGRY is falling out of the tree...")
		"wood":
			_drop_pickup(game, "wood")
			game.say("A dead branch drops out. Free wood!")
		_:
			for k in int(g["n"]):
				_drop_pickup(game, TreeGoods.SHAPES[g["kind"]])
			game.say("Apples! Mind your head." if g["kind"] == "apples" else "Pinecones patter down. Good kindling.")
	return g["kind"]


## A random spot just past the tips of the lowest branches, where fallen things can be seen.
func _skirt_spot(height: float) -> Vector3:
	var a := randf() * TAU
	var r := _size * TreeGoods.canopy_radius(_variant, 0.2) + randf_range(0.1, 0.5)
	return Vector3(cos(a) * r, height, sin(a) * r)


func _drop_pickup(game: GameState, id: String) -> void:
	var p := WoodLog.new()
	p.game = game
	p.item_id = id
	if id != "wood":
		p.chunk_color = WoodLog.drop_color(id)
	get_parent().add_child(p)
	p.global_position = global_position + _skirt_spot(_size * 0.45)
	p.pop()


func _leaf_fall(count: int) -> void:
	if is_inside_tree():
		LeafShower.spawn(self, global_position + Vector3(0, _size * 0.45, 0), count, global_position.y, _size * TreeGoods.canopy_radius(_variant, 0.3))


func _sway_tick(delta: float) -> void:
	var was := sway.y
	sway = TreeGoods.sway_step(sway, delta)
	_trunk.basis = Basis(FX.fall_axis(_sway_dir), sway.x)
	# At the far end of each swing the branches creak and shed.
	if signf(was) != signf(sway.y) and TreeGoods.amplitude(sway) > 0.03:
		Sfx.play_on(self, "rustle", 0.8 + sway.x)
		_leaf_fall(int(TreeGoods.amplitude(sway) * 90.0))
	if TreeGoods.amplitude(sway) < 0.006:
		sway = Vector2.ZERO
		_trunk.basis = Basis.IDENTITY


func goods_today(day: int) -> Dictionary:
	return TreeGoods.goods_for(str(name), day, species)


func _canopy_spot(k: int) -> Vector3:
	var a := float(absi(hash(str(name))) % 628) * 0.01 + k * 2.3
	var h := 0.27 + 0.05 * (k % 3)
	if species == "apple":
		h = 0.52 + 0.05 * (k % 3)
	var r := _size * (TreeGoods.canopy_radius(_variant, h) + 0.012)
	return Vector3(cos(a) * r, _size * h + _lift, sin(a) * r)


## Show today's apples, pinecones or hive in the branches, so you know what you are shaking.
func _hang_goods(day: int) -> void:
	if _hung == null:
		return
	for c in _hung.get_children():
		c.queue_free()
	if _shaken_day == day:
		return
	var g := goods_today(day)
	if g["kind"] == "hive":
		var h := BeeHive.model()
		h.position = _canopy_spot(0) - Vector3(0, 0.15, 0)
		h.scale = Vector3.ONE * 1.15
		_hung.add_child(h)
	elif g["kind"] != "wood":
		for k in int(g["n"]) * 3:
			var m := WoodLog.fruit_model(TreeGoods.SHAPES[g["kind"]])
			m.position = _canopy_spot(k)
			m.scale = Vector3.ONE * 1.1
			_hung.add_child(m)


# ---------------------------------------------------------------- sap tap

func hang_tap(game: GameState) -> bool:
	if tapped or felled or not game.remove_item("sap_tap", 1):
		return false
	tapped = true
	sap = 0
	var d := pl_dir_to_player() if is_inside_tree() else Vector3.BACK
	tap_yaw = atan2(d.x, d.z)
	_show_tap()
	Sfx.play_on(self, "clang", 0.8)
	FX.burst(self, global_position + d * 0.35 + Vector3(0, 1.0, 0), Art.WOOD.lightened(0.3), 8, 0.07, 2.0)
	game.say("Tock! The tap is in. Come back after a night.")
	return true


func collect_sap(game: GameState) -> int:
	var n := sap
	if n <= 0 or get_parent() == null:
		return 0
	sap = 0
	var out := Basis(Vector3.UP, tap_yaw) * Vector3(0, 0.7, _bucket_reach() + 0.25)
	for k in n:
		var p := WoodLog.new()
		p.game = game
		p.item_id = "tree_sap"
		p.chunk_color = WoodLog.drop_color("tree_sap")
		get_parent().add_child(p)
		p.global_position = global_position + out + Vector3(0, 0.15 * k, 0)
		p.pop()
	Sfx.play_on(self, "splosh", 1.3)
	_show_tap()
	game.say("Gloop. %d bottle(s) of tree sap." % n)
	return n


## Felling a tapped tree gives the tap (and its sap) back instead of flattening them.
func _drop_tap(game: GameState) -> void:
	if not tapped:
		return
	collect_sap(game)
	tapped = false
	game.add_item("sap_tap", 1)
	_show_tap()


func _show_tap() -> void:
	if _tap != null:
		_tap.queue_free()
		_tap = null
		_drop = null
	if not tapped or _trunk == null:
		return
	_tap = Node3D.new()
	_tap.rotation.y = tap_yaw
	_trunk.add_child(_tap)
	var copper := Color(0.92, 0.54, 0.3)
	var reach := _bucket_reach()
	var iron := Color(0.3, 0.3, 0.34)
	# A long copper pipe slopes out from the trunk, under the branches, to a pail on the grass.
	var from := Vector3(0, 0.62, _size * 0.08)
	var to := Vector3(0, 0.48, reach - 0.08)
	var pipe := Art.cylinder(0.04, 0.04, from.distance_to(to), copper, 8)
	pipe.position = (from + to) * 0.5
	pipe.rotation.x = Vector3.UP.angle_to(to - from)
	_tap.add_child(pipe)
	var nozzle := Art.cylinder(0.05, 0.035, 0.09, copper.darkened(0.2), 8)
	nozzle.position = to + Vector3(0, -0.03, 0.02)
	_tap.add_child(nozzle)
	var bucket := Art.cylinder(0.21, 0.16, 0.34, Color(0.66, 0.44, 0.24), 12)
	bucket.position = Vector3(0, 0.17, reach)
	_tap.add_child(bucket)
	for y in [0.07, 0.29]:
		var rad: float = 0.215 if y > 0.2 else 0.178
		var hoop := Art.cylinder(rad, rad, 0.035, iron, 12)
		hoop.position = Vector3(0, y, reach)
		_tap.add_child(hoop)
	var handle := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.19
	tm.outer_radius = 0.21
	handle.mesh = tm
	handle.material_override = Art.mat(iron)
	handle.rotation = Vector3(PI * 0.5, PI * 0.5, 0)
	handle.position = Vector3(0, 0.34, reach)
	_tap.add_child(handle)
	var amber := Color(1.0, 0.62, 0.08)
	_sap_level = Art.cylinder(0.19, 0.19, 0.02, amber, 12)
	_sap_level.material_override = Art.mat(amber, true)
	_sap_level.position = Vector3(0, 0.345, reach)
	_sap_level.visible = sap > 0
	_sap_level.scale = Vector3.ONE * (0.6 if sap == 1 else 1.0)
	_tap.add_child(_sap_level)
	_drop = Art.sphere(0.04, amber, 5, 8)
	_drop.material_override = Art.mat(amber, true)
	_tap.add_child(_drop)


func _bucket_reach() -> float:
	return _size * TreeGoods.canopy_radius(_variant, 0.2) + 0.22


## A bead of sap swells at the spout, lets go and falls into the bucket.
func _drip(delta: float) -> void:
	if _drop == null:
		return
	_drip_t += delta
	var t := fmod(_drip_t, 2.2)
	var tip := Vector3(0, 0.41, _bucket_reach() - 0.06)
	_drop.visible = sap < TreeGoods.SAP_CAP and t < 1.9
	if t < 1.6:
		_drop.position = tip - Vector3(0, t * 0.015, 0)
		_drop.scale = Vector3(1.0, 1.0 + t * 0.3, 1.0) * (0.3 + t * 0.5)
	else:
		var f := (t - 1.6) / 0.3
		_drop.position = tip - Vector3(0, 0.02 + f * f * 0.05, -0.06 * f)


# ---------------------------------------------------------------- rope swing

## How far out from the trunk the swing hangs: just past the branches.
func swing_reach() -> float:
	return maxf(1.7, _size * TreeGoods.canopy_radius(_variant, 0.3) + 0.5)


func hang_swing(game: GameState, yaw: float) -> bool:
	if swing != null or felled or not game.remove_item("rope_swing", 1):
		return false
	_add_swing(game, yaw)
	Sfx.play_on(self, "clack", 0.8)
	_leaf_fall(14)
	game.say("Up goes the swing. [E] on the seat to sit.")
	return true


func _add_swing(game: GameState, yaw: float) -> void:
	swing = RopeSwing.new()
	swing.setup(self, yaw, game)
	add_child(swing)


## Felling the tree hands the swing back.
func _drop_swing(game: GameState) -> void:
	if swing == null:
		return
	if swing.rider != null and swing.rider.has_method("end_swing"):
		swing.rider.call("end_swing", false)
	swing.remove_from_group("interactable")
	swing.queue_free()
	swing = null
	game.add_item("rope_swing", 1)


## A big swing shakes the canopy; a really big one shakes the goods loose.
func swing_rustle(angle: float, game: GameState) -> void:
	if felled or _falling:
		return
	_wobble = maxf(_wobble, angle * 0.5)
	_leaf_fall(int(angle * 14.0))
	if angle > 0.95 and game != null and _shaken_day != game.day:
		drop_goods(game)


func has_trunk() -> bool:
	return trunk != null and is_instance_valid(trunk) and not trunk.is_queued_for_deletion() and trunk.sections > 0


## Pure (tested): another tree's trunk clips this one. It counts as one swing; a notched tree goes over too.
static func domino(hits_now: int, need: int) -> Dictionary:
	var h := hits_now + 1
	return {"hits": 0 if h >= need else h, "falls": h >= need}


## A falling neighbour slammed into us.
func domino_hit(game: GameState, dir: Vector3) -> bool:
	if felled:
		return false
	var r := domino(hits, hits_needed(game.count("copper_axe") > 0))
	hits = r["hits"]
	_wobble = 1.0
	FX.burst(self, global_position + Vector3(0, 2.6, 0), Color(0.16, 0.62, 0.42), 18, 0.12, 2.2, -2.0, "box", 160.0)
	Sfx.play_on(self, "thud", 0.8)
	if r["falls"]:
		felled = true
		days_felled = 0
		_drop_swing(game)
		game.say("DOMINO! Two trees for the price of one!")
		_fall(game, dir)
	else:
		game.say("The falling trunk notched its neighbour (%d/%d)." % [hits, hits_needed(game.count("copper_axe") > 0)])
	_refresh()
	return true


func _knock_neighbours(game: GameState, dir: Vector3) -> void:
	for n in (get_tree().get_nodes_in_group("choppable") if is_inside_tree() else get_parent().get_children()):
		var other := n as ChoppableTree
		if other != null and other != self and not other.felled and FX.in_fall_zone(global_position, dir, other.global_position, 5.0, 1.2):
			other.domino_hit(game, dir)


func _fall(game: GameState, forced_dir: Vector3 = Vector3.ZERO) -> void:
	if not is_inside_tree():
		return
	_falling = true
	_wobble = 0.0
	sway = Vector2.ZERO
	_drop_tap(game)
	_drop_swing(game)
	_leaf_fall(50)
	# Valheim-style: topples away from whoever swung the axe.
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var dir := forced_dir
	if dir == Vector3.ZERO:
		dir = FX.fall_dir(global_position, pl.global_position if pl != null else global_position - Vector3.RIGHT)
	var axis := FX.fall_axis(dir)
	var dist := pl.global_position.distance_to(global_position) if pl != null else 3.0
	# Warning: a red strip on the ground along the fall line, and a shout if you are standing in it.
	_show_fall_warning(dir)
	if pl != null and FX.in_fall_zone(global_position, dir, pl.global_position):
		game.say("TIMBER!! Move your feet!")
		Sfx.play_on(self, "thud", 0.7)
	# A last, enormous notch while it makes up its mind.
	var last := TreeNotch.build(_size, atan2(-dir.x, -dir.z) if forced_dir == Vector3.ZERO else notch_yaw, 3, 3, _variant)
	_trunk.add_child(last)
	Sfx.play_on(self, "crack", 0.7)
	Sfx.play_on(self, "creak", 0.55)
	# Splinters spit out of the stump as the last fibres give.
	FX.burst(self, global_position + Vector3(0, 0.5, 0), Color(0.72, 0.52, 0.3), FX.crack_splinters(_size), 0.07, 3.2, -9.0, "box")
	var tw := create_tween()
	tw.tween_method(func(a: float): _trunk.basis = Basis(axis, creak_angle(a)), 0.0, 1.0, CREAK)
	tw.tween_callback(func():
		Sfx.play_on(self, "creak", 0.8)
		_leaf_fall(18))
	tw.tween_method(func(a: float): _trunk.basis = Basis(axis, a), creak_angle(1.0), PI * 0.5, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		game.shake.emit(FX.fall_shake(dist))
		_crush(game, dir)
		_knock_neighbours(game, dir)
		FX.float_text(self, global_position + dir * 2.0 + Vector3(0, 1.6, 0), FX.fell_tally(WOOD_DROP, game.item_name("wood")))
		FX.shock_ring(self, global_position + dir * 2.8, Color(0.62, 0.55, 0.4), 4.0 + _size, 0.6)
		# The crown leaves a carpet of leaves behind that boots scuff through.
		LeafLitter.spawn(self, global_position, dir, _size)
		FX.burst(self, global_position + dir * 2.5 + Vector3(0, 0.3, 0), Color(0.45, 0.62, 0.25), 24, 0.16, 4.0, -6.0)
		FX.burst(self, global_position + dir * 2.5 + Vector3(0, 0.2, 0), Color(0.75, 0.68, 0.55), 16, 0.2, 2.0, -2.0, "sphere")
		# Leaves flutter down slowly (low gravity, wide spread) for a long moment.
		FX.burst(self, global_position + Vector3(0, 3.2, 0) + dir * 1.2, Color(0.5, 0.72, 0.28), 30, 0.12, 2.2, -0.9, "box", 180.0))
	# Thud rebound: bounces back a few degrees and settles.
	tw.tween_method(func(a: float): _trunk.basis = Basis(axis, a), PI * 0.5, PI * 0.46, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float): _trunk.basis = Basis(axis, a), PI * 0.46, PI * 0.5, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# The standing model hands over to a physical trunk that stays until you buck it.
	tw.tween_callback(func():
		_falling = false
		last.queue_free()
		_trunk.basis = Basis.IDENTITY
		_spawn_trunk(game, dir)
		_refresh())


## Pure (tested): how far (fraction of tree size) a pine's branches are raised off the ground.
static func trunk_lift(variant: String) -> float:
	return float({"A": 0.09, "B": 0.13}.get(variant, 0.0))


## Pure (tested): how much the stump model is stretched to reach up into the raised branches.
## The models' trunks run from -0.1 to 0.228 (A) or 0.137 (B) of their height.
static func base_stretch(variant: String) -> float:
	var top := 0.228 if variant == "A" else 0.137
	return (top + 0.1 + trunk_lift(variant)) / (top + 0.1)


## Pure (tested): the lean while the last fibres crack: a slow tip with a shudder in it.
static func creak_angle(u: float) -> float:
	var k := clampf(u, 0.0, 1.0)
	return 0.075 * k * k + sin(k * 38.0) * 0.012 * (1.0 - k)


func _spawn_trunk(game: GameState, dir: Vector3) -> void:
	if get_parent() == null or has_trunk():
		return
	trunk = FelledTrunk.new()
	trunk.setup(global_position, dir, WOOD_DROP, game)
	get_parent().add_child(trunk)


func on_new_day(game: GameState) -> void:
	if tapped and not felled:
		sap = TreeGoods.sap_after_night(sap)
		_show_tap()
	_hang_goods(game.day)
	if felled and not has_trunk():
		days_felled += 1
		if days_felled >= REGROW_DAYS:
			felled = false
			days_felled = 0
	_refresh()


func to_dict() -> Dictionary:
	var d := {"hits": hits, "felled": felled, "days_felled": days_felled, "shaken": _shaken_day}
	if hits > 0:
		d["notch"] = notch_yaw
	if tapped:
		d["tap"] = [sap, tap_yaw]
	if swing != null:
		d["swing"] = swing.rotation.y
	if has_trunk():
		d["trunk"] = trunk.to_dict()
	elif _falling:   # saved mid-fall: keep the wood
		d["trunk_pending"] = true
	return d


func from_dict(d: Dictionary) -> void:
	hits = int(d.get("hits", 0))
	notch_yaw = float(d.get("notch", 0.0))
	felled = bool(d.get("felled", false))
	days_felled = int(d.get("days_felled", 0))
	_shaken_day = int(d.get("shaken", -1))
	var tap: Array = d.get("tap", [])
	tapped = not tap.is_empty() and not felled
	sap = int(tap[0]) if tapped else 0
	tap_yaw = float(tap[1]) if tapped else 0.0
	_show_tap()
	var g := get_node_or_null("/root/Game") as GameState
	if swing != null:
		swing.queue_free()
		swing = null
	if d.has("swing") and not felled:
		_add_swing(g, float(d["swing"]))
	if g != null:
		_hang_goods(g.day)
	if has_trunk():
		trunk.queue_free()
	trunk = null
	if felled and get_parent() != null:
		var saved: Dictionary = d.get("trunk", {})
		if not saved.is_empty():
			trunk = FelledTrunk.new()
			trunk.restore(saved, get_node_or_null("/root/Game") as GameState)
			get_parent().add_child.call_deferred(trunk)
		elif d.get("trunk_pending", false):
			_spawn_trunk.call_deferred(get_node_or_null("/root/Game") as GameState, Vector3.RIGHT)
	_refresh()


## Show (or heal) the axe wound to match the hits so far.
func _show_notch() -> void:
	if _notch != null:
		_notch.queue_free()
		_notch = null
	if hits <= 0 or felled or _trunk == null:
		return
	var g := get_node_or_null("/root/Game") as GameState
	var need := hits_needed(g != null and g.count("copper_axe") > 0)
	_notch = TreeNotch.build(_size, notch_yaw, hits, need, _variant)
	_trunk.add_child(_notch)


func _refresh() -> void:
	if _trunk == null:
		return
	_show_notch()
	_trunk.visible = not felled or _falling
	_stump.visible = felled
	_leaves.emitting = not felled
	if _hung != null:
		_hung.visible = not felled
	# Collision only while standing.
	for c in get_children():
		if c is StaticBody3D:
			c.process_mode = Node.PROCESS_MODE_DISABLED if felled else Node.PROCESS_MODE_INHERIT


## Pulsing red strip on the ground showing where the trunk will land (fades after the thud).
func _show_fall_warning(dir: Vector3) -> void:
	var strip := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(2.2, 0.03, 5.0)
	strip.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.25, 0.2, 0.0)
	strip.material_override = m
	add_child(strip)
	strip.top_level = true
	strip.global_position = global_position + dir * 2.35 + Vector3(0, 0.08, 0)
	strip.global_rotation.y = atan2(dir.x, dir.z)
	var tw := strip.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.5, 0.25)
	tw.tween_property(m, "albedo_color:a", 0.15, 0.2)
	tw.tween_property(m, "albedo_color:a", 0.5, 0.2)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5)
	tw.tween_callback(strip.queue_free)


## The trunk lands: anything in the strip gets flattened. Player is winded + shoved aside, rabbits
## are bonked, crates splinter. Lighthearted: nobody is actually hurt.
func _crush(game: GameState, dir: Vector3) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var pl := tree.get_first_node_in_group("player") as Node3D
	if pl != null and pl.has_method("timber_bonk") and pl.vehicle == null and pl.soapbox == null and pl.mount == null and FX.in_fall_zone(global_position, dir, pl.global_position, 4.6, 0.9):
		pl.timber_bonk(dir.cross(Vector3.UP))
		game.say("BONK! The tree won that round.")
	for n in tree.get_nodes_in_group("huntable"):
		if n is Critter and n.visible and FX.in_fall_zone(global_position, dir, n.global_position, 4.6, 0.9):
			n.bonk(game)
	for n in tree.get_nodes_in_group("smashable"):
		if n is PropCrate and FX.in_fall_zone(global_position, dir, n.global_position, 4.6, 0.9):
			n.smash_hit()
			n.smash_hit()
