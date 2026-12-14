class_name WoodpileSpot
extends Interactable
## Gran's Woodpile (build piece, after Valheim's wood stacks): [E] stacks your Firewood under a
## little lean-to, one billet hopping on after another. A night in the stack seasons it: the ends
## turn tan and crack, and [E] takes it out as Seasoned Firewood (burns longer and hotter).
## Barge into it at a sprint (or with the goat or car) and the top logs come clattering off.
## Contents live in the saved build entry: entry["g"] green billets, entry["s"] seasoned.

const CAP := 24
const TAKE := 8
const ROWS := [6, 5, 5, 4, 4]      ## billets per layer, bottom up (sums to CAP)
const SPILL := 6
const BUMP_SPEED := 6.0            ## walking is 3-4, sprinting about 8
const BUMP_REACH := 0.55
const SPILL_COOLDOWN := 2.0

var entry := {}
var game: GameState                  ## set on use; falls back to the autoload
var green := 0
var seasoned := 0
var _billets: Array[MeshInstance3D] = []
var _tag: Label3D
var _cool := 0.0
var _last := {}                    ## body id -> last position, for barge speed
var _wob := 0.0
var _stack: Node3D


# ---------------------------------------------------------------- pure rules (tested)

static func room_for(g: int, s: int) -> int:
	return maxi(0, CAP - g - s)


## One night: everything green seasons. Returns [green, seasoned].
static func season(g: int, s: int) -> Array:
	return [0, g + s]


## Where billet `i` sits (local to the pile): layers of a tidy, slightly staggered stack.
static func slot(i: int) -> Vector3:
	var left := clampi(i, 0, CAP - 1)
	var row := 0
	while left >= ROWS[row]:
		left -= ROWS[row]
		row += 1
	var n: int = ROWS[row]
	return Vector3((left - (n - 1) * 0.5) * 0.255, 0.12 + row * 0.17, 0.0)


## How many billets a barge knocks off (never more than are there).
static func spill_count(total: int, speed: float) -> int:
	if speed < BUMP_SPEED or total <= 0:
		return 0
	return mini(total, SPILL)


# ---------------------------------------------------------------- behaviour

func total() -> int:
	return green + seasoned


func set_contents(g: int, s: int) -> void:
	green = clampi(g, 0, CAP)
	seasoned = clampi(s, 0, CAP - green)
	if not entry.is_empty():
		entry["g"] = green
		entry["s"] = seasoned
	_show()


func get_prompt(game: GameState) -> String:
	if seasoned > 0:
		return "[E] Take %d Seasoned Firewood (%d/%d stacked)" % [mini(TAKE, seasoned), total(), CAP]
	if game.count("firewood") > 0 and room_for(green, seasoned) > 0:
		return "[E] Stack Firewood on the pile (%d/%d)" % [total(), CAP]
	if green > 0:
		return "[E] Take back %d green Firewood (it seasons overnight)" % mini(TAKE, green)
	return "Gran's Woodpile (empty). Split logs at the Chopping Block and stack the Firewood here."


func interact(g_state: GameState) -> void:
	game = g_state
	if seasoned > 0:
		var n := mini(TAKE, seasoned)
		set_contents(green, seasoned - n)
		_eject("dry_firewood", n)
		game.say("Bone dry. Hear that clink? %d Seasoned Firewood." % n)
		return
	var put := mini(game.count("firewood"), room_for(green, seasoned))
	if put > 0:
		game.remove_item("firewood", put)
		var from := total()
		set_contents(green + put, seasoned)
		_hop_on(from, put)
		game.say("You stack %d Firewood. Gran would have them facing the same way. It'll be seasoned by morning." % put)
		return
	if green > 0:
		var n := mini(TAKE, green)
		set_contents(green - n, seasoned)
		_eject("firewood", n)
		return
	game.say("Nothing to stack. Split some logs at Gran's Chopping Block first.")


## The new billets drop onto the stack one by one, each with its own clack.
func _hop_on(from: int, n: int) -> void:
	if not is_inside_tree():
		return
	for k in n:
		var i := from + k
		if i >= _billets.size():
			break
		var b := _billets[i]
		var to := slot(i)
		b.visible = false
		var tw := b.create_tween()
		tw.tween_interval(k * 0.07)
		tw.tween_callback(func():
			b.visible = true
			b.position = to + Vector3(0, 0.55, 0.25)
			Sfx.play_on(self, "clack", 0.75 + 0.03 * (i % 9)))
		tw.tween_property(b, "position", to, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "position", to + Vector3(0, 0.05, 0), 0.05)
		tw.tween_property(b, "position", to, 0.06)


## Billets leave as physical pick-ups, out of the front of the stack.
func _eject(id: String, n: int, away: Vector3 = Vector3.ZERO) -> void:
	if not is_inside_tree():
		return
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	var front := global_transform.basis.z.normalized()
	var dir := away if away.length() > 0.1 else front
	for i in n:
		var w := WoodLog.new()
		w.item_id = id
		w.game = _game()
		host.add_child(w)
		w.global_position = to_global(Vector3(randf_range(-0.6, 0.6), 0.45 + 0.07 * i, 0.0)) + dir * 0.65
		w.pop(dir * 2.0)
	Sfx.play_on(self, "clack", 0.9)


