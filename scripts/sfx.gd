class_name Sfx
extends Node
## Procedurally synthesised sound effects (no audio files, so nothing to license).
## Hooks into GameState signals: coin chime on money gain, blip on toasts, thud on shakes.

const RATE := 22050
## kind -> [start_hz, end_hz, seconds, noise_mix]
const KINDS := {
	"buzz": [215.0, 245.0, 0.24, 0.22],
	"jingle": [2350.0, 2290.0, 0.16, 0.03],
	"coin": [880.0, 1320.0, 0.18, 0.0],
	"tring": [2150.0, 2120.0, 0.5, 0.02],
	"blip": [520.0, 640.0, 0.07, 0.0],
	"thud": [120.0, 45.0, 0.22, 0.25],
	"spend": [660.0, 330.0, 0.14, 0.0],
	"chop": [210.0, 90.0, 0.12, 0.45],
	"step": [95.0, 60.0, 0.06, 0.5],
	"step_wood": [150.0, 110.0, 0.05, 0.25],
	"step_road": [70.0, 50.0, 0.05, 0.8],
	"splash": [400.0, 150.0, 0.3, 0.7],
	"splosh": [620.0, 170.0, 0.13, 0.82],
	"clang": [1400.0, 900.0, 0.16, 0.2],
	"sizzle": [2200.0, 1400.0, 0.4, 0.92],
	"bellows": [240.0, 70.0, 0.38, 0.88],
	"wheeze": [520.0, 390.0, 0.22, 0.7],
	"crack": [620.0, 90.0, 0.17, 0.72],
	"clack": [380.0, 210.0, 0.07, 0.42],
	"chime": [1318.0, 1976.0, 0.3, 0.0],
	"boing": [260.0, 720.0, 0.22, 0.0],
	"zap": [1800.0, 400.0, 0.12, 0.6],
	"thunder": [95.0, 32.0, 0.95, 0.75],
	"boom": [140.0, 30.0, 0.75, 0.6],
	"drip": [750.0, 1700.0, 0.08, 0.0],
	"rustle": [2600.0, 1700.0, 0.11, 0.97],
	"swish": [1100.0, 260.0, 0.24, 0.9],
	"skid": [900.0, 320.0, 0.2, 0.7],
	"vacuum": [300.0, 900.0, 0.3, 0.35],
	"crunch": [180.0, 40.0, 0.35, 0.7],
	"turbo": [180.0, 980.0, 0.45, 0.45],
	"happy": [620.0, 980.0, 0.14, 0.0],
	"moo": [165.0, 112.0, 0.85, 0.07],
	"ribbit": [230.0, 150.0, 0.17, 0.18],
	"fanfare": [523.0, 1046.0, 0.5, 0.0],
	"squeak": [1150.0, 1900.0, 0.2, 0.08],
	"cluck": [760.0, 430.0, 0.09, 0.22],
	"bleat": [430.0, 360.0, 0.42, 0.16],
	"flap": [520.0, 260.0, 0.09, 0.96],
	"whistle": [1250.0, 2100.0, 0.34, 0.03],
	"creak": [310.0, 190.0, 0.3, 0.35],
	"honk": [392.0, 330.0, 0.26, 0.04],
	"grind": [96.0, 52.0, 0.55, 0.68],
	"dig": [240.0, 62.0, 0.19, 0.82],
	"ping": [980.0, 960.0, 0.11, 0.0],
	"peep": [2300.0, 3100.0, 0.09, 0.02],
	"tick": [900.0, 520.0, 0.05, 0.55],
	"cough": [260.0, 150.0, 0.17, 0.78],
}

var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _last_money := -1
var _step_dist := 0.0
var _engine: AudioStreamPlayer = null
const ENGINE_BASE_HZ := 55.0
const STEP_LENGTH := 2.1


## Accumulates walked distance; returns [new_accumulator, step_sound_due].
static func step_progress(acc: float, moved: float) -> Array:
	acc += moved
	if acc >= STEP_LENGTH:
		return [fmod(acc, STEP_LENGTH), true]
	return [acc, false]


## Surface under a world position: interiors are wood floors, the town road is
## a strip along z=16, everything else is grass.
static func surface_at(pos: Vector3) -> String:
	if Moon.inside(pos):
		return "road"   # crunchy dust
	if pos.x > 300.0:
		return "road" if MineCave.inside(pos) else "wood"   # the mine has a stone floor
	if absf(pos.z - 16.0) < 2.4 and absf(pos.x) < 62.0:
		return "road"
	return "grass"


## Footstep loudness (linear): crouched sneaking is a quarter as loud.
const CROUCH_STEP_VOL := 0.25
static func step_volume(crouched: bool) -> float:
	return CROUCH_STEP_VOL if crouched else 1.0


