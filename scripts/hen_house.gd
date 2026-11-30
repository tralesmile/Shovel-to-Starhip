class_name HenHouse
extends Node3D
## Keeps the whole coop together: which pens are shut, which hens live in them, what happens
## overnight (hatching, chicks growing up) and re-creating hatched hens after a load.

const GLOW_TIME := 2.6

var game: GameState
var _shut := {}
var _stamp := -1              ## BuildWorld.revision the wall map was made from
var _seen_nests := {}         ## nest id -> tiles in its pen last time (to celebrate closing one)
var _check := 0.0


func _ready() -> void:
	add_to_group("henhouse")
	add_to_group("daily")
	if game == null:
		game = get_node_or_null("/root/Game") as GameState
	if game != null:
		game.built_loaded.connect(func(): restore.call_deferred())


func world() -> BuildWorld:
	return get_tree().get_first_node_in_group("buildworld") as BuildWorld


func shut_sides() -> Dictionary:
	var bw := world()
	var rev := bw.revision if bw != null else 0
	if rev != _stamp and game != null:
		_stamp = rev
		_shut = HenPen.walls(BuildWorld.grid_items(game.built))
	return _shut


## The tiles of the shut pen containing `at`, or [] if it is open to the world.
func pen_at(at: Vector3) -> Array:
	if at.x > 300.0:
		return []
	return HenPen.enclosure(shut_sides(), BuildGrid.cell_of(at.x, at.z))


func nest_in(cells: Array) -> NestSpot:
	var best: NestSpot = null
	for n in get_tree().get_nodes_in_group("nest"):
		var nest := n as NestSpot
		if nest.is_queued_for_deletion() or nest.get_parent().is_queued_for_deletion() or not on_ground(nest):
			continue
		if cells.has(BuildGrid.cell_of(nest.global_position.x, nest.global_position.z)) and (best == null or (nest.has_room() and nest.sitter == null)):
			best = nest
	return best


## Only a nest on the ground floor serves a pen (hens do not do stairs).
static func on_ground(nest: NestSpot) -> bool:
	var piece := nest.get_parent() as BuildPiece
	return piece == null or piece.level == 0


func all_hens() -> Array:
	return get_tree().get_nodes_in_group("flock")


func hens_in(cells: Array) -> Array:
	return all_hens().filter(func(h): return h.penned and cells.has(h.pen_cell))


func flock_size() -> int:
	return all_hens().filter(func(h): return h.tamed).size() + get_tree().get_nodes_in_group("chick").size()


## A friendly hen has been put (or landed) somewhere: does she move in?
func try_settle(hen: Critter, quiet: bool = false) -> bool:
	if not hen.tamed or hen.penned or hen.held:
		return false
	var cells := pen_at(hen.global_position)
	if cells.is_empty() or nest_in(cells) == null:
		return false
	hen.move_in(BuildGrid.cell_of(hen.global_position.x, hen.global_position.z))
	if not quiet and game != null:
		game.say("Your hen likes it here! She is settled in the pen (%d living in it)." % hens_in(cells).size())
		Sfx.play_on(hen, "cluck", 1.1)
		hen._hearts_burst(6)
	return true


## After building: celebrate a pen that has just been shut round a nest, and let hens that were
## standing inside move in.
func check_pens() -> void:
	var now := {}
	for n in get_tree().get_nodes_in_group("nest"):
		var nest := n as NestSpot
		if nest.is_queued_for_deletion() or nest.get_parent().is_queued_for_deletion():
			continue
		var id := nest.get_instance_id()
		var cells := pen_at(nest.global_position)
		now[id] = cells.size()
		if cells.is_empty():
			continue
		if int(_seen_nests.get(id, 0)) == 0:
			celebrate(cells)
			if game != null:
				game.say("PEN COMPLETE! %d tile%s of prime hen real estate." % [cells.size(), "" if cells.size() == 1 else "s"])
		for h in all_hens():
			if not h.penned and cells.has(BuildGrid.cell_of(h.global_position.x, h.global_position.z)):
				try_settle(h)
	_seen_nests = now


