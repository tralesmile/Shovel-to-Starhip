class_name PerfBudget
extends Node
## The Low-mode performance budget. The farm is made of thousands of little code-built parts, and
## every one is a draw call (two with its outline, more again for its shadow). This walks the world
## and tells the small ones to stop drawing once they are only a few pixels wide, and the tiny ones
## to stop casting shadows nobody can see. High mode is left alone.

const SMALL := 0.8          ## metres: anything with a longest side under this gets a draw distance
const RANGE_PER_METRE := 90.0
const MIN_RANGE := 16.0
const SHADOW_FROM := 0.3    ## smaller than this casts no shadow
const SETTLE := 1.2         ## seconds to wait, so pop-in tweens have finished before measuring

var world: Node
var _queue: Array = []      ## [time_added, MeshInstance3D]
var _t := 0.0
var _next := 0.0
var trimmed := 0
var _kept: Array = []       ## trimmed meshes, re-measured a few at a time (saplings grow up)
var _check := 0
const RECHECK := 300        ## per pass
const MARK := "budget"      ## set on parts this budget trimmed; value = we also took their shadow


## Pure (tested): how far off a part with this longest side is still worth drawing (0 = always).
static func range_for(longest: float) -> float:
	if longest >= SMALL:
		return 0.0
	return maxf(MIN_RANGE, longest * RANGE_PER_METRE)


## Pure (tested): is a part this small worth a shadow?
static func casts_shadow(longest: float) -> bool:
	return longest >= SHADOW_FROM


static func longest_side(mi: MeshInstance3D) -> float:
	var s := mi.mesh.get_aabb().size * mi.global_transform.basis.get_scale().abs()
	return maxf(s.x, maxf(s.y, s.z))


## Built pieces weld and cut away their own parts (see MeshBake), so the budget keeps off them.
static func in_a_building(n: Node) -> bool:
	var up := n.get_parent()
	while up != null:
		if up is BuildPiece:
			return true
		up = up.get_parent()
	return false


## Re-measure a trimmed part and move its draw distance if it has changed size.
static func retune(mi: MeshInstance3D) -> void:
	if mi.mesh == null or not mi.is_inside_tree() or not mi.has_meta(MARK):
		return
	var longest := longest_side(mi)
	if longest <= 0.0:
		return
	mi.visibility_range_end = range_for(longest)
	if mi.get_meta(MARK) and casts_shadow(longest):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.set_meta(MARK, false)


## Apply the budget to one mesh. Parts that already chose their own distance are left alone.
static func trim(mi: MeshInstance3D) -> bool:
	# ImmediateMeshes (fishing line, wake, vision cone) are redrawn each frame: never measure them.
	if mi.mesh == null or mi.mesh is ImmediateMesh or mi.skin != null or mi.visibility_range_end > 0.0 or not mi.is_inside_tree() or in_a_building(mi):
		return false
	var longest := longest_side(mi)
	if longest <= 0.0:
		return false
	var far := range_for(longest)
	if far <= 0.0:
		return false
	mi.visibility_range_end = far
	var took := not casts_shadow(longest) and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if took:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(MARK, took)
	return true


func _ready() -> void:
	if world == null:
		world = get_parent()
	get_tree().node_added.connect(_on_node_added)
	for m in world.find_children("*", "MeshInstance3D", true, false):
		_queue.append([0.0, m])


func _on_node_added(n: Node) -> void:
	if n is MeshInstance3D and world.is_ancestor_of(n):
		_queue.append([_t, n])


func _process(delta: float) -> void:
	_t += delta
	if _t < _next:
		return
	_next = _t + 0.4
	var i := 0
	while i < _queue.size() and _t - float(_queue[i][0]) >= SETTLE:
		var m = _queue[i][1]
		if is_instance_valid(m) and trim(m):
			trimmed += 1
			_kept.append(m)
		i += 1
	if i > 0:
		_queue = _queue.slice(i)
	for k in mini(RECHECK, _kept.size()):
		if _check >= _kept.size():
			_check = 0
		if is_instance_valid(_kept[_check]):
			retune(_kept[_check])
			_check += 1
		else:
			_kept[_check] = _kept[-1]
			_kept.pop_back()
