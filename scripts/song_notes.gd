class_name SongNotes
extends Node3D
## Run 95: a little flurry of inked music notes that drift up and sideways from a singing
## robin and fade (song_note.gdshader). Cheap: a handful of quads, freed when done.

const SHADER := preload("res://scripts/shaders/song_note.gdshader")
const LIFE := 2.2
const MAX_FLURRIES := 6
const INKS := [Color(0.88, 0.32, 0.18), Color(0.95, 0.62, 0.18), Color(0.35, 0.55, 0.3)]

var age := 0.0
var _notes: Array = []   ## [node, material, velocity, phase]


static func sing(host: Node, at: Vector3, count: int = 3) -> SongNotes:
	if host == null or not host.is_inside_tree() or host.get_tree().get_nodes_in_group("song_notes").size() >= MAX_FLURRIES:
		return null
	var s := SongNotes.new()
	host.add_child(s)
	s.global_position = at
	s.build(count)
	return s


## Pure (tested): a note's drift: rises, eases off, and weaves from side to side.
static func drift(v: Vector3, phase: float, t: float, delta: float) -> Vector3:
	var keep := maxf(0.0, 1.0 - 1.2 * delta)
	return Vector3(v.x * keep + cos(t * 3.0 + phase) * 0.6 * delta, maxf(0.25, v.y * keep), v.z * keep + sin(t * 3.0 + phase) * 0.6 * delta)


func build(count: int) -> void:
	add_to_group("song_notes")
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("ink", INKS[(i + randi()) % INKS.size()])
		m.set_shader_parameter("pair", 1.0 if randf() < 0.35 else 0.0)
		m.set_shader_parameter("seed", randf())
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 0.5
		mi.scale = Vector3.ONE * (0.0001)
		add_child(mi)
		var a := randf() * TAU
		_notes.append([mi, m, Vector3(cos(a) * 0.35, randf_range(0.7, 1.1), sin(a) * 0.35), a, -0.18 * i])


func _process(delta: float) -> void:
	age += delta
	if age > LIFE + 0.6:
		queue_free()
		return
	for n in _notes:
		var mi: MeshInstance3D = n[0]
		var t: float = age + n[4]
		if t < 0.0:
			continue
		n[2] = drift(n[2], n[3], t, delta)
		mi.position += n[2] * delta
		# Pop in with a little overshoot, then fade near the end.
		var pop := minf(1.0, t / 0.18)
		mi.scale = Vector3.ONE * maxf(0.0001, pop * (1.0 + 0.25 * sin(pop * PI)))
		(n[1] as ShaderMaterial).set_shader_parameter("fade", clampf((LIFE - t) / 0.6, 0.0, 1.0))
