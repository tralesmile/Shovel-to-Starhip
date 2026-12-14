class_name BreadOven
extends Node3D
## Gran's Bread Oven, a brick dome beside the Pickle Keg. Mend it, slide in dough (2 flour + 1 egg
## each, up to 3 at a time) and keep the fire in the golden band by stoking it with hay (small
## puff) or wood (big, long burn). Too cool and the bread stalls; too hot and it chars. Bake it
## right for a Golden Fire Loaf, mess it up and you get a Charcoal Brick. The fire is a live shader.

const SPOT := Vector3(9.4, 0.0, 5.8)
const SLOTS := 3
const BAKE_SECONDS := 50.0
const BAND_LO := 0.45
const BAND_HI := 0.8
const SCORCH := 0.85
const HEAT_DECAY := 0.014
const STOKE := {"hay": 0.2, "firewood": 0.3, "dry_firewood": 0.45, "wood": 0.4}
const STOKE_GAP := 0.4
const DOUGH := {"flour": 2, "egg": 1}
const REPAIR := {"stone": 6, "plank": 2}
const FIRE_SHADER := preload("res://scripts/shaders/oven_fire.gdshader")
## What the roast tray takes -> what a golden bake makes. A plain bake only warms it (you get it back).
const ROAST := {"raw_pie": "golden_pie", "turnip": "roast_turnip", "carrot": "roast_carrot", "tomato": "roast_tomato", "rabbit_meat": "cooked_meat", "venison": "roast_venison"}
const HAZE_SHADER := preload("res://scripts/shaders/heat_haze.gdshader")
const BRICK := Color(0.68, 0.3, 0.2)

var game: GameState
var repaired := false
var heat := 0.0                ## 0..1 (saved)
var dough := 0                 ## loaves baking (saved)
var progress := 0.0            ## seconds of effective baking (saved)
var sweet := 0.0               ## seconds spent in the golden band (saved)
var burn := 0.0                ## 0..1, char (saved)
var ready_loaves: Array = []   ## finished item ids waiting inside (saved)
var roast_src: Array = []      ## raw ids on the roast tray (saved); empty = bread tray
var made := 0                  ## loaves ever taken out (saved)
var flare := 0.0
var _stoke_cd := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _needle := 0.0
var _flick := 0.0
var _sizzle := 0.0
var _spot: Spot
var _wreck: Node3D
var _working: Node3D
var _dome: Node3D
var _fire: MeshInstance3D
var _fire_mat: ShaderMaterial
var _light: OmniLight3D
var _smoke: CPUParticles3D
var _sparks: CPUParticles3D
var _needle_mesh: MeshInstance3D
var _loaf_meshes: Array = []
var _tag: Label3D
var _haze_mat: ShaderMaterial


class Spot extends Interactable:
	var oven: BreadOven

	func get_prompt(g: GameState) -> String:
		return oven.prompt(g)

	func interact(g: GameState) -> void:
		oven.use(g)


# ---------------------------------------------------------------- pure rules (tested)

static func in_band(h: float) -> bool:
	return h >= BAND_LO and h <= BAND_HI


## Heat after `dt` seconds of burning down on its own.
static func heat_after(h: float, dt: float) -> float:
	return clampf(h - HEAT_DECAY * dt * (0.6 + h), 0.0, 1.0)


static func stoke_amount(id: String) -> float:
	return float(STOKE.get(id, 0.0))


## How fast the bread bakes at this heat (1.0 in the golden band).
static func bake_rate(h: float) -> float:
	if h < 0.12:
		return 0.0
	if h < BAND_LO:
		return lerpf(0.15, 0.85, (h - 0.12) / (BAND_LO - 0.12))
	if h <= BAND_HI:
		return 1.0
	return 1.15


## Char gained per second; zero until the fire is scorching.
static func burn_rate(h: float) -> float:
	if h <= SCORCH:
		return 0.0
	return 0.05 + 0.08 * (h - SCORCH) / (1.0 - SCORCH)


## What comes out: charcoal if it burned, golden if most of the bake sat in the band, else plain.
static func outcome(sweet_s: float, progress_s: float, burn_v: float) -> String:
	if burn_v >= 1.0:
		return "charcoal_loaf"
	if progress_s > 0.0 and sweet_s / progress_s >= 0.6:
		return "golden_loaf"
	return "loaf"


