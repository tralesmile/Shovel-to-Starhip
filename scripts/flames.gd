class_name Flames
extends Node3D
## A little fire made of three toon flame tongues (flame.gdshader). The tips lean with the breeze
## and get dragged along by anyone rushing past; kick() makes it leap when fed.

const SHADER := preload("res://scripts/shaders/flame.gdshader")
const WAKE_REACH := 2.4      ## metres: a mover closer than this stirs the fire
const MAX_LEAN := 0.8

var lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _kick := 0.0
var _mats: Array[ShaderMaterial] = []


## Pure (tested): where the tips want to lean. `wind` is a unit ground vector, `vel` the mover's
## ground velocity, `dist` how far the mover is from the fire.
static func target_lean(wind: Vector2, vel: Vector2, dist: float) -> Vector2:
	var near := clampf(1.0 - dist / WAKE_REACH, 0.0, 1.0)
	return (wind * 0.18 + vel * 0.14 * near).limit_length(MAX_LEAN)


## Pure (tested): springy follow so the flame overshoots and wobbles back. Returns [lean, velocity].
static func spring(pos: Vector2, v: Vector2, goal: Vector2, delta: float) -> Array:
	var dt := minf(delta, 0.05)
	v += ((goal - pos) * 90.0 - v * 8.0) * dt
	return [pos + v * dt, v]


static func make(width: float, height: float, spread: float) -> Flames:
	var f := Flames.new()
	for i in 3:
		var q := QuadMesh.new()
		q.size = Vector2(width, height) * (1.0 if i == 0 else 0.7)
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		var m := MeshInstance3D.new()
		m.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("seed", float(i) * 1.37)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 1.0
		var a := float(i) / 3.0 * TAU
		m.position = Vector3.ZERO if i == 0 else Vector3(cos(a), 0.0, sin(a)) * spread
		f.add_child(m)
		f._mats.append(mat)
	return f


func kick(amount: float = 0.7) -> void:
	_kick = maxf(_kick, amount)


## `strength` 0..1 sets the size; 0 hides the fire.
func tick(delta: float, strength: float, wind: Vector2, vel: Vector2, dist: float) -> void:
	visible = strength > 0.02
	var s := spring(lean, _lean_v, target_lean(wind, vel, dist), delta)
	lean = s[0]
	_lean_v = s[1]
	_kick = maxf(0.0, _kick - delta * 1.4)
	var k := 0.45 + 0.55 * strength
	scale = Vector3(k * (1.0 + _kick * 0.3), k * (1.0 + _kick), k)
	for m in _mats:
		m.set_shader_parameter("lean", lean)
		m.set_shader_parameter("strength", strength)
