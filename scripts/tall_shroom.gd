class_name TallShroom
extends Interactable
## A harvestable toadstool. Chop the stem with the Axe: it creaks, topples, and the cap breaks off
## and rolls away like a loose cartwheel before bursting into slices and glowing spores you pick up.
## Grows back after REGROW_DAYS with a springy pop.

const HITS := 3
const REGROW_DAYS := 2
const STEM_DROP := 1

var kind := "violet"
var stem_height := 2.0
var cap_radius := 1.0
var hits := 0
var felled := false
var days_felled := 0
var rolling: ShroomCapBody = null

var _stem_root: Node3D
var _cap: MeshInstance3D
var _stump: Node3D
var _body: StaticBody3D
var _wobble := 0.0
var _falling := false


## Pure (tested): swings to fell; the copper axe saves one.
static func hits_needed(upgraded: bool) -> int:
	return HITS - 1 if upgraded else HITS


## Pure (tested): what the cap bursts into. Glowing kinds carry more spores.
static func cap_yield(cap_kind: String) -> Dictionary:
	var glowing := float(ShroomKit.KINDS[cap_kind][3]) > 0.0
	return {"sporecap": 2, "glowspore": 2 if glowing else 1}


func _ready() -> void:
	add_to_group("daily")
	add_to_group("saveable")
	add_to_group("tall_shroom")
	interact_radius = 1.9
	_body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = cap_radius * 0.24
	cyl.height = stem_height
	shape.shape = cyl
	shape.position.y = stem_height * 0.5
	_body.add_child(shape)
	add_child(_body)
	_stem_root = Node3D.new()
	add_child(_stem_root)
	_stem_root.add_child(ShroomKit.stem(cap_radius * 0.22, stem_height))
	var collar := ShroomKit.lathe([Vector2(0, 0), Vector2(cap_radius * 0.34, 0.0), Vector2(cap_radius * 0.2, 0.14), Vector2(0, 0.14)], 14)
	var ruff := MeshInstance3D.new()
	ruff.mesh = collar
	ruff.material_override = Art.mat(ShroomKit.STEM.darkened(0.12))
	ruff.position.y = stem_height * 0.68
	_stem_root.add_child(ruff)
	_cap = ShroomKit.cap(kind, cap_radius, cap_radius * 0.55)
	_cap.position.y = stem_height - 0.05
	_stem_root.add_child(_cap)
	_stump = ShroomKit.stem(cap_radius * 0.22, 0.28)
	add_child(_stump)
	_refresh()


func _process(delta: float) -> void:
	if felled or _falling:
		return
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta * 3.0)
		_stem_root.rotation.z = sin(_wobble * 18.0) * 0.11 * _wobble
	else:
		var t := Time.get_ticks_msec() * 0.001 + position.x
		_stem_root.rotation.z = sin(t * 1.1) * 0.025


func get_prompt(game: GameState) -> String:
	if felled:
		return "A mushroom stub. It'll sprout again soon."
	if game.current_tool == GameState.Tool.AXE:
		return "[E] Chop toadstool (%d/%d)" % [hits, hits_needed(game.count("copper_axe") > 0)]
	return "A very tall toadstool. Use the Axe [4]."


func interact(game: GameState) -> void:
	if felled:
		game.say("The stub smells faintly of soup.")
		return
	if game.current_tool != GameState.Tool.AXE:
		ShroomKit.wobble(_cap, 0.5)
		_wobble = 0.6
		game.say("Boing. It wobbles politely.")
		return
	chop(game, _away_from_player())