## Pure (tested): what a roast tray yields for one raw item.
static func roast_result(raw: String, outcome_id: String) -> String:
	if outcome_id == "charcoal_loaf":
		return "charcoal_loaf"
	if outcome_id == "golden_loaf":
		return str(ROAST.get(raw, raw))
	if raw == "raw_pie":
		return "veggie_pie"    ## a plain bake still makes a proper pie
	return raw


static func roastable(g: GameState) -> String:
	for id in ROAST:
		if g.count(id) > 0:
			return id
	return ""


static func can_make_dough(g: GameState) -> bool:
	for id in DOUGH:
		if g.count(id) < int(DOUGH[id]):
			return false
	return true


static func fuel_item(g: GameState, h: float) -> String:
	## Wood for a cold fire, hay to trim a warm one; whichever you hold if only one.
	var order := ["wood", "firewood", "hay", "dry_firewood"] if h < BAND_LO else ["hay", "firewood", "wood", "dry_firewood"]
	for id in order:
		if g.count(id) > 0:
			return id
	return ""


static func missing_parts(g: GameState) -> String:
	var miss: PackedStringArray = []
	for id in REPAIR:
		var short := int(REPAIR[id]) - g.count_with_stash(id)
		if short > 0:
			miss.append("%d %s" % [short, GameState.ITEMS[id]["name"]])
	return ", ".join(miss)


static func repair_text() -> String:
	var parts: PackedStringArray = []
	for id in REPAIR:
		parts.append("%d %s" % [REPAIR[id], GameState.ITEMS[id]["name"]])
	return ", ".join(parts)


static func in_yard(x: float, z: float) -> bool:
	return Vector2(x - SPOT.x, z - SPOT.z).length() < 2.4


# ---------------------------------------------------------------- behaviour

func baking() -> bool:
	return dough > 0


func heat_word() -> String:
	if heat < 0.12:
		return "cold"
	if heat < BAND_LO:
		return "too cool"
	if heat <= BAND_HI:
		return "GOLDEN"
	if heat <= SCORCH:
		return "hot"
	return "SCORCHING"


func prompt(g: GameState) -> String:
	if not repaired:
		var miss := missing_parts(g)
		if miss == "":
			return "[E] Mend Gran's Bread Oven (%s)" % repair_text()
		return "Cracked Bread Oven. Needs %s  (still short: %s)" % [repair_text(), miss]
	if not ready_loaves.is_empty():
		return "[E] Slide out the bread! (%d ready)" % ready_loaves.size()
	if dough == 0:
		if can_make_dough(g):
			return "[E] Slide in dough (2 flour + egg)"
		if roastable(g) != "":
			return "[E] Put %s on the roast tray (veg and meat roast golden too)" % GameState.ITEMS[roastable(g)]["name"]
		return "Bread Oven ready. Bring 2 flour + 1 egg per loaf (up to 3), or something to roast."
	var fuel := fuel_item(g, heat)
	if progress < 5.0 and dough < SLOTS and roast_src.is_empty() and can_make_dough(g):
		return "[E] Add more dough (%d/%d)  |  fire: %s" % [dough, SLOTS, heat_word()]
	if progress < 5.0 and dough < SLOTS and not roast_src.is_empty() and roastable(g) != "":
		return "[E] Add %s to the roast tray (%d/%d)" % [GameState.ITEMS[roastable(g)]["name"], dough, SLOTS]
	if fuel != "":
		return "[E] Stoke with %s  |  fire: %s (%d%%), baked %d%%" % [GameState.ITEMS[fuel]["name"], heat_word(), int(heat * 100.0), int(progress / BAKE_SECONDS * 100.0)]
	return "Oven baking: fire %s, %d%% done. Need hay or wood to stoke." % [heat_word(), int(progress / BAKE_SECONDS * 100.0)]


