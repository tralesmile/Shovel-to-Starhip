class_name TorchSpot
extends Interactable
## Gran's Garden Torch: strike the flint ([E]) until the rag catches. Rain slowly drowns an
## uncovered torch; a roof keeps it lit. Moths turn up after dark.

const CATCH_DRY := 0.55     ## per strike: two quick strikes light a dry rag
const CATCH_WET := 0.2
const CATCH_FADE := 0.3     ## per second: dawdle and the ember dies
const SOAK_TIME := 7.0      ## seconds of rain to drown a lit torch
const HEAD_Y := 1.38

var entry := {}             ## the saved build entry; entry["on"] = lit
var lit := false
var ember := 0.0            ## 0..1, lights at 1
var soak := 0.0             ## 0..1, goes out at 1
var sheltered := false
var _shelter_t := 0.0
var _wobble := 0.0
var _t := 0.0
var _hiss_t := 0.0
var _flame: Flames
var _light: OmniLight3D
var _head: Node3D
var _steel: MeshInstance3D
var _moths: Array[MeshInstance3D] = []


## Pure (tested): the ember after one strike. A rained-on rag never gets past a fizzle.
static func strike(e: float, wet: bool) -> float:
	return minf(0.6, e + CATCH_WET) if wet else minf(1.0, e + CATCH_DRY)


## Pure (tested): how soaked a lit torch is after `delta` seconds (dries twice as slowly).
static func soak_after(s: float, wet: bool, delta: float) -> float:
	return clampf(s + delta / SOAK_TIME * (1.0 if wet else -0.5), 0.0, 1.0)


func _ready() -> void:
	_head = Node3D.new()
	add_child(_head)
	var wood := Color(0.45, 0.3, 0.17)
	var pole := Art.box(Vector3(0.1, 1.2, 0.1), wood)
	pole.position.y = 0.6
	_head.add_child(pole)
	for i in 3:
		var band := Art.box(Vector3(0.2 - i * 0.01, 0.07, 0.2 - i * 0.01), Color(0.72, 0.58, 0.36).darkened(i * 0.18))
		band.position.y = 1.18 + i * 0.075
		band.rotation.y = i * 0.5
		_head.add_child(band)
	var flint := Art.box(Vector3(0.09, 0.07, 0.07), Color(0.28, 0.29, 0.34))
	flint.position = Vector3(0.14, 1.12, 0)
	_head.add_child(flint)
	_steel = Art.box(Vector3(0.05, 0.14, 0.05), Color(0.7, 0.72, 0.78))
	_steel.position = Vector3(0.24, 1.12, 0)
	_head.add_child(_steel)
	_flame = Flames.make(0.3, 0.5, 0.05)
	_flame.position.y = HEAD_Y
	_flame.visible = false
	_head.add_child(_flame)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.66, 0.3)
	_light.omni_range = 7.5
	_light.position.y = 1.7
	_light.visible = false
	add_child(_light)
	var wing := QuadMesh.new()
	wing.size = Vector2(0.05, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.66, 0.54)
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.2, 0.12)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = wing
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_moths.append(m)


func set_lit(on: bool) -> void:
	lit = on
	ember = 0.0
	soak = 0.0
	entry["on"] = on
	_light.visible = on
	_flame.visible = on


func get_prompt(game: GameState) -> String:
	if lit:
		return "[E] Snuff the torch"
	if Weather.is_wet(game.weather()) and not sheltered:
		return "[E] Strike the flint (soggy! it wants a roof)"
	return "[E] Strike the flint" + (" again, quick!" if ember > 0.0 else "")


