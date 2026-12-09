class_name WorldMap
extends CanvasLayer
## Gran's map [N] or [Tab] ([M] too when you hold no treasure chart). Walking uncovers it,
## places get pinned as you find them, clicking drops your own pins, and every pin shows as a
## pillar of light in the world and a marker on the compass strip.

const FONT := preload("res://assets/fonts/lilita_one_regular.ttf")
const INK := Color(0.25, 0.15, 0.06)
const PIN_COLORS := [Color(0.95, 0.2, 0.15), Color(1.0, 0.75, 0.1), Color(0.15, 0.65, 0.95), Color(0.55, 0.85, 0.2), Color(0.85, 0.35, 0.9), Color(1.0, 0.5, 0.15)]
const SIDE := 600.0
const BAKE := 320

var game: GameState
var player: Node3D
var open := false
var toasts_on := true
var _root: Control
var _land: TextureRect
var _ink: Control
var _compass: Control
var _fog_img: Image
var _fog_tex: ImageTexture
var _shown := PackedFloat32Array()   ## eased fog, so new land bleeds in
var _fog_dirty := true
var _reveal_t := 0.0
var _beacons: Node3D
var _beacon_key := ""
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _t := 0.0

static var _baked: ImageTexture


func _ready() -> void:
	name = "WorldMap"
	add_to_group("worldmap")
	layer = 5
	_compass = Control.new()
	_compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass.draw.connect(_draw_compass)
	add_child(_compass)
	_compass.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_compass.offset_left = -190
	_compass.offset_right = 190
	_compass.offset_top = 96
	_compass.offset_bottom = 132
	_root = Control.new()
	_root.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fog_img = Image.create(MapRules.CELLS, MapRules.CELLS, false, Image.FORMAT_L8)
	_fog_tex = ImageTexture.create_from_image(_fog_img)
	_shown.resize(MapRules.CELLS * MapRules.CELLS)
	_land = TextureRect.new()
	_land.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_land.stretch_mode = TextureRect.STRETCH_SCALE
	_land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/shaders/map.gdshader")
	m.set_shader_parameter("fog_tex", _fog_tex)
	_land.material = m
	_root.add_child(_land)
	_ink = Control.new()
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.draw.connect(_draw_map)
	_root.add_child(_ink)
	_ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	_beacons = Node3D.new()
	_beacons.name = "PinBeacons"
	get_parent().add_child.call_deferred(_beacons)


## The square the map is drawn in, centred and fitted to the window.
func map_rect() -> Rect2:
	var view := _root.get_viewport_rect().size
	var side := minf(SIDE, minf(view.x - 120.0, view.y - 110.0))
	return Rect2((view - Vector2(side, side)) * 0.5 + Vector2(0, 14), Vector2(side, side))


## Paint the land once from the same height map and road the world is built from.
static func baked_land() -> ImageTexture:
	if _baked != null:
		return _baked
	var img := Image.create(BAKE, BAKE, false, Image.FORMAT_RGB8)
	for j in BAKE:
		for i in BAKE:
			var at := MapRules.from_view(Vector2(i + 0.5, j + 0.5), Rect2(0, 0, BAKE, BAKE))
			var h := Terrain.height_at(at.x, at.y)
			var c := Color(0.52, 0.68, 0.34)
			if h < Terrain.WATER_LEVEL:
				c = Color(0.42, 0.66, 0.74).darkened(clampf((Terrain.WATER_LEVEL - h) * 0.14, 0.0, 0.25))
			elif h < -0.35:
				c = Color(0.86, 0.76, 0.5)
			elif h > 0.2:
				var lit := Terrain.height_at(at.x - 1.2, at.y - 1.2) - h
				c = Color(0.46, 0.6, 0.3).lerp(Color(0.66, 0.56, 0.34), clampf(h / 7.0, 0.0, 1.0)).darkened(clampf(lit * 0.25, -0.0, 0.3))
				if fposmod(h, 1.4) < 0.14:
					c = c.darkened(0.2)   # contour lines
			if at.distance_to(Terrain.HOLLOW_CENTER) < Terrain.HOLLOW_RADIUS:
				c = Color(0.45, 0.42, 0.66)
			if absf(at.y - 16.0) < 2.4 and absf(at.x) < 62.0:
				c = Color(0.45, 0.42, 0.4) if absf(at.y - 16.0) > 0.2 else Color(0.93, 0.78, 0.25)
			img.set_pixel(i, j, c)
	# Town houses, the farm field and the Derby loop.
	for k in 8:
		_stamp(img, Vector2(-36.0 + k * 10.5, 27.0), Vector2(7.6, 6.2), Color(0.7, 0.34, 0.26))
	_stamp(img, Vector2(0, 2), Vector2(9.0, 8.0), Color(0.58, 0.4, 0.22))
	for k in 5:
		_stamp(img, Vector2(0, -1.2 + k * 1.6), Vector2(8.0, 0.5), Color(0.42, 0.28, 0.14))
	_stamp(img, Vector2(34, -28), Vector2(10.0, 10.0), Color(0.62, 0.64, 0.68))
	for k in 160:
		var a := RaceRules.point_at(RaceRules.length() * k / 160.0)
		_stamp(img, a, Vector2(2.6, 2.6), Color(0.52, 0.34, 0.2))
	_baked = ImageTexture.create_from_image(img)
	return _baked


