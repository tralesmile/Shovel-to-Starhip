class_name BirdTableSpot
extends Interactable
## Run 95: Robin's Bird Table (build piece): a post with a little roofed tray. [E] sets out a
## Wriggly Worm (or an apple). Once a day, by daylight, a robin flies in, pecks it up, and
## trusts you a little more (RobinFriend). The table's contents live in its saved build entry
## (entry["f"]). Look: bird_table.gdshader (weathered planks, moss on the roof, bird lime).

const TRAY_Y := 1.12
const SHADER := preload("res://scripts/shaders/bird_table.gdshader")

var entry := {}
var food := ""
var _food_node: Node3D
var _worm_mesh: MeshInstance3D
var _apple_mesh: MeshInstance3D
var _wobble := 0.0


## Pure (tested): what you would set out from these pockets ("" = nothing, or it is stocked).
static func fill_with(table_food: String, inv: Dictionary) -> String:
	if table_food != "":
		return ""
	if int(inv.get("worm", 0)) > 0:
		return "worm"
	if int(inv.get("apple", 0)) > 0:
		return "apple"
	return ""


## Pure (tested): will the robin come to this table now?
static func robin_visits(table_food: String, fed_day: int, day: int, tod: float) -> bool:
	return table_food != "" and fed_day != day and not Police.is_night(tod)


func _ready() -> void:
	add_to_group("bird_table")
	interact_radius = 1.5
	_build()
	_show()


func perch_point() -> Vector3:
	return global_position + Vector3(0, TRAY_Y + 0.03, 0.1)


func set_food(id: String) -> void:
	food = id
	if not entry.is_empty():
		if id == "":
			entry.erase("f")
		else:
			entry["f"] = id
	_show()


func get_prompt(game: GameState) -> String:
	var h := "  (robin: %d/%d hearts)" % [game.robin_hearts, RobinFriend.MAX_HEARTS]
	if food != "":
		if game.robin_fed_day == game.day:
			return "Bird Table: %s set out for tomorrow%s" % [game.item_name(food), h]
		return "Bird Table: %s waiting for the robin%s" % [game.item_name(food), h]
	var f := fill_with(food, game.inventory)
	if f == "":
		return "Bird Table (empty; robins love worms, or an apple)" + h
	return "[E] Set out a %s for the robin%s" % [game.item_name(f), h]


func interact(game: GameState) -> void:
	var f := fill_with(food, game.inventory)
	if f == "":
		return
	game.remove_item(f, 1)
	set_food(f)
	_wobble = 1.0
	Sfx.play_on(self, "blip", 1.3)
	game.say("You set a %s on the Bird Table. Now stand back and look casual." % game.item_name(f))


## The robin ate it: the tray rocks, crumbs fly, trust goes up. Returns what she ate.
func eaten(game: GameState) -> String:
	var was := food
	set_food("")
	_wobble = 0.7
	if game != null:
		var before := game.robin_hearts
		game.robin_hearts = RobinFriend.after_meal(game.robin_hearts, game.robin_fed_day, game.day)
		game.robin_fed_day = game.day
		if game.robin_hearts > before:
			game.say(RobinFriend.meal_line(game.robin_hearts))
			FX.float_text(get_parent(), perch_point() + Vector3(0, 0.5, 0), "♥ %d" % game.robin_hearts, Color(0.95, 0.4, 0.35))
	return was


func _wood(tint: Color, part: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("part", part)
	return m


func _build() -> void:
	var wood := Color(0.55, 0.4, 0.24)
	var post := Art.box(Vector3(0.11, TRAY_Y, 0.11), wood)
	post.position.y = TRAY_Y * 0.5
	post.material_override = _wood(wood, 0.0)
	add_child(post)
	# Cross feet so it stands.
	for r in [0.0, PI * 0.5]:
		var foot := Art.box(Vector3(0.5, 0.06, 0.08), wood.darkened(0.15))
		foot.position.y = 0.03
		foot.rotation.y = r
		foot.material_override = _wood(wood.darkened(0.15), 0.0)
		add_child(foot)
	var tray := Art.box(Vector3(0.56, 0.04, 0.46), wood.lightened(0.05))
	tray.position.y = TRAY_Y
	tray.material_override = _wood(wood.lightened(0.05), 1.0)
	add_child(tray)
	# A lip round the tray so the crumbs stay on.
	for sz in [-1.0, 1.0]:
		var lip := Art.box(Vector3(0.56, 0.05, 0.025), wood.darkened(0.1))
		lip.position = Vector3(0, TRAY_Y + 0.04, sz * 0.22)
		add_child(lip)
	# Two corner posts and a little pitched roof.
	for sx in [-1.0, 1.0]:
		var cp := Art.box(Vector3(0.035, 0.3, 0.035), wood.darkened(0.1))
		cp.position = Vector3(sx * 0.25, TRAY_Y + 0.17, -0.18)
		add_child(cp)
		var cp2 := Art.box(Vector3(0.035, 0.3, 0.035), wood.darkened(0.1))
		cp2.position = Vector3(sx * 0.25, TRAY_Y + 0.17, 0.18)
		add_child(cp2)
		var roof := Art.box(Vector3(0.36, 0.025, 0.58), Color(0.42, 0.3, 0.2))
		roof.position = Vector3(sx * 0.15, TRAY_Y + 0.4, 0)
		roof.rotation.z = -sx * 0.6
		roof.material_override = _wood(Color(0.42, 0.3, 0.2), 2.0)
		add_child(roof)
	_food_node = Node3D.new()
	_food_node.position = Vector3(-0.08, TRAY_Y + 0.03, -0.04)
	add_child(_food_node)
	_worm_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012
	cm.bottom_radius = 0.012
	cm.height = 0.16
	cm.rings = 10
	cm.radial_segments = 5
	_worm_mesh.mesh = cm
	var wm := ShaderMaterial.new()
	wm.shader = WoodLog.WORM_SHADER
	wm.set_shader_parameter("length_m", 0.16)
	wm.set_shader_parameter("wiggle", 1.0)
	_worm_mesh.material_override = wm
	_worm_mesh.rotation = Vector3(0, 0.7, PI * 0.5)
	_worm_mesh.position.y = 0.012
	_food_node.add_child(_worm_mesh)
	_apple_mesh = Art.sphere(0.05, Color(0.8, 0.15, 0.12), 8, 10)
	_apple_mesh.position.y = 0.045
	_food_node.add_child(_apple_mesh)


func _show() -> void:
	if _food_node == null:
		return
	_worm_mesh.visible = food == "worm"
	_apple_mesh.visible = food == "apple"


func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta * 2.0)
		rotation.z = sin(_wobble * 28.0) * 0.05 * _wobble
