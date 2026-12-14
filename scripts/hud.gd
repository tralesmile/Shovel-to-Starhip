class_name Hud
extends CanvasLayer
## Money, clock, hotbar, inventory, interaction prompt, toasts and help panel.

var player: Player

var _money: Label
var _clock: Label
var _inv: Label
var _prompt: Label
var _heat: Label
var _buff: Label
var _story: Label
var _job: Label
var _stam: ProgressBar
var _dash: PanelContainer
var _dash_speed: Label
var _dash_bars: Array = []   ## [row, bar] for condition, drift charge, rocket fuel
var _fish_box: PanelContainer
var _fish_title: Label
var _fish_catch: ProgressBar
var _fish_line: ProgressBar
var _fish_rows: Array[Control] = []
var _toast_box: VBoxContainer
var _slots: Array[PanelContainer] = []
var _help: PanelContainer
var _click_hint: Label
var _wipe: ColorRect
var _map: TreasureMapView
var _map_big := false
var _map_timer := 0.0


const FONT := preload("res://assets/fonts/lilita_one_regular.ttf")

var _icons: Array[Texture2D] = []


func _ready() -> void:
	add_to_group("hud")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = FONT
	root.theme = theme
	add_child(root)
	_build_icons()

	_money = _label(root, 30)
	_place(_money, 0, 0, 0, 0, 24, 14, 424, 54)
	_clock = _label(root, 26)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_clock, 1, 0, 1, 0, -424, 16, -24, 56)
	_inv = _label(root, 20)
	_place(_inv, 0, 0, 0, 0, 24, 58, 1024, 88)

	_heat = _label(root, 22)
	_heat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_heat, 1, 0, 1, 0, -524, 58, -24, 88)
	_job = _label(root, 22)
	_job.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_job, 0.5, 0, 0.5, 0, -400, 8, 400, 40)
	_story = _label(root, 18)
	_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_story, 1, 0, 1, 0, -524, 94, -24, 200)
	_buff = _label(root, 18)
	_buff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buff.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	_place(_buff, 0.5, 1, 0.5, 1, -240, -146, 240, -118)
	_stam = ProgressBar.new()
	_stam.show_percentage = false
	_stam.max_value = FX.STAMINA_MAX
	_stam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.5, 0.9, 0.4)
	fill.set_corner_radius_all(5)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.15, 0.6)
	back.set_corner_radius_all(5)
	_stam.add_theme_stylebox_override("fill", fill)
	_stam.add_theme_stylebox_override("background", back)
	root.add_child(_stam)
	_place(_stam, 0.5, 1, 0.5, 1, -120, -116, 120, -106)
	_stam.visible = false
	_build_fish_meter(root)
	var lm := LockMeter.new()
	root.add_child(lm)
	lm.scale = Vector2(0.85, 0.85)
	_place(lm, 0.5, 1, 0.5, 1, 190, -346, 630, -132)
	_build_dashboard(root)
	_prompt = _label(root, 26)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_prompt, 0.5, 1, 0.5, 1, -600, -156, 600, -116)
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN   # two-line hints stay clear of the hotbar

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bar)
	_place(bar, 0.5, 1, 0.5, 1, -600, -100, 600, -24)
	for i in GameState.TOOL_NAMES.size():
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(150, 68)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var key := Label.new()
		key.text = str(i + 1)
		key.add_theme_font_size_override("font_size", 16)
		key.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
		row.add_child(key)
		var icon := TextureRect.new()
		icon.texture = _icons[i]
		icon.custom_minimum_size = Vector2(52, 52)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var l := Label.new()
		l.text = Game.tool_label(i).replace(" ", "\n")
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 17)
		row.add_child(l)
		p.add_child(row)
		bar.add_child(p)
		_slots.append(p)

	_toast_box = VBoxContainer.new()
	_toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_box)
	_place(_toast_box, 0.5, 0, 0.5, 0, -450, 136, 450, 336)

	_click_hint = _label(root, 24)
	_click_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_click_hint.text = "Click to play  ·  Esc frees the mouse"
	_place(_click_hint, 0.5, 0.5, 0.5, 0.5, -400, 60, 400, 100)

	_help = PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.08, 0.08, 0.12, 0.72)
	hsb.set_corner_radius_all(10)
	hsb.set_content_margin_all(14)
	_help.add_theme_stylebox_override("panel", hsb)
	var help_text := Label.new()
	help_text.add_theme_font_size_override("font_size", 16)
	help_text.name = "HelpText"
	help_text.text = _help_text()
	_help.add_child(help_text)
	root.add_child(_help)
	_place(_help, 0, 0, 0, 0, 24, 100, 444, 400)

	var pin := PinCard.new()
	root.add_child(pin)
	_place(pin, 1, 0, 1, 0, -344, 196, -24, 196)

	_map = TreasureMapView.new()
	root.add_child(_map)
	_map.visible = false
	var hunt := get_tree().get_first_node_in_group("treasure") as TreasureHunt
	if hunt != null:
		_map.hunt = hunt
		hunt.map_opened.connect(func(): show_map(7.0))

	Game.money_changed.connect(func(_v): _refresh())
	Game.inventory_changed.connect(_refresh)
	Game.tool_changed.connect(func(_i): _refresh())
	Game.day_changed.connect(func(_d): _refresh())
	Game.toast.connect(_on_toast)
	_refresh()


