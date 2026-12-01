class_name SoapEditor
extends CanvasLayer
## The Soapbox Garage build screen: orbit camera, a hologram ghost that shows whether the
## part fits, a bobbing centre-of-mass marker over the wheel footprint, and a parts panel.
## Mouse: hover to aim, left click bolts on, right click pulls off, right-drag orbits.
## Keys: WASD cursor, T height, F part, Q turn rocket, E place, X remove, Z/C orbit,
## Enter drive, Esc done.  Pad: d-pad cursor, A place, B remove, X turn, Y drive,
## bumpers part, left-stick click height, right stick orbit, Start done.

const FONT := preload("res://assets/fonts/lilita_one_regular.ttf")
const HOLO := preload("res://scripts/shaders/holo_part.gdshader")
const LIFT := 0.5                ## the build floats on blocks at this height
const FITS := Color(0.3, 1.0, 0.55)
const BLOCKED := Color(1.0, 0.3, 0.25)
const TAKE := Color(1.0, 0.75, 0.2)

var garage: SoapGarage
var game: GameState
var kind := "frame"
var rot := 0
var cursor := Vector3i(0, 0, 0)
var hovered_part := Vector3i(99, 99, 99)   ## the part under the mouse (for right click)

var _cam: Camera3D
var _old_cam: Camera3D
var _orbit := -0.75              ## camera yaw around the deck
var _tilt := 0.55
var _dist := 6.0
var _holder: Node3D              ## the previewed contraption, in grid space
var _parts_root: Node3D
var _ghost: Node3D
var _ghost_mat: ShaderMaterial
var _com: Node3D
var _com_line: MeshInstance3D
var _foot: MeshInstance3D
var _part_buttons: Dictionary = {}
var _info: Label
var _why: Label
var _stats: Label
var _verdict: Label
var _drive: Button
var _toast: Label
var _toast_left := 0.0
var _rebuild_btn: Button
var _hidden: Array = []
var _right_drag := 0.0
var _t := 0.0
var _pop_cell := Vector3i(99, 99, 99)


## Pure (tested): a ten-step text meter for a 0..1 value.
static func bar(v: float) -> String:
	var n := clampi(roundi(v * 10.0), 0, 10)
	return "|".repeat(n) + ".".repeat(10 - n)


## Put the cursor one step in screen terms, whatever way the camera is turned.
## `dir` is (right, forward) on screen. Pure (tested).
static func cursor_step(dir: Vector2i, orbit: float) -> Vector3i:
	var quarter := posmod(roundi(orbit / (PI / 2.0)), 4)
	var forward := [Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0)][quarter] as Vector3i
	var right := Vector3i(-forward.z, 0, forward.x)
	return right * dir.x + forward * dir.y


## Ray (in grid space) against the occupied cells and the floor. Returns
## {cell: where a new part would go, hit: the part cell under the ray or (99,99,99)}.
static func pick(design: Array, from: Vector3, dir: Vector3) -> Dictionary:
	var none := Vector3i(99, 99, 99)
	var best := INF
	var hit := none
	var normal := Vector3i.ZERO
	var half := Vector3.ONE * SoapDesign.CELL * 0.5
	for p in design:
		var c := SoapDesign.cell_of(p)
		var centre := SoapDesign.local_pos(c)
		var box := AABB(centre - half, half * 2.0)
		var at = box.intersects_ray(from, dir)
		if at == null:
			continue
		var d: float = from.distance_to(at)
		if d < best:
			best = d
			hit = c
			var rel: Vector3 = (at as Vector3) - centre
			var a := rel.abs()
			if a.x >= a.y and a.x >= a.z:
				normal = Vector3i(int(signf(rel.x)), 0, 0)
			elif a.y >= a.z:
				normal = Vector3i(0, int(signf(rel.y)), 0)
			else:
				normal = Vector3i(0, 0, int(signf(rel.z)))
	if hit != none:
		return {"cell": hit + normal, "hit": hit}
	if absf(dir.y) < 0.001:
		return {"cell": none, "hit": none}
	var t := -from.y / dir.y
	if t < 0.0:
		return {"cell": none, "hit": none}
	var g := from + dir * t
	return {"cell": Vector3i(roundi(g.x / SoapDesign.CELL), 0, roundi(g.z / SoapDesign.CELL)), "hit": none}


