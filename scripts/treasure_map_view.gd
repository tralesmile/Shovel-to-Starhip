class_name TreasureMapView
extends Control
## The hand-drawn parchment: landmarks, a big red X and Gran's riddle. Shows as a small card while
## you hold the Shovel, and full size on [M]. Drawn in code, so there is no art to license.

const PAPER := Color(0.93, 0.83, 0.58)
const INK := Color(0.3, 0.18, 0.08)
const RED := Color(0.78, 0.12, 0.08)
const WATER := Color(0.36, 0.56, 0.66)
const CARD := Vector2(250, 214)
const BIG := Vector2(680, 560)

var big := false
var hunt: TreasureHunt
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://assets/fonts/lilita_one_regular.ttf")


## Pure (tested): where world x/z lands inside a drawing area.
static func to_paper(world: Vector2, area: Rect2) -> Vector2:
	var r := TreasureHunt.MAP_RECT
	return area.position + Vector2((world.x - r.position.x) / r.size.x, (world.y - r.position.y) / r.size.y) * area.size


func _draw() -> void:
	if hunt == null:
		return
	var sz := size
	var k := sz.x / BIG.x
	# Torn parchment with a darker, ragged rim.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var edge := PackedVector2Array()
	var steps := 14
	for i in steps:
		edge.append(Vector2(sz.x * i / steps, rng.randf_range(0.0, 9.0 * k + 3.0)))
	for i in steps:
		edge.append(Vector2(sz.x - rng.randf_range(0.0, 9.0 * k + 3.0), sz.y * i / steps))
	for i in steps:
		edge.append(Vector2(sz.x * (steps - i) / steps, sz.y - rng.randf_range(0.0, 9.0 * k + 3.0)))
	for i in steps:
		edge.append(Vector2(rng.randf_range(0.0, 9.0 * k + 3.0), sz.y * (steps - i) / steps))
	var shadow := PackedVector2Array()
	for p in edge:
		shadow.append(p + Vector2(5, 7))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.35))
	draw_colored_polygon(edge, PAPER)
	edge.append(edge[0])
	draw_polyline(edge, Color(0.55, 0.38, 0.18), 3.0, true)
	for i in 26:
		draw_circle(Vector2(rng.randf() * sz.x, rng.randf() * sz.y), rng.randf_range(3.0, 16.0) * k + 1.0, Color(0.6, 0.42, 0.2, 0.09))
	var head := 54.0 if big else 24.0
	var foot := 74.0 if big else 20.0
	var area := Rect2(24.0 * k + 4.0, head, sz.x - 48.0 * k - 8.0, sz.y - head - foot)
	_text("GRAN'S TREASURE MAP #%d" % (hunt.found + 1), Vector2(sz.x * 0.5, 38.0 if big else 20.0), 28 if big else 15, INK)
	# Road along the south, and the pond.
	var a := to_paper(Vector2(-46, 15), area)
	var b := to_paper(Vector2(38, 15), area)
	draw_line(a, b, Color(0.45, 0.35, 0.22), 12.0 * k + 2.0)
	draw_dashed_line(a, b, PAPER, 2.0, 12.0 * k + 3.0)
	var pond := to_paper(TreasureHunt.LANDMARKS["pond"], area)
	var pr := Terrain.POND_RADIUS / TreasureHunt.MAP_RECT.size.x * area.size.x
	draw_circle(pond, pr, WATER)
	draw_arc(pond, pr, 0, TAU, 28, INK, 1.5, true)
	for key in TreasureHunt.LANDMARKS:
		var at := to_paper(TreasureHunt.LANDMARKS[key], area)
		_icon(key, at, k * 1.0 + 0.12)
		if big:
			_text(String(key), at + Vector2(0, 31), 15, INK)
	# Compass rose, top right.
	var c := Vector2(area.end.x - 30.0 * k - 8.0, area.position.y + 42.0 * k + 8.0)
	var s := 28.0 * k + 5.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.28, 0), c + Vector2(-s * 0.28, 0)]), RED)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, s), c + Vector2(s * 0.28, 0), c + Vector2(-s * 0.28, 0)]), INK)
	_text("N", c + Vector2(0, -s - 3.0), 18 if big else 11, INK)
	# Dashed trail from home to the X, then the X itself.
	var x := to_paper(hunt.target_pos(), area)
	var from := to_paper(Vector2(0, 5.5), area)
	var mid := from.lerp(x, 0.5) + (x - from).orthogonal() * 0.18
	var prev := from
	for i in range(1, 25):
		var t := i / 24.0
		var q := from.lerp(mid, t).lerp(mid.lerp(x, t), t)
		if i % 2 == 1 and q.distance_to(x) > 16.0 * k + 6.0:
			draw_line(prev, q, Color(RED, 0.75), 3.0 * k + 1.0, true)
		prev = q
	var arm := 16.0 * k + 4.0
	for dir in [Vector2(1, 1), Vector2(1, -1)]:
		draw_line(x - dir * arm, x + dir * arm, INK, 10.0 * k + 3.0, true)
		draw_line(x - dir * arm, x + dir * arm, RED, 6.0 * k + 2.0, true)
	if big:
		_wrapped("\"%s\"" % hunt.clue(), Vector2(36, sz.y - 52), sz.x - 72, 20, INK)
		_text("[M] put the map away    [1] twice for the Shovel", Vector2(sz.x * 0.5, sz.y - 14), 14, Color(INK, 0.7))
	else:
		_text("[M] read the riddle", Vector2(sz.x * 0.5, sz.y - 10), 12, INK)