static func _stamp(img: Image, at: Vector2, size: Vector2, col: Color) -> void:
	var r := Rect2(0, 0, BAKE, BAKE)
	var lo := MapRules.to_view(at - size * 0.5, r)
	var hi := MapRules.to_view(at + size * 0.5, r)
	var box := Rect2i(Vector2i(lo), Vector2i(hi - lo).max(Vector2i.ONE))
	img.fill_rect(box, col)


func set_open(v: bool) -> void:
	if v == open or game == null:
		return
	if v and player != null and player.gravity_scale < 1.0:
		game.say("Gran never mapped the Moon. She had a feeling you would.")
		return
	open = v
	game.map_open = v
	_root.visible = v
	if v:
		_land.texture = baked_land()
		_snap_fog()
		_mouse_was = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Sfx.play_on(self, "swish", 1.3)
	else:
		Input.mouse_mode = _mouse_was
		Sfx.play_on(self, "swish", 0.9)


## Show what is already known at once; only fresh discoveries bleed in.
func _snap_fog() -> void:
	for i in _shown.size():
		_shown[i] = float(game.map_seen[i])
	_fog_dirty = true


## A long look from the windmill: pins every landmark in sight and unrolls the map.
func survey(from: Vector2) -> void:
	if game == null:
		return
	set_open(true)
	var fresh_cells := MapRules.reveal(game.map_seen, from, MapRules.SURVEY_REVEAL)
	var places := discover(from, MapRules.SURVEY_REVEAL, false)
	if fresh_cells > 0:
		game.say("What a view! %d new places pencilled onto Gran's map." % places)
		Sfx.play_on(self, "coin", 0.8)
	else:
		game.say("The same lovely view. A pigeon waves.")


func discover(at: Vector2, radius: float, tell: bool = true) -> int:
	var found := MapRules.newly_found(game.map_found, at, radius)
	for id in found:
		game.map_found.append(id)
	if tell and toasts_on and not found.is_empty():
		game.say("Pinned on the map: %s  (%s to look)" % [MapRules.landmark(found[0])["name"], InputPrompts.format("[{world_map}]", InputPrompts.use_pad)])
		Sfx.play_on(self, "blip", 1.4)
	return found.size()


## Called a few times a second with where the farmer is.
func explore(at: Vector2, fast: bool) -> void:
	if game == null or not MapRules.on_map(at):
		return
	var r := MapRules.FAST_REVEAL if fast else MapRules.WALK_REVEAL
	if MapRules.reveal(game.map_seen, at, r) > 0:
		_fog_dirty = true
	discover(at, r + 2.0)


func _process(delta: float) -> void:
	if game == null:
		return
	_t += delta
	_reveal_t -= delta
	if _reveal_t <= 0.0 and player != null:
		_reveal_t = 0.25
		var pos := player.global_position
		explore(Vector2(pos.x, pos.z), player.vehicle != null or player.mount != null or player.soapbox != null or player.bike != null or player.zipping())
	if open:
		_ease_fog(delta)
		var r := map_rect()
		_land.position = r.position
		_land.size = r.size
		_ink.queue_redraw()
	_compass.visible = not open and not game.talking and not game.building and player != null and MapRules.on_map(Vector2(player.global_position.x, player.global_position.z))
	if _compass.visible:
		_compass.queue_redraw()
	_update_beacons()