func _ready() -> void:
	layer = 12
	_holder = Node3D.new()
	_holder.position = Vector3(0, LIFT, 0)
	_holder.rotation.y = SoapGarage.NOSE_YAW
	garage.add_child(_holder)
	_parts_root = Node3D.new()
	_holder.add_child(_parts_root)
	_ghost_mat = ShaderMaterial.new()
	_ghost_mat.shader = HOLO
	_build_markers()
	_build_panel()
	game.toast.connect(_on_toast)
	_cam = Camera3D.new()
	_cam.fov = 52.0
	garage.add_child(_cam)
	if garage.is_inside_tree():
		_old_cam = garage.get_viewport().get_camera_3d()
		_cam.make_current()
		_hide_clutter(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_aim_camera()
	if game.soap_design.is_empty():
		cursor = Vector3i.ZERO
	_rebuild_preview()


## The farmer and the heads-up display step aside while you build.
func _hide_clutter(on: bool) -> void:
	var pl := get_tree().get_first_node_in_group("player")
	if pl != null:
		pl.set_model_shown(not on)
	var hud := get_tree().get_first_node_in_group("hud") as CanvasLayer
	if hud != null:
		hud.visible = not on


## Undo everything the editor added to the world (called by the garage).
func shut() -> void:
	if is_inside_tree():
		_hide_clutter(false)
		if _old_cam != null and is_instance_valid(_old_cam):
			_old_cam.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if game.toast.is_connected(_on_toast):
		game.toast.disconnect(_on_toast)
	_holder.queue_free()
	_cam.queue_free()


func _build_markers() -> void:
	_com = Node3D.new()
	_holder.add_child(_com)
	for i in 8:   # the classic quartered survey ball
		var seg := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.1
		sm.height = 0.2
		seg.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.render_priority = 5
		m.albedo_color = Color(1.0, 0.15, 0.12) if (i % 2) == 0 else Color.WHITE
		seg.material_override = m
		seg.position = Vector3(0.025 if i & 1 else -0.025, 0.025 if i & 2 else -0.025, 0.025 if i & 4 else -0.025)
		seg.scale = Vector3.ONE * 0.75
		_com.add_child(seg)
	var tag := Art.label("weight", 56, Color(1.0, 0.8, 0.75))
	tag.no_depth_test = true
	tag.position = Vector3(0, 0.26, 0)
	tag.pixel_size = 0.004
	_com.add_child(tag)
	_com_line = Art.box(Vector3(0.025, 1.0, 0.025), Color(1.0, 0.35, 0.3))
	_holder.add_child(_com_line)
	_foot = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	_foot.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(0.35, 1.0, 0.55, 0.28)
	_foot.material_override = fm
	_holder.add_child(_foot)


func _rebuild_preview() -> void:
	for c in _parts_root.get_children():
		c.free()
	for p in game.soap_design:
		var cell := SoapDesign.cell_of(p)
		var node := SoapParts.build(p["k"], cell, int(p["r"]))
		node.position = SoapDesign.local_pos(cell)
		_parts_root.add_child(node)
		if cell == _pop_cell and node.is_inside_tree():   # squash-and-stretch as it bolts on
			node.scale = Vector3(1.45, 0.5, 1.45)
			var tw := node.create_tween()
			tw.tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_pop_cell = Vector3i(99, 99, 99)
	_update_markers()
	_rebuild_ghost()
	_refresh()


func _update_markers() -> void:
	var d: Array = game.soap_design
	var has := not d.is_empty()
	_com.visible = has
	_com_line.visible = has
	var s := SoapDesign.stats(d)
	var com: Vector3 = s["com"]
	_com.position = com
	var bottom := -LIFT + 0.04
	_com_line.position = Vector3(com.x, (com.y + bottom) * 0.5, com.z)
	_com_line.scale = Vector3(1, maxf(com.y - bottom, 0.05), 1)
	_foot.visible = int(s["wheels"]) >= 2
	if _foot.visible:
		var lo := Vector3(99, 0, 99)
		var hi := Vector3(-99, 0, -99)
		for p in d:
			if SoapDesign.is_wheel(p["k"]):
				var at := SoapDesign.local_pos(SoapDesign.cell_of(p))
				lo = lo.min(at)
				hi = hi.max(at)
		_foot.position = Vector3((lo.x + hi.x) * 0.5, bottom, (lo.z + hi.z) * 0.5)
		_foot.scale = Vector3(maxf(hi.x - lo.x, 0.08), 1, maxf(hi.z - lo.z, 0.08))
		var steady: bool = float(s["tip_deg"]) >= 22.0 and float(s["pitch_deg"]) >= 8.0
		(_foot.material_override as StandardMaterial3D).albedo_color = Color(0.35, 1.0, 0.55, 0.3) if steady else Color(1.0, 0.4, 0.2, 0.4)


func _rebuild_ghost() -> void:
	if _ghost != null:
		_ghost.free()
	_ghost = SoapParts.build(kind, cursor, rot)
	SoapParts.make_ghost(_ghost, _ghost_mat)
	_holder.add_child(_ghost)
	_update_ghost()


## Why the ghost cannot be bolted on here ("" = it can).
func problem() -> String:
	var why := SoapDesign.place_problem(game.soap_design, kind, cursor)
	if why != "":
		return why
	var cost := SoapDesign.price_of(kind, game.soap_stock)
	for id in cost:
		if game.count_with_stash(id) < int(cost[id]):
			return "Need %s" % SoapDesign.cost_text(cost, GameState.ITEMS)
	return ""


func _update_ghost() -> void:
	if _ghost == null:
		return
	_ghost.position = SoapDesign.local_pos(cursor)
	_ghost.visible = SoapDesign.in_bounds(cursor)
	var occupied := SoapDesign.index_at(game.soap_design, cursor) >= 0
	var why := problem()
	_ghost_mat.set_shader_parameter("tint", TAKE if occupied else (FITS if why == "" else BLOCKED))
	if _why != null:
		if occupied:
			var k: String = game.soap_design[SoapDesign.index_at(game.soap_design, cursor)]["k"]
			_why.text = "%s here. X or right click pulls it off." % SoapDesign.PARTS[k]["name"]
		else:
			_why.text = why if why != "" else "Fits! Click or E to bolt it on."
		_why.modulate = TAKE if occupied else (FITS if why == "" else Color(1.0, 0.6, 0.5))
	if garage.pad_material != null:
		garage.pad_material.set_shader_parameter("layer_glow", float(cursor.y))


func set_cursor(c: Vector3i) -> void:
	cursor = c.clamp(SoapDesign.MIN_CELL, SoapDesign.MAX_CELL)
	if _ghost != null:
		# Wheel hubs and balloon colours depend on the cell, so rebuild the ghost.
		_rebuild_ghost()


func select(k: String) -> void:
	if not SoapDesign.PARTS.has(k):
		return
	kind = k
	_rebuild_ghost()
	_refresh()


func cycle_part(dir: int) -> void:
	select(SoapDesign.ORDER[posmod(SoapDesign.ORDER.find(kind) + dir, SoapDesign.ORDER.size())])
	Sfx.play_on(self, "tick", 1.2)


func rotate_part() -> void:
	rot = posmod(rot + 1, 4)
	_rebuild_ghost()
	Sfx.play_on(self, "tick", 0.9)


func place() -> bool:
	if problem() != "" or not SoapDesign.take_part(kind, game):
		Sfx.play_on(self, "creak", 1.3)
		return false
	game.soap_design.append(SoapDesign.part(kind, cursor, rot))
	_pop_cell = cursor
	var pitch := 0.8 + 0.06 * minf(game.soap_design.size(), 10.0)
	Sfx.play_on(self, "clack", pitch)
	Sfx.play_on(self, "clang", pitch * 0.8)
	_spark(cursor, Color(1.0, 0.85, 0.4))
	_rebuild_preview()
	return true


func remove(at: Vector3i = Vector3i(99, 99, 99)) -> bool:
	var c := cursor if at.x == 99 else at
	var out := SoapDesign.remove_at(game.soap_design, c)
	if (out["removed"] as Array).is_empty():
		return false
	game.soap_design = out["design"]
	for k in out["removed"]:
		SoapDesign.return_part(k, game)
	Sfx.play_on(self, "crunch", 1.5)
	_spark(c, Color(0.75, 0.55, 0.3))
	if (out["removed"] as Array).size() > 1:
		game.say("%d parts came off together. Back in the bin." % (out["removed"] as Array).size())
	_rebuild_preview()
	return true


func _spark(c: Vector3i, col: Color) -> void:
	if _holder.is_inside_tree():
		FX.burst(_holder, _holder.global_transform * SoapDesign.local_pos(c), col, 12, 0.05, 2.4, -7.0, "box", 140.0, true)


## Replace the whole build with another (Gran's Classic, or the last one you drove).
func use_blueprint(target: Array) -> bool:
	var why := SoapDesign.apply_blueprint(target, game)
	if why != "":
		game.say(why)
		Sfx.play_on(self, "creak", 1.2)
		return false
	Sfx.play_on(self, "fanfare", 1.3)
	_rebuild_preview()
	return true


func clear_all() -> void:
	for p in game.soap_design:
		SoapDesign.return_part(p["k"], game)
	game.soap_design = []
	Sfx.play_on(self, "crunch", 1.1)
	cursor = Vector3i.ZERO
	kind = "frame"
	_rebuild_preview()


func try_drive() -> bool:
	if SoapDesign.count_of(game.soap_design, "seat") == 0:
		game.say("Bolt on a Bathtub Seat first.")
		return false
	garage.close_editor.call_deferred(true)
	return true


func done() -> void:
	garage.close_editor.call_deferred(false)


# ---------------------------------------------------------------- panel

func _button(parent: Control, text: String, action: Callable, size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _text(parent: Control, size: int, height: float = 0.0) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(0, height)
	parent.add_child(l)
	return l


func _build_panel() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 20
	root.theme = theme
	add_child(root)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.12, 0.24, 0.92)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color(1.0, 0.8, 0.35, 0.85)
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -470
	panel.offset_right = -16
	panel.offset_top = 16
	panel.offset_bottom = -16
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	var title := _text(box, 32)
	title.text = "SOAPBOX GARAGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)
	for k in SoapDesign.ORDER:
		var b := _button(grid, "", select.bind(k), 18)
		b.custom_minimum_size = Vector2(216, 42)
		_part_buttons[k] = b
	_info = _text(box, 18, 74)
	_why = _text(box, 19, 48)
	_stats = _text(box, 19)
	_verdict = _text(box, 21, 56)
	_verdict.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var row := HBoxContainer.new()
	box.add_child(row)
	_button(row, "Gran's Classic", func(): use_blueprint(SoapDesign.classic()), 18).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rebuild_btn = _button(row, "Last one driven", func(): use_blueprint(game.soap_blueprint), 18)
	_rebuild_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row, "Clear", clear_all, 18)
	_drive = _button(box, "DRIVE IT!  (Enter)", try_drive, 30)
	_button(box, "Park it and close  (Esc)", done, 19)
	var help := Label.new()
	help.text = "Click bolts on   Right click pulls off   Right-drag or Z / C orbits\nWASD cursor   T height   F part   Q turn rocket   E place   X remove"
	help.add_theme_font_size_override("font_size", 19)
	help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	help.add_theme_constant_override("outline_size", 6)
	root.add_child(help)
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = 24
	help.offset_top = -78
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast = Label.new()
	_toast.add_theme_font_size_override("font_size", 25)
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast)
	_toast.anchor_right = 1.0
	_toast.offset_left = 24
	_toast.offset_right = -490
	_toast.offset_top = 24


