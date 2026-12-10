class_name PatternBook
extends CanvasLayer
## Gran's Pattern Book: the workbench's crafting screen. Chapters across the top, the page of
## patterns on the left (what you can make now first), and on the right the thing itself turning
## on blueprint paper (a chalk drawing until you have the parts), what it needs, where to find what is
## missing, Make, Make x5 and Pin.

const FONT := preload("res://assets/fonts/lilita_one_regular.ttf")
const PAPER := preload("res://scripts/shaders/pattern_paper.gdshader")
const CHALK := preload("res://scripts/shaders/pattern_chalk.gdshader")
const INK := Color(0.28, 0.17, 0.08)
const GREEN := Color(0.13, 0.46, 0.14)
const RED := Color(0.72, 0.16, 0.1)
const PREVIEW := Vector2i(440, 290)

var game: GameState
var station: Station            ## the bench that opened us
var chapter := "All"
var only_ready := false
var selected := 0               ## recipe index
var page: Array = []
var is_open := false

var _root: Control
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _row_buttons: Array[Button] = []
var _title: Label
var _note: Label
var _needs: VBoxContainer
var _make: Button
var _make5: Button
var _pin: Button
var _ready_toggle: Button
var _hint: Label
var _paper: ColorRect
var _view: SubViewport
var _spin: Node3D
var _cam: Camera3D
var _model: Node3D
var _model_key := ""
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _flash := 0.0
var _t := 0.0
var _stick := 0            ## last left-stick direction, so one push moves one row


func _ready() -> void:
	add_to_group("pattern_book")
	layer = 8
	_build()
	_root.visible = false


# ---------------------------------------------------------------- open / close

func open(g: GameState, bench: Station) -> void:
	if is_open:
		return
	game = g
	station = bench
	is_open = true
	game.map_open = true      # hands off the farmer while the book is open
	_root.visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mouse_was = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pinned := _recipe_by_id(game.pinned_recipe)
	if pinned >= 0:
		selected = pinned
		chapter = "All"
	elif game.selected_recipe >= 0:
		selected = game.selected_recipe
	_refresh(true)
	Sfx.play_on(self, "swish", 1.2)
	_root.modulate.a = 0.0
	_root.create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)


func close() -> void:
	if not is_open:
		return
	is_open = false
	game.map_open = false
	_root.visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Input.mouse_mode = _mouse_was
	Sfx.play_on(self, "swish", 0.85)


func _recipe_by_id(id: String) -> int:
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == id:
			return i
	return -1


# ---------------------------------------------------------------- actions

func set_chapter(c: String) -> void:
	chapter = c
	page = BookRules.listing(game, chapter, only_ready)
	if not page.is_empty():
		selected = page[0]
	_refresh(true)
	Sfx.play_on(self, "rustle", 1.4)


func step_chapter(dir: int) -> void:
	set_chapter(BookRules.CHAPTERS[posmod(BookRules.CHAPTERS.find(chapter) + dir, BookRules.CHAPTERS.size())])


func move(dir: int) -> void:
	if page.is_empty():
		return
	var at := page.find(selected)
	select(page[clampi(at + dir, 0, page.size() - 1)] if at >= 0 else page[0])


func select(idx: int) -> void:
	selected = idx
	game.selected_recipe = idx
	_refresh(false)
	Sfx.play_on(self, "tick", 1.5)


## Jump to the pattern that makes a missing ingredient.
func jump_to(item_id: String) -> bool:
	var idx := BookRules.recipe_for(item_id)
	if idx < 0:
		return false
	if not page.has(idx):
		chapter = "All"
		only_ready = false
		page = BookRules.listing(game, chapter, only_ready)
	select(idx)
	_refresh(true)
	return true


## Make the selected pattern up to `want` times, then shut the book to watch it happen.
func make(want: int = 1) -> int:
	var n := mini(want, BookRules.max_makes(game, selected))
	if n <= 0:
		Sfx.play_on(self, "blip", 0.5)
		_shake_needs()
		return 0
	var bench := station
	close()
	if bench != null and is_instance_valid(bench):
		bench.make(game, selected, n)
	return n


