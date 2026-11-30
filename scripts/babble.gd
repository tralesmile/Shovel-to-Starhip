class_name Babble
extends RefCounted
## Gibberish voices, synthesised (no audio files): one tiny syllable per vowel, built from a buzzy
## voice source shaped by two formants. The talk box plays one every other letter, pitched per speaker.

const RATE := 22050
const SECONDS := 0.075
## vowel -> [formant 1 Hz, formant 2 Hz]
const FORMANTS := {
	"a": [800.0, 1200.0], "e": [500.0, 1900.0], "i": [320.0, 2300.0],
	"o": [500.0, 900.0], "u": [340.0, 750.0],
}
const BASE_HZ := 190.0
static var _cache := {}


## Which syllable a letter sounds like; "" for spaces and punctuation (they are silent).
static func vowel_for(ch: String) -> String:
	var c := ch.to_lower()
	if c.length() != 1:
		return ""
	if FORMANTS.has(c):
		return c
	var code := c.unicode_at(0)
	if code >= 97 and code <= 122:
		return ["a", "e", "i", "o", "u"][code % 5]
	if code >= 48 and code <= 57:
		return "e"
	return ""


## A little melody: each letter nudges the pitch so lines rise and fall like speech.
static func pitch_for(ch: String, voice: float) -> float:
	if ch == "":
		return voice
	var code := ch.to_lower().unicode_at(0)
	return voice * (0.92 + 0.04 * float(code % 5))


## Extra seconds the typewriter rests after a character.
static func pause_after(ch: String) -> float:
	match ch:
		".", "!", "?":
			return 0.22
		",", ";", ":":
			return 0.1
	return 0.0


static func syllable(vowel: String) -> AudioStreamWAV:
	if _cache.has(vowel):
		return _cache[vowel]
	var f: Array = FORMANTS.get(vowel, FORMANTS["a"])
	var n := int(RATE * SECONDS)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var time := float(i) / RATE
		var t := float(i) / float(n)
		var s := 0.0
		# Harmonics of the voice, each as loud as the formants let it be.
		for h in range(1, 15):
			var hz := BASE_HZ * h
			var gain := _near(hz, f[0], 160.0) + 0.6 * _near(hz, f[1], 240.0) + 0.04
			s += sin(TAU * hz * time) * gain / sqrt(float(h))
		var env := minf(1.0, t * 12.0) * minf(1.0, (1.0 - t) * 3.5)
		data.encode_s16(i * 2, int(clampf(s * 0.34 * env, -1.0, 1.0) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	_cache[vowel] = w
	return w


static func _near(hz: float, centre: float, width: float) -> float:
	var d := (hz - centre) / width
	return exp(-d * d)