## The pen floor lights up tile by tile, spreading out from where you closed it.
func celebrate(cells: Array) -> void:
	for i in cells.size():
		var c: Vector2i = cells[i]
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * 1.84
		q.mesh = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1.0, 0.86, 0.35, 0.0)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		var at := HenPen.cell_centre(c)
		q.global_position = Vector3(at.x, Terrain.height_at(at.x, at.y) + 0.17, at.y)
		var tw := q.create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(m, "albedo_color:a", 0.55, 0.18)
		tw.parallel().tween_property(q, "scale", Vector3.ONE, 0.35).from(Vector3.ONE * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(GLOW_TIME * 0.5)
		tw.tween_property(m, "albedo_color:a", 0.0, GLOW_TIME * 0.5)
		tw.tween_callback(q.queue_free)
	Sfx.play_on(self, "fanfare", 1.3)


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.4
	var bw := world()
	if bw != null and bw.revision != _checked_rev:
		_checked_rev = bw.revision
		check_pens()


var _checked_rev := -1


# ---------------------------------------------------------------- overnight

func on_new_day(g: GameState) -> void:
	# Chicks grow first, so one hatching today does not also age today.
	for c in get_tree().get_nodes_in_group("chick"):
		var chick := c as Chick
		chick.age += 1
		chick.scale = Vector3.ONE * Chick.size_for(chick.age)
		if HenPen.grown(chick.age):
			grow_up(chick, g)
	var size := flock_size()
	for n in get_tree().get_nodes_in_group("nest"):
		var nest := n as NestSpot
		if nest.hatching:
			size += 1
			continue
		var cells := pen_at(nest.global_position)
		if cells.is_empty() or not HenPen.will_hatch(nest.eggs, hens_in(cells).size(), size):
			continue
		if nest.start_hatch(g):
			size += 1
	save_chicks(g)


## A chick has just burst out of its shell.
func chick_born(at: Vector3, from: Vector3 = Vector3.INF) -> Chick:
	var cells := pen_at(at)
	if cells.is_empty():
		cells = pen_at(at - Vector3(0, 0, 0.75))
	var c := _spawn_chick(at, 0)
	if from != Vector3.INF:
		c.leap_from(from)
	var hens := hens_in(cells)
	if not hens.is_empty():
		c.mum = hens[randi() % hens.size()]
	_line_up()
	if game != null:
		save_chicks(game)
		game.say("A CHICK! It has imprinted on %s." % ("the nearest hen" if c.mum != null else "the nest box"))
	return c


func _spawn_chick(at: Vector3, nights: int) -> Chick:
	var c := Chick.new()
	c.age = nights
	c.position = Vector3(at.x, Critter.ground_y(at.x, at.z), at.z)
	add_child(c)
	return c


## Each chick takes the next place behind its mum; orphans find a new one.
func _line_up() -> void:
	var count := {}
	for c in get_tree().get_nodes_in_group("chick"):
		var chick := c as Chick
		if chick.is_queued_for_deletion():
			continue
		if chick.mum == null or not is_instance_valid(chick.mum) or not chick.mum.penned:
			chick.mum = null
			var hens := hens_in(pen_at(chick.global_position))
			if not hens.is_empty():
				chick.mum = hens[0]
		var key := chick.mum.get_instance_id() if chick.mum != null else 0
		chick.order = int(count.get(key, 0))
		count[key] = chick.order + 1


func grow_up(chick: Chick, g: GameState) -> Critter:
	var at := chick.global_position
	chick.remove_from_group("chick")
	chick.queue_free()
	var nm := next_hen_name()
	var hen := _spawn_hen(nm, at)
	hen.befriend(g)
	g.flock.append(nm)
	try_settle(hen, true)
	if is_inside_tree():
		FeatherDrift.puff(self, at + Vector3(0, 0.4, 0), Color(1.0, 0.9, 0.35), 12)
	g.say("A chick has grown into a hen. The flock grows!")
	return hen


func next_hen_name() -> String:
	var i := 4          # Chicken_0..3 came with the farm
	while get_parent().has_node("Chicken_%d" % i):
		i += 1
	return "Chicken_%d" % i


func _spawn_hen(nm: String, at: Vector3) -> Critter:
	var h := Critter.new()
	h.name = nm
	h.kind = Critter.Kind.CHICKEN
	h.roam = 2.0
	h.position = at
	get_parent().add_child(h)
	return h


func save_chicks(g: GameState) -> void:
	var out: Array = []
	for c in get_tree().get_nodes_in_group("chick"):
		if not c.is_queued_for_deletion():
			out.append({"x": snappedf(c.global_position.x, 0.01), "z": snappedf(c.global_position.z, 0.01), "age": c.age})
	g.chicks = out


## After a load: bring back hatched hens and chicks, then let the nests read their eggs.
func restore() -> void:
	if game == null:
		return
	for nm in game.flock:
		if not get_parent().has_node(str(nm)):
			var h := _spawn_hen(str(nm), Vector3(-8, 0, 6.5))
			if game.saved_world.has(str(nm)):
				h.from_dict(game.saved_world[str(nm)])
	for c in get_tree().get_nodes_in_group("chick"):
		c.remove_from_group("chick")
		c.queue_free()
	for d in game.chicks:
		_spawn_chick(Vector3(float(d.get("x", 0)), 0, float(d.get("z", 0))), int(d.get("age", 0)))
	_stamp = -1
	# Pens that were already shut should not celebrate again.
	_seen_nests = {}
	for n in get_tree().get_nodes_in_group("nest"):
		if not n.is_queued_for_deletion():
			(n as NestSpot).reload(game)
			_seen_nests[n.get_instance_id()] = pen_at((n as NestSpot).global_position).size()
	var bw := world()
	if bw != null:
		_checked_rev = bw.revision
	_line_up()