func use(g: GameState) -> void:
	if not repaired:
		repair(g)
		return
	if not ready_loaves.is_empty():
		take_out()
		return
	if dough == 0:
		if can_make_dough(g):
			for id in DOUGH:
				g.remove_item(id, int(DOUGH[id]))
			add_dough()
		elif roastable(g) != "":
			var rid2 := roastable(g)
			g.remove_item(rid2, 1)
			add_roast(rid2)
		else:
			g.say("The oven yawns. It wants 2 flour and an egg, or something to roast.")
			_squash_v += 1.5
		return
	if progress < 5.0 and dough < SLOTS and not roast_src.is_empty() and roastable(g) != "":
		var rid := roastable(g)
		g.remove_item(rid, 1)
		add_roast(rid)
		return
	if progress < 5.0 and dough < SLOTS and roast_src.is_empty() and can_make_dough(g):
		for id in DOUGH:
			g.remove_item(id, int(DOUGH[id]))
		add_dough()
		return
	var fuel := fuel_item(g, heat)
	if fuel == "":
		g.say("The fire needs hay or wood. Cut some grass or chop a log.")
		return
	if stoke(fuel):
		g.remove_item(fuel, 1)


func add_dough() -> bool:
	if not repaired or dough >= SLOTS or progress >= 5.0:
		return false
	dough += 1
	_squash_v += 1.2
	if is_inside_tree():
		Sfx.play_on(self, "thud", 1.5)
		FX.burst(self, to_global(Vector3(0, 0.9, 0.6)), Color(1.0, 0.95, 0.85), 8, 0.07, 1.6, -1.0, "sphere", 60.0)
	_refresh()
	return true


func add_roast(raw: String) -> bool:
	if not ROAST.has(raw) or (dough > 0 and roast_src.size() != dough):
		return false
	if not add_dough():
		return false
	roast_src.append(raw)
	_refresh()
	return true


## Throws fuel on the fire. Returns false while the door is still swinging from the last one.
func stoke(id: String) -> bool:
	if not repaired or _stoke_cd > 0.0:
		return false
	var amount := stoke_amount(id)
	if amount <= 0.0:
		return false
	_stoke_cd = STOKE_GAP
	heat = clampf(heat + amount, 0.0, 1.0)
	flare = 1.0
	_squash_v += 2.0
	if is_inside_tree():
		Sfx.play_on(self, "swish", 0.8 + heat * 0.5)
		Sfx.play_on(self, "crack", 1.2)
		FX.burst(self, to_global(Vector3(0, 0.55, 0.7)), Color(1.0, 0.65, 0.2), 14, 0.05, 3.0, -2.0, "sphere", 70.0)
		if _sparks != null:
			_sparks.restart()
			_sparks.emitting = true
		if heat > SCORCH and game != null:
			game.say("Whoa, that is a LOT of fire. The bread is starting to look nervous.")
	return true


## Advances baking by `dt`. Returns true when the tray finished this step.
func advance(dt: float) -> bool:
	heat = heat_after(heat, dt)
	if dough == 0:
		return false
	var rate := bake_rate(heat)
	progress += dt * rate
	if in_band(heat):
		sweet += dt
	burn = clampf(burn + burn_rate(heat) * dt, 0.0, 1.0)
	if burn >= 1.0 or progress >= BAKE_SECONDS:
		var id := outcome(sweet, progress, burn)
		if roast_src.is_empty():
			for i in dough:
				ready_loaves.append(id)
		else:
			for raw in roast_src:
				ready_loaves.append(roast_result(str(raw), id))
			roast_src = []
		dough = 0
		progress = 0.0
		sweet = 0.0
		burn = 0.0
		_refresh()
		if is_inside_tree():
			Sfx.play_on(self, "chime" if id != "charcoal_loaf" else "squeak", 1.0)
			_squash_v += 2.5
			if game != null:
				match id:
					"golden_loaf": game.say("DING! Golden Fire Loaves. Gran would weep (with pride).")
					"charcoal_loaf": game.say("That is not bread any more. That is a very small, very dark brick.")
					_: game.say("The bread is done. Not perfect, but toasty!")
		return true
	return false


func take_out() -> int:
	if not repaired or ready_loaves.is_empty():
		return 0
	var n := ready_loaves.size()
	var host: Node = get_parent()
	if host != null and game != null and is_inside_tree():
		for id in ready_loaves:
			var vel := global_basis * Vector3(randf_range(-1.4, 1.4), randf_range(2.8, 4.0), randf_range(2.2, 3.4))
			Boulder.spawn_ore(host, game, str(id), to_global(Vector3(randf_range(-0.3, 0.3), 0.7, 0.9)), vel, 0.5)
		Sfx.play_on(self, "boom", 1.9)
		Sfx.play_on(self, "chime", 1.3)
		FX.burst(self, to_global(Vector3(0, 0.8, 0.9)), Color(1.0, 0.92, 0.7), 22, 0.08, 3.2, -2.0, "sphere", 60.0)
		game.shake.emit(0.15)
		game.say("Fresh bread flies out of the oven. %d loaf%s!" % [n, "" if n == 1 else "ves"])
	made += n
	ready_loaves = []
	_squash_v -= 2.0
	_refresh()
	return n