func _ease_fog(delta: float) -> void:
	var changed := _fog_dirty
	for i in _shown.size():
		var want := float(game.map_seen[i])
		if _shown[i] != want:
			_shown[i] = move_toward(_shown[i], want, delta * 0.8)
			changed = true
	if changed:
		_fog_dirty = false
		var data := PackedByteArray()
		data.resize(_shown.size())
		for i in _shown.size():
			data[i] = int(_shown[i] * 255.0)
		_fog_img.set_data(MapRules.CELLS, MapRules.CELLS, false, Image.FORMAT_L8, data)
		_fog_tex.update(_fog_img)


func _update_beacons() -> void:
	var key := str(game.map_pins)
	if key == _beacon_key or not _beacons.is_inside_tree():
		return
	_beacon_key = key
	for c in _beacons.get_children():
		c.free()
	for i in game.map_pins.size():
		var pin: Array = game.map_pins[i]
		var b := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.55
		cyl.bottom_radius = 0.55
		cyl.height = 40.0
		cyl.radial_segments = 16
		cyl.rings = 20
		cyl.cap_top = false
		cyl.cap_bottom = false
		b.mesh = cyl
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/shaders/beacon.gdshader")
		m.set_shader_parameter("tint", PIN_COLORS[i % PIN_COLORS.size()])
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.position = Vector3(pin[0], Terrain.height_at(pin[0], pin[1]) + 20.0, pin[1])
		_beacons.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if game == null or game.talking or game.building:
		return
	if event.is_action_pressed("world_map"):
		set_open(not open)
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("treasure_map"):
		set_open(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and player != null:
		# [E] (X on a pad): pin the spot you are standing on.
		MapRules.toggle_pin(game.map_pins, Vector2(player.global_position.x, player.global_position.z))
		Sfx.play_on(self, "blip", 1.1)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			click_at(event.position)
		get_viewport().set_input_as_handled()


func click_at(p: Vector2) -> String:
	var r := map_rect()
	if not r.has_point(p):
		return ""
	var did := MapRules.toggle_pin(game.map_pins, MapRules.from_view(p, r))
	if did != "":
		Sfx.play_on(self, "blip", 1.5 if did == "added" else 0.8)
	return did


func _text(c: Control, s: String, at: Vector2, size: int, col: Color, outline: Color = Color(0.96, 0.9, 0.72), thick: int = 5) -> void:
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := at - Vector2(w * 0.5, 0)
	c.draw_string_outline(FONT, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, thick, outline)
	c.draw_string(FONT, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_pin(c: Control, at: Vector2, col: Color) -> void:
	var head := at + Vector2(0, -15)
	c.draw_line(at, head, INK, 3.0, true)
	c.draw_circle(head, 7.5, INK)
	c.draw_circle(head, 5.5, col)
	c.draw_circle(head + Vector2(-1.6, -1.8), 1.7, Color(1, 1, 1, 0.8))


func _draw_map() -> void:
	var r := map_rect()
	_ink.draw_rect(r.grow(9.0), Color(0.35, 0.22, 0.1), false, 7.0)
	_ink.draw_rect(r.grow(3.0), Color(0.85, 0.7, 0.4), false, 3.0)
	for id in game.map_found:
		var m := MapRules.landmark(id)
		if m.is_empty():
			continue
		var p := MapRules.to_view(m["at"], r)
		_ink.draw_circle(p, 6.5, INK)
		_ink.draw_circle(p, 4.5, m["col"])
		var low: bool = id in ["farm", "derby", "windmill", "muncher", "pond"]
		_text(_ink, m["name"], p + Vector2(0, 19 if low else -10), 15, INK)
	# North rose.
	var rose := r.position + Vector2(r.size.x - 34.0, 42.0)
	_ink.draw_colored_polygon(PackedVector2Array([rose + Vector2(0, -24), rose + Vector2(7, 4), rose + Vector2(-7, 4)]), Color(0.75, 0.15, 0.1))
	_ink.draw_colored_polygon(PackedVector2Array([rose + Vector2(0, 28), rose + Vector2(7, 4), rose + Vector2(-7, 4)]), INK)
	_text(_ink, "N", rose + Vector2(0, -27), 16, INK)
	for i in game.map_pins.size():
		var pin: Array = game.map_pins[i]
		_draw_pin(_ink, MapRules.to_view(Vector2(pin[0], pin[1]), r), PIN_COLORS[i % PIN_COLORS.size()])
	if player != null:
		var at := Vector2(player.global_position.x, player.global_position.z)
		if MapRules.on_map(at):
			var p := MapRules.to_view(at, r)
			var a: float = player.face_yaw
			var f := Vector2(sin(a), cos(a))
			var s := Vector2(-f.y, f.x)
			var pulse := 1.0 + 0.12 * sin(_t * 5.0)
			var tri := PackedVector2Array([p + f * 13.0 * pulse, p - f * 8.0 + s * 8.0, p - f * 3.0, p - f * 8.0 - s * 8.0])
			_ink.draw_colored_polygon(tri, Color(1.0, 0.95, 0.85))
			tri.append(tri[0])
			_ink.draw_polyline(tri, INK, 2.5, true)
	_text(_ink, "GRAN'S MAP OF THE VALLEY   (%d%% explored)" % roundi(MapRules.explored(game.map_seen) * 100.0),
		Vector2(r.get_center().x, r.position.y - 20.0), 24, Color(1.0, 0.92, 0.7), Color(0.15, 0.08, 0.03), 8)
	_text(_ink, InputPrompts.format("Click: pin / unpin   [{interact}] pin where you stand   [{world_map}] close", InputPrompts.use_pad),
		Vector2(r.get_center().x, r.end.y + 30.0), 18, Color(1.0, 0.95, 0.82), Color(0.15, 0.08, 0.03), 6)


## What the compass shows: your pins first, then the three nearest places you have found.
func marks_from(at: Vector2) -> Array:
	var out := []
	for i in game.map_pins.size():
		var p := Vector2(game.map_pins[i][0], game.map_pins[i][1])
		out.append({"at": p, "col": PIN_COLORS[i % PIN_COLORS.size()], "pin": true, "name": ""})
	var near := []
	for id in game.map_found:
		var m := MapRules.landmark(id)
		if not m.is_empty() and (m["at"] as Vector2).distance_to(at) > 9.0:
			near.append({"at": m["at"], "col": m["col"], "pin": false, "name": m["name"]})
	near.sort_custom(func(a, b): return (a["at"] as Vector2).distance_to(at) < (b["at"] as Vector2).distance_to(at))
	out.append_array(near.slice(0, 3))
	return out


func _draw_compass() -> void:
	if player == null:
		return
	var w := _compass.size.x
	var mid := w * 0.5
	var heading := MapRules.heading_of(player.camera_yaw())
	_compass.draw_rect(Rect2(0, 0, w, 18), Color(0.08, 0.06, 0.1, 0.42))
	for k in 16:
		var b := k * TAU / 16.0
		var x := wrapf(b - heading, -PI, PI) / (PI * 0.5)
		if absf(x) > 0.98:
			continue
		var px := mid + x * mid
		if k % 4 == 0:
			_text(_compass, ["N", "E", "S", "W"][k / 4], Vector2(px, 15), 17, Color(1.0, 0.45, 0.35) if k == 0 else Color.WHITE, Color(0, 0, 0, 0.85), 4)
		else:
			_compass.draw_line(Vector2(px, 5), Vector2(px, 13), Color(1, 1, 1, 0.55), 1.5)
	var at := Vector2(player.global_position.x, player.global_position.z)
	var focus := {}
	var best := 0.16
	for m in marks_from(at):
		var off := MapRules.compass_x(heading, MapRules.bearing(at, m["at"]))
		var px := mid + off * (mid - 8.0)
		if m["pin"]:
			_compass.draw_colored_polygon(PackedVector2Array([Vector2(px - 7, 0), Vector2(px + 7, 0), Vector2(px, 12)]), m["col"])
			_text(_compass, "%dm" % roundi(at.distance_to(m["at"])), Vector2(px, 31), 13, m["col"], Color(0, 0, 0, 0.85), 4)
		else:
			_compass.draw_circle(Vector2(px, 3), 4.5, Color(0, 0, 0, 0.7))
			_compass.draw_circle(Vector2(px, 3), 3.2, (m["col"] as Color).lightened(0.35))
			if absf(off) < best:
				best = absf(off)
				focus = m
	if not focus.is_empty():
		_text(_compass, "%s  %dm" % [focus["name"], roundi(at.distance_to(focus["at"]))], Vector2(mid, 31), 14, Color.WHITE, Color(0, 0, 0, 0.85), 5)
