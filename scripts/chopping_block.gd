class_name ChoppingBlock
extends Node3D
## Gran's Chopping Block (Valheim-style log splitting). [E] stands a log on the stump; a marker
## sweeps a strip: swing with [E] when it sits in the green. Clean = 4 Firewood (5 on a streak),
## glancing = 2, a miss wedges the axe (3 misses and the log hops off). The halves fly out as
## physical pick-ups. Firewood is a steady oven fuel and sells a little.

const SPOT := Vector3(-10.5, 0.0, 10.0)
const CLEAN_HALF := 0.09
const GLANCE_HALF := 0.22
const MAX_MISSES := 3
const SWING_DELAY := 0.13
const BARK_SHADER := preload("res://scripts/shaders/bark.gdshader")
const STRIP_W := 1.3

var game: GameState
var standing := false
var misses := 0
var streak := 0
var chopped := 0            ## firewood made ever (saved)
var _t := 0.0
var _busy := false
var _log: Node3D
var _axe_pivot: Node3D
var _gauge: Node3D
var _marker: MeshInstance3D
var _tag: Label3D
var _wobble := 0.0


class Spot extends Interactable:
	var block: ChoppingBlock

	func get_prompt(g: GameState) -> String:
		return block.prompt(g)

	func interact(g: GameState) -> void:
		block.use(g)


# ---------------------------------------------------------------- pure rules (tested)

## Triangle wave 0..1..0 (the marker's place on the strip).
static func marker_at(t: float, speed: float) -> float:
	var p := fposmod(t * speed, 2.0)
	return p if p <= 1.0 else 2.0 - p


static func speed_for(streak_n: int) -> float:
	return minf(0.9 + 0.2 * streak_n, 1.9)


## "clean", "glancing" or "miss" for a marker position (0.5 is the grain).
static func grade(m: float) -> String:
	var d := absf(m - 0.5)
	if d <= CLEAN_HALF:
		return "clean"
	if d <= GLANCE_HALF:
		return "glancing"
	return "miss"


static func firewood_for(g: String, streak_before: int) -> int:
	match g:
		"clean": return 5 if streak_before >= 2 else 4
		"glancing": return 2
	return 0


static func streak_after(g: String, streak_before: int) -> int:
	return streak_before + 1 if g == "clean" else 0


static func in_yard(x: float, z: float) -> bool:
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 2.2


# ---------------------------------------------------------------- behaviour

func prompt(g: GameState) -> String:
	if standing:
		return "[E] SWING when the marker is in the green!  (streak %d)" % streak
	if g.count("wood") > 0:
		return "[E] Stand a log on the Chopping Block (%d wood)" % g.count("wood")
	return "Gran's Chopping Block. Bring Wood (logs from felled trees) to split into Firewood."


func use(g: GameState) -> void:
	if _busy:
		return
	if standing:
		swing()
		return
	if g.count("wood") <= 0:
		g.say("No logs to split. Fell a tree first.")
		return
	g.remove_item("wood", 1)
	stand_log()


func stand_log() -> void:
	standing = true
	misses = 0
	_t = 0.0
	if is_inside_tree():
		Sfx.play_on(self, "clack", 0.8)
		FX.burst(self, to_global(Vector3(0, 0.7, 0)), Color(0.7, 0.5, 0.3), 6, 0.06, 1.4, 0.5, "box", 80.0)
	_refresh()


## Swing now at the marker's current place. Returns the grade (applied after the axe lands).
func swing() -> String:
	if not standing or _busy:
		return ""
	var gr := grade(marker_at(_t, speed_for(streak)))
	_busy = true
	if _axe_pivot != null and is_inside_tree():
		_axe_pivot.visible = true
		_axe_pivot.rotation.z = -1.5
		var tw := create_tween()
		tw.tween_property(_axe_pivot, "rotation:z", 0.25, SWING_DELAY).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): _land(gr))
	else:
		_land(gr)
	return gr


