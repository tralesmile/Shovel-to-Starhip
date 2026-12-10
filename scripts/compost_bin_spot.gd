class_name CompostBinSpot
extends Interactable
## Gran's slatted Compost Bin (build piece). Fork a leaf pile in (or tip in loose Compost)
## and you can watch the heap rise through the gaps between the slats, layer by layer
## (Minecraft's composter fills in visible steps; Stardew turns waste into fertiliser).
## Overnight every two loads rot down into one Leaf Mould, and on the morning it's ready the
## bin steams. [E] shovels the Leaf Mould out as pick-ups; fed to a crop it counts as compost
## AND pushes the crop a night ahead. Contents live in the saved build entry
## (entry["c"] raw loads, entry["m"] Leaf Mould ready).

const CAP := 8

var entry := {}
var raw := 0
var mould := 0
var _fill: MeshInstance3D
var _fill_mat: StandardMaterial3D
var _top: MeshInstance3D
var _steam: CPUParticles3D
var _bump := 0.0


## Pure (tested): free space for more loads (ready Leaf Mould takes a slot each).
static func room_for(raw_loads: int, mould_ready: int) -> int:
	return maxi(0, CAP - raw_loads - mould_ready)


## Pure (tested): one night of rotting. Two raw loads become one Leaf Mould; an odd one waits.
## Returns [raw_left, mould_ready].
static func rot(raw_loads: int, mould_ready: int) -> Array:
	return [raw_loads % 2, mould_ready + raw_loads / 2]


## Pure (tested): how full it looks, 0..1 (Leaf Mould sits lower: it has rotted down).
static func fill_level(raw_loads: int, mould_ready: int) -> float:
	return clampf((float(raw_loads) + float(mould_ready) * 0.7) / float(CAP), 0.0, 1.0)


func _ready() -> void:
	add_to_group("compost_bin")
	add_to_group("daily")
	interact_radius = 1.6
	_build()
	_show()


func room() -> int:
	return room_for(raw, mould)


func set_contents(r: int, m: int) -> void:
	raw = clampi(r, 0, CAP)
	mould = clampi(m, 0, CAP)
	if not entry.is_empty():
		entry["c"] = raw
		entry["m"] = mould
	_show()


## A leaf pile forked in. Returns how many loads fit.
func add_leaves(n: int) -> int:
	var took := mini(n, room())
	if took > 0:
		set_contents(raw + took, mould)
		_bump = 1.0
		Sfx.play_on(self, "rustle", 0.9)
	return took


func get_prompt(game: GameState) -> String:
	if mould > 0:
		return "[E] Shovel out %d Leaf Mould" % mould
	if room() > 0 and game.count("compost") > 0:
		return "[E] Tip Compost into the bin (%d/%d full)" % [raw + mould, CAP]
	if raw > 0:
		return "Compost Bin: %d load(s) rotting. Leaf Mould by morning." % raw
	return "Compost Bin (empty). Fork a leaf pile in, or tip in Compost."


func interact(game: GameState) -> void:
	if mould > 0:
		var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
		for i in mould:
			var a := TAU * float(i) / float(mould) + randf() * 0.4
			Boulder.spawn_ore(host, game, "leaf_mould", global_position + Vector3(0, 1.1, 0), Vector3(cos(a) * 1.5, 3.4, sin(a) * 1.5), 0.35)
		FX.float_text(host, global_position + Vector3(0, 1.6, 0), "+%d Leaf Mould" % mould, Color(0.5, 0.36, 0.2))
		FX.burst(self, global_position + Vector3(0, 0.9, 0), Color(0.3, 0.22, 0.12), 14, 0.08, 2.6, -6.0, "box", 60.0)
		Sfx.play_on(self, "thud", 1.2)
		game.say("Dark, crumbly, smells like a forest floor. The crops will go wild for it.")
		set_contents(raw, 0)
		_bump = 0.7
		return
	var n := mini(room(), game.count("compost"))
	if n <= 0:
		game.say("Nothing to tip in. Rake up a leaf pile (fell a tree, [E] in its leaves) and fork it in.")
		return
	game.remove_item("compost", n)
	set_contents(raw + n, mould)
	_bump = 1.0
	FX.burst(self, global_position + Vector3(0, 1.0, 0), Color(0.38, 0.28, 0.14), 10, 0.07, 1.5, -6.0, "box", 50.0)
	Sfx.play_on(self, "rustle", 1.0)
	game.say("You tip in %d Compost. The bin sighs contentedly." % n)


