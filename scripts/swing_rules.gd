class_name SwingRules
extends RefCounted
## Pure rules (tested) for the rope swing: a pendulum you pump by leaning with the swing.

const LENGTH := 2.5
const GRAV := 9.8
const DAMP := 0.12
const PUMP := 1.15            ## rad/s^2 added while leaning the right way
const BRAKE := 2.2
const MAX_ANGLE := 1.35
const LEAP_UP := 2.6
const LEAP_BOOST := 1.18


## angle: + is forward. push: +1 lean forward, -1 lean back. Returns [angle, speed].
static func step(angle: float, speed: float, push: float, delta: float) -> Array:
	var dt := minf(delta, 0.04)
	var v := speed - (GRAV / LENGTH) * sin(angle) * dt
	if absf(push) > 0.1:
		if absf(v) < 0.25 or signf(push) == signf(v):
			v += signf(push) * PUMP * dt
		else:
			v = move_toward(v, 0.0, BRAKE * dt * 0.5)
	v *= exp(-DAMP * dt)
	var a := angle + v * dt
	if absf(a) > MAX_ANGLE:
		a = clampf(a, -MAX_ANGLE, MAX_ANGLE)
		v = 0.0
	return [a, v]


## How high this swing will reach (radians), from where it is and how fast it is going.
static func reach(angle: float, speed: float) -> float:
	var c := cos(angle) - speed * speed * LENGTH / (2.0 * GRAV)
	return acos(clampf(c, -1.0, 1.0))


## Velocity on letting go: x = forward, y = up.
static func launch(angle: float, speed: float) -> Vector2:
	var v := speed * LENGTH * LEAP_BOOST
	return Vector2(cos(angle) * v, sin(angle) * v + LEAP_UP)
