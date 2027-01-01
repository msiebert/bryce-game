extends RefCounted
## Building blocks for making sounds out of materials: air, shell, wood, water,
## wings, throats and engines. Each call adds one layer to `buf`.

const RATE := 44100

var buf := PackedFloat32Array()
var rng := RandomNumberGenerator.new()


func _init(seconds: float, take: int) -> void:
	buf.resize(int(seconds * RATE))
	rng.seed = take


## A little random variation, so no two takes match.
func vary(value: float, share := 0.08) -> float:
	return value * rng.randf_range(1.0 - share, 1.0 + share)


static func shape(x: float, attack: float, curve: float) -> float:
	if x < attack:
		return x / attack
	return pow(maxf(0.0, 1.0 - (x - attack) / (1.0 - attack)), curve)


## Moving air, dust, leaves: noise through a band that slides from one pitch to
## another. `low` keeps the rumble under the band too. `flutter` beats it.
func air(at: float, secs: float, from: float, to: float, width: float, gain: float, attack := 0.3, curve := 2.0, low := 0.0, flutter := 0.0) -> void:
	var start := int(at * RATE)
	var count := mini(int(secs * RATE), buf.size() - start)
	var s1 := 0.0
	var s2 := 0.0
	var g := 0.0
	var k := 1.0 / width
	var a1 := 0.0
	var level := 0.0
	for i in count:
		if i % 16 == 0:
			var x := float(i) / (secs * RATE)
			g = tan(PI * clampf(from * pow(to / from, x), 20.0, 18000.0) / RATE)
			a1 = 1.0 / (1.0 + g * (g + k))
			level = shape(x, attack, curve) * gain
			if flutter > 0.0:
				level *= 0.55 + 0.45 * sin(TAU * flutter * i / RATE)
		var v3 := rng.randf_range(-1.0, 1.0) - s2
		var v1 := a1 * (s1 + g * v3)
		var v2 := s2 + g * v1
		s1 = 2.0 * v1 - s1
		s2 = 2.0 * v2 - s2
		buf[start + i] += (v1 * k + v2 * low) * level


## The weight of a hit: a low tone that drops fast.
func thump(at: float, from: float, to: float, secs: float, gain: float) -> void:
	var start := int(at * RATE)
	var phase := 0.0
	for i in mini(int(secs * RATE), buf.size() - start):
		var x := i / (secs * RATE)
		phase += TAU * (to + (from - to) * exp(-x * 9.0)) / RATE
		buf[start + i] += sin(phase) * exp(-x * 5.0) * minf(1.0, i / 60.0) * (1.0 - x) * gain


## Something solid being struck. Each mode is [frequency, seconds, strength].
func struck(at: float, modes: Array, gain: float, pitch := 1.0) -> void:
	var start := int(at * RATE)
	for mode in modes:
		var f: float = mode[0] * pitch * rng.randf_range(0.985, 1.015)
		if f > 17000.0:
			continue
		# A two-sample recurrence is far quicker than calling sin().
		var fade: float = exp(-6.9 / (mode[1] * RATE))
		var c: float = 2.0 * fade * cos(TAU * f / RATE)
		var y1: float = fade * sin(TAU * f / RATE) * mode[2] * gain
		var y2 := 0.0
		for i in mini(int(mode[1] * RATE), buf.size() - start):
			buf[start + i] += y1
			var y: float = c * y1 - fade * fade * y2
			y2 = y1
			y1 = y


const SHELL := [[1180.0, 0.035, 1.0], [1930.0, 0.03, 0.8], [2870.0, 0.022, 0.6], [4300.0, 0.015, 0.5], [620.0, 0.05, 0.7]]
const PLATE := [[410.0, 0.22, 0.8], [893.0, 0.2, 0.9], [1517.0, 0.16, 0.7], [2390.0, 0.11, 0.5], [3820.0, 0.07, 0.35]]
const WOOD := [[310.0, 0.09, 1.0], [742.0, 0.06, 0.7], [1290.0, 0.04, 0.4], [2250.0, 0.02, 0.3]]
const STONE := [[840.0, 0.05, 0.9], [1710.0, 0.045, 0.8], [2640.0, 0.03, 0.6], [5200.0, 0.015, 0.4]]
const ICE := [[2210.0, 0.25, 0.7], [3470.0, 0.3, 0.6], [5130.0, 0.22, 0.5], [7390.0, 0.16, 0.4], [9800.0, 0.1, 0.25]]
const METAL := [[327.0, 0.3, 0.7], [761.0, 0.35, 0.7], [1383.0, 0.3, 0.6], [2211.0, 0.25, 0.5], [3517.0, 0.18, 0.35]]


## Many tiny knocks: crunching shell, falling gravel, rustling leaves.
func bits(at: float, secs: float, count: int, kind: Array, low: float, high: float, gain: float, lean := 1.0) -> void:
	for i in count:
		var when := pow(rng.randf(), lean) * secs
		struck(at + when, kind, gain * rng.randf_range(0.25, 1.0) * (1.0 - 0.6 * when / secs), rng.randf_range(low, high))