func on_new_day(_game: GameState) -> void:
	if raw < 2:
		return
	var r := rot(raw, mould)
	set_contents(int(r[0]), int(r[1]))


func _build() -> void:
	var wood := Color(0.55, 0.38, 0.22)
	var dark := Color(0.42, 0.29, 0.17)
	var w := 0.9
	var h := 0.95
	for cx in [-1, 1]:
		for cz in [-1, 1]:
			var post := Art.box(Vector3(0.09, h + 0.08, 0.09), dark)
			post.position = Vector3(cx * w * 0.5, (h + 0.08) * 0.5, cz * w * 0.5)
			add_child(post)
	# Four slats per side with gaps you can see the heap through.
	for row in 4:
		var y := 0.14 + row * 0.24
		for side in 4:
			var slat := Art.box(Vector3(w, 0.13, 0.035), wood.darkened(0.05 * ((row + side) % 2)))
			var ang := side * PI * 0.5
			slat.rotation.y = ang
			slat.position = Vector3(sin(ang), 0, cos(ang)) * (w * 0.5) + Vector3(0, y, 0)
			add_child(slat)
	_fill_mat = StandardMaterial3D.new()
	_fill_mat.albedo_color = Color(0.62, 0.45, 0.2)
	_fill_mat.roughness = 1.0
	var fb := BoxMesh.new()
	fb.size = Vector3(w - 0.08, 1.0, w - 0.08)
	_fill = MeshInstance3D.new()
	_fill.mesh = fb
	_fill.material_override = _fill_mat
	add_child(_fill)
	# A lumpy, leafy top so it is not a flat brown slab.
	_top = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.3
	sm.radial_segments = 10
	sm.rings = 4
	_top.mesh = sm
	_top.material_override = _fill_mat
	_top.scale = Vector3((w - 0.1), 1.0, (w - 0.1))
	add_child(_top)
	# Morning steam off ready mould: soft, see-through wisps that rise, swell and fade.
	_steam = FX.emitter(self, Color(1, 1, 1, 1), 8, 2.8, 0.16, Vector3(0.28, 0.02, 0.28), Vector3(0, 0.25, 0), false, "sphere")
	_steam.spread = 18.0
	_steam.initial_velocity_min = 0.15
	_steam.initial_velocity_max = 0.3
	var sm2 := StandardMaterial3D.new()
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm2.vertex_color_use_as_albedo = true
	sm2.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var qm := QuadMesh.new()
	qm.size = Vector2(0.3, 0.3)
	qm.material = sm2
	_steam.mesh = qm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.95, 0.95, 0.92, 0.0))
	ramp.set_color(1, Color(0.95, 0.95, 0.92, 0.0))
	ramp.add_point(0.25, Color(0.95, 0.95, 0.92, 0.28))
	_steam.color_ramp = ramp
	sm2.albedo_texture = _puff_tex()
	_steam.scale_amount_min = 0.8
	_steam.scale_amount_max = 1.6
	_steam.emitting = false


## A soft round puff (radial alpha), built once and shared.
static var _puff: Texture2D
static func _puff_tex() -> Texture2D:
	if _puff != null:
		return _puff
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	_puff = ImageTexture.create_from_image(img)
	return _puff


func _show() -> void:
	if _fill == null:
		return
	var lvl := fill_level(raw, mould)
	var hgt := maxf(0.02, lvl * 0.85)
	_fill.scale = Vector3(1, hgt, 1)
	_fill.position.y = 0.05 + hgt * 0.5
	_fill.visible = lvl > 0.0
	_top.visible = lvl > 0.0
	_top.position.y = 0.05 + hgt
	# Raw leaves are gold-brown; Leaf Mould is near-black forest crumble.
	var mix := float(mould) / float(maxi(1, raw + mould))
	_fill_mat.albedo_color = Color(0.62, 0.45, 0.2).lerp(Color(0.2, 0.14, 0.08), mix)
	if _steam != null:
		_steam.position.y = 0.1 + hgt
		_steam.emitting = mould > 0


func _process(delta: float) -> void:
	if _bump > 0.0:   # the whole bin shuffles when something goes in or out
		_bump = maxf(0.0, _bump - delta * 2.2)
		var s := sin(_bump * 24.0) * 0.06 * _bump
		scale = Vector3(1.0 - s, 1.0 + s, 1.0 - s)
