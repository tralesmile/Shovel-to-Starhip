class_name RaceHud
extends CanvasLayer
## On-screen race furniture: lap / place / clock, split deltas, the big countdown,
## the slipstream bar with wind streaks, and the finishing card.

const STREAKS := preload("res://scripts/shaders/speed_streak.gdshader")
const FONT := preload("res://assets/fonts/lilita_one_regular.ttf")

var top: Label
var split: Label
var big: Label
var draft: ProgressBar
var card: PanelContainer
var _card_text: Label
var _streak_mat: ShaderMaterial
var _split_t := 0.0
var _big_t := 0.0
var _card_t := 0.0


func _ready() -> void:
	layer = 8
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var streaks := ColorRect.new()
	streaks.set_anchors_preset(Control.PRESET_FULL_RECT)
	streaks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_mat = ShaderMaterial.new()
	_streak_mat.shader = STREAKS
	streaks.material = _streak_mat
	root.add_child(streaks)
	top = _label(root, 34, 0.0, 92.0)
	split = _label(root, 30, 0.0, 136.0)
	big = _label(root, 120, 0.22, 0.0)
	draft = ProgressBar.new()
	draft.show_percentage = false
	draft.max_value = 1.0
	draft.step = 0.0
	draft.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in ["fill", "background"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(6)
		s.bg_color = Color(0.35, 0.85, 1.0) if part == "fill" else Color(0.1, 0.12, 0.2, 0.7)
		draft.add_theme_stylebox_override(part, s)
	root.add_child(draft)
	draft.anchor_left = 0.5
	draft.anchor_right = 0.5
	draft.offset_left = -110.0
	draft.offset_right = 110.0
	draft.offset_top = 182.0
	draft.offset_bottom = 196.0
	draft.visible = false
	card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.1, 0.18, 0.9)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(22)
	sb.border_color = Color(1.0, 0.8, 0.25)
	sb.set_border_width_all(4)
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card)
	_card_text = Label.new()
	_card_text.add_theme_font_override("font", FONT)
	_card_text.add_theme_font_size_override("font_size", 30)
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(_card_text)
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.2
	card.anchor_bottom = 0.2
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.visible = false


func _label(root: Control, size: int, anchor_y: float, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", maxi(8, size / 7))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = anchor_y
	l.anchor_bottom = anchor_y
	l.offset_top = y
	l.offset_bottom = y + size * 1.3
	return l


func shout(text: String, colour: Color = Color.WHITE, seconds: float = 0.9) -> void:
	big.text = text
	big.modulate = colour
	_big_t = seconds
	big.pivot_offset = big.size * 0.5
	big.scale = Vector2.ONE * 1.6
	var tw := big.create_tween()
	tw.tween_property(big, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_split(text: String, colour: Color) -> void:
	split.text = text
	split.modulate = colour
	_split_t = 2.2


func show_card(text: String, seconds: float = 8.0) -> void:
	_card_text.text = text
	card.visible = true
	_card_t = seconds


func set_wind(strength: float, boost: bool = false) -> void:
	_streak_mat.set_shader_parameter("strength", clampf(strength, 0.0, 1.0))
	_streak_mat.set_shader_parameter("tint", Color(1.0, 0.85, 0.4) if boost else Color(0.8, 0.95, 1.0))


func _process(delta: float) -> void:
	_split_t -= delta
	_big_t -= delta
	_card_t -= delta
	if _split_t <= 0.0:
		split.text = ""
	if _big_t <= 0.0:
		big.text = ""
	if _card_t <= 0.0:
		card.visible = false
