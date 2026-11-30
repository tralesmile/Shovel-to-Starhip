class_name TalkBox
extends CanvasLayer
## The conversation panel: a live 3D portrait of whoever you are talking to, their friendship
## hearts, text typed out in a gibberish voice, today's favour and a gift picker.
## [interact] advances or closes, [craft_next] picks a gift, [jump] gives it.

const FONT := preload("res://assets/fonts/lilita_one_regular.ttf")
const CPS := 42.0            ## letters per second
const LEAVE_DIST := 4.5

var game: GameState
var player: Node3D
var npc: Npc = null          ## who we are talking to; null for the notice board
var is_open := false

var _pages: Array = []
var _page := 0
var _typed := 0.0
var _shown := 0
var _rest := 0.0
var _since_voice := 0
var _pick := 0
var _anchor := Vector3.ZERO
var _bounce := 0.0
var _pop := 0.0

var _panel: PanelContainer
var _name: Label
var _text: Label
var _hint: Label
var _gift: Label
var _hearts: Array[ColorRect] = []
var _heart_row: HBoxContainer
var _portrait_frame: PanelContainer
var _view: SubViewport
var _stage: Node3D
var _bust: Node3D = null
var _bust_anim: AnimationPlayer = null
var _voices: Array[AudioStreamPlayer] = []
var _voice_i := 0


func _ready() -> void:
	layer = 2
	add_to_group("talkbox")
	_build()
	visible = false


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = FONT
	root.theme = theme
	add_child(root)

	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.93, 0.78, 0.98)
	sb.set_corner_radius_all(20)
	sb.set_border_width_all(6)
	sb.border_color = Color(0.5, 0.31, 0.18)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 10
	sb.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -490
	_panel.offset_right = 490
	_panel.offset_top = -318
	_panel.offset_bottom = -112

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)

	_portrait_frame = PanelContainer.new()
	var fb := StyleBoxFlat.new()
	fb.bg_color = Color(0.55, 0.78, 0.9)
	fb.set_corner_radius_all(14)
	fb.set_border_width_all(4)
	fb.border_color = Color(0.5, 0.31, 0.18)
	fb.set_content_margin_all(4)
	_portrait_frame.add_theme_stylebox_override("panel", fb)
	_portrait_frame.custom_minimum_size = Vector2(166, 166)
	row.add_child(_portrait_frame)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	_portrait_frame.add_child(holder)
	_view = SubViewport.new()
	_view.size = Vector2i(158, 158)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	holder.add_child(_view)
	_stage = Node3D.new()
	_view.add_child(_stage)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.38, 3.3)
	cam.rotation.x = -0.05
	_stage.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.6, 0.55, 0)
	key.light_energy = 0.95
	_stage.add_child(key)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.78, 0.9)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	_name = _label(head, 30, Color(0.45, 0.2, 0.12))
	_heart_row = HBoxContainer.new()
	_heart_row.add_theme_constant_override("separation", 4)
	_heart_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_heart_row)
	var shader: Shader = load("res://scripts/shaders/heart_ui.gdshader")
	for i in Friendship.MAX_HEARTS:
		var h := ColorRect.new()
		h.custom_minimum_size = Vector2(30, 30)
		var m := ShaderMaterial.new()
		m.shader = shader
		h.material = m
		_heart_row.add_child(h)
		_hearts.append(h)

	_text = _label(col, 24, Color(0.2, 0.13, 0.1))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_gift = _label(col, 19, Color(0.55, 0.14, 0.3))
	_gift.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(col, 17, Color(0.42, 0.32, 0.22))

	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		add_child(p)
		_voices.append(p)


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


# ---------------------------------------------------------------- opening and closing

## Chat with a townsperson: hands in their favour if you can, then says today's lines.
func talk_to(who: Npc) -> void:
	npc = who
	var folk := who.npc_name
	var pages: Array = []
	var met := bool(Friendship.rec(game.friends, folk)["met"])
	var before := Friendship.hearts(game.friends, folk)
	var done := game.hand_in_favour(folk)
	if not done.is_empty():
		pages.append("You brought it! %s x%d, exactly as ordered. Here's $%d, and my thanks." % [game.item_name(done["item"]), done["n"], done["pay"]])
		_celebrate("like")
	var bark := Npc.bark(game.reputation, game.day + folk.length(), game.loot_count() > 0, folk, Police.is_night(game.time_of_day))
	var r := Friendship.chat(game.friends, folk, game.day, bark if met else "")
	pages.append_array(r["pages"])
	if done.is_empty() and Friendship.favour_open(game.friends, folk, game.day):
		var f := Friendship.favour(folk, game.day)
		pages.append("%s  (Favour: %s x%d for $%d. Talk to me when you have it.)" % [f["line"], game.item_name(f["item"]), f["n"], f["pay"]])
	if Friendship.hearts(game.friends, folk) > before:
		_heart_up(folk)
	who.start_chat(player)
	if player != null and player.has_method("frame_talk"):
		player.call("frame_talk", who)
	_show_bust(who.model_path)
	_open(folk, pages)