func _icon(key: String, at: Vector2, k: float) -> void:
	var s := 13.0 * k + 1.5
	match key:
		"pond":
			for i in 3:
				draw_arc(at + Vector2((i - 1) * s * 0.7, 0), s * 0.35, PI * 1.15, PI * 1.85, 8, PAPER, 1.5, true)
		"farm":
			for i in 3:
				for j in 3:
					draw_rect(Rect2(at + Vector2(i - 1.5, j - 1.5) * s * 0.7, Vector2.ONE * s * 0.45), INK)
		"house", "store":
			draw_rect(Rect2(at + Vector2(-s, -s * 0.2), Vector2(s * 2.0, s * 1.1)), Color(0.8, 0.65, 0.42))
			draw_rect(Rect2(at + Vector2(-s, -s * 0.2), Vector2(s * 2.0, s * 1.1)), INK, false, 1.5)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-s * 1.2, -s * 0.2), at + Vector2(0, -s * 1.3), at + Vector2(s * 1.2, -s * 0.2)]), RED if key == "store" else INK)
		"windmill":
			draw_line(at, at + Vector2(0, s * 1.2), INK, 3.0)
			for i in 4:
				draw_line(at, at + Vector2.from_angle(i * PI / 2.0 + 0.5) * s * 1.2, INK, 2.0, true)
		"water tower":
			draw_circle(at + Vector2(0, -s * 0.5), s * 0.7, INK)
			for sx in [-0.5, 0.5]:
				draw_line(at + Vector2(sx * s, -s * 0.2), at + Vector2(sx * s * 1.6, s), INK, 2.0, true)
		"sawmill":
			draw_circle(at, s * 0.7, INK)
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0)
				draw_line(at + d * s * 0.6, at + d.rotated(0.35) * s * 1.1, INK, 2.0, true)
			draw_circle(at, s * 0.2, PAPER)
		"mine":
			draw_arc(at + Vector2(0, s * 0.5), s, PI, TAU, 14, INK, 4.0, true)
			draw_line(at + Vector2(-s * 1.3, s * 0.5), at + Vector2(s * 1.3, s * 0.5), INK, 2.0)
		"rocks", "muncher":
			for o in [Vector2(-0.7, 0.2), Vector2(0.55, 0.3), Vector2(-0.05, -0.5)]:
				draw_circle(at + o * s, s * 0.55, Color(0.52, 0.47, 0.4))
				draw_arc(at + o * s, s * 0.55, 0, TAU, 12, INK, 1.5, true)
			if key == "muncher":
				draw_rect(Rect2(at - Vector2.ONE * s * 1.1, Vector2.ONE * s * 2.2), INK, false, 2.0)
		"rocket":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s * 1.5), at + Vector2(s * 0.5, -s * 0.4), at + Vector2(s * 0.5, s * 0.7),
				at + Vector2(s, s * 1.2), at + Vector2(-s, s * 1.2), at + Vector2(-s * 0.5, s * 0.7), at + Vector2(-s * 0.5, -s * 0.4)]), INK)
			draw_circle(at + Vector2(0, -s * 0.3), s * 0.22, PAPER)


func _text(t: String, centre: Vector2, px: int, color: Color) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(_font, centre - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _wrapped(t: String, at: Vector2, width: float, px: int, color: Color) -> void:
	draw_multiline_string(_font, at, t, HORIZONTAL_ALIGNMENT_CENTER, width, px, 2, color)