func toggle_pin() -> void:
	var id := str(GameState.RECIPES[selected]["id"])
	game.pinned_recipe = "" if game.pinned_recipe == id else id
	game.inventory_changed.emit()
	Sfx.play_on(self, "clack", 1.3)
	_refresh(false)


func toggle_ready() -> void:
	only_ready = not only_ready
	page = BookRules.listing(game, chapter, only_ready)
	if not page.is_empty() and not page.has(selected):
		selected = page[0]
	_refresh(true)
	Sfx.play_on(self, "tick", 1.0)


# ---------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey:
		if event.pressed:
			_key(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		if event.pressed:
			_pad(event.button_index)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		var dir := 0 if absf(event.axis_value) < 0.55 else int(signf(event.axis_value))
		if dir != 0 and dir != _stick:
			move(dir)
		_stick = dir
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		close()
		get_viewport().set_input_as_handled()


func _key(e: InputEventKey) -> void:
	var k := e.physical_keycode if e.physical_keycode != 0 else e.keycode
	match k:
		KEY_W, KEY_UP:
			move(-1)
		KEY_S, KEY_DOWN:
			move(1)
		KEY_A, KEY_LEFT:
			step_chapter(-1)
		KEY_D, KEY_RIGHT:
			step_chapter(1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not e.echo:
				make(5 if e.shift_pressed else 1)
		KEY_Q:
			if not e.echo:
				toggle_pin()
		KEY_F:
			if not e.echo:
				toggle_ready()
		KEY_ESCAPE, KEY_TAB:
			close()


func _pad(button: int) -> void:
	match button:
		JOY_BUTTON_DPAD_UP:
			move(-1)
		JOY_BUTTON_DPAD_DOWN:
			move(1)
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
			step_chapter(-1)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
			step_chapter(1)
		JOY_BUTTON_A:
			make(1)
		JOY_BUTTON_RIGHT_STICK:
			make(5)
		JOY_BUTTON_X:
			toggle_pin()
		JOY_BUTTON_Y:
			toggle_ready()
		JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_START:
			close()


func _process(delta: float) -> void:
	if not is_open:
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	(_paper.material as ShaderMaterial).set_shader_parameter("flash", _flash * 0.35)
	_spin.rotation.y += delta * 0.9
	_spin.position.y = sin(_t * 2.0) * 0.03
	# Whisked away from the bench (arrested, launched...)? Shut the book.
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if station != null and pl != null and pl.global_position.distance_to(station.global_position) > 5.0:
		close()


# ---------------------------------------------------------------- drawing

func _refresh(rebuild: bool) -> void:
	if game == null:
		return
	if rebuild:
		page = BookRules.listing(game, chapter, only_ready)
		if not page.is_empty() and not page.has(selected):
			selected = page[0]
		_fill_rows()
	for i in _tabs.size():
		var on: bool = BookRules.CHAPTERS[i] == chapter
		var ready := BookRules.listing(game, BookRules.CHAPTERS[i], true).size()
		_tabs[i].text = "%s%s" % [BookRules.CHAPTERS[i], " (%d)" % ready if ready > 0 else ""]
		_style(_tabs[i], Color(0.55, 0.33, 0.14) if on else Color(0.86, 0.74, 0.52), Color.WHITE if on else INK)
	for i in _row_buttons.size():
		_style_row(_row_buttons[i], page[i])
	var at := page.find(selected)
	if at >= 0 and at < _row_buttons.size():
		_follow.call_deferred(_row_buttons[at])
	_detail()
	_ready_toggle.text = "Only what I can make: %s" % ("ON" if only_ready else "off")
	var pad := InputPrompts.use_pad
	_hint.text = "D-pad move / chapters    [A] make    [R3] make 5    [X] pin    [Y] filter    [B] close" if pad \
		else "[W/S] move    [A/D] chapter    [E] make    [Shift+E] make 5    [Q] pin    [F] filter    [Esc] close"


func _follow(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		_scroll.ensure_control_visible(b)


func _fill_rows() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_row_buttons.clear()
	for idx in page:
		var b := _button("", 20)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(386, 38)
		b.clip_text = true
		b.pressed.connect(select.bind(idx))
		b.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				select(idx)
				make(1))
		_rows.add_child(b)
		_row_buttons.append(b)
	if page.is_empty():
		var l := _text("Nothing on this page yet. Go and gather!", 20, INK)
		_rows.add_child(l)


func _style_row(b: Button, idx: int) -> void:
	var can := game.can_craft(idx)
	var have := BookRules.owned(game, idx)
	var mark := "+ " if can else ("= " if have else "   ")
	var pin := "  [pinned]" if game.pinned_recipe == GameState.RECIPES[idx]["id"] else ""
	var many := BookRules.max_makes(game, idx)
	b.text = "%s%s%s%s" % [mark, BookRules.short_name(idx), "  (up to %d)" % many if many > 1 else "", pin]
	var bg := Color(0.82, 0.9, 0.62) if can else Color(0.93, 0.85, 0.66)
	var fg := GREEN if can else (Color(0.5, 0.42, 0.34) if have else INK)
	if idx == selected:
		bg = Color(0.98, 0.72, 0.22)
		fg = INK
	_style(b, bg, fg)


func _detail() -> void:
	var r: Dictionary = GameState.RECIPES[selected]
	var id := BookRules.out_id(selected)
	var can := game.can_craft(selected)
	_title.text = str(r["name"])
	var count := int(r["out"][id])
	if BookRules.owned(game, selected):
		_note.text = "You already have this one."
	else:
		_note.text = "Makes %d  -  %s  -  you have %d%s" % [count, BookRules.chapter_of(selected), game.count(id), "  -  one-off upgrade" if r.get("once", false) else ""]
	var strikes := BookRules.strike_note(game, selected)
	if strikes != "":
		_note.text += "\n" + strikes
	for c in _needs.get_children():
		_needs.remove_child(c)
		c.queue_free()
	for row in BookRules.needs(game, selected):
		var line := _button("%s  %d / %d   %s" % ["+" if row["ok"] else "-", row["have"], row["need"], row["name"]], 20)
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style(line, Color(0.86, 0.92, 0.7) if row["ok"] else Color(0.97, 0.82, 0.72), GREEN if row["ok"] else RED)
		if not row["ok"]:
			var from := BookRules.recipe_for(row["id"])
			line.text += "  -  " + BookRules.source_hint(row["id"])
			if from >= 0:
				line.text += "  >"
				line.pressed.connect(jump_to.bind(row["id"]))
		line.clip_text = true
		line.custom_minimum_size = Vector2(PREVIEW.x, 0)
		_needs.add_child(line)
	_make.disabled = not can
	_make5.visible = BookRules.max_makes(game, selected) >= 2
	_make5.text = "Make %d" % clampi(BookRules.max_makes(game, selected), 2, 5)
	_pin.text = "Unpin" if game.pinned_recipe == r["id"] else "Pin to screen"
	(_paper.material as ShaderMaterial).set_shader_parameter("ready", 1.0 if can else 0.0)
	_show_model(id, can or BookRules.owned(game, selected))


## The turning preview: the real thing if you can make it, a hologram if not yet.
func _show_model(id: String, solid: bool) -> void:
	var key := "%s|%s" % [id, solid]
	if key == _model_key:
		return
	_model_key = key
	if _model != null:
		_spin.remove_child(_model)
		_model.queue_free()
	_model = CraftModel.build(id)
	_spin.add_child(_model)
	for n in _model.find_children("*", "", true, false):
		if n.is_in_group("pickup"):
			n.remove_from_group("pickup")
	if not solid:
		var holo := ShaderMaterial.new()
		holo.shader = CHALK
		for mi in CraftModel.meshes(_model):
			(mi as MeshInstance3D).material_override = holo
	var box := CraftModel.bounds(_model)
	var reach := maxf(0.25, box.size.length() * 0.5)
	_model.position = -box.get_center()
	_cam.position = Vector3(0, 0.45, 1.0).normalized() * reach / sin(deg_to_rad(_cam.fov * 0.5)) * 1.04
	_cam.look_at_from_position(_cam.position, Vector3.ZERO, Vector3.UP)
	_flash = 1.0


func _shake_needs() -> void:
	var tw := _needs.create_tween()
	for x in [10.0, -8.0, 5.0, 0.0]:
		tw.tween_property(_needs, "position:x", x, 0.05)


# ---------------------------------------------------------------- building the screen

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var theme := Theme.new()
	theme.default_font = FONT
	_root.theme = theme
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.06, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var book := PanelContainer.new()
	var sb := _box(Color(0.96, 0.89, 0.72), 18)
	sb.border_color = Color(0.45, 0.24, 0.12)
	sb.set_border_width_all(10)
	sb.set_content_margin_all(26)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 24
	book.add_theme_stylebox_override("panel", sb)
	center.add_child(book)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	book.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	column.add_child(head)
	var name_label := _text("GRAN'S PATTERN BOOK", 36, Color(0.45, 0.2, 0.08))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	_ready_toggle = _button("", 18)
	_ready_toggle.pressed.connect(toggle_ready)
	_style(_ready_toggle, Color(0.86, 0.74, 0.52), INK)
	head.add_child(_ready_toggle)
	var shut := _button("Close", 18)
	shut.pressed.connect(close)
	_style(shut, Color(0.78, 0.3, 0.2), Color.WHITE)
	head.add_child(shut)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	column.add_child(tabs)
	for c in BookRules.CHAPTERS:
		var b := _button(c, 20)
		b.pressed.connect(set_chapter.bind(c))
		tabs.add_child(b)
		_tabs.append(b)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 24)
	column.add_child(spread)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(402, 558)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	spread.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	_scroll.add_child(_rows)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.custom_minimum_size = Vector2(PREVIEW.x, 0)
	spread.add_child(right)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(PREVIEW)
	right.add_child(frame)
	_paper = ColorRect.new()
	_paper.size = Vector2(PREVIEW)
	var pm := ShaderMaterial.new()
	pm.shader = PAPER
	pm.set_shader_parameter("sheet", Vector2(PREVIEW))
	_paper.material = pm
	frame.add_child(_paper)
	_view = SubViewport.new()
	_view.size = PREVIEW
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_spin = Node3D.new()
	_view.add_child(_spin)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_view.add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.1
	_view.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.95)
	e.ambient_light_energy = 0.55
	env.environment = e
	_view.add_child(env)
	var shot := TextureRect.new()
	shot.texture = _view.get_texture()
	shot.size = Vector2(PREVIEW)
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(shot)
	_title = _text("", 27, Color(0.45, 0.2, 0.08))
	_title.clip_text = true
	_title.custom_minimum_size = Vector2(PREVIEW.x, 0)
	right.add_child(_title)
	_note = _text("", 17, INK)
	_note.clip_text = true
	_note.custom_minimum_size = Vector2(PREVIEW.x, 0)
	right.add_child(_note)
	_needs = VBoxContainer.new()
	_needs.add_theme_constant_override("separation", 3)
	_needs.custom_minimum_size = Vector2(PREVIEW.x, 150)
	right.add_child(_needs)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	right.add_child(buttons)
	_make = _button("MAKE", 26)
	_make.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_make.pressed.connect(make.bind(1))
	_style(_make, Color(0.28, 0.6, 0.22), Color.WHITE)
	buttons.add_child(_make)
	_make5 = _button("Make 5", 20)
	_make5.pressed.connect(make.bind(5))
	_style(_make5, Color(0.22, 0.46, 0.2), Color.WHITE)
	buttons.add_child(_make5)
	_pin = _button("Pin to screen", 20)
	_pin.pressed.connect(toggle_pin)
	_style(_pin, Color(0.2, 0.38, 0.58), Color.WHITE)
	buttons.add_child(_pin)
	_hint = _text("", 17, Color(0.42, 0.3, 0.18))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hint)


func _text(s: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(s: String, size: int) -> Button:
	var b := Button.new()
	b.text = s
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	return b


static func _box(c: Color, radius: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _style(b: Button, bg: Color, fg: Color) -> void:
	b.add_theme_stylebox_override("normal", _box(bg))
	b.add_theme_stylebox_override("hover", _box(bg.lightened(0.18)))
	b.add_theme_stylebox_override("pressed", _box(bg.darkened(0.15)))
	b.add_theme_stylebox_override("disabled", _box(Color(0.72, 0.68, 0.6)))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.42, 0.38))
