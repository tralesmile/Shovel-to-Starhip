class_name DrillRules
extends RefCounted
## Pure rules for Gran's Goat Drill (tested): the treadwheel's momentum, how fast the bit bites,
## the heat it makes when you overdo it, and what each layer of the vein gives up.

const RADIUS := 1.3          ## the running surface of the wheel (m)
const ACC := 2.2             ## rad/s^2 from an honest jog
const SPRINT_ACC := 3.7      ## ...and from legging it
const BRAKE := 3.4
const DRAG := 0.8            ## share of the spin lost per second
const BITE_MIN := 0.8        ## slower than this the bit just sits there
const BAND_HI := 3.4         ## faster than this it chatters and heats
const TUMBLE := 4.15         ## faster than this the wheel takes YOU round
const GOAT_SPIN := 2.1
const BEST_RATE := 0.42      ## pieces per second at the top of the band
const VEIN := 24             ## pieces in the vein each day
const GEM_VEIN := 32
const GEM_MULT := 1.4
const GOAT_QUOTA := 10
const FED_QUOTA := 16
const JAM_TIME := 3.0


## One step of the wheel. `push` is -1..1 (brake..run). Solved exactly, so a slow frame rate
## doesn't make the wheel any weaker.
static func spin_step(spin: float, push: float, sprint: bool, delta: float) -> float:
	var acc := 0.0
	if push > 0.0:
		acc = push * (SPRINT_ACC if sprint else ACC)
	elif push < 0.0:
		acc = push * BRAKE
	var settle := acc / DRAG
	return clampf(settle + (spin - settle) * exp(-DRAG * delta), 0.0, 6.0)


## Where a steady push settles.
static func settle_spin(push: float, sprint: bool) -> float:
	return push * (SPRINT_ACC if sprint else ACC) / DRAG


## Pieces per second the bit grinds out at this spin.
static func bite_rate(spin: float, gem_bit: bool) -> float:
	if spin < BITE_MIN:
		return 0.0
	var r := BEST_RATE * (spin / BAND_HI) if spin <= BAND_HI else BEST_RATE * 0.35
	return r * (GEM_MULT if gem_bit else 1.0)


static func heat_step(heat: float, spin: float, delta: float) -> float:
	var d := (spin - BAND_HI) * 0.6 * delta if spin > BAND_HI else -0.28 * delta
	return clampf(heat + d, 0.0, 1.0)


## What the HUD says about your pace.
static func pace(spin: float) -> String:
	if spin < BITE_MIN:
		return "Too slow to bite"
	if spin <= 2.4:
		return "Biting"
	if spin <= BAND_HI:
		return "SWEET SPOT"
	return "TOO FAST!" if spin <= TUMBLE else "WHOOOA!"


static func vein_size(gem_bit: bool) -> int:
	return GEM_VEIN if gem_bit else VEIN


static func goat_quota(fed: bool) -> int:
	return FED_QUOTA if fed else GOAT_QUOTA


## 0 topsoil, 1 copper seam, 2 the deep sparkly bit.
static func layer_of(n: int) -> int:
	if n < 6:
		return 0
	return 1 if n < 15 else 2


static func layer_name(layer: int) -> String:
	return ["Topsoil", "Copper seam", "Crystal deep"][clampi(layer, 0, 2)]


## What piece number `n` (from 0) is. The first of each seam and the vein's last are promised.
static func piece(n: int, vein: int, roll: float) -> String:
	if n == 6:
		return "copper_ore"
	if n == 15:
		return "gem"
	if n == vein - 1:
		return "thunder_egg"
	match layer_of(n):
		0:
			return "copper_ore" if roll > 0.85 else "stone"
		1:
			return "copper_ore" if roll < 0.55 else "stone"
		_:
			if roll < 0.18:
				return "gem"
			if roll < 0.28:
				return "thunder_egg"
			return "copper_ore" if roll < 0.68 else "stone"