## Renders each tool's 3D model into a small texture for the hotbar.
func _build_icons() -> void:
	var models := [
		_hoe_model(),
		Models.put(Node3D.new(), Models.MED + "sack.gltf", Vector3.ZERO, 1.0),
		Models.put(Node3D.new(), Models.MED + "bucket_water.gltf", Vector3.ZERO, 1.0),
		Models.put(Node3D.new(), Models.CHAR + "axe_1handed.gltf", Vector3.ZERO, 1.0),
		_pickaxe_model(),
		_hammer_model(),
		_slingshot_model(),
		_shovel_model(),
		_bow_icon(),
	]
	for m in models:
		var root3d: Node3D = m.get_parent() if m.get_parent() else m
		var vp := SubViewport.new()
		vp.size = Vector2i(128, 128)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		vp.add_child(root3d)
		var box := Models.local_aabb(root3d, root3d)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = max(box.size.x, max(box.size.y, box.size.z)) * 1.35
		var c := box.get_center()
		vp.add_child(cam)
		cam.position = c + Vector3(1.6, 1.2, 2.0).normalized() * 10.0
		cam.look_at(c)
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-0.9, 0.7, 0)
		vp.add_child(l)
		var we := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_CLEAR_COLOR
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.8, 0.8, 0.85)
		e.ambient_light_energy = 0.6
		we.environment = e
		vp.add_child(we)
		_icons.append(vp.get_texture())


func _bow_icon() -> Node3D:
	var holder := Node3D.new()
	var bow := BowModel.new()
	bow.set_draw(0.55)
	bow.rotation = Vector3(0, -PI * 0.5, -0.6)
	holder.add_child(bow)
	return holder


func _pickaxe_model() -> Node3D:
	var pick := Node3D.new()
	var handle := Art.cylinder(0.035, 0.035, 1.2, Art.WOOD, 6)
	handle.position.y = 0.3
	handle.rotation.z = 0.5
	pick.add_child(handle)
	var head := Art.box(Vector3(0.07, 0.09, 0.7), Color(0.62, 0.64, 0.7))
	head.position = Vector3(-0.2, 0.85, 0)
	head.rotation.z = 0.5
	pick.add_child(head)
	return pick


func _hammer_model() -> Node3D:
	var h := Node3D.new()
	var handle := Art.cylinder(0.035, 0.035, 0.9, Art.WOOD, 6)
	handle.position.y = 0.2
	handle.rotation.z = 0.5
	h.add_child(handle)
	var head := Art.box(Vector3(0.12, 0.14, 0.34), Color(0.5, 0.52, 0.58))
	head.position = Vector3(-0.2, 0.62, 0)
	head.rotation.z = 0.5
	h.add_child(head)
	return h


