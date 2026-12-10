class_name LeafPile
extends Interactable
## The heap you sweep a leaf-litter patch into. It stays put as a springy dome of leaves:
## jump into it (from a hop, a roof, a zipline...) and it bursts into a shower of fluttering
## leaves, cushions your landing and slumps a little, then plumps itself back up. The first
## dive into a fresh pile shakes out whatever was hiding inside. [E] bags it as Compost, or
## if a Compost Bin is close by the leaves fly straight into the bin to rot into Leaf Mould.
## One draw call (a MultiMesh dome with leaf_pile.gdshader).

const SHADER := preload("res://scripts/shaders/leaf_pile.gdshader")
const RADIUS := 0.95            ## landing anywhere inside this counts as "in the pile"
const BIN_REACH := 5.0          ## a Compost Bin this close takes the leaves directly
const SURPRISES := ["carrot_seed", "beetle", "pinecone", "coin", "apple", "nothing"]

var compost := 2               ## what it bags into (set from the litter it came from)
var fluff := 1.0               ## 1 = plump dome, slumps when dived into, recovers
var dived := false             ## first dive shakes out a surprise
var surprise := ""
var _mat: ShaderMaterial
var _jiggle := 0.0
var _mm: MultiMeshInstance3D
var _bagging := -1.0


## Pure (tested): leaves in the dome, more for a richer pile.
static func pile_leaves(compost_amount: int) -> int:
	return clampi(70 + compost_amount * 22, 70, 220)


## Pure (tested): how much a dive squashes the pile (harder falls slump it more; it never vanishes).
static func fluff_after_dive(fl: float, fall: float) -> float:
	return maxf(0.35, fl - clampf(0.15 + fall * 0.03, 0.15, 0.45))


## Pure (tested): leaves flung out of the pile by a dive (a belly-flop from height is a blizzard).
static func burst_count(fall: float) -> int:
	return clampi(int(14.0 + fall * 4.0), 14, 60)


## Pure (tested): did the farmer land in the pile? Horizontal distance to its middle, and a
## real drop (not just walking in).
static func is_dive(offset: Vector3, fall: float) -> bool:
	return Vector2(offset.x, offset.z).length() <= RADIUS and fall >= 2.5


## Pure (tested): a soft landing; the pile eats most of the impact so you never get the
## hard-landing squash/thud (returns the fall speed the player should feel).
static func cushioned(fall: float) -> float:
	return fall * 0.2


## Pure (tested): what the first dive shakes out. Seeded by day and spot so it is stable.
static func surprise_for(day: int, spot: Vector3) -> String:
	var h := absi(hash(Vector3i(int(spot.x), int(spot.z), day)))
	return SURPRISES[h % SURPRISES.size()]


static func spawn(host: Node, at: Vector3, compost_amount: int, day: int) -> LeafPile:
	var p := LeafPile.new()
	p.compost = compost_amount
	p.surprise = surprise_for(day, at)
	host.add_child(p)
	p.global_position = at
	return p


func _ready() -> void:
	add_to_group("leaf_pile")
	interact_radius = 1.9
	_build()


func _build() -> void:
	var n := pile_leaves(compost)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.3)
	mm.mesh = q
	mm.instance_count = n
	var r := 0.75 + compost * 0.04
	var h := 0.55 + compost * 0.03
	for i in n:
		# Even-ish spread over a dome (golden-angle spiral), leaves facing outward, tilted at random.
		var t := (float(i) + 0.5) / float(n)
		var a := float(i) * 2.39996
		var up := sqrt(1.0 - t)               # more leaves near the base
		var ring := sqrt(1.0 - up * up)
		var dir := Vector3(cos(a) * ring, up, sin(a) * ring)
		var pos := Vector3(dir.x * r, dir.y * h, dir.z * r) * randf_range(0.82, 1.02)
		var b := Basis.looking_at(dir.normalized() + Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.5, 0.5)), Vector3.UP)
		b = b.rotated(dir.normalized(), randf() * TAU)
		mm.set_instance_transform(i, Transform3D(b, pos))
		mm.set_instance_custom_data(i, Color(randf(), randf(), up, 0.0))
	_mm = MultiMeshInstance3D.new()
	_mm.multimesh = mm
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mm.material_override = _mat
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm.custom_aabb = AABB(Vector3(-1.3, -0.1, -1.3), Vector3(2.6, 1.4, 2.6))
	add_child(_mm)
	# A dark core so you can't see through the leaves to the grass.
	var core := Art.sphere(0.5, Color(0.32, 0.24, 0.12))
	core.scale = Vector3(r * 1.6, h * 1.3, r * 1.6)
	core.position.y = 0.0
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)


