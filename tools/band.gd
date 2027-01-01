extends RefCounted
## The instruments, and the tape they are recorded on. The tape is a circle:
## whatever rings past the end carries on at the start, so a track loops with
## no join at all.

const RATE := 32000
const NAMES := {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}

const KINDS := {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "maj7": [0, 4, 7, 11]}

# [partial, loudness, seconds it rings at middle C]
const STRUCK := {
	"marimba": [[1.0, 1.0, 0.55], [3.93, 0.28, 0.16], [9.2, 0.08, 0.05]],
	"xylophone": [[1.0, 1.0, 0.28], [3.0, 0.5, 0.14], [6.1, 0.25, 0.06], [10.0, 0.1, 0.03]],
	"pizzicato": [[1.0, 1.0, 0.34], [2.0, 0.6, 0.24], [3.0, 0.36, 0.16], [4.0, 0.2, 0.11], [5.0, 0.12, 0.08], [6.0, 0.07, 0.06]],
	"guitar": [[1.0, 1.0, 1.0], [2.0, 0.7, 0.8], [3.0, 0.5, 0.55], [4.0, 0.25, 0.4], [5.0, 0.2, 0.3], [6.0, 0.12, 0.22], [7.0, 0.07, 0.16]],
	"pan": [[1.0, 1.0, 0.6], [2.0, 0.6, 0.5], [3.01, 0.28, 0.3], [4.02, 0.16, 0.2], [5.9, 0.06, 0.1]],
	"celesta": [[1.0, 1.0, 1.1], [3.0, 0.14, 0.5], [4.01, 0.3, 0.45], [8.1, 0.06, 0.15]],
	"piano": [[1.0, 1.0, 1.3], [2.0, 0.5, 0.9], [3.01, 0.28, 0.6], [4.02, 0.16, 0.42], [5.04, 0.09, 0.3], [6.07, 0.05, 0.2]],
	"twang": [[1.0, 1.0, 0.7], [2.0, 0.85, 0.55], [3.0, 0.7, 0.42], [4.0, 0.5, 0.32], [5.0, 0.38, 0.24], [6.0, 0.28, 0.18], [7.0, 0.2, 0.14], [8.0, 0.14, 0.1]],
	"chime": [[1.0, 1.0, 1.6], [2.0, 0.5, 1.2], [2.76, 0.25, 0.7], [4.07, 0.2, 0.5], [5.4, 0.1, 0.3]],
	"bass": [[1.0, 1.0, 1.1], [2.0, 0.55, 0.6], [3.0, 0.25, 0.35], [4.0, 0.12, 0.2]],
}

# How loud each harmonic is, then attack, release, vibrato depth and how far
# the three players drift apart.
const BLOWN := {
	"flute": [[1.0, 0.32, 0.1, 0.03], 0.05, 0.12, 0.006, 0.0],
	"clarinet": [[1.0, 0.05, 0.42, 0.04, 0.2, 0.02, 0.08], 0.04, 0.1, 0.004, 0.0],
	"theremin": [[1.0, 0.16, 0.05], 0.16, 0.25, 0.016, 0.0],
	"strings": [[1.0, 0.6, 0.42, 0.3, 0.2, 0.14, 0.1, 0.07, 0.05, 0.03], 0.1, 0.25, 0.003, 0.004],
	"pad": [[1.0, 0.4, 0.2, 0.1, 0.04], 0.45, 0.7, 0.002, 0.005],
	"choir": [[1.0, 0.55, 0.2, 0.28, 0.1], 0.35, 0.6, 0.004, 0.005],
	"stab": [[1.0, 0.75, 0.6, 0.45, 0.34, 0.25, 0.18, 0.12, 0.08, 0.05], 0.015, 0.09, 0.0, 0.003],
	"brass": [[1.0, 0.8, 0.7, 0.5, 0.35, 0.22, 0.14, 0.08], 0.05, 0.14, 0.002, 0.002],
	"organ": [[1.0, 0.75, 0.5, 0.35, 0.0, 0.25, 0.0, 0.18], 0.01, 0.05, 0.007, 0.0],
	"drive": [[1.0, 0.7, 0.45, 0.28, 0.16, 0.08], 0.008, 0.06, 0.0, 0.003],
}