func _slingshot_model() -> Node3D:
	var s := Node3D.new()
	s.add_child(Art.box(Vector3(0.07, 0.55, 0.07), Art.WOOD))
	for sx in [-1.0, 1.0]:
		var arm := Art.box(Vector3(0.06, 0.38, 0.06), Art.WOOD)
		arm.position = Vector3(sx * 0.16, 0.42, 0)
		arm.rotation.z = -sx * 0.4
		s.add_child(arm)
	var band := Art.box(Vector3(0.34, 0.025, 0.025), Color(0.85, 0.25, 0.2))
	band.position = Vector3(0, 0.6, 0)
	s.add_child(band)
	return s


func _shovel_model() -> Node3D:
	var s := Node3D.new()
	var tilt := Node3D.new()
	tilt.rotation.z = 0.5
	s.add_child(tilt)
	var handle := Art.cylinder(0.035, 0.035, 1.1, Art.WOOD, 6)
	handle.position.y = 0.3
	tilt.add_child(handle)
	var grip := Art.box(Vector3(0.26, 0.07, 0.07), Art.WOOD)
	grip.position.y = -0.25
	tilt.add_child(grip)
	var blade := Art.box(Vector3(0.34, 0.36, 0.06), Color(0.68, 0.7, 0.76))
	blade.position.y = 0.98
	tilt.add_child(blade)
	var tip := Art.prism(Vector3(0.34, 0.18, 0.06), Color(0.68, 0.7, 0.76))
	tip.position.y = 1.25
	tilt.add_child(tip)
	return s


func _hoe_model() -> Node3D:
	var hoe := Node3D.new()
	var handle := Art.cylinder(0.035, 0.035, 1.3, Art.WOOD, 6)
	handle.position.y = 0.35
	handle.rotation.z = 0.5
	hoe.add_child(handle)
	var blade := Art.box(Vector3(0.08, 0.1, 0.32), Color(0.65, 0.66, 0.7))
	blade.position = Vector3(-0.29, 0.9, 0.14)
	blade.rotation.z = 0.5
	hoe.add_child(blade)
	return hoe