func _land(gr: String) -> void:
	_busy = false
	if _axe_pivot != null:
		_axe_pivot.visible = false
	var n := firewood_for(gr, streak)
	streak = streak_after(gr, streak)
	if n > 0:
		standing = false
		chopped += n
		_spawn_firewood(n, gr == "clean")
		if game != null:
			game.say(("CLEAN SPLIT! +%d Firewood%s" % [n, "  (streak %d)" % streak if streak >= 2 else ""]) if gr == "clean" else "Ragged split. +%d Firewood. Aim for the middle." % n)
	else:
		misses += 1
		_wobble = 1.0
		if is_inside_tree():
			Sfx.play_on(self, "thud", 1.3)
			FX.burst(self, to_global(Vector3(0, 0.9, 0)), Color(0.85, 0.7, 0.45), 8, 0.05, 2.0, 0.5, "box", 100.0)
		if misses >= MAX_MISSES:
			standing = false
			_spawn_log_back()
			if game != null:
				game.say("The log hops off the block. Try a fresh one.")
		elif game != null:
			game.say("THUNK. The axe is stuck in the knot! (%d/%d)" % [misses, MAX_MISSES])
	_refresh()


func _spawn_firewood(n: int, clean: bool) -> void:
	if not is_inside_tree():
		return
	var host := get_parent()
	var base := to_global(Vector3(0, 0.95, 0))
	Sfx.play_on(self, "chop", 0.85 if clean else 1.1)
	Sfx.play_on(self, "crack", 0.8 if clean else 1.2)
	if clean:
		Sfx.play_on(self, "chime", 1.4)
	FX.burst(host, base + Vector3(0, 0.3, 0), Art.WOOD.lightened(0.4), 16 if clean else 8, 0.05, 3.2, -9.0, "box", 120.0)
	FX.hit_stop(get_tree(), 0.7 if clean else 0.35)
	if game != null:
		game.shake.emit(0.35 if clean else 0.2)
	# The log really does come apart: two halves cleave along the grain and topple off the block.
	var right := global_transform.basis.x.normalized()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var half := SplitHalf.new()
		half.game = game
		half.variant = i + chopped
		@warning_ignore("integer_division")
		half.count = (n + 1 - i) / 2
		host.add_child(half)
		# Each half's bark faces outward and its split face looks back at the other one.
		half.global_transform = Transform3D(global_transform.basis * Basis(Vector3.UP, side * PI * 0.5), base + right * side * 0.02)
		half.linear_velocity = right * side * (2.3 if clean else 1.5) + Vector3(0, 2.2 if clean else 1.5, 0)
		half.angular_velocity = global_transform.basis.z.normalized() * -side * (6.0 if clean else 3.5)


func _spawn_log_back() -> void:
	if not is_inside_tree():
		return
	var w := WoodLog.new()
	w.item_id = "wood"
	w.game = game
	get_parent().add_child(w)
	w.global_position = to_global(Vector3(0, 1.0, 0))
	w.pop(Vector3(0, 0, 1.5).rotated(Vector3.UP, rotation.y))


func _refresh() -> void:
	if _log == null:
		return
	_log.visible = standing
	_gauge.visible = standing
	_tag.text = "CHOPPING BLOCK\n%s" % ("streak %d  |  %d firewood split" % [streak, chopped] if chopped > 0 or standing else "(bring logs)")


func _process(delta: float) -> void:
	if _log == null:
		return
	if standing:
		_t += delta
		var m := marker_at(_t, speed_for(streak))
		_marker.position.x = (m - 0.5) * STRIP_W
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var to := cam.global_position - _gauge.global_position
			_gauge.rotation.y = atan2(to.x, to.z) - rotation.y
		_marker.scale = Vector3.ONE * (1.0 + (0.35 if grade(m) == "clean" else 0.0))
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta * 3.0)
	_log.rotation.z = sin(_wobble * 22.0) * 0.12 * _wobble


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"chopped": chopped, "streak": streak}


func from_dict(d: Dictionary) -> void:
	chopped = maxi(0, int(d.get("chopped", 0)))
	streak = clampi(int(d.get("streak", 0)), 0, 99)
	_refresh()


func _ready() -> void:
	name = "ChoppingBlock"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	rotation.y = 0.5
	_build()
	var s := Spot.new()
	s.block = self
	s.interact_radius = 1.9
	s.position = Vector3(0, 0, 0)
	add_child(s)
	_refresh()


# ---------------------------------------------------------------- model

