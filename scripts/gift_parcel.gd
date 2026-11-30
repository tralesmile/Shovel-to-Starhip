class_name GiftParcel
extends Interactable
## A wrapped present from a friend. It drops onto your doorstep, squashes, and [E] bursts it open:
## everything inside pops out as pick-ups.

const WRAP := {"Pip": Color(0.35, 0.65, 0.95), "Dame Gertrude": Color(0.85, 0.35, 0.55), "Bork": Color(0.8, 0.58, 0.28)}
const DROP_HEIGHT := 2.6

var data: Dictionary = {}     ## {"from", "items"}, the same object as in Game.parcels
var game: GameState
var _body: Node3D
var _y := DROP_HEIGHT
var _vy := 0.0
var _squash := 0.0
var _opened := false


func _ready() -> void:
	add_to_group("parcel")
	interact_radius = 1.4
	if game == null:
		game = get_node("/root/Game")
	_body = Node3D.new()
	add_child(_body)
	var wrap: Color = WRAP.get(data.get("from", ""), Color(0.5, 0.8, 0.5))
	var ribbon := Color(1.0, 0.88, 0.35)
	var box := Art.box(Vector3(0.55, 0.42, 0.55), wrap)
	box.position.y = 0.21
	_body.add_child(box)
	for size in [Vector3(0.1, 0.44, 0.57), Vector3(0.57, 0.44, 0.1)]:
		var band := Art.box(size, ribbon)
		band.position.y = 0.215
		_body.add_child(band)
	for side in [-1.0, 1.0]:
		var loop := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.06
		torus.outer_radius = 0.13
		torus.rings = 12
		torus.ring_segments = 6
		loop.mesh = torus
		loop.material_override = Art.mat(ribbon)
		loop.position = Vector3(side * 0.11, 0.5, 0)
		loop.rotation = Vector3(PI / 2.0, 0, side * 0.55)
		_body.add_child(loop)
	var tag := Art.label("from %s" % data.get("from", "a friend"), 34, Color(1.0, 0.96, 0.8))
	tag.position = Vector3(0, 0.92, 0)
	tag.visibility_range_end = 9.0
	add_child(tag)
	_body.position.y = _y


func _process(delta: float) -> void:
	if _y > 0.0 or _vy != 0.0:
		_vy -= 14.0 * delta
		_y += _vy * delta
		if _y <= 0.0:
			_y = 0.0
			if _vy < -2.0:
				_squash = minf(0.4, -_vy * 0.06)
				_vy = -_vy * 0.28
				Sfx.play_on(self, "step_wood", 0.8)
				FX.burst(self, global_position + Vector3(0, 0.06, 0), Color(0.75, 0.68, 0.5), 7, 0.09, 1.7, -1.0, "sphere", 85.0)
			else:
				_vy = 0.0
		_body.position.y = _y
	_squash = lerpf(_squash, 0.0, minf(1.0, 9.0 * delta))
	_body.scale = Vector3(1.0 + _squash * 0.6, 1.0 - _squash, 1.0 + _squash * 0.6)


func get_prompt(_g: GameState) -> String:
	return "[E] Open the parcel from %s" % data.get("from", "a friend")


func interact(g: GameState) -> void:
	open(g)


## Every item inside pops out as a physics pick-up. Returns how many pick-ups.
func open(g: GameState) -> int:
	if _opened:
		return 0
	_opened = true
	g.parcels.erase(data)
	var host := get_parent()
	var made := 0
	var items: Dictionary = data.get("items", {})
	for id in items.keys():
		var p := WoodLog.new()
		p.game = g
		p.item_id = id
		p.amount = int(items[id])
		p.chunk_color = Color(0, 0, 0, 0) if id == "wood" else WoodLog.drop_color(id)
		host.add_child(p)
		p.global_position = global_position + Vector3(0, 0.8, 0)
		p.pop()
		made += 1
	if is_inside_tree():
		FX.burst(host, global_position + Vector3(0, 0.5, 0), WRAP.get(data.get("from", ""), Color.WHITE), 20, 0.12, 4.2, -7.0, "box", 65.0)
		FX.burst(host, global_position + Vector3(0, 0.6, 0), Color(1.0, 0.88, 0.35), 14, 0.07, 4.8, -7.0, "box", 50.0)
		Sfx.play_on(host, "happy", 1.25)
		g.shake.emit(0.12)
		g.say("A parcel from %s! \"Don't make it weird.\"" % data.get("from", "a friend"))
	queue_free()
	return made