## Anchors (0..1) + pixel offsets, set explicitly so layout never depends on order.
func _place(c: Control, al: float, at: float, ar: float, ab: float, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


func _label(parent: Control, size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _help_text() -> String:
	return InputPrompts.format(InputPrompts.HELP_TEMPLATE, InputPrompts.use_pad) % Graphics.label()


func _refresh_help() -> void:
	if _help != null and _help.visible:
		var t := _help_text()
		var l: Label = _help.get_node("HelpText")
		if l.text != t:
			l.text = t


## Quick dark blink that hides the jump through a doorway.
func wipe() -> void:
	if _wipe == null:
		_wipe = ColorRect.new()
		_wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
		_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_wipe.color = Color(0.05, 0.03, 0.02, 1.0)
		add_child(_wipe)
	_wipe.modulate.a = 0.0
	var tw := _wipe.create_tween()
	tw.tween_property(_wipe, "modulate:a", 1.0, Door.SWING_TIME * 0.45).set_delay(Door.SWING_TIME * 0.55)
	tw.tween_interval(0.06)
	tw.tween_property(_wipe, "modulate:a", 0.0, 0.28)


func set_help_visible(v: bool) -> void:
	_help.visible = v


## Full-size parchment. `secs` > 0 puts it away by itself.
func show_map(secs: float = 0.0) -> void:
	_map_big = true
	_map_timer = secs
	set_help_visible(false)


func toggle_map() -> void:
	if _map.hunt == null or not _map.hunt.map_active:
		_map_big = false
		# No treasure chart in hand: [M] opens Gran's map of the whole valley instead.
		var world := get_tree().get_first_node_in_group("worldmap") as WorldMap
		if world != null:
			world.set_open(true)
			get_viewport().set_input_as_handled()
		return
	if _map_big:
		_map_big = false
	else:
		show_map()


func _update_map(delta: float) -> void:
	var hunt := _map.hunt
	if hunt == null or not hunt.map_active:
		_map_big = false
		_map.visible = false
		return
	if _map_big and _map_timer > 0.0:
		_map_timer -= delta
		if _map_timer <= 0.0:
			_map_big = false
	var card := not _map_big and Game.current_tool == GameState.Tool.SHOVEL and not _help.visible
	_map.visible = _map_big or card
	if not _map.visible:
		return
	if _map_big:
		var s := TreasureMapView.BIG
		_place(_map, 0.5, 0.5, 0.5, 0.5, -s.x * 0.5, -s.y * 0.5 - 30, s.x * 0.5, s.y * 0.5 - 30)
	else:
		var s := TreasureMapView.CARD
		_place(_map, 0, 1, 0, 1, 18, -112 - s.y, 18 + s.x, -112)
	_map.big = _map_big
	_map.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("treasure_map"):
		toggle_map()
	elif event.is_action_pressed("help"):
		_help.visible = not _help.visible
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_G:
		Game.say("Switching graphics... see you in a second!")
		Graphics.toggle.call_deferred()
	elif event.is_action_pressed("save"):
		Game.save_game()
		Game.say("Game saved. Your turnips are safe.")


func _process(delta: float) -> void:
	_refresh_help()
	_update_map(delta)
	_story.text = Story.hud_text(Game.story_act, Game)
	_job.text = ""
	var dep := get_tree().get_first_node_in_group("delivery_depot")
	if dep and dep.job.active:
		var who: Node3D = get_tree().get_first_node_in_group("player")
		if who:
			_job.text = dep.job.hud_line(Vector2(who.global_position.x, who.global_position.z))
	var derby := get_tree().get_first_node_in_group("pond_derby") as PondDerby
	if derby != null and derby.running:
		_job.text = derby.hud_line()
	_update_fish_meter()
	_update_dashboard()
	_clock.text = "Day %d   %s" % [Game.day, Game.clock_text()]
	if Game.crime_suspicion > 0.02:
		_heat.text = "You are being watched!"
	elif Game.heat_level() > 0:
		_heat.text = "Heat: %s  [%s]%s" % [Game.heat_name(), Game.reputation_title(), "  (lying low...)" if Game.lying_low else ""]
	else:
		_heat.text = ""
	_buff.text = (FoodBuffs.label(Game.buffs) + "  " + Drench.label(Game.drench)).strip_edges()
	if player:
		_stam.value = player.stamina
		_stam.visible = player.stamina < FX.STAMINA_MAX - 0.5
		(_stam.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.95, 0.55, 0.3) if player.winded else Color(0.5, 0.9, 0.4)
	_click_hint.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	if Game.talking or Game.map_open:
		_prompt.text = ""
	elif player and player.zipping():
		_prompt.text = InputPrompts.format("Zipping!  {move_forward} kick faster  |  {move_back} brake  |  {jump} let go", InputPrompts.use_pad)
	elif player and player.sail_mill != null:
		_prompt.text = InputPrompts.format("Hanging on!  {jump} let go and fly  |  hold {sprint} to wind up the sails  |  {interact} drop", InputPrompts.use_pad)
	elif player and player.soapbox != null and is_instance_valid(player.soapbox):
		_prompt.text = InputPrompts.format("[{interact}] Flip upright first: {jump}" if player.soapbox.is_flipped() else "[{interact}] Hop out", InputPrompts.use_pad)
	elif Game.current_tool == GameState.Tool.BUILD and bw != null and player and player.vehicle == null:
		_prompt.text = InputPrompts.format(InputPrompts.prompt_text(bw.prompt(), InputPrompts.use_pad), InputPrompts.use_pad)
	elif player and player.bike != null:
		_prompt.text = InputPrompts.format("[{move_forward}] pedal  |  [{move_back}] brake  |  [{sprint}] stand up  |  {jump} hold + release hop  |  [{crouch}] wheelie  |  [{interact}] get off\n%d km/h" % int(absf(player.bike_speed) * 3.6), InputPrompts.use_pad)
	elif player and player.mount != null:
		var ride := "[{interact}] Hop off  |  {interact_click} headbutt  |  {sprint} gallop  |  {jump} jump"
		var cart := get_tree().get_first_node_in_group("goat_cart") as GoatCart
		var cart_hint := cart.saddle_hint(player.mount) if cart != null else ""
		if cart_hint != "":
			ride = "[{interact}] Hop off  |  {interact_click} headbutt  |  " + cart_hint
		if player.mount.kind == Critter.Kind.OSTRICH:
			ride = "[{interact}] Hop off  |  {interact_click} peck  |  {sprint} sprint  |  {jump} leap, hold to flutter"
		_prompt.text = InputPrompts.format(ride, InputPrompts.use_pad)
	elif player and player.mount == null and Game.current_tool == GameState.Tool.BOW and player.target == null and player.is_on_foot_and_free():
		_prompt.text = InputPrompts.format(player.bow_prompt(), InputPrompts.use_pad)
	elif player and player.held_pet != null:
		_prompt.text = InputPrompts.format("[{interact}] Throw chicken ({crouch} + {interact} sets it down)  |  hold {jump} to float", InputPrompts.use_pad)
	elif player and player.deep != null:
		_prompt.text = InputPrompts.format("[{move_left}]/[{move_right}] lean  |  [{move_back}] brake  |  [{crouch}] duck  |  {jump} hop  |  [{interact}] swing\n" + player.deep.status_text(), InputPrompts.use_pad)
	elif player and player.raft != null:
		var line: String = player.raft.fishing.hud_text()
		if line == "":
			line = "[{move_forward}]/[{move_back}] paddle  |  [{move_left}]/[{move_right}] steer  |  [{sprint}] dig deep  |  hold [{interact_click}] fish  |  [{interact}] ashore\n" + player.raft.status_text()
		_prompt.text = InputPrompts.format(line, InputPrompts.use_pad)
	elif player and player.wheel != null:
		_prompt.text = InputPrompts.format("[{move_forward}] run  |  [{sprint}] leg it  |  [{move_back}] brake  |  {jump} hop out    " + player.wheel.pace_text(), InputPrompts.use_pad)
	elif player and player.swing != null:
		_prompt.text = InputPrompts.format("[{move_forward}]/[{move_back}] lean with the swing  |  {jump} to LEAP  |  [{interact}] hop off", InputPrompts.use_pad)
	elif player and player.target:
		_prompt.text = InputPrompts.prompt_text(player.target.get_prompt(Game), InputPrompts.use_pad)
	elif player and player.vehicle == null and player._smash_tool() and player._crate_ahead() != null:
		_prompt.text = InputPrompts.format(player._crate_ahead().prompt_text(), InputPrompts.use_pad)
	elif player and player.vehicle == null and Game.current_tool == GameState.Tool.AXE and player._log_ahead() != null:
		_prompt.text = InputPrompts.format("[E] Split log into planks", InputPrompts.use_pad)
	elif player and player.vehicle == null and Game.current_tool == GameState.Tool.HOE and _grass_ahead():
		_prompt.text = InputPrompts.format("[E] Sweep the scythe" if Game.count("scythe") > 0 else "[E] Cut grass (a Scythe sweeps all around)", InputPrompts.use_pad)
	elif player and player.is_on_foot_and_free() and Game.current_tool == GameState.Tool.SHOVEL \
			and TreasureHunt.diggable(player.global_position.x, player.global_position.z):
		_prompt.text = InputPrompts.format("[{interact}] Dig", InputPrompts.use_pad)
	elif player and player.in_cover:
		_prompt.text = "Hidden in tall grass"
	else:
		_prompt.text = ""


## Bottom-right dashboard while driving: speed, car condition, drift charge and rocket fuel.
func _build_dashboard(root: Control) -> void:
	_dash = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.1, 0.18, 0.82)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(10)
	_dash.add_theme_stylebox_override("panel", sb)
	_dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	_dash.add_child(col)
	_dash_speed = Label.new()
	_dash_speed.add_theme_font_size_override("font_size", 32)
	_dash_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_dash_speed)
	for row_name in ["Body", "Drift", "Rocket"]:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = row_name
		l.custom_minimum_size = Vector2(70, 0)
		l.add_theme_font_size_override("font_size", 17)
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.0
		bar.custom_minimum_size = Vector2(150, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for part in ["fill", "background"]:
			var s := StyleBoxFlat.new()
			s.set_corner_radius_all(5)
			s.bg_color = Color(0.4, 0.9, 0.45) if part == "fill" else Color(0.2, 0.22, 0.3)
			bar.add_theme_stylebox_override(part, s)
		row.add_child(bar)
		col.add_child(row)
		_dash_bars.append([row, bar])
	root.add_child(_dash)
	_place(_dash, 1, 1, 1, 1, -272, -262, -24, -120)
	_dash.visible = false


func _update_dashboard() -> void:
	var car: Car = player.vehicle if player != null else null
	var ride: Soapbox = player.soapbox if player != null else null
	_dash.visible = car != null or (ride != null and is_instance_valid(ride))
	if ride != null and is_instance_valid(ride):
		_dash_speed.text = CarPhysics.speed_text(ride.speed)
		(_dash_bars[0][0] as Control).visible = false
		(_dash_bars[1][0] as Control).visible = false
		(_dash_bars[2][0] as Control).visible = SoapDesign.count_of(ride.design, "rocket") > 0
		_set_dash_bar(2, ride.fuel, Color(1.0, 0.4, 0.7))
		return
	if car == null:
		return
	(_dash_bars[0][0] as Control).visible = true
	(_dash_bars[1][0] as Control).visible = true
	_dash_speed.text = CarPhysics.speed_text(car.speed)
	var health := 1.0 - car.damage
	_set_dash_bar(0, health, Color(1.0, 0.25, 0.15).lerp(Color(0.4, 0.9, 0.45), health))
	var tier := CarPhysics.tier_for(car.drift_charge)
	var tint := Color(1.0, 0.55, 0.1) if tier == 2 else (Color(0.35, 0.75, 1.0) if tier == 1 else Color(0.75, 0.78, 0.85))
	_set_dash_bar(1, car.drift_charge / CarPhysics.TIER2_CHARGE, tint)
	(_dash_bars[2][0] as Control).visible = car.has_part("rocket_booster")
	_set_dash_bar(2, car.boost, Color(1.0, 0.4, 0.7))


func _set_dash_bar(i: int, value: float, color: Color) -> void:
	var bar := _dash_bars[i][1] as ProgressBar
	bar.value = clampf(value, 0.0, 1.0)
	(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = color


## Cast power while winding up; "catch" and "line strain" bars during a fight.
func _build_fish_meter(root: Control) -> void:
	_fish_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.1, 0.18, 0.82)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(10)
	_fish_box.add_theme_stylebox_override("panel", sb)
	_fish_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	_fish_box.add_child(col)
	_fish_title = Label.new()
	_fish_title.add_theme_font_size_override("font_size", 24)
	_fish_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_fish_title)
	for row_name in ["Catch", "Line strain"]:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = row_name
		l.custom_minimum_size = Vector2(112, 0)
		l.add_theme_font_size_override("font_size", 17)
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.0
		bar.custom_minimum_size = Vector2(270, 18)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for part in ["fill", "background"]:
			var s := StyleBoxFlat.new()
			s.set_corner_radius_all(6)
			s.bg_color = Color(0.4, 0.9, 0.45) if part == "fill" else Color(0.2, 0.22, 0.3)
			bar.add_theme_stylebox_override(part, s)
		row.add_child(bar)
		col.add_child(row)
		_fish_rows.append(row)
		if _fish_catch == null:
			_fish_catch = bar
		else:
			_fish_line = bar
	root.add_child(_fish_box)
	_place(_fish_box, 0.5, 1, 0.5, 1, -205, -270, 205, -170)
	_fish_box.visible = false