static func step_kind(surface: String) -> String:
	match surface:
		"wood":
			return "step_wood"
		"road":
			return "step_road"
	return "step"


## Engine pitch scale from car speed (m/s): idle 0.8, about 2.4 at top speed.
static func engine_pitch(speed: float) -> float:
	return 0.8 + clampf(absf(speed) / 18.0, 0.0, 1.2) * 1.33


## Engine volume (linear) from speed: quiet idle, louder with revs.
static func engine_volume(speed: float) -> float:
	return 0.25 + clampf(absf(speed) / 18.0, 0.0, 1.0) * 0.45


## Seamless looping engine hum (whole number of cycles so the loop has no click).
static func make_engine() -> AudioStreamWAV:
	var cycles := 11
	var n := int(RATE * cycles / ENGINE_BASE_HZ)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ph := TAU * float(i) * cycles / float(n)
		var s := sin(ph) * 0.5 + sin(ph * 2.0) * 0.3 + sin(ph * 3.0) * 0.15 + sin(ph * 5.0) * 0.05
		s *= 0.55 + 0.25 * sin(ph * 0.5 * 4.0)  # rough putter
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 20000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


static var _rumble_wav: AudioStreamWAV


## A seamless loop of low, gravelly noise for something heavy rolling.
static func make_rumble() -> AudioStreamWAV:
	if _rumble_wav != null:
		return _rumble_wav
	var n := int(RATE * 0.8)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in n:
		raw[i] = rng.randf_range(-1.0, 1.0)
	var low := 0.0
	# Two passes over the loop so the filter's state matches at the seam.
	for pass_i in 2:
		for i in n:
			low = lerpf(low, raw[i], 0.035)
			if pass_i == 1:
				var knock := 0.65 + 0.35 * absf(sin(TAU * 5.0 * float(i) / float(n)))
				data.encode_s16(i * 2, int(clampf(low * 4.2 * knock, -1.0, 1.0) * 24000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_rumble_wav = w
	return w


func _update_engine(pl: Node) -> void:
	var car = pl.get("vehicle") if pl != null else null
	if car == null and pl != null:
		var ride = pl.get("soapbox")
		if ride != null and is_instance_valid(ride) and SoapDesign.count_of(ride.design, "motor") > 0:
			car = ride
	if car == null:
		if _engine != null and _engine.playing:
			_engine.stop()
		return
	if _engine == null:
		_engine = AudioStreamPlayer.new()
		_engine.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		_engine.stream = make_engine()
		add_child(_engine)
	if not _engine.playing:
		_engine.play()
	var spd: float = car.get("speed")
	_engine.pitch_scale = engine_pitch(spd)
	_engine.volume_db = linear_to_db(engine_volume(spd))


static var _rain_wav: AudioStreamWAV


## A seamless loop of rain: soft hiss with a patter of single drops on top.
static var _zip_wav: AudioStreamWAV


## A pulley wheel singing along a rope: a whine with a rattle in it (whole cycles, so it loops).
static func make_zip_loop() -> AudioStreamWAV:
	if _zip_wav != null:
		return _zip_wav
	var n := int(RATE * 0.5)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var grit := 0.0
	for i in n:
		var t := float(i) / float(RATE)
		grit = lerpf(grit, rng.randf_range(-1.0, 1.0), 0.3)
		var rattle := 0.6 + 0.4 * absf(sin(TAU * 18.0 * t))
		var whine := sin(TAU * 330.0 * t) * 0.35 + sin(TAU * 662.0 * t) * 0.16 + sin(TAU * 990.0 * t) * 0.07
		data.encode_s16(i * 2, int(clampf((whine + grit * 0.4) * rattle, -1.0, 1.0) * 15000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	w.data = data
	_zip_wav = w
	return w


static func make_rain_loop() -> AudioStreamWAV:
	if _rain_wav != null:
		return _rain_wav
	var n := int(RATE * 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in n:
		raw[i] = rng.randf_range(-1.0, 1.0)
	var mix := PackedFloat32Array()
	mix.resize(n)
	var low := 0.0
	var lower := 0.0
	# Two passes over the loop so the filters match at the seam.
	for pass_i in 2:
		for i in n:
			low = lerpf(low, raw[i], 0.45)
			lower = lerpf(lower, raw[i], 0.04)
			if pass_i == 1:
				mix[i] = (low - lower) * 0.36
	# Individual drops, wrapped round the seam.
	for d in 150:
		var at := rng.randi_range(0, n - 1)
		var hz := rng.randf_range(900.0, 2600.0)
		var amp := rng.randf_range(0.08, 0.3)
		for k in 190:
			mix[(at + k) % n] += sin(TAU * hz * k / RATE) * amp * exp(-k / 34.0)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_rain_wav = w
	return w


var _rain_player: AudioStreamPlayer


## 0 silent .. 1 downpour. Muffled (lower and quieter) under a roof.
func set_rain(level: float, indoors: bool) -> void:
	var vol := clampf(level, 0.0, 1.0) * (0.14 if indoors else 0.5)
	if vol < 0.02:
		if _rain_player != null and _rain_player.playing:
			_rain_player.stop()
		return
	if _rain_player == null:
		_rain_player = AudioStreamPlayer.new()
		_rain_player.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		_rain_player.stream = make_rain_loop()
		add_child(_rain_player)
	if not _rain_player.playing:
		_rain_player.play()
	_rain_player.volume_db = linear_to_db(vol)
	_rain_player.pitch_scale = 0.62 if indoors else 1.0


## Play a named effect from anywhere (finds the Sfx node via its group).
static func play_on(node: Node, kind: String, pitch_mult: float = 1.0) -> void:
	if node == null or not node.is_inside_tree():
		return
	var s := node.get_tree().get_first_node_in_group("sfx")
	if s != null:
		s.play(kind, 1.0, pitch_mult)


func _process(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("player")
	_update_engine(pl)
	if pl == null or not (pl is CharacterBody3D) or pl.get("vehicle") != null or pl.get("soapbox") != null or pl.get("bike") != null:
		return
	var flat := Vector2(pl.velocity.x, pl.velocity.z).length()
	if pl.is_on_floor() and flat > 1.0:
		var r := step_progress(_step_dist, flat * delta)
		_step_dist = r[0]
		if r[1]:
			play(step_kind(surface_at(pl.global_position)), step_volume(bool(pl.get("crouching"))))


## Builds a 16-bit mono WAV for a named effect. Pure function, deterministic.
static func make(kind: String) -> AudioStreamWAV:
	var p: Array = KINDS.get(kind, KINDS["blip"])
	var n := int(RATE * float(p[2]))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	for i in n:
		var t := float(i) / float(n)
		var wobble := 1.0 + 0.09 * sin(t * 62.0) if kind == "bleat" else 1.0   # meh-eh-eh
		phase += TAU * lerpf(float(p[0]), float(p[1]), t) * wobble / RATE
		var env := minf(1.0, t * 40.0) * pow(1.0 - t, 2.0)
		if kind == "cough":
			env = maxf(0.0, sin(t * TAU * 1.5)) * (1.0 - 0.4 * t)   # two barks
		var tone := sin(phase)
		if kind == "honk":
			tone = clampf(tone * 3.0 + 0.45 * sin(phase * 2.02) + 0.3 * sin(phase * 3.0), -1.0, 1.0)   # brassy and rude
			env = minf(1.0, t * 25.0) * minf(1.0, (1.0 - t) * 6.0) * 0.75
		if kind == "tring":
			tone = tone * 0.7 + 0.3 * sin(phase * 1.5)
			env *= 0.35 + 0.65 * absf(sin(t * 44.0))   # the hammer rattling round the bell
		var s := (tone * (1.0 - float(p[3])) + rng.randf_range(-1, 1) * float(p[3])) * env * 0.6
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w


func _ready() -> void:
	add_to_group("sfx")
	for i in 4:
		var pl := AudioStreamPlayer.new()
		pl.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		add_child(pl)
		_players.append(pl)
	var g: Node = get_node("/root/Game")
	g.money_changed.connect(_on_money)
	g.toast.connect(func(_t): play("blip"))
	g.story_advanced.connect(func(_a): play("fanfare"); get_tree().create_timer(0.18).timeout.connect(func(): play("fanfare", 0.8, 1.5)))
	g.shake.connect(func(a: float): if a >= 0.25: play("thud"))


func _on_money(v: int) -> void:
	if _last_money >= 0:
		play("coin" if v > _last_money else "spend")
	_last_money = v


## +-5% pitch variation so repeated sounds do not feel robotic. r in 0..1.
static func pitch_jitter(r: float) -> float:
	return 0.95 + clampf(r, 0.0, 1.0) * 0.10


func play(kind: String, volume: float = 1.0, pitch_mult: float = 1.0) -> void:
	if not _cache.has(kind):
		_cache[kind] = make(kind)
	for pl in _players:
		if not pl.playing:
			pl.stream = _cache[kind]
			pl.pitch_scale = pitch_jitter(randf()) * pitch_mult
			pl.volume_db = linear_to_db(maxf(volume, 0.0001))
			pl.play()
			return