func interact(game: GameState) -> void:
	var top := global_position + Vector3(0, HEAD_Y - 0.15, 0)
	if lit:
		set_lit(false)
		Sfx.play_on(self, "sizzle", 1.4)
		FX.burst(self, top + Vector3(0, 0.3, 0), Color(0.75, 0.75, 0.78, 0.6), 8, 0.12, 0.9, 0.8, "sphere", 30.0)
		return
	var wet := Weather.is_wet(game.weather()) and not sheltered
	ember = strike(ember, wet)
	_wobble = 1.0
	_t = 0.0
	Sfx.play_on(self, "clack", 1.5 + ember * 0.5)
	FX.burst(self, top, Color(1.0, 0.85, 0.35), 8 + int(ember * 14.0), 0.035, 2.6, -7.0, "sphere", 75.0, true)
	if ember >= 1.0:
		set_lit(true)
		_flame.kick(1.0)
		Sfx.play_on(self, "bellows", 1.3)
		FX.burst(self, top + Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.12), 18, 0.07, 2.0, 0.5, "sphere", 60.0, true)
		game.say("FWOOMPH. Let there be garden.")
	elif wet:
		game.say("Pfft. The sparks drown in the rain.")


func _process(delta: float) -> void:
	var g := get_node_or_null("/root/Game") as GameState
	var wet := g != null and Weather.is_wet(g.weather())
	_shelter_t -= delta
	if _shelter_t <= 0.0:
		_shelter_t = 2.0
		sheltered = _check_shelter()
	wet = wet and not sheltered
	ember = maxf(0.0, ember - delta * CATCH_FADE)
	_t += delta
	# The post rattles after a strike while the steel snaps back.
	_wobble = maxf(0.0, _wobble - delta * 2.6)
	_head.rotation.z = sin(_t * 32.0) * 0.07 * _wobble
	_steel.position.x = 0.24 - 0.07 * maxf(0.0, _wobble * 2.0 - 1.0)
	if not lit:
		_show_moths(0.0)
		return
	soak = soak_after(soak, wet, delta)
	if soak >= 1.0:
		set_lit(false)
		Sfx.play_on(self, "sizzle", 1.1)
		FX.burst(self, global_position + Vector3(0, HEAD_Y + 0.2, 0), Color(0.92, 0.94, 0.97, 0.6), 14, 0.16, 1.2, 0.9, "sphere", 40.0)
		return
	if wet:
		_hiss_t -= delta
		if _hiss_t <= 0.0:
			_hiss_t = randf_range(0.5, 1.2)
			Sfx.play_on(self, "sizzle", randf_range(1.8, 2.3))
			FX.burst(self, global_position + Vector3(0, HEAD_Y + 0.15, 0), Color(0.95, 0.95, 1.0, 0.5), 3, 0.08, 0.8, 0.7, "sphere", 30.0)
	var wind := Vector2.ZERO
	if g != null and not sheltered:
		wind = Wind.dir_for(g.day)
	var vel := Vector2.ZERO
	var dist := 99.0
	var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if pl != null:
		vel = Vector2(pl.velocity.x, pl.velocity.z)
		dist = global_position.distance_to(pl.global_position)
	_flame.tick(delta, 1.0 - soak * 0.7, wind, vel, dist)
	var dark := FireflyJar.darkness(g.time_of_day) if g != null else 1.0
	_light.light_energy = CampfireSpot.flicker(_t + position.x, 2.4) * dark * (1.0 - soak * 0.6)
	_show_moths(0.0 if wet else smoothstep(0.55, 0.9, dark))


func _show_moths(amount: float) -> void:
	for i in _moths.size():
		var m := _moths[i]
		m.visible = amount > 0.05
		if not m.visible:
			continue
		var a := _t * (1.7 + i * 0.55) * (1.0 if i != 1 else -1.0) + i * 2.1
		var r := 0.38 + 0.16 * sin(_t * 2.3 + i * 1.7)
		m.position = Vector3(cos(a) * r, 1.68 + 0.2 * sin(_t * 3.1 + i * 2.0), sin(a) * r)
		m.scale = Vector3(0.45 + 0.55 * absf(sin(_t * 19.0 + i)), 1.0, 1.0) * amount


## Ray straight up: anything solid within 6 m keeps the rain off.
func _check_shelter() -> bool:
	if not is_inside_tree():
		return false
	var from := global_position + Vector3(0, 1.9, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 6.0, 0))
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