## A plain notice (the town board): no portrait, hearts or gifts.
func show_notice(title: String, pages: Array) -> void:
	npc = null
	_open(title, pages)


func _open(title: String, pages: Array) -> void:
	_pages = pages
	_page = 0
	_pick = 0
	is_open = true
	visible = true
	game.talking = true
	_pop = 0.0
	_name.text = title
	_portrait_frame.visible = npc != null
	_heart_row.visible = npc != null
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if npc != null else SubViewport.UPDATE_DISABLED
	if player != null:
		_anchor = player.global_position
	_start_page()
	_refresh()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	game.talking = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if npc != null and is_instance_valid(npc):
		npc.end_chat()
	npc = null


func _show_bust(path: String) -> void:
	if _bust != null:
		_bust.free()
		_bust = null
	_bust_anim = null
	if path == "":
		return
	_bust = Models.put(_stage, path, Vector3.ZERO, 0.72, 0.18)
	for n in ["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff"]:
		var node := _bust.find_child(n, true, false)
		if node:
			node.visible = false
	var found := _bust.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		_bust_anim = found[0]
		Models.set_loops(_bust_anim, ["Idle"])
		_bust_anim.play("Idle")


# ---------------------------------------------------------------- typing

func _start_page() -> void:
	_typed = 0.0
	_shown = 0
	_rest = 0.0
	_text.text = str(_pages[_page]) if _page < _pages.size() else ""
	_text.visible_characters = 0


func page_done() -> bool:
	return _shown >= _text.text.length()


## [interact]: finish the line being typed, else the next page, else close.
func advance() -> void:
	if not page_done():
		_shown = _text.text.length()
		_typed = _shown
		_text.visible_characters = -1
	elif _page + 1 < _pages.size():
		_page += 1
		_start_page()
	else:
		close()
		return
	_refresh()


func _type(delta: float) -> void:
	if page_done():
		return
	if _rest > 0.0:
		_rest -= delta
		return
	_typed = minf(_typed + delta * CPS, float(_text.text.length()))
	while _shown < int(_typed):
		var ch := _text.text[_shown]
		_shown += 1
		_since_voice += 1
		var vowel := Babble.vowel_for(ch)
		if vowel != "" and _since_voice >= 2 and npc != null:
			_since_voice = 0
			_speak(vowel, ch)
		var wait := Babble.pause_after(ch)
		if wait > 0.0:
			_rest = wait
			_typed = _shown
			break
	_text.visible_characters = _shown
	if page_done():
		_text.visible_characters = -1
		_refresh()


func _speak(vowel: String, ch: String) -> void:
	var voice: float = Friendship.DATA[npc.npc_name]["voice"]
	var p := _voices[_voice_i]
	_voice_i = (_voice_i + 1) % _voices.size()
	p.stream = Babble.syllable(vowel)
	p.pitch_scale = Babble.pitch_for(ch, voice)
	p.volume_db = -7.0
	p.play()
	_bounce = 1.0
	npc.chatter()


# ---------------------------------------------------------------- gifts

func gift_choice() -> String:
	if npc == null:
		return ""
	var options := Friendship.gift_options(game.inventory, npc.npc_name)
	return "" if options.is_empty() else str(options[posmod(_pick, options.size())])


func cycle_gift() -> void:
	if npc == null:
		return
	_pick += 1
	Sfx.play_on(self, "blip", 1.3)
	_refresh()


## Hand over the picked item. Returns the taste ("love" ... "hate"), or "" if nothing was given.
func give_gift() -> String:
	if npc == null:
		return ""
	var id := gift_choice()
	if id == "":
		return ""
	var folk := npc.npc_name
	var before := Friendship.hearts(game.friends, folk)
	var r := game.give_gift(folk, id)
	if r["line"] == "":
		return ""
	var tail := ""
	if r["ok"]:
		tail = "   (%s %s)" % [game.item_name(id), _points_text(r["points"])]
		_celebrate(r["taste"])
		if Friendship.hearts(game.friends, folk) > before:
			_heart_up(folk)
	_pages = _pages.slice(0, _page + 1)
	_pages.append(str(r["line"]) + tail)
	_page = _pages.size() - 1
	_pick = 0
	_start_page()
	_refresh()
	return r["taste"]


func _points_text(points: int) -> String:
	if points < 0:
		return "went badly: %d friendship" % points
	return "+%d friendship" % points


