class_name PinCard
extends PanelContainer
## The pinned pattern on screen: what you are collecting for, ticking up as you gather, and a
## chime when the last piece lands.

var game: GameState
var _label: Label
var _was_ready := false
var _key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.89, 0.72, 0.92)
	sb.border_color = Color(0.45, 0.24, 0.12)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(9)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(0.28, 0.17, 0.08))
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(296, 0)
	add_child(_label)
	visible = false
	game = get_node_or_null("/root/Game") as GameState
	if game == null:
		return
	game.inventory_changed.connect(refresh)
	refresh.call_deferred()


## Pure (tested): index of the pinned recipe, or -1.
static func pinned_index(id: String) -> int:
	if id == "":
		return -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == id:
			return i
	return -1


func refresh() -> void:
	if game == null:
		return
	var idx := pinned_index(game.pinned_recipe)
	if idx < 0 or BookRules.owned(game, idx):
		visible = false
		_key = ""
		return
	var ready := game.can_craft(idx)
	var text := "PINNED  " + "\n".join(BookRules.pin_lines(game, idx))
	visible = true
	_label.text = text
	size = Vector2.ZERO   # shrink back to fit
	if _key != game.pinned_recipe:
		_key = game.pinned_recipe
		_was_ready = ready
	elif ready and not _was_ready:
		Sfx.play_on(self, "chime", 1.1)
		game.say("You have everything for %s!" % BookRules.short_name(idx))
		pivot_offset = Vector2(320, 0)
		scale = Vector2(1.18, 1.18)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_was_ready = ready
