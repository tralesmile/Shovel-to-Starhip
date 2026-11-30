class_name BootMeter
extends Node3D
## The Boot-o-Meter: an old boot on a stick with a bulb. It sweeps just above the ground and
## pings faster, higher and redder the nearer you are to the X.

var _sweep: Node3D
var _bulb_mat: StandardMaterial3D
var _light: OmniLight3D
var _ping_t := 0.2
var _flash := 0.0
var _t := 0.0


func _ready() -> void:
	_sweep = Node3D.new()
	add_child(_sweep)
	var stick := Art.cylinder(0.025, 0.025, 1.0, Art.WOOD, 6)
	stick.position = Vector3(0, 0.62, -0.28)
	stick.rotation.x = -0.6
	_sweep.add_child(stick)
	var leather := Color(0.4, 0.24, 0.13)
	var foot := Art.box(Vector3(0.2, 0.13, 0.36), leather)
	foot.position = Vector3(0, 0.22, 0.06)
	_sweep.add_child(foot)
	var shaft := Art.box(Vector3(0.17, 0.24, 0.17), leather.lightened(0.1))
	shaft.position = Vector3(0, 0.38, -0.03)
	_sweep.add_child(shaft)
	var sole := Art.box(Vector3(0.23, 0.05, 0.4), Color(0.16, 0.12, 0.1))
	sole.position = Vector3(0, 0.14, 0.06)
	_sweep.add_child(sole)
	var bulb := Art.sphere(0.075, Color.WHITE, 6, 8)
	_bulb_mat = StandardMaterial3D.new()
	_bulb_mat.emission_enabled = true
	bulb.material_override = _bulb_mat
	bulb.position = Vector3(0, 0.58, -0.03)
	_sweep.add_child(bulb)
	_light = OmniLight3D.new()
	_light.omni_range = 2.2
	_light.position = bulb.position
	_sweep.add_child(_light)


## Called every frame while it is out: `dist` is metres from the boot to the X.
func tick(delta: float, dist: float) -> void:
	_t += delta
	var w := TreasureHunt.warmth(dist)
	_sweep.rotation.y = sin(_t * (3.0 + 5.0 * w)) * 0.45
	_flash = maxf(0.0, _flash - delta * 4.0)
	var c := TreasureHunt.ping_color(w)
	_bulb_mat.albedo_color = c
	_bulb_mat.emission = c
	_bulb_mat.emission_energy_multiplier = 0.6 + 3.0 * _flash
	_light.light_color = c
	_light.light_energy = 0.15 + 1.4 * _flash
	_ping_t -= delta
	if _ping_t <= 0.0:
		_ping_t = TreasureHunt.ping_interval(dist)
		_flash = 1.0
		Sfx.play_on(self, "ping", 0.7 + 1.1 * w)
		_ring(c, w)


func _ring(c: Color, w: float) -> void:
	if not is_inside_tree():
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.27
	tm.outer_radius = 0.33
	tm.rings = 24
	tm.ring_segments = 4
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c.r, c.g, c.b, 0.85)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.top_level = true
	add_child(ring)
	ring.global_position = Vector3(global_position.x, Terrain.height_at(global_position.x, global_position.z) + 0.1, global_position.z)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE * (2.4 + 2.0 * w), 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.55)
	tw.tween_callback(ring.queue_free)
