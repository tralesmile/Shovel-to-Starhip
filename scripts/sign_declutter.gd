class_name SignDeclutter
extends Node
## Keeps the world's floating signs readable: when two signs would print over each other on screen,
## only the nearer one shows; far signs fade out; nothing shouts through the others.

const TOO_CLOSE := 4.5     ## a sign this near the lens would fill the screen
const NEAR := 17.0
const FAR := 27.0
const EVERY := 0.15

var _t := 0.0
var _want := {}   ## Label3D -> target alpha


## Pure (tested): is this text a place sign (not a passing shout, a name tag or a sound effect)?
static func is_sign(text: String) -> bool:
	var first := text.get_slice("\n", 0).strip_edges()
	var letters := 0
	for ch in first:
		if ch.to_upper() != ch.to_lower():
			letters += 1
	return letters >= 5 and first == first.to_upper() and (text.contains("\n") or first.length() >= 8)


## Pure (tested): rects given nearest first; true = show, false = it would cover a nearer sign.
static func keep(rects: Array) -> Array:
	var shown: Array = []
	var out: Array = []
	for r in rects:
		var rect: Rect2 = r
		var clash := false
		for s in shown:
			if (s as Rect2).intersects(rect):
				clash = true
				break
		if not clash:
			shown.append(rect)
		out.append(not clash)
	return out


## Pure (tested): how solid a sign is at this distance.
static func distance_alpha(d: float) -> float:
	return minf(clampf((d - TOO_CLOSE * 0.5) / (TOO_CLOSE * 0.5), 0.0, 1.0), 1.0 - clampf((d - NEAR) / (FAR - NEAR), 0.0, 1.0))


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = EVERY
		_sort()
	for k in _want.keys():
		if not is_instance_valid(k):
			_want.erase(k)
			continue
		var l := k as Label3D
		var a := move_toward(l.modulate.a, float(_want[k]), delta * 4.0)
		l.modulate.a = a
		l.outline_modulate.a = a * 0.8


func _sort() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var found: Array = []   ## [distance, label, rect]
	for n in get_tree().get_nodes_in_group("world_label"):
		var l := n as Label3D
		if l == null or not l.is_visible_in_tree() or not is_sign(l.text):
			continue
		var at := l.global_position
		var d := cam.global_position.distance_to(at)
		var landmark := is_landmark(l)
		if (d > FAR + 1.0 and not landmark) or cam.is_position_behind(at):
			continue
		found.append([d, l, screen_rect(cam, l)])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var show := keep(found.map(func(f): return f[2]))
	for i in found.size():
		var d: float = found[i][0]
		if is_landmark(found[i][1]):
			d = minf(d, NEAR)   # the rocket and friends are meant to be read from across the valley
		_want[found[i][1]] = distance_alpha(d) if show[i] else 0.0


static func is_landmark(l: Label3D) -> bool:
	return l.visibility_range_end <= 0.0 or l.visibility_range_end > 31.0


static func screen_rect(cam: Camera3D, l: Label3D) -> Rect2:
	var lines := l.text.split("\n")
	var longest := 1
	for line in lines:
		longest = maxi(longest, line.length())
	var unit := float(l.font_size) * l.pixel_size
	var world := Vector2(longest * unit * 0.46, lines.size() * unit * 1.1)
	var c := cam.unproject_position(l.global_position)
	var px := absf(cam.unproject_position(l.global_position + cam.global_basis.x).x - c.x)   # pixels per metre
	var size := world * px
	return Rect2(c - size * 0.5, size)
