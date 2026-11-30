class_name TownBoard
extends Interactable
## The roadside notice board: one pinned note per townsperson with today's favour (it comes down,
## stamped with a tick, once done). It also sends friends' parcels to your doorstep each morning.

var game: GameState
var parcel_spot := Vector3(-8.0, 0.0, 6.0)
var _notes: Array[MeshInstance3D] = []
var _ticks: Array[Label3D] = []
var _t := 0.0

const NOTE_COLOURS := [Color(0.99, 0.95, 0.72), Color(0.98, 0.84, 0.86), Color(0.82, 0.94, 0.8)]


func _ready() -> void:
	name = "TownBoard"
	add_to_group("daily")
	add_to_group("townboard")
	interact_radius = 2.1
	if game == null:
		game = get_node("/root/Game")
	_build()
	_refresh_notes()


func _build() -> void:
	var timber: Shader = load("res://scripts/shaders/timber.gdshader")
	for x in [-1.25, 1.25]:
		var post := Art.solid_box(self, Vector3(x, 0, 0), Vector3(0.18, 2.2, 0.18), Art.WOOD.darkened(0.3))
		var pm := post.get_child(1) as MeshInstance3D
		pm.material_override = _wood(timber, Art.WOOD.darkened(0.3))
	for i in 5:
		var plank := Art.box(Vector3(2.4, 0.24, 0.08), Art.WOOD)
		plank.position = Vector3(0, 0.88 + i * 0.255, 0)
		plank.material_override = _wood(timber, Art.WOOD.lightened(0.03 * float(i % 2)))
		add_child(plank)
	for side in [-1.0, 1.0]:
		var roof := Art.box(Vector3(2.95, 0.08, 0.48), Art.ROOF)
		roof.position = Vector3(0, 2.33, side * 0.19)
		roof.rotation.x = side * 0.42
		add_child(roof)
	var title := Art.label("FAVOURS WANTED", 52, Color(1.0, 0.93, 0.7))
	title.position = Vector3(0, 2.72, 0)
	add_child(title)
	var shader: Shader = load("res://scripts/shaders/paper.gdshader")
	for i in Friendship.FOLK.size():
		var note := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.62, 0.78)
		quad.subdivide_width = 4
		quad.subdivide_depth = 8
		note.mesh = quad
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("paper", NOTE_COLOURS[i])
		m.set_shader_parameter("seed", float(i) * 3.7 + 1.0)
		note.material_override = m
		note.position = Vector3(-0.76 + i * 0.76, 1.36 + 0.06 * float(i % 2), 0.075)
		note.rotation.z = [0.07, -0.04, 0.05][i]
		add_child(note)
		var pin := Art.sphere(0.05, Color(0.9, 0.22, 0.2))
		pin.position = Vector3(0, 0.35, 0.05)
		note.add_child(pin)
		var who := Art.label(str(Friendship.FOLK[i]).split(" ")[-1], 30, Color(1, 1, 1))
		who.position = Vector3(0, 0.24, 0.1)
		who.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		who.pixel_size = 0.0075
		note.add_child(who)
		var tick := Art.label("DONE!", 40, Color(0.35, 1.0, 0.4))
		tick.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		tick.position = Vector3(0, -0.1, 0.12)
		tick.rotation.z = 0.3
		tick.pixel_size = 0.0085
		note.add_child(tick)
		_notes.append(note)
		_ticks.append(tick)


static func _wood(shader: Shader, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("base", tint)
	return m


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_refresh_notes()


func _refresh_notes() -> void:
	for i in _ticks.size():
		_ticks[i].visible = not Friendship.favour_open(game.friends, Friendship.FOLK[i], game.day)


## One page per townsperson for the talk box.
static func pages(g: GameState) -> Array:
	var out: Array = []
	for who in Friendship.FOLK:
		var f := Friendship.favour(who, g.day)
		var h := Friendship.hearts(g.friends, who)
		var state := "DONE for today. Hearts: %d/%d." % [h, Friendship.MAX_HEARTS]
		if Friendship.favour_open(g.friends, who, g.day):
			state = "%s x%d (you have %d). Pays $%d. Hearts: %d/%d." % [g.item_name(f["item"]), f["n"], g.count(f["item"]), f["pay"], h, Friendship.MAX_HEARTS]
		out.append("%s: \"%s\"\n%s" % [who, f["line"], state])
	return out


func get_prompt(_g: GameState) -> String:
	return "[E] Read the favour board"


func interact(g: GameState) -> void:
	var box := get_tree().get_first_node_in_group("talkbox") as TalkBox
	if box != null:
		box.show_notice("Favour Board - Day %d" % g.day, pages(g))
	Sfx.play_on(self, "rustle", 0.8)


func on_new_day(g: GameState) -> void:
	for p in Friendship.morning_parcels(g.friends, g.day):
		g.parcels.append(p)
	_refresh_notes()
	sync_parcels()


## Make the boxes on the doorstep match the saved list of unopened parcels.
func sync_parcels() -> void:
	var host := get_parent()
	if host == null:
		return
	var have := {}
	for n in get_tree().get_nodes_in_group("parcel"):
		var gp := n as GiftParcel
		if gp.is_queued_for_deletion():
			continue
		if game.parcels.has(gp.data):
			have[gp.data["from"]] = true
		else:
			gp.queue_free()
	for p in game.parcels:
		if have.has(p["from"]):
			continue
		var box := GiftParcel.new()
		box.data = p
		box.game = game
		var slot := maxi(0, Friendship.FOLK.find(p["from"]))
		box.position = parcel_spot + Vector3(slot * 0.85, 0, 0)
		host.add_child(box)
		have[p["from"]] = true