func _update_fish_meter() -> void:
	var fs := get_tree().get_first_node_in_group("fishing_spot") as FishingSpot
	var charging := fs != null and fs.phase == FishingSpot.Phase.CHARGING
	var fighting := fs != null and fs.phase == FishingSpot.Phase.FIGHT and fs.fight != null
	_fish_box.visible = charging or fighting
	if not _fish_box.visible:
		return
	_fish_rows[1].visible = fighting
	var tint := _fish_catch.get_theme_stylebox("fill") as StyleBoxFlat
	if charging:
		_fish_title.text = "Winding up..."
		_fish_title.modulate = Color.WHITE
		(_fish_rows[0].get_child(0) as Label).text = "Cast power"
		_fish_catch.value = Fishing.cast_power(fs.charge)
		tint.bg_color = Color(1.0, 0.82, 0.3)
		return
	(_fish_rows[0].get_child(0) as Label).text = "Catch"
	_fish_title.text = "IT'S THRASHING - LET GO!" if fs.fight.surging else "Reel it in!"
	_fish_title.modulate = Color(1.0, 0.55, 0.35) if fs.fight.surging else Color(0.75, 1.0, 0.75)
	_fish_catch.value = fs.fight.progress
	tint.bg_color = Color(0.4, 0.9, 0.45)
	_fish_line.value = fs.fight.tension
	(_fish_line.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.5, 0.8, 1.0).lerp(Color(1.0, 0.15, 0.1), smoothstep(0.4, 0.9, fs.fight.tension))