func near_bin() -> CompostBinSpot:
	var best: CompostBinSpot = null
	var bd := BIN_REACH
	for b in get_tree().get_nodes_in_group("compost_bin"):
		var bin := b as CompostBinSpot
		if bin == null or bin.room() <= 0:
			continue
		var d := bin.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = bin
	return best


func get_prompt(_game: GameState) -> String:
	if _bagging >= 0.0:
		return ""
	if near_bin() != null:
		return "[E] Fork the leaf pile into the Compost Bin (or jump in it first!)"
	return "[E] Bag the leaf pile as compost (or jump in it first!)"


func interact(game: GameState) -> void:
	if _bagging >= 0.0:
		return
	_bagging = 0.0
	var bin := near_bin()
	var host := get_parent()
	if bin != null:
		var took := bin.add_leaves(compost)
		FX.leaf_flutter(self, global_position + Vector3(0, 0.6, 0), 30, 2.5, (bin.global_position - global_position).normalized())
		game.say("Whumph. Leaves into the bin. Gran says they'll be Leaf Mould by morning.")
		var left := compost - took
		for i in left:
			Boulder.spawn_ore(host, game, "compost", global_position + Vector3(0, 0.5, 0), Vector3(randf_range(-1.5, 1.5), 3.0, randf_range(-1.5, 1.5)), 0.35)
	else:
		for i in compost:
			var a := TAU * float(i) / float(compost) + randf() * 0.5
			Boulder.spawn_ore(host, game, "compost", global_position + Vector3(0, 0.5, 0), Vector3(cos(a) * 1.6, 3.2, sin(a) * 1.6), 0.35)
		FX.float_text(host, global_position + Vector3(0, 1.2, 0), "+%d Compost" % compost, Color(0.75, 0.6, 0.35))
		FX.leaf_flutter(self, global_position + Vector3(0, 0.5, 0), 22, 2.0)
	FX.shock_ring(self, global_position, Color(0.7, 0.6, 0.35), 1.6, 0.4)
	Sfx.play_on(self, "rustle", 0.8)


## The farmer landed in us. Returns the fall speed they should actually feel (cushioned).
func dive(game: GameState, fall: float, by: Node3D) -> float:
	var n := burst_count(fall)
	FX.leaf_flutter(self, global_position + Vector3(0, 0.5, 0), n, 2.0 + fall * 0.35)
	FX.shock_ring(self, global_position, Color(0.75, 0.55, 0.25), 1.8, 0.35)
	Sfx.play_on(self, "rustle", 0.7)
	Sfx.play_on(self, "rustle", 1.1)
	fluff = fluff_after_dive(fluff, fall)
	_jiggle = 1.0
	game.shake.emit(0.03 + fall * 0.004)
	if not dived:
		dived = true
		_shake_out(game, by)
	else:
		game.say(["Fwoosh!", "Leaves everywhere. Worth it.", "Crunch-a-lunch!", "You surface, festooned."][randi() % 4])
	return cushioned(fall)


func _shake_out(game: GameState, _by: Node3D) -> void:
	var host := get_parent()
	var out := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 2.0 + Vector3(0, 4.0, 0)
	match surprise:
		"nothing":
			game.say("FWOOSH! You emerge wearing most of the pile. Pure joy, no loot.")
		"beetle":
			game.say("FWOOSH! A very offended beetle storms out of the pile and leaves a pinecone as a fine.")
			Boulder.spawn_ore(host, game, "pinecone", global_position + Vector3(0, 0.7, 0), out, 0.4)
		"coin":
			game.earn(5)
			game.say("FWOOSH! Something jingles. Five coins tumble out of the leaves!")
			FX.burst(self, global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.3), 10, 0.06, 3.0, -9.0, "box", 70.0, true)
			Sfx.play_on(self, "coin")
		_:
			var id: String = surprise if GameState.ITEMS.has(surprise) else "compost"
			game.say("FWOOSH! Out of the pile flies: %s!" % game.item_name(id))
			Boulder.spawn_ore(host, game, id, global_position + Vector3(0, 0.7, 0), out, 0.4)


func _process(delta: float) -> void:
	if _bagging >= 0.0:
		_bagging += delta * 3.0
		scale = Vector3(1.0 + _bagging * 0.2, maxf(0.01, 1.0 - _bagging), 1.0 + _bagging * 0.2)
		if _bagging >= 1.0:
			queue_free()
		return
	fluff = minf(1.0, fluff + delta * 0.12)   # plumps itself back up over a few seconds
	_jiggle = maxf(0.0, _jiggle - delta * 1.4)
	if _mat != null:
		_mat.set_shader_parameter("fluff", fluff)
		_mat.set_shader_parameter("jiggle", _jiggle)
	var wob := sin(_jiggle * 22.0) * 0.12 * _jiggle
	scale = Vector3(1.0 + (1.0 - fluff) * 0.35 - wob, fluff + wob, 1.0 + (1.0 - fluff) * 0.35 - wob)