func _bark_mat(c: Color, surface: int, seed_value: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BARK_SHADER
	m.set_shader_parameter("bark_color", c)
	m.set_shader_parameter("surface", surface)
	m.set_shader_parameter("seed", seed_value)
	return m


func _build() -> void:
	var bark := Color(0.45, 0.29, 0.18)
	# Stump: a fat barrel of bark with a ringed, axe-scarred top.
	var stump := Art.cylinder(0.52, 0.6, 0.62, bark, 12)
	stump.position.y = 0.31
	stump.material_override = _bark_mat(bark, 0, 7.0)
	add_child(stump)
	var top := Art.cylinder(0.52, 0.52, 0.02, bark, 12)
	top.position.y = 0.63
	top.material_override = _bark_mat(bark, 1, 8.0)
	add_child(top)
	for k in 3:
		var root := Art.box(Vector3(0.5, 0.14, 0.16), bark.darkened(0.1))
		root.position = Vector3(cos(k * 2.1) * 0.58, 0.07, sin(k * 2.1) * 0.58)
		root.rotation.y = -k * 2.1
		add_child(root)
	# Gran's old axe stuck in the side, and a scatter of chips.
	var handle := Art.box(Vector3(0.7, 0.07, 0.07), Art.WOOD.lightened(0.1))
	handle.position = Vector3(0.62, 0.5, 0.0)
	handle.rotation.z = 0.6
	add_child(handle)
	var head := Art.box(Vector3(0.06, 0.2, 0.26), Color(0.62, 0.64, 0.7))
	head.position = Vector3(0.46, 0.4, 0.0)
	head.rotation.z = 0.6
	add_child(head)
	for k in 6:
		var chip := Art.box(Vector3(0.14, 0.03, 0.06), Art.WOOD.lightened(0.35))
		chip.position = Vector3(cos(k * 1.1) * (0.9 + 0.05 * (k % 3)), 0.02, sin(k * 1.1) * (0.9 + 0.05 * (k % 2)))
		chip.rotation.y = k * 0.9
		add_child(chip)
	# The log standing on end (hidden until you set one up).
	_log = Node3D.new()
	_log.position = Vector3(0, 0.64, 0)
	add_child(_log)
	var lg := Art.cylinder(0.2, 0.22, 0.6, bark, 10)
	lg.position.y = 0.3
	lg.material_override = _bark_mat(bark, 0, 3.0)
	_log.add_child(lg)
	var lcap := Art.cylinder(0.2, 0.2, 0.02, bark, 10)
	lcap.position.y = 0.6
	lcap.material_override = SplitWood.mat(0, 0.0, 1)
	_log.add_child(lcap)
	# Swing axe (shown for the swing only).
	_axe_pivot = Node3D.new()
	_axe_pivot.position = Vector3(0.9, 1.5, 0)
	_axe_pivot.visible = false
	add_child(_axe_pivot)
	var sh := Art.box(Vector3(0.08, 1.1, 0.08), Art.WOOD)
	sh.position = Vector3(-0.0, -0.55, 0)
	_axe_pivot.add_child(sh)
	var ah := Art.box(Vector3(0.07, 0.26, 0.34), Color(0.7, 0.72, 0.78))
	ah.position = Vector3(0.0, -1.05, 0.0)
	_axe_pivot.add_child(ah)
	# Timing strip: dark bar, yellow glance zone, green clean zone, sliding marker.
	_gauge = Node3D.new()
	_gauge.position = Vector3(0, 1.75, 0)
	add_child(_gauge)
	_gauge.add_child(Art.box(Vector3(STRIP_W + 0.1, 0.16, 0.02), Color(0.1, 0.08, 0.06)))
	var yz := Art.box(Vector3(GLANCE_HALF * 2.0 * STRIP_W, 0.12, 0.025), Color(0.95, 0.78, 0.2))
	yz.position.z = 0.012
	_gauge.add_child(yz)
	var gz := Art.box(Vector3(CLEAN_HALF * 2.0 * STRIP_W, 0.12, 0.03), Color(0.3, 0.9, 0.4))
	gz.position.z = 0.02
	_gauge.add_child(gz)
	_marker = Art.box(Vector3(0.05, 0.26, 0.04), Color(1, 1, 1))
	_marker.position.z = 0.04
	_gauge.add_child(_marker)
	_tag = Art.label("CHOPPING BLOCK", 36, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 2.4, 0)
	add_child(_tag)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 0.62
	cs.shape = cyl
	body.add_child(cs)
	body.position = Vector3(0, 0.31, 0)
	add_child(body)