# The balance between players, found by measuring the finished mixes: less
# rumble at the bottom, more sparkle at the top.
const DESK := {"bass": 0.5, "kick": 0.55, "boom": 0.55, "drive": 0.6, "tom": 0.8, "shaker": 4.5, "hat": 4.5, "bells": 3.5,
	"cymbal": 2.5, "rise": 1.6, "rim": 2.0, "snare": 1.3, "clap": 1.6, "brush": 1.3, "block": 1.5, "clave": 1.5}

var beat: float  # seconds
var per_bar := 4  # beats in a bar
var count: int  # samples on the tape
var swing := 0.0  # how late the off-beat eighths come, as a share of a beat
var left := PackedFloat32Array()
var right := PackedFloat32Array()
var _room := PackedFloat32Array()
var _made := {}
var _rng := RandomNumberGenerator.new()


func _init(bpm: float, bars: int, take: int, beats := 4) -> void:
	per_bar = beats
	beat = 60.0 / bpm
	count = int(round(bars * per_bar * beat * RATE))
	left.resize(count)
	right.resize(count)
	_room.resize(count)
	_rng.seed = take


static func pitch(note: String) -> int:
	return NAMES[note.left(-1)] + 12 * (int(note.right(1)) + 1)


static func hertz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


## Notes of a chord such as "Bm" or "Cm7", stacked from the first one at or above `low`.
static func chord(name: String, low: int) -> Array:
	var kind := name.substr(2) if name.substr(1, 1) == "#" else name.substr(1)
	var root: int = NAMES[name.trim_suffix(kind)]
	var notes := []
	for step in KINDS[kind]:
		var note: int = root + step
		while note < low:
			note += 12
		while note >= low + 12:
			note -= 12
		notes.append(note)
	notes.sort()
	return notes


static func root(name: String, low: int) -> int:
	var note: int = NAMES[name.left(2) if name.substr(1, 1) == "#" else name.left(1)]
	while note < low:
		note += 12
	return note


## Plays a note: `at` and `beats` in beats, `pan` from -1 to 1, `room` is echo.
func play(who: String, midi: int, at: float, beats: float, gain: float, pan := 0.0, room := 0.2) -> void:
	var key := "%s_%d_%.2f" % [who, midi, beats]
	if not _made.has(key):
		_made[key] = _struck(who, hertz(midi)) if STRUCK.has(who) else _blown(who, hertz(midi), beats * beat)
	_lay(_made[key], at, gain * DESK.get(who, 1.0) * _rng.randf_range(0.88, 1.0), pan, room)


## A tune written like "D5:1 F#5:.5 r:2".
func tune(who: String, at: float, notes: String, gain: float, pan := 0.0, room := 0.25, shift := 0) -> void:
	for word in notes.split(" ", false):
		var beats := float(word.get_slice(":", 1))
		if not word.begins_with("r"):
			play(who, pitch(word.get_slice(":", 0)) + shift, at, beats * 0.94, gain, pan, room)
		at += beats


## Drums from a row of steps, four to a beat: x is a hit, o a soft one.
func drum(which: String, bar: int, steps: String, gain: float, pan := 0.0, room := 0.1) -> void:
	for i in steps.length():
		if steps[i] != ".":
			if not _made.has(which):
				_made[which] = _hit(which)
			_lay(_made[which], bar * per_bar + i * 0.25, gain * DESK.get(which, 1.0) * (0.45 if steps[i] == "o" else 1.0) * _rng.randf_range(0.85, 1.0), pan, room)