## The usual HUD is hidden while building, so messages show here instead.
func _on_toast(text: String) -> void:
	if _toast != null:
		_toast.text = text
		_toast_left = 3.5


func _refresh() -> void:
	if _info == null:
		return
	for k in _part_buttons:
		var spare := int(game.soap_stock.get(k, 0))
		var b := _part_buttons[k] as Button
		b.text = "%s  %s" % [SoapDesign.PARTS[k]["name"], ("x%d" % spare) if spare > 0 else "(craft)"]
		b.modulate = Color(1.0, 0.82, 0.35) if k == kind else Color.WHITE
	var cost: Dictionary = SoapDesign.PARTS[kind]["cost"]
	_info.text = "%s\nNo spare? Costs %s." % [SoapDesign.PARTS[kind]["line"], SoapDesign.cost_text(cost, GameState.ITEMS)]
	var s := SoapDesign.stats(game.soap_design)
	var lines: PackedStringArray = [
		"Weight with farmer   %d kg" % int(round(s["mass"])),
		"Zoom       %s" % bar(float(s["accel"]) / 10.0),
		"Steadiness %s" % bar(minf(float(s["tip_deg"]), float(s["pitch_deg"]) * 2.0) / 45.0),
		"Floatiness %s" % bar(float(s["lift"]) / SoapDesign.MAX_LIFT_FRACTION),
		"Top speed about %d km/h   Wheels %d   Rockets %d   Springs %d   Wings %d" % [int(float(s["top"]) * 3.6), s["wheels"], s["rockets"], s["springs"], s["wings"]],
	]
	_stats.text = "\n".join(lines)
	_verdict.text = SoapDesign.verdict(game.soap_design)
	_drive.disabled = SoapDesign.count_of(game.soap_design, "seat") == 0
	_rebuild_btn.disabled = game.soap_blueprint.is_empty()
	_update_ghost()