func repair(g: GameState) -> bool:
	if repaired or missing_parts(g) != "":
		if not repaired:
			g.say("Still short: %s." % missing_parts(g))
		return false
	for id in REPAIR:
		var need := int(REPAIR[id])
		var from_pockets := mini(need, g.count(id))
		if from_pockets > 0:
			g.remove_item(id, from_pockets)
		if need > from_pockets:
			g.stash[id] = int(g.stash.get(id, 0)) - (need - from_pockets)
			if int(g.stash[id]) <= 0:
				g.stash.erase(id)
	repaired = true
	g.say("Gran's oven is whole again. Bring flour, an egg and something to burn.")
	if is_inside_tree():
		Sfx.play_on(self, "fanfare", 1.0)
		FX.burst(self, to_global(Vector3(0, 1.0, 0.5)), Color(0.95, 0.8, 0.6), 20, 0.12, 3.0, -1.0, "sphere", 90.0)
	_squash_v += 3.0
	_refresh()
	return true


func _refresh() -> void:
	if _working == null:
		return
	_wreck.visible = not repaired
	_working.visible = repaired
	for i in _loaf_meshes.size():
		var m := _loaf_meshes[i] as MeshInstance3D
		var has := i < dough or i < ready_loaves.size()
		m.visible = has
		if not has:
			continue
		var col := Color(0.93, 0.85, 0.65)
		if i < ready_loaves.size():
			col = WoodLog.drop_color(str(ready_loaves[i]))
		else:
			var p := progress / BAKE_SECONDS
			var raw_col := Color(0.93, 0.85, 0.65)
			if i < roast_src.size():
				raw_col = WoodLog.drop_color(str(roast_src[i]))
			col = raw_col.lerp(raw_col.darkened(0.35).lerp(Color(0.78, 0.5, 0.22), 0.4), clampf(p * 1.4, 0.0, 1.0)).lerp(Color(0.1, 0.08, 0.08), burn)
		(m.material_override as StandardMaterial3D).albedo_color = col
	_tag.text = "GRAN'S OVEN\n%s" % ("%d loaves baked" % made if repaired else "(cracked: %s)" % repair_text())


func _physics_process(delta: float) -> void:
	_stoke_cd = maxf(0.0, _stoke_cd - delta)
	if not repaired:
		return
	advance(delta)


func _process(delta: float) -> void:
	if _dome == null:
		return
	flare = maxf(0.0, flare - delta * 1.8)
	_flick += delta
	var s := PickleKeg.slosh_step(_squash, _squash_v, 0.0, delta)
	_squash = s[0]
	_squash_v = s[1]
	_dome.scale = Vector3(1.0 - _squash * 0.04, 1.0 + _squash * 0.06, 1.0 - _squash * 0.04)
	_needle = lerpf(_needle, heat, minf(1.0, delta * 5.0))
	_needle_mesh.position.y = 0.1 + 0.9 * _needle
	var fuelish := clampf(heat * 3.0, 0.0, 1.0)
	if _fire_mat != null:
		_fire_mat.set_shader_parameter("heat", heat)
		_fire_mat.set_shader_parameter("flare", flare)
		_fire_mat.set_shader_parameter("fuel", fuelish)
	if _haze_mat != null:
		_haze_mat.set_shader_parameter("strength", clampf((heat - 0.1) * 1.3 + flare * 0.4, 0.0, 1.0) * 0.022)
	var wob := 0.85 + 0.15 * sin(_flick * 23.0) * sin(_flick * 7.3)
	_light.light_energy = (0.15 + 3.2 * heat + 2.0 * flare) * wob if repaired else 0.0
	_light.light_color = Color(1.0, 0.45, 0.15).lerp(Color(1.0, 0.8, 0.45), heat)
	# Sizzle: roasting food in the golden band spits little steam puffs and pops.
	if repaired and not roast_src.is_empty() and in_band(heat) and is_inside_tree():
		_sizzle -= delta
		if _sizzle <= 0.0:
			_sizzle = randf_range(0.18, 0.45)
			FX.burst(self, to_global(Vector3(randf_range(-0.3, 0.3), 0.55, 1.0)), Color(1.0, 0.95, 0.85, 0.8), 3, 0.05, 0.9, 0.4, "sphere", 30.0)
			if randf() < 0.35:
				Sfx.play_on(self, "crack", randf_range(1.6, 2.2))
	_smoke.emitting = repaired and heat > 0.08
	_smoke.speed_scale = 0.7 + heat
	_smoke.color = Color(0.7, 0.7, 0.72, 0.5).lerp(Color(0.1, 0.1, 0.1, 0.7), burn)