func _grass_ahead() -> bool:
	var md := player.meadow()
	if md == null:
		return false
	var sw := Meadow.swing_for(Game.count("scythe") > 0)
	return not md.targets(player.global_position, player._model.rotation.y, sw["radius"], sw["arc"]).is_empty()


func _refresh() -> void:
	_money.text = "$%d" % Game.money
	var parts: Array[String] = []
	for id in Game.inventory.keys():
		parts.append("%s ×%d" % [Game.item_name(id), Game.count(id)])
	_inv.text = "  ·  ".join(parts) if parts.size() > 0 else "Pockets: empty (and a bit of lint)"
	var load_w := Game.carry_weight()
	if load_w > Game.carry_free():
		_inv.text += "\nLoad %d/%d kg - you waddle. A wheelbarrow would help." % [int(load_w), int(Game.carry_free())] if Game.count("wheelbarrow") == 0 else "\nLoad %d/%d kg - heavy!" % [int(load_w), int(Game.carry_free())]
	for i in _slots.size():
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(10)
		var shovel := i == GameState.Tool.HOE and Game.current_tool == GameState.Tool.SHOVEL
		var bow := i == GameState.Tool.SLINGSHOT and Game.tool_label(i) == "Bonk Bow"
		if i == Game.current_tool or shovel or (bow and Game.current_tool == GameState.Tool.BOW):
			sb.bg_color = Color(1.0, 0.75, 0.25, 0.9)
			sb.set_border_width_all(3)
			sb.border_color = Color.WHITE
		else:
			sb.bg_color = Color(0.1, 0.1, 0.15, 0.7)
		_slots[i].add_theme_stylebox_override("panel", sb)
		if i == GameState.Tool.HOE:
			var pic := _slots[i].find_children("*", "TextureRect", true, false)
			if not pic.is_empty():
				(pic[0] as TextureRect).texture = _icons[GameState.Tool.SHOVEL] if shovel else _icons[GameState.Tool.HOE]
		if i == GameState.Tool.SLINGSHOT:
			var pic2 := _slots[i].find_children("*", "TextureRect", true, false)
			if not pic2.is_empty():
				(pic2[0] as TextureRect).texture = _icons[GameState.Tool.BOW] if bow else _icons[GameState.Tool.SLINGSHOT]
		var lab := _slots[i].find_children("*", "Label", true, false)
		if lab.size() > 1:
			lab[1].text = Game.tool_label(i).replace(" ", "\n")


func _on_toast(text: String) -> void:
	var l := _label(_toast_box, 24)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(900, 34)
	while _toast_box.get_child_count() > 4:
		_toast_box.get_child(0).free()
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
