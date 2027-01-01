extends SceneTree
## Plays and records the music in tools/score.gd into music/, and checks it.
## godot --headless --path . --script res://tools/make_music.gd -- spring
## With no piece named, makes them all. Add --listen to also save a plain
## .wav of each, calm first and then with the battle layer, in the temp folder.

const Score = preload("res://tools/score.gd")
const Band = preload("res://tools/band.gd")

# The start is played again after the end, and the loop jumps between the two
# copies. A loop that ends on the last sample clicks, as the engine blends that
# sample with the silence behind it. One packed frame is 5120 samples.
const EXTRA := 5120

const LOUDNESS := -21.0  # dB, average of the calm layer


func _initialize() -> void:
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(word: String) -> bool: return Score.PIECES.has(word))
	DirAccess.make_dir_absolute("res://music")
	for season in Score.PIECES:
		if only.is_empty() or season in only:
			_record(season)
	quit()


func _record(season: String) -> void:
	_proofread(season)
	var calm := Score.calm(season)
	var battle := Score.battle(season)
	var gain := db_to_linear(LOUDNESS) / _average(calm.left, calm.right)
	# The battle layer matters most when it arrives, so it is as loud as the calm one.
	var push := _average(calm.left, calm.right) / _average(battle.left, battle.right) * 1.05
	for i in battle.count:
		battle.left[i] *= push
		battle.right[i] *= push
	var both := [calm.left.duplicate(), calm.right.duplicate()]
	for i in calm.count:
		both[0][i] += battle.left[i]
		both[1][i] += battle.right[i]
	var peak := 0.0
	for side in both:
		for value in side:
			peak = maxf(peak, absf(value))
	gain = minf(gain, 0.92 / peak)
	for band in [calm, battle]:
		var name: String = "calm" if band == calm else "battle"
		var wav := _wav(band.left, band.right, gain)
		var error := ResourceSaver.save(wav, "res://music/%s_%s.res" % [season, name], ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("Could not save " + season)
		print("%s %s: %.2f s, average %.1f dB, join %.4f against %.4f elsewhere" % [season, name, float(band.count) / Band.RATE,
				linear_to_db(_average(band.left, band.right) * gain), _step(band.left, band.count - 1) * gain, _usual_step(band.left) * gain])
	print("%s together: peak %.2f, average %.1f dB" % [season, peak * gain, linear_to_db(_average(both[0], both[1]) * gain)])
	if OS.get_cmdline_user_args().has("--listen"):
		_bytes(calm.left, calm.right, gain).save_to_wav(OS.get_environment("TEMP") + "/%s_calm.wav" % season)
		_bytes(both[0], both[1], gain).save_to_wav(OS.get_environment("TEMP") + "/%s_full.wav" % season)


## Reads the score for mistakes: bars that don't add up, and long notes on the
## beat that clash with the chord under them.
func _proofread(season: String) -> void:
	var piece: Dictionary = Score.PIECES[season]
	var beats_due: int = piece.get("beats", 4)
	var bars := Score.bars(season)
	if bars.size() != Score.chords(season).size() or bars.size() != piece.get("bars", 32):
		push_error("%s has %d bars of tune and %d chords" % [season, bars.size(), Score.chords(season).size()])
	var fits := 0
	var all := 0
	for i in bars.size():
		var at := 0.0
		var chord := Band.chord(bars[i][1], 0).map(func(n: int) -> int: return n % 12)
		for word in bars[i][0].split(" ", false):
			var beats := float(word.get_slice(":", 1))
			if not word.begins_with("r"):
				var inside: bool = Band.pitch(word.get_slice(":", 0)) % 12 in chord
				all += 1
				fits += int(inside)
				if not inside and beats >= 1.0 and at == 0.0:
					print("  %s bar %d: %s over %s" % [season, i + 1, word, bars[i][1]])
			at += beats
		if not is_equal_approx(at, beats_due):
			push_error("%s bar %d lasts %.2f beats" % [season, i + 1, at])
	print("%s: %d of %d notes are in their chord" % [season, fits, all])


func _average(l: PackedFloat32Array, r: PackedFloat32Array) -> float:
	var sum := 0.0
	for i in l.size():
		sum += l[i] * l[i] + r[i] * r[i]
	return sqrt(sum / l.size() / 2.0)


## How far the wave jumps from one sample to the next, going round at the end.
func _step(tape: PackedFloat32Array, i: int) -> float:
	return absf(tape[(i + 1) % tape.size()] - tape[i])


func _usual_step(tape: PackedFloat32Array) -> float:
	var sum := 0.0
	for i in range(0, tape.size(), 7):
		sum += _step(tape, i)
	return sum / (tape.size() / 7.0)


func _bytes(l: PackedFloat32Array, r: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(l.size() * 4)
	for i in l.size():
		data.encode_s16(i * 4, int(clampf(l[i] * gain, -1.0, 1.0) * 32767.0))
		data.encode_s16(i * 4 + 2, int(clampf(r[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = Band.RATE
	stream.stereo = true
	stream.data = data
	return stream


## Packed to a fifth of the size, and set to go round.
func _wav(l: PackedFloat32Array, r: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var plain := OS.get_environment("TEMP") + "/bryce_music_%d.wav" % OS.get_process_id()
	var count := l.size()
	_bytes(l + l.slice(0, EXTRA * 2), r + r.slice(0, EXTRA * 2), gain).save_to_wav(plain)
	var stream := AudioStreamWAV.load_from_file(plain, {"compress/mode": 2})
	DirAccess.remove_absolute(plain)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = EXTRA
	stream.loop_end = count + EXTRA
	return stream