# ---------------------------------------------------------------- state

func to_dict() -> Dictionary:
	return {"repaired": repaired, "heat": heat, "dough": dough, "progress": progress, "sweet": sweet,
		"burn": burn, "ready": ready_loaves.duplicate(), "made": made, "roast": roast_src.duplicate()}


func from_dict(d: Dictionary) -> void:
	repaired = bool(d.get("repaired", false))
	heat = clampf(float(d.get("heat", 0.0)), 0.0, 1.0)
	dough = clampi(int(d.get("dough", 0)), 0, SLOTS)
	progress = clampf(float(d.get("progress", 0.0)), 0.0, BAKE_SECONDS)
	sweet = clampf(float(d.get("sweet", 0.0)), 0.0, progress)
	burn = clampf(float(d.get("burn", 0.0)), 0.0, 0.99)
	made = maxi(0, int(d.get("made", 0)))
	roast_src = []
	for rid in d.get("roast", []):
		if ROAST.has(str(rid)) and roast_src.size() < dough:
			roast_src.append(str(rid))
	if roast_src.size() != dough and not roast_src.is_empty():
		roast_src = []
	ready_loaves = []
	for id in d.get("ready", []):
		if (str(id) in ["loaf", "golden_loaf", "charcoal_loaf", "roast_turnip", "roast_carrot", "roast_tomato", "veggie_pie", "golden_pie"] or ROAST.has(str(id)) or str(id) in ROAST.values()) and ready_loaves.size() + dough <= SLOTS:
			ready_loaves.append(str(id))
	_refresh()


func _ready() -> void:
	name = "BreadOven"
	add_to_group("saveable")
	position = Vector3(SPOT.x, Terrain.height_at(SPOT.x, SPOT.z), SPOT.z)
	_build()
	_spot = Spot.new()
	_spot.oven = self
	_spot.interact_radius = 2.0
	_spot.position = Vector3(0.0, 0, 1.6)
	add_child(_spot)
	if game != null:
		game.inventory_changed.connect(_refresh)
	_refresh()


# ---------------------------------------------------------------- model

func _put(parent: Node3D, mi: MeshInstance3D, at: Vector3) -> MeshInstance3D:
	mi.position = at
	parent.add_child(mi)
	return mi