func _celebrate(taste: String) -> void:
	if npc == null:
		return
	var at := npc.global_position + Vector3(0, 2.1 + CarPhysics.road_height(npc.global_position.x, npc.global_position.z), 0)
	var n: int = {"love": 9, "like": 4, "okay": 1, "hate": 3}.get(taste, 1)
	HeartPop.burst(npc.get_parent(), at, n, taste == "hate")
	npc.react(taste)
	if taste == "love":
		Sfx.play_on(self, "fanfare", 1.5)
		FX.burst(npc, at - Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.3), 18, 0.09, 3.6, -5.0, "box", 70.0)
	elif taste == "hate":
		Sfx.play_on(self, "honk", 0.55)
	else:
		Sfx.play_on(self, "happy", 1.1)


func _heart_up(folk: String) -> void:
	var h := Friendship.hearts(game.friends, folk)
	var extra := ""
	if h == Friendship.PARCEL_HEARTS:
		extra = " They'll start leaving parcels on your doorstep."
	elif h == Friendship.BLIND_HEARTS:
		extra = " They'll be very slow to notice your hands in drawers."
	game.say("%s: %d heart%s!%s" % [folk, h, "" if h == 1 else "s", extra])


# ---------------------------------------------------------------- per frame

func _refresh() -> void:
	var gift := ""
	if npc != null:
		var pts := int(Friendship.rec(game.friends, npc.npc_name)["pts"])
		for i in _hearts.size():
			(_hearts[i].material as ShaderMaterial).set_shader_parameter("fill", Friendship.heart_fill(pts, i))
		var id := gift_choice()
		if not Friendship.can_gift(game.friends, npc.npc_name, game.day):
			gift = "Gift given today. They are still thinking about it."
		elif id != "":
			gift = "Gift: %s x%d" % [game.item_name(id), game.count(id)]
		else:
			gift = "Nothing giftable in your pockets. %s %s." % [npc.npc_name, Friendship.DATA[npc.npc_name]["hint"]]
	_gift.text = gift
	_gift.visible = gift != ""
	var more := "next" if _page + 1 < _pages.size() else "bye"
	var line := "[{interact}] %s" % more
	if npc != null and Friendship.can_gift(game.friends, npc.npc_name, game.day) and gift_choice() != "":
		line += "      [{craft_next}] other gift      [{jump}] give it"
	if _pages.size() > 1:
		line += "      %d/%d" % [_page + 1, _pages.size()]
	var pad := InputPrompts.use_pad
	_hint.text = InputPrompts.format(line, pad)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("interact") or click:
		advance()
	elif event.is_action_pressed("craft_next"):
		cycle_gift()
	elif event.is_action_pressed("jump"):
		give_gift()
	elif event.is_action_pressed("pause"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_open:
		return
	if (player != null and player.global_position.distance_to(_anchor) > LEAVE_DIST) \
			or (npc != null and (not is_instance_valid(npc) or npc.is_asleep())):
		close()
		return
	# The panel springs up into place.
	_pop = minf(1.0, _pop + delta * 4.5)
	_panel.pivot_offset = _panel.size * Vector2(0.5, 1.0)
	_panel.scale = Vector2.ONE * (0.85 + 0.15 * spring(_pop))
	_type(delta)
	_bounce = maxf(0.0, _bounce - delta * 9.0)
	if _bust != null:
		var squash := sin(_bounce * PI)
		_bust.scale = Vector3(1.0 + 0.035 * squash, 1.0 - 0.045 * squash, 1.0 + 0.035 * squash) * 0.72


## Pure (tested): 0..1 ease with a little overshoot that lands exactly on 1.
static func spring(t: float) -> float:
	var x := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * x * x * x + 1.70158 * x * x


## Pure (tested): where the conversation camera looks and which way it swings: side-on to the
## pair, slightly over the farmer's shoulder, on whichever side is nearer the current view.
## The focus sits low so both faces land in the top half of the screen.
static func chat_frame(me: Vector3, them: Vector3, current_yaw: float) -> Dictionary:
	var to := Vector3(them.x - me.x, 0, them.z - me.z)
	to = to.normalized() if to.length() > 0.05 else Vector3.FORWARD
	var side := Vector3(to.z, 0, -to.x)
	var best := 0.0
	var best_diff := INF
	for s in [1.0, -1.0]:
		var cam_dir: Vector3 = (side * s - to * 0.38).normalized()
		var yaw := atan2(cam_dir.x, cam_dir.z)
		var diff := absf(angle_difference(current_yaw, yaw))
		if diff < best_diff:
			best_diff = diff
			best = yaw
	var focus := me.lerp(them, 0.55)
	focus.y = maxf(me.y, them.y) + 0.45
	return {"focus": focus, "yaw": best}