func chop(game: GameState, dir: Vector3) -> void:
	if felled:
		return
	hits += 1
	var need := hits_needed(game.count("copper_axe") > 0)
	_wobble = 1.0
	ShroomKit.wobble(_cap, 0.7)
	Sfx.play_on(self, "chop", 1.35)
	var glow: Color = ShroomKit.KINDS[kind][2]
	FX.burst(self, global_position + Vector3(0, 0.8, 0), ShroomKit.STEM, 9, 0.1, 3.2)
	FX.burst(self, global_position + Vector3(0, stem_height, 0), glow, 10, 0.07, 1.4, -0.8, "sphere", 160.0, true)
	if is_inside_tree():
		FX.hit_stop(get_tree(), 0.3 if hits < need else 0.7)
	if hits >= need:
		hits = 0
		felled = true
		days_felled = 0
		game.say("TIM-BERRR... mushroom edition!")
		_fall(game, dir)
	_refresh()


func _away_from_player() -> Vector3:
	if not is_inside_tree():
		return Vector3.BACK
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	return FX.fall_dir(global_position, pl.global_position if pl != null else global_position + Vector3(0, 0, 1))


## The stem tips over slowly, speeds up, and thumps down; the cap snaps off on the way.
func _fall(game: GameState, dir: Vector3) -> void:
	if not is_inside_tree():
		return
	_falling = true
	var axis := FX.fall_axis(dir)
	_stem_root.rotation = Vector3.ZERO
	var tw := create_tween()
	tw.tween_method(func(a: float): _stem_root.basis = Basis(axis, a), 0.0, PI * 0.28, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_cap.visible = false
		_spawn_cap(game, dir, axis)
		Sfx.play_on(self, "crack", 0.75))
	tw.tween_method(func(a: float): _stem_root.basis = Basis(axis, a), PI * 0.28, PI * 0.5, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		var mid := global_position + dir * stem_height * 0.6 + Vector3(0, 0.25, 0)
		game.shake.emit(0.22)
		Sfx.play_on(self, "thud", 0.85)
		FX.burst(self, mid, ShroomKit.STEM, 16, 0.15, 3.0, -7.0)
		for i in STEM_DROP:
			_drop(game, "sporecap", mid))
	tw.tween_interval(0.25)
	tw.tween_callback(func():
		_falling = false
		_stem_root.basis = Basis.IDENTITY
		_refresh())


func _spawn_cap(game: GameState, dir: Vector3, axis: Vector3) -> void:
	if get_parent() == null:
		return
	var body := ShroomCapBody.new()
	body.kind = kind
	body.radius = cap_radius * 0.9
	body.game = game
	get_parent().add_child(body)
	body.global_position = global_position + Vector3(0, stem_height * 0.82, 0) + dir * stem_height * 0.75
	# Tip it up on its rim so it wheels away along the fall line.
	body.global_basis = Basis(axis, PI * 0.5)
	body.linear_velocity = dir * 3.6 + Vector3(0, 1.6, 0)
	body.angular_velocity = axis * 7.0
	rolling = body


func _drop(game: GameState, item: String, at: Vector3) -> void:
	var host := get_parent()
	if host == null:
		return
	var p := WoodLog.new()
	p.game = game
	p.item_id = item
	p.chunk_color = WoodLog.drop_color(item)
	host.add_child(p)
	p.global_position = at
	p.pop()


func on_new_day(_game: GameState) -> void:
	if not felled:
		return
	days_felled += 1
	if days_felled >= REGROW_DAYS:
		felled = false
		days_felled = 0
		_refresh()
		if is_inside_tree() and _stem_root != null:
			_stem_root.scale = Vector3.ONE * 0.1
			create_tween().tween_property(_stem_root, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_refresh()


func to_dict() -> Dictionary:
	return {"hits": hits, "felled": felled, "days_felled": days_felled}


func from_dict(d: Dictionary) -> void:
	hits = int(d.get("hits", 0))
	felled = bool(d.get("felled", false))
	days_felled = int(d.get("days_felled", 0))
	_refresh()


func _refresh() -> void:
	if _stem_root == null:
		return
	_stem_root.visible = not felled or _falling
	_cap.visible = not felled
	_stump.visible = felled
	_body.process_mode = Node.PROCESS_MODE_DISABLED if felled else Node.PROCESS_MODE_INHERIT