# ---------------------------------------------------------------- input and camera

func _aim_camera() -> void:
	var focus := Vector3(0, LIFT + 0.3, 0)      # garage space: the camera is its child
	var flat := Vector3(sin(_orbit), 0, cos(_orbit))
	var at := focus + flat * cos(_tilt) * _dist + Vector3(0, sin(_tilt) * _dist, 0)
	# Shift the view so the deck sits in the space left of the panel.
	var right := Vector3(cos(_orbit), 0, -sin(_orbit))
	var shift := right * _dist * 0.17
	_cam.position = at + shift
	if _cam.is_inside_tree():
		_cam.look_at(garage.to_global(focus + shift))


## Mouse position -> pick against the build.
func _hover(mouse: Vector2) -> void:
	if not _cam.is_inside_tree():
		return
	var inv := _holder.global_transform.affine_inverse()
	var from := inv * _cam.project_ray_origin(mouse)
	var dir := (inv.basis * _cam.project_ray_normal(mouse)).normalized()
	var got := pick(game.soap_design, from, dir)
	hovered_part = got["hit"]
	var c: Vector3i = got["cell"]
	if SoapDesign.in_bounds(c) and c != cursor:
		set_cursor(c)


func _input(event: InputEvent) -> void:
	# Swallow every key and button so game hotkeys stay quiet while building.
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			_key(event.physical_keycode)
	elif event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_pad(event.button_index)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
			_right_drag += event.relative.length()
			_orbit -= event.relative.x * 0.008
			_tilt = clampf(_tilt + event.relative.y * 0.006, 0.12, 1.35)
		else:
			_hover(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_hover(event.position)
			place()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_right_drag = 0.0
			elif _right_drag < 6.0:
				_hover(event.position)
				if hovered_part.x != 99:
					remove(hovered_part)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_dist = maxf(3.5, _dist - 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_dist = minf(12.0, _dist + 0.5)
	get_viewport().set_input_as_handled()


func _key(code: int) -> void:
	match code:
		KEY_W, KEY_UP:
			set_cursor(cursor + cursor_step(Vector2i(0, 1), _orbit))
		KEY_S, KEY_DOWN:
			set_cursor(cursor + cursor_step(Vector2i(0, -1), _orbit))
		KEY_A, KEY_LEFT:
			set_cursor(cursor + cursor_step(Vector2i(-1, 0), _orbit))
		KEY_D, KEY_RIGHT:
			set_cursor(cursor + cursor_step(Vector2i(1, 0), _orbit))
		KEY_T:
			set_cursor(Vector3i(cursor.x, posmod(cursor.y + 1, SoapDesign.MAX_CELL.y + 1), cursor.z))
		KEY_F:
			cycle_part(1)
		KEY_Q:
			rotate_part()
		KEY_E, KEY_SPACE:
			place()
		KEY_X, KEY_DELETE, KEY_BACKSPACE:
			remove()
		KEY_Z:
			_orbit += PI / 4.0
		KEY_C:
			_orbit -= PI / 4.0
		KEY_ENTER, KEY_KP_ENTER:
			try_drive()
		KEY_ESCAPE:
			done()
		_:
			if code >= KEY_1 and code <= KEY_9:
				select(SoapDesign.ORDER[code - KEY_1])


func _pad(button: int) -> void:
	match button:
		JOY_BUTTON_DPAD_UP:
			_key(KEY_W)
		JOY_BUTTON_DPAD_DOWN:
			_key(KEY_S)
		JOY_BUTTON_DPAD_LEFT:
			_key(KEY_A)
		JOY_BUTTON_DPAD_RIGHT:
			_key(KEY_D)
		JOY_BUTTON_A:
			place()
		JOY_BUTTON_B:
			remove()
		JOY_BUTTON_X:
			rotate_part()
		JOY_BUTTON_Y:
			try_drive()
		JOY_BUTTON_LEFT_SHOULDER:
			cycle_part(-1)
		JOY_BUTTON_RIGHT_SHOULDER:
			cycle_part(1)
		JOY_BUTTON_LEFT_STICK:
			_key(KEY_T)
		JOY_BUTTON_BACK:
			if game.soap_design.is_empty():
				use_blueprint(SoapDesign.classic())
		JOY_BUTTON_START:
			done()


func _process(delta: float) -> void:
	_t += delta
	_toast_left -= delta
	if _toast_left <= 0.0:
		_toast.text = ""
	var look := Input.get_vector("look_left", "look_right", "look_down", "look_up")
	_orbit -= look.x * 2.0 * delta
	_tilt = clampf(_tilt - look.y * 1.2 * delta, 0.12, 1.35)
	_aim_camera()
	_com.scale = Vector3.ONE * (1.0 + 0.12 * sin(_t * 4.0))
	_com.rotation.y = _t * 1.6
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and pl.global_position.distance_to(garage.global_position) > 9.0:
		done()   # whisked away (arrest, launch)