func _game() -> GameState:
	if game != null:
		return game
	return get_node_or_null("/root/Game") as GameState


## Something barged into the pile at `speed`, travelling `dir`: the top logs come off.
func barge(speed: float, dir: Vector3) -> int:
	if _cool > 0.0:
		return 0
	var n := spill_count(total(), speed)
	if n <= 0:
		return 0
	_cool = SPILL_COOLDOWN
	_wob = 1.0
	var s := mini(n, seasoned)    # the dry ones went on first, but it all avalanches together
	var g := n - s
	set_contents(green - g, seasoned - s)
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	if g > 0:
		_eject("firewood", g, flat)
	if s > 0:
		_eject("dry_firewood", s, flat)
	if is_inside_tree():
		Sfx.play_on(self, "crunch", 1.4)
		FX.burst(self, global_position + Vector3(0, 0.8, 0), Color(0.8, 0.65, 0.42), 14, 0.05, 2.6, -8.0, "box", 140.0)
		var gm := _game()
		if gm != null:
			gm.shake.emit(0.3)
			gm.say("CLATTER. Your lovely woodpile.")
	return n


func on_new_day(_g: GameState) -> void:
	var r := season(green, seasoned)
	set_contents(int(r[0]), int(r[1]))


func _physics_process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if _wob > 0.0:
		_wob = maxf(0.0, _wob - delta * 2.0)
		_stack.rotation.z = sin(_wob * 26.0) * 0.05 * _wob
	if delta <= 0.0:
		return
	var pl := get_tree().get_first_node_in_group("player")
	var bodies: Array = []
	if pl != null:
		var v: Variant = pl.get("vehicle")
		bodies.append(v if v is Node3D else pl)
	for b in bodies:
		var body := b as Node3D
		var id := body.get_instance_id()
		var here := body.global_position
		var was: Vector3 = _last.get(id, here)
		_last[id] = here
		var vel := (here - was) / delta
		vel.y = 0.0
		if vel.length() < BUMP_SPEED or vel.length() > 60.0:      # >60: it teleported
			continue
		var l := to_local(here)
		var reach := BUMP_REACH + (0.9 if body != pl else 0.0)
		if absf(l.x) < 0.8 + reach and absf(l.z) < 0.3 + reach and absf(l.y) < 1.6:
			barge(vel.length(), vel)


func _ready() -> void:
	add_to_group("woodpile")
	add_to_group("daily")
	interact_radius = 1.7
	_build()
	_show()


func _show() -> void:
	if _billets.is_empty():
		return
	for i in _billets.size():
		var b := _billets[i]
		b.visible = i < total()
		# Seasoned billets went on first (bottom of the stack).
		var dry := 1.0 if i < seasoned else 0.0
		for s in 3:
			b.set_surface_override_material(s, SplitWood.mat(s, dry, i % 3))
	_tag.visible = total() > 0
	_tag.text = "%d seasoned" % seasoned if green == 0 else ("%d green" % green if seasoned == 0 else "%d seasoned, %d green" % [seasoned, green])


func _build() -> void:
	var dark := Color(0.42, 0.29, 0.17)
	for sx in [-1.0, 1.0]:
		var rail := Art.box(Vector3(0.09, 0.07, 0.62), dark)
		rail.position = Vector3(sx * 0.55, 0.035, 0.0)
		add_child(rail)
		var post := Art.box(Vector3(0.09, 1.16, 0.09), dark)
		post.position = Vector3(sx * 0.82, 0.58, -0.22)
		add_child(post)
		var stay := Art.box(Vector3(0.09, 0.95, 0.09), dark)
		stay.position = Vector3(sx * 0.82, 0.475, 0.22)
		add_child(stay)
	# Plank lean-to, pitched to shed the rain.
	for k in 4:
		var board := Art.box(Vector3(1.9, 0.045, 0.17), Art.WOOD.darkened(0.12 + 0.08 * (k % 2)))
		board.position = Vector3(0, 1.2 - k * 0.062, -0.27 + k * 0.165)
		board.rotation.x = 0.36
		add_child(board)
	_stack = Node3D.new()
	add_child(_stack)
	for i in CAP:
		# Half rounds lying fore-and-aft so their ringed ends face you, each rolled a bit differently.
		var b := SplitWood.piece(0.5 + 0.04 * ((i * 7) % 3), PI if i % 3 != 2 else PI * 0.75, 0.0, i)
		b.scale = Vector3.ONE * 0.62
		b.position = slot(i)
		b.rotation_order = EULER_ORDER_ZXY
		b.rotation = Vector3(PI * 0.5, 0.0, PI + sin(i * 4.3) * 0.9)
		_stack.add_child(b)
		_billets.append(b)
	_tag = Art.label("", 30, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 1.55, 0)
	add_child(_tag)