func _build() -> void:
	_wreck = Node3D.new()
	_working = Node3D.new()
	add_child(_wreck)
	add_child(_working)
	# Stone plinth (always there).
	_put(self, Art.box(Vector3(1.9, 0.3, 1.8), Color(0.55, 0.55, 0.58)), Vector3(0, 0.15, 0))
	# Working oven: brick dome with an arched mouth facing +z.
	_dome = Node3D.new()
	_dome.position = Vector3(0, 0.3, 0)
	_working.add_child(_dome)
	var body := Art.sphere(0.95, BRICK, 8, 12)
	body.scale = Vector3(1.0, 0.85, 1.0)
	body.position.y = 0.2
	_dome.add_child(body)
	# Mouth: dark recess plus arch frame.
	_put(_dome, Art.box(Vector3(0.9, 0.62, 0.1), Color(0.08, 0.05, 0.05)), Vector3(0, 0.35, 0.8))
	_put(_dome, Art.box(Vector3(0.12, 0.75, 0.22), Color(0.45, 0.42, 0.42)), Vector3(-0.51, 0.38, 0.86))
	_put(_dome, Art.box(Vector3(0.12, 0.75, 0.22), Color(0.45, 0.42, 0.42)), Vector3(0.51, 0.38, 0.86))
	_put(_dome, Art.box(Vector3(1.14, 0.14, 0.22), Color(0.45, 0.42, 0.42)), Vector3(0, 0.76, 0.86))
	# Chimney.
	_put(_dome, Art.cylinder(0.2, 0.26, 0.9, BRICK.darkened(0.2), 8), Vector3(-0.3, 1.25, -0.2))
	# Fire quad inside the mouth.
	_fire = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.84, 0.6)
	_fire.mesh = q
	_fire_mat = ShaderMaterial.new()
	_fire_mat.shader = FIRE_SHADER
	_fire.material_override = _fire_mat
	_fire.position = Vector3(0, 0.38, 0.9)
	_dome.add_child(_fire)
	# Loaves on the tray in front of the fire.
	for i in SLOTS:
		var l := Art.sphere(0.17, Color.WHITE, 6, 8)
		l.scale = Vector3(1.2, 0.6, 0.75)
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.93, 0.85, 0.65)
		l.material_override = lm
		l.position = Vector3(-0.28 + 0.28 * i, 0.12, 0.98)
		_dome.add_child(l)
		_loaf_meshes.append(l)
	_put(_dome, Art.box(Vector3(0.9, 0.04, 0.3), Color(0.4, 0.3, 0.2)), Vector3(0, 0.02, 0.98))
	# Heat gauge beside the mouth: strip with the golden band marked and a moving needle.
	var gauge := Node3D.new()
	gauge.position = Vector3(1.15, 0.3, 0.55)
	_working.add_child(gauge)
	_put(gauge, Art.box(Vector3(0.12, 1.1, 0.06), Color(0.2, 0.2, 0.24)), Vector3(0, 0.55, 0))
	_put(gauge, Art.box(Vector3(0.14, 0.9 * (BAND_HI - BAND_LO), 0.07), Color(1.0, 0.82, 0.2)), Vector3(0, 0.1 + 0.9 * (BAND_LO + BAND_HI) * 0.5, 0.0))
	_put(gauge, Art.box(Vector3(0.14, 0.9 * (1.0 - SCORCH), 0.07), Color(0.9, 0.15, 0.1)), Vector3(0, 0.1 + 0.9 * (SCORCH + 1.0) * 0.5, 0.0))
	_needle_mesh = _put(gauge, Art.box(Vector3(0.26, 0.05, 0.1), Color(0.95, 0.95, 0.95)), Vector3(0, 0.1, 0.02))
	# Heat haze: a screen-space shimmer above the mouth and chimney that grows with the fire.
	var haze := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.4, 1.6)
	haze.mesh = hq
	_haze_mat = ShaderMaterial.new()
	_haze_mat.shader = HAZE_SHADER
	haze.material_override = _haze_mat
	haze.position = Vector3(0, 1.35, 1.15)
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_working.add_child(haze)
	_light = OmniLight3D.new()
	_light.omni_range = 7.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_light.position = Vector3(0, 1.0, 1.4)
	add_child(_light)
	_smoke = FX.emitter(self, Color(0.7, 0.7, 0.72, 0.5), 14, 2.4, 0.22, Vector3(0.08, 0.02, 0.08), Vector3(0.15, 0.7, 0.0), false, "sphere")
	_smoke.position = Vector3(-0.3, 2.3, -0.2)
	_smoke.emitting = false
	_sparks = FX.emitter(self, Color(1.0, 0.7, 0.2), 14, 0.9, 0.04, Vector3(0.3, 0.05, 0.05), Vector3(0, -2.0, 0), true, "sphere")
	_sparks.position = Vector3(0, 0.9, 0.95)
	_sparks.one_shot = true
	_sparks.explosiveness = 0.9
	_sparks.initial_velocity_min = 1.0
	_sparks.initial_velocity_max = 2.6
	_sparks.emitting = false
	_tag = Art.label("BREAD OVEN", 44, Color(1, 0.95, 0.8))
	_tag.position = Vector3(0, 2.8, 0)
	add_child(_tag)
	# Wreck: a slumped heap of bricks.
	for k in 6:
		_put(_wreck, Art.box(Vector3(0.34, 0.2, 0.2), BRICK.darkened(0.25)), Vector3(-0.5 + 0.22 * k, 0.4 + 0.05 * (k % 2), 0.1 * (k % 3) - 0.1)).rotation = Vector3(0.2 * k, 0.4 * k, 0.1)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.95
	cyl.height = 1.6
	cs.shape = cyl
	sb.add_child(cs)
	sb.position = Vector3(0, 0.9, 0)
	add_child(sb)