## A thumb-piano note: wooden, warm and quick to fade.
func pluck(at: float, note: float, gain: float, secs := 0.7) -> void:
	struck(at, [[note, secs, 1.0], [note * 2.0, secs * 0.4, 0.18], [note * 5.4, secs * 0.12, 0.22], [note * 8.9, 0.03, 0.15]], gain)
	air(at, 0.012, 3000.0, 1500.0, 1.0, gain * 0.5, 0.1, 2.0)


## Drops and bubbles: short tones that bend upward as the bubble closes.
func drops(at: float, secs: float, count: int, low: float, high: float, gain: float, lean := 1.0) -> void:
	for n in count:
		var start := int((at + pow(rng.randf(), lean) * secs) * RATE)
		var f := rng.randf_range(low, high)
		var life := clampf(rng.randf_range(22.0, 40.0) / f, 0.02, 0.14)
		var loud := gain * rng.randf_range(0.35, 1.0)
		var phase := 0.0
		for i in mini(int(life * RATE), buf.size() - start):
			var x := i / (life * RATE)
			phase += TAU * f * (1.0 + 0.55 * x * x) / RATE
			buf[start + i] += sin(phase) * exp(-x * 4.5) * minf(1.0, i / 40.0) * (1.0 - x) * loud


## Beating wings, or anything that rasps: an uneven pulse wave with `tones`
## ([frequency, width, strength]) as the body it rings through. Used for
## throats and engines too. `rough` adds breath and wobble.
func rasp(at: float, secs: float, from: float, to: float, tones: Array, gain: float, rough := 0.15, attack := 0.15, curve := 1.5, bend := 1.0, pulse := 0.0) -> void:
	var start := int(at * RATE)
	var count := mini(int(secs * RATE), buf.size() - start)
	var phase := 0.0
	var wobble := 0.0
	var level := 0.0
	var step := 0.0
	var n := tones.size()
	var s1 := PackedFloat32Array()
	var s2 := PackedFloat32Array()
	var gs := PackedFloat32Array()
	var ks := PackedFloat32Array()
	var as1 := PackedFloat32Array()
	var loud := PackedFloat32Array()
	for tone in tones:
		s1.append(0.0)
		s2.append(0.0)
		var g := tan(PI * minf(tone[0], 16000.0) / RATE)
		var k: float = 1.0 / tone[1]
		gs.append(g)
		ks.append(k)
		as1.append(1.0 / (1.0 + g * (g + k)))
		loud.append(tone[2])
	for i in count:
		if i % 32 == 0:
			var x := float(i) / (secs * RATE)
			wobble = lerpf(wobble, rng.randf_range(-1.0, 1.0), 0.12)
			step = from * pow(to / from, pow(x, bend)) * (1.0 + wobble * rough * 0.6) / RATE
			level = shape(x, attack, curve) * gain
			if pulse > 0.0:
				level *= 0.5 + 0.5 * sin(TAU * pulse * i / RATE)
		phase += step
		if phase >= 1.0:
			phase -= 1.0
		var source := (1.0 - 2.0 * phase) * (1.0 - rough) + rng.randf_range(-1.0, 1.0) * rough
		var out := 0.0
		for t in n:
			var v3 := source - s2[t]
			var v1 := as1[t] * (s1[t] + gs[t] * v3)
			var v2 := s2[t] + gs[t] * v1
			s1[t] = 2.0 * v1 - s1[t]
			s2[t] = 2.0 * v2 - s2[t]
			out += v1 * ks[t] * loud[t]
		buf[start + i] += out * level


## Warms and thickens by rounding off the peaks.
func drive(amount: float) -> void:
	for i in buf.size():
		buf[i] = tanh(buf[i] * amount)


## Echoes off a fence and a house wall, duller each time.
func yard(mix: float, size := 1.0) -> void:
	var dry := buf.duplicate()
	for wall in [[0.031, 0.5], [0.047, 0.42], [0.073, 0.34], [0.109, 0.26], [0.163, 0.18], [0.241, 0.11]]:
		var back := int(wall[0] * size * RATE)
		var dull := 0.0
		for i in range(back, buf.size()):
			dull += (dry[i - back] - dull) * 0.3
			buf[i] += dull * wall[1] * mix


## Cleans up the ends and sets how loud the loudest 50 ms is, in decibels.
func finish(loudness: float) -> void:
	var last := 0.0
	var clean := 0.0
	for i in buf.size():  # no rumble too low to hear
		clean = 0.9955 * (clean + buf[i] - last)
		last = buf[i]
		buf[i] = clean
	var tail := mini(int(0.03 * RATE), buf.size() / 4)
	for i in tail:
		buf[buf.size() - 1 - i] *= float(i) / tail
	var window := int(0.05 * RATE)
	var most := 0.0
	var sum := 0.0
	var peak := 0.0
	for i in buf.size():
		sum += buf[i] * buf[i]
		if i >= window:
			sum -= buf[i - window] * buf[i - window]
		most = maxf(most, sum)
		peak = maxf(peak, absf(buf[i]))
	var gain := db_to_linear(loudness) / maxf(sqrt(most / window), 0.00001)
	# Very spiky sounds stop at the ceiling rather than clip.
	gain = minf(gain, 0.89 / maxf(peak, 0.00001))
	for i in buf.size():
		buf[i] *= gain


func to_stream() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