func _lay(sound: PackedFloat32Array, at: float, gain: float, pan: float, room: float) -> void:
	if absf(fposmod(at, 1.0) - 0.5) < 0.01:
		at += swing
	# People are never exactly on the beat.
	var start := int((at * beat + _rng.randf_range(-0.004, 0.004)) * RATE)
	var l := gain * sqrt(0.5 - pan * 0.5) * 1.414
	var r := gain * sqrt(0.5 + pan * 0.5) * 1.414
	var wet := gain * room
	var to := posmod(start, count)
	for value in sound:
		left[to] += value * l
		right[to] += value * r
		_room[to] += value * wet
		to += 1
		if to == count:
			to = 0


func _struck(who: String, f: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var ring := pow(262.0 / f, 0.45)
	var size := int(STRUCK[who][0][2] * ring * 4.5 * RATE)
	out.resize(size)
	for part in STRUCK[who]:
		var w: float = TAU * f * part[0] / RATE
		if w > 2.6:
			continue
		var fade: float = exp(-1.0 / (part[2] * ring * RATE))
		# A ringing filter: cheaper than a sine for every sample.
		var a := 2.0 * cos(w) * fade
		var b := -fade * fade
		var y1 := 0.0
		var y2: float = -part[1] * sin(w) / fade
		for i in mini(size, int(part[2] * ring * 5.0 * RATE)):
			var y := a * y1 + b * y2
			y2 = y1
			y1 = y
			out[i] += y
	_soften(out, 40, 600)
	return out


func _blown(who: String, f: float, secs: float) -> PackedFloat32Array:
	var how: Array = BLOWN[who]
	var table := PackedFloat32Array()
	table.resize(2049)
	for k in how[0].size():
		if f * (k + 1) < RATE * 0.42:
			for i in 2049:
				table[i] += how[0][k] * sin(TAU * (k + 1) * i / 2048.0)
	var attack: int = maxi(1, int(how[1] * RATE))
	var release: int = maxi(1, int(how[2] * RATE))
	var held := maxi(attack, int(secs * RATE))
	var out := PackedFloat32Array()
	out.resize(held + release)
	var spread: float = how[4]
	var players := [0.0] if spread == 0.0 else [-spread, 0.0, spread]
	for off in players:
		var phase: float = 700.0 * absf(off) * 1000.0 + (900.0 if off > 0.0 else 0.0)
		var step: float = f * (1.0 + off) * 2048.0 / RATE
		for i in out.size():
			var t := float(i) / RATE
			phase += step * (1.0 + how[3] * sin(TAU * 5.3 * t) * minf(1.0, t * 2.5))
			if phase >= 2048.0:
				phase = fmod(phase, 2048.0)
			var at := int(phase)
			var loud := minf(1.0, float(i) / attack)
			if i > held:
				loud *= 1.0 - float(i - held) / release
			out[i] += lerpf(table[at], table[at + 1], phase - at) * loud * loud / players.size()
	return out


func _soften(out: PackedFloat32Array, first: int, last: int) -> void:
	for i in mini(first, out.size()):
		out[i] *= float(i) / first
	for i in mini(last, out.size()):
		out[out.size() - 1 - i] *= float(i) / last


## Filtered noise that dies away.
func _noise(secs: float, low: float, high: float, fade: float, gain: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var a := 1.0 - exp(-TAU * high / RATE)
	var b := 1.0 - exp(-TAU * low / RATE)
	var slow := 0.0
	var slower := 0.0
	for i in out.size():
		slow += (_rng.randf_range(-1.0, 1.0) - slow) * a
		slower += (slow - slower) * b
		out[i] = (slow - slower) * gain * exp(-i / (fade * RATE))
	_soften(out, 12, 200)
	return out


func _sweep(secs: float, from: float, to: float, drop: float, fade: float, gain: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += TAU * (to + (from - to) * exp(-t / drop)) / RATE
		out[i] = sin(phase) * gain * exp(-t / fade)
	_soften(out, 16, 400)
	return out


func _both(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	if b.size() > a.size():
		return _both(b, a)
	for i in b.size():
		a[i] += b[i]
	return a


func _hit(which: String) -> PackedFloat32Array:
	match which:
		"kick":
			return _both(_sweep(0.35, 150, 52, 0.03, 0.11, 1.0), _noise(0.02, 800, 4000, 0.005, 0.25))
		"boom":
			return _both(_sweep(0.9, 120, 46, 0.05, 0.28, 1.2), _noise(0.3, 80, 900, 0.06, 0.8))
		"tom":
			return _both(_sweep(0.5, 190, 98, 0.05, 0.14, 0.9), _noise(0.08, 200, 1800, 0.02, 0.4))
		"snare":
			return _both(_noise(0.25, 700, 8000, 0.06, 1.0), _sweep(0.15, 260, 180, 0.02, 0.05, 0.6))
		"rim":
			return _both(_sweep(0.06, 1750, 1650, 0.01, 0.012, 0.7), _noise(0.03, 1500, 7000, 0.006, 0.5))
		"clap":
			var out := _noise(0.25, 900, 5000, 0.05, 1.0)
			var early := _noise(0.02, 900, 5000, 0.006, 0.9)
			for k in 2:
				for i in early.size():
					out[i + k * 340] += early[i]
			return out
		"brush":
			return _noise(0.22, 2500, 9000, 0.07, 0.9)
		"shaker":
			return _noise(0.09, 5000, 13000, 0.022, 1.3)
		"hat":
			return _noise(0.07, 7500, 15000, 0.014, 1.6)
		"block":
			return _sweep(0.12, 930, 900, 0.01, 0.022, 0.8)
		"clave":
			return _sweep(0.12, 2450, 2440, 0.01, 0.025, 0.6)
		"bells":
			# A fistful of sleigh bells.
			var out := _noise(0.3, 6000, 14000, 0.05, 0.7)
			for f in [4200.0, 5100.0, 6250.0, 7300.0, 8700.0]:
				out = _both(out, _sweep(0.35, f, f, 0.1, _rng.randf_range(0.05, 0.1), 0.14))
			return out
		"cymbal":
			return _noise(1.8, 4500, 14000, 0.45, 1.0)
		"rise":
			var out := _noise(2.0, 2500, 11000, 99.0, 0.8)
			for i in out.size():
				out[i] *= pow(float(i) / out.size(), 2.5)
			_soften(out, 10, 1200)
			return out
	push_error("No drum called " + which)
	return PackedFloat32Array()


## Echo from a garden-sized room. Goes round the tape twice, so that the start
## already has the end's echo in it.
func mix() -> void:
	for side in 2:
		var tape := left if side == 0 else right
		var lines := []
		for length in [1187, 1361, 1523, 1693]:
			var line := PackedFloat32Array()
			line.resize(length + side * 31)
			lines.append(line)
		var wet := PackedFloat32Array()
		wet.resize(count)
		for line in lines:
			var at := 0
			var dull := 0.0
			for lap in 2:
				for i in count:
					var was: float = line[at]
					dull += (was - dull) * 0.45
					line[at] = _room[i] + dull * 0.8
					if lap == 1:
						wet[i] += was
					at += 1
					if at == line.size():
						at = 0
		for length in [401, 131]:
			var line := PackedFloat32Array()
			line.resize(length + side * 7)
			var at := 0
			var source := wet.duplicate()
			for lap in 2:
				for i in count:
					var was: float = line[at]
					var value: float = source[i] + was * 0.5
					line[at] = value
					if lap == 1:
						wet[i] = was - value * 0.5
					at += 1
					if at == line.size():
						at = 0
		for i in count:
			tape[i] += wet[i] * 0.3
		if side == 0:
			left = tape
		else:
			right = tape
