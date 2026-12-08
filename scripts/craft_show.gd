class_name CraftShow
extends Node3D
## Making something is a thing that happens, not a number that changes: the ingredients hop out of
## your pockets onto the bench, the hammer comes down three times, and the result springs off the
## top as a real pick-up (or rises in a ring of light and flies to you).
## The items are already in your pockets before the show starts, so nothing is ever lost mid-way.

const FLY := 0.34          ## ingredients in the air
const STRIKE := 0.24       ## one hammer blow
const STRIKES := 3
const MAX_POPS := 10

var game: GameState
var bench: WorkbenchModel
var recipe := 0
var times := 1
var t := 0.0
var struck := 0
var done := false
var _motes: Array = []     ## [node, from, to]
var _from := Vector3.ZERO


## Pure (tested): seconds from pressing Make until the product appears.
static func duration() -> float:
	return FLY + STRIKE * STRIKES


## Pure (tested): hammer angle (radians; 0 rests flat) at `s` seconds after the first blow starts.
static func hammer_angle(s: float) -> float:
	if s < 0.0 or s >= STRIKE * STRIKES:
		return 0.0
	var u := fmod(s, STRIKE) / STRIKE
	if u < 0.7:
		return -1.45 * sin(u / 0.7 * PI * 0.5)     # lift
	return -1.45 * (1.0 - pow((u - 0.7) / 0.3, 2.0))   # slam


## Pure (tested): how many blows have landed by `s` seconds after the first blow starts.
static func blows_by(s: float) -> int:
	return clampi(int(floor((s + 0.001) / STRIKE)), 0, STRIKES)


func start(g: GameState, wb: WorkbenchModel, idx: int, n: int, from: Vector3) -> void:
	game = g
	bench = wb
	recipe = idx
	times = n
	_from = from


func _ready() -> void:
	var top := Vector3(0, WorkbenchModel.TOP_Y + 0.12, 0.06)
	var start_at := to_local(_from + Vector3(0, 0.9, 0))
	var k := 0
	for id in GameState.RECIPES[recipe]["in"]:
		for i in mini(int(GameState.RECIPES[recipe]["in"][id]) * times, 4):
			var col: Color = Art.WOOD if id in ["wood", "plank"] else WoodLog.drop_color(id)
			var mote := Art.box(Vector3(0.22, 0.09, 0.1) if id in ["wood", "plank"] else Vector3.ONE * 0.13, col)
			add_child(mote)
			mote.position = start_at
			_motes.append([mote, start_at, top + Vector3(randf_range(-0.35, 0.3), 0.0, randf_range(-0.2, 0.2)), 0.03 * k])
			k += 1
	Sfx.play_on(self, "swish", 1.4)


func _process(delta: float) -> void:
	step(delta)


## Advance the show (called every frame; tests call it directly).
func step(delta: float) -> void:
	t += delta
	for m in _motes:
		var u := clampf((t - float(m[3])) / FLY, 0.0, 1.0)
		var node := m[0] as Node3D
		node.position = (m[1] as Vector3).lerp(m[2], u) + Vector3(0, sin(u * PI) * 0.7, 0)
		node.rotation = Vector3(u * 7.0, u * 5.0, 0)
	if done:
		return
	var s := t - FLY
	if bench != null and is_instance_valid(bench):
		bench.hammer.rotation.z = hammer_angle(s)
	while struck < blows_by(s):
		struck += 1
		_blow()
	if t >= duration():
		done = true
		_deliver()


func _blow() -> void:
	var top := global_position + global_basis * Vector3(0.1, WorkbenchModel.TOP_Y + 0.15, 0.1) if is_inside_tree() else Vector3.ZERO
	if bench != null and is_instance_valid(bench):
		bench.jolt()
	Sfx.play_on(self, "clang" if struck < STRIKES else "thud", 0.85 + 0.12 * struck)
	FX.burst(self, top, Color(1.0, 0.78, 0.3), 10 + 4 * struck, 0.05, 4.2, -9.0, "sphere", 65.0)
	FX.burst(self, top, Color(0.95, 0.82, 0.55), 6, 0.07, 2.6, -8.0, "box", 80.0)
	if game != null:
		game.shake.emit(0.07 * struck)
	# Each blow squashes what is left of the ingredients, the last one swallows them.
	for m in _motes:
		(m[0] as Node3D).scale = Vector3.ONE * (1.0 - float(struck) / STRIKES) + Vector3(0.001, 0.001, 0.001)


func _deliver() -> void:
	var out: Dictionary = GameState.RECIPES[recipe]["out"]
	var top := Vector3(0, WorkbenchModel.TOP_Y + 0.25, 0.05)
	var popped := false
	for id in out:
		var total := int(out[id]) * times
		if game != null and CraftModel.pops_out(id) and is_inside_tree():
			var n := mini(mini(total, MAX_POPS), game.count(id))
			if n > 0 and game.remove_item(id, n):
				popped = true
				for i in n:
					var p := WoodLog.new()
					p.game = game
					p.item_id = id
					p.tidy_after = 8.0   # never let a crafted thing lie there and rot
					if id != "plank":
						p.chunk_color = WoodLog.drop_color(id)
					get_parent().add_child(p)
					p.global_position = global_position + global_basis * (top + Vector3(randf_range(-0.4, 0.4), 0.12 * i, randf_range(-0.1, 0.2)))
					var toward := _from - global_position
					toward.y = 0.0
					p.pop(toward.normalized() * 0.9)
	Sfx.play_on(self, "boing" if popped else "fanfare", 1.1)
	FX.burst(self, global_position + top, Color(1.0, 0.92, 0.55), 22, 0.07, 3.4, -3.0, "sphere", 180.0)
	if not popped and is_inside_tree():
		_trophy(str(out.keys()[0]), top)
		return
	_end(0.5)


## A one-off treasure rises off the bench, turns, then leaps into your pockets.
func _trophy(id: String, top: Vector3) -> void:
	var holder := Node3D.new()
	add_child(holder)
	holder.position = top
	var model := CraftModel.build(id)
	holder.add_child(model)
	holder.scale = Vector3.ONE * 0.05
	var to := to_local(_from + Vector3(0, 0.9, 0))
	var tw := holder.create_tween()
	tw.tween_property(holder, "scale", Vector3.ONE * 0.9, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "position:y", top.y + 0.75, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "rotation:y", TAU * 1.5, 1.0)
	tw.tween_interval(0.6)
	tw.tween_property(holder, "position", to, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(holder, "scale", Vector3.ONE * 0.15, 0.28)
	tw.tween_callback(func():
		Sfx.play_on(self, "coin", 1.2)
		_end(0.4))


func _end(after: float) -> void:
	for m in _motes:
		(m[0] as Node3D).visible = false
	if is_inside_tree():
		get_tree().create_timer(after).timeout.connect(queue_free)
