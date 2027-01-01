extends RefCounted
## The music: a piece for each season, and a second for winter. They go round
## for ever.
## Every piece is played by two groups at once. "calm" is the tune and a light
## beat, for exploring. "battle" is big drums and low strings in the same key,
## faded in on top when a camp or a boss is being fought.
##
## Most go A, A again with more players, B with a new lead, then a thinner C
## that builds back into A. The two winter pieces are in three and have their
## own arrangers below.

const Band = preload("res://tools/band.gd")

const PIECES := {
	# Bright and busy, like everything growing at once. Flute and pizzicato.
	"spring": {"bpm": 126.0, "swing": 0.0,
		"chords": "D A Bm G D A G A  D A Bm G D A G A  Bm G D A Bm G Em A  G A D Bm G A D A",
		"a": "F#5:.5 A5:.5 D6:1 A5:.5 F#5:.5 A5:1 | E5:.5 A5:.5 C#6:1 B5:.5 A5:.5 E5:1 | D5:.5 F#5:.5 B5:1 A5:.5 F#5:.5 D5:1 | G5:1 B5:.5 A5:.5 G5:1 r:1 | F#5:.5 A5:.5 D6:1 A5:.5 F#5:.5 A5:1 | C#6:1 B5:.5 A5:.5 E5:1 C#6:1 | B5:.75 B5:.25 D6:1 B5:.5 A5:.5 G5:1 | A5:2 r:2",
		"b": "B4:.5 D5:.5 F#5:.5 B5:1 A5:.5 F#5:1 | G5:.5 F#5:.5 D5:1 B4:1 D5:1 | A4:.5 D5:.5 F#5:.5 A5:1 F#5:.5 D5:1 | E5:1.5 C#5:.5 E5:1 r:1 | B4:.5 D5:.5 F#5:.5 B5:1 A5:.5 F#5:1 | G5:.5 A5:.5 B5:1 D6:1 B5:1 | G5:1 E5:1 B5:1 G5:1 | A5:1.5 B5:.5 C#6:1 r:1",
		"c": "B5:3 r:1 | C#6:2 E6:2 | D6:3 r:1 | r:4 | B5:2 D6:2 | C#6:2 A5:2 | F#5:3 r:1 | r:4",
		"lead": "flute", "second": "marimba", "comp": "pizzicato", "bed": "pad"},
	# Lazy and sunny, with a bounce in it. Steel pan, guitar and claves.
	"summer": {"bpm": 112.0, "swing": 0.0,
		"chords": "G C G D G C D G  G C G D G C D G  Em C G D Em C Am D  C D G Em C D G D",
		"a": "D5:.75 G5:.75 B5:.5 A5:1 G5:1 | E5:.75 G5:.75 C6:.5 B5:1 G5:1 | D5:.75 G5:.75 B5:.5 D6:1 B5:1 | A5:1.5 F#5:.5 A5:1 r:1 | D5:.75 G5:.75 B5:.5 A5:1 G5:1 | C6:.75 B5:.75 A5:.5 G5:1 E5:1 | F#5:.75 A5:.75 D6:.5 C6:1 A5:1 | G5:2 r:2",
		"b": "B4:1.5 G4:.5 E4:1 G4:1 | E4:1.5 G4:.5 C5:1 r:1 | D5:1.5 B4:.5 G4:1 B4:1 | A4:2 r:1 F#4:.5 G4:.5 | B4:1.5 G4:.5 E4:1 G4:1 | C5:1.5 B4:.5 G4:1 E4:1 | A4:1 C5:1 E5:1 C5:1 | D5:2 r:2",
		"c": "E5:1.5 G5:2 r:.5 | F#5:1.5 A5:2 r:.5 | G5:1.5 B5:2 r:.5 | r:4 | E5:1.5 G5:2 r:.5 | F#5:1.5 A5:2 r:.5 | B5:3 r:1 | r:4",
		"lead": "pan", "second": "guitar", "comp": "guitar", "bed": "pad"},
	# A monster party in a crypt: rattling xylophone bones, a twangy guitar, a
	# spooky organ on the off-beat, and everybody dancing.
	"autumn": {"bpm": 146.0, "swing": 0.12,
		"chords": "Em Em C B Em Em C B  Em Em C B Em Em C B  Am Am Em Em F# F# B B  Em G A C Em G B B",
		"a": "E5:.5 E5:.5 B5:.5 G5:.5 E5:.5 G5:.5 B5:1 | r:.5 B5:.5 E6:.5 B5:.5 G5:1 E5:1 | C5:.5 E5:.5 G5:.5 C6:1 G5:.5 E5:1 | D#5:.5 F#5:.5 B5:1 r:2 | E5:.5 E5:.5 B5:.5 G5:.5 E5:.5 G5:.5 B5:1 | r:.5 E6:.5 G6:.5 E6:.5 B5:1 G5:1 | E6:.5 C6:.5 G5:.5 E5:.5 C6:1 G5:1 | F#5:.5 A5:.5 B5:1 D#6:1 r:1",
		"b": "A4:1 C5:.5 E5:1 C5:.5 A4:1 | C5:1 E5:1 A5:2 | G4:1 B4:.5 E5:1 B4:.5 G4:1 | B4:1 E5:1 G5:2 | F#4:1 A#4:.5 C#5:1 A#4:.5 F#4:1 | A#4:1 C#5:1 F#5:2 | D#5:1 F#5:1 B5:1 A5:1 | F#5:1 D#5:1 B4:2",
		"c": "E4:.5 r:.5 G4:.5 r:.5 B4:1 r:1 | D4:.5 r:.5 G4:.5 r:.5 B4:1 r:1 | E4:.5 r:.5 A4:.5 r:.5 C#5:1 r:1 | G4:.5 r:.5 C5:.5 r:.5 E5:1 r:1 | E5:.5 r:.5 B4:.5 r:.5 G4:1 r:1 | G5:.5 r:.5 D5:.5 r:.5 B4:1 r:1 | B4:.5 D#5:.5 F#5:.5 A5:.5 B5:1 F#5:1 | D#5:.5 F#5:.5 B5:.5 D#6:.5 F#6:1 r:1",
		"lead": "xylophone", "second": "twang", "comp": "organ", "bed": "choir"},
	# Carol of the Bells, from the tune Mykola Leontovych wrote down in 1916. The
	# same four notes never stop, while everything else piles up round them.
	"winter": {"bpm": 168.0, "swing": 0.0, "beats": 3, "bars": 64,
		"chords": "Gm Gm Gm Gm  Gm A# D# Gm  Gm A# D# Gm  Gm Dm D#maj7 Gm  Cm Gm Cm Gm  Cm Gm Cm Gm  D Gm D Gm  D Gm D Gm  Gm A# D# Gm  Gm A# D# Gm  Gm Dm D#maj7 Gm  Cm Gm Cm Gm  Cm Gm Cm Gm  D Gm D Gm  Gm A# D# Gm  Gm Gm Gm Gm",
		"plan": "low low low high pound pound run run low low high pound pound run low low",
		"low": "A#4:1 A4:.5 A#4:.5 G4:1 | A#4:1 A4:.5 A#4:.5 G4:1 | A#4:1 A4:.5 A#4:.5 G4:1 | A#4:1 A4:.5 A#4:.5 G4:1",
		"high": "D5:1 C5:.5 D5:.5 A#4:1 | D5:1 C5:.5 D5:.5 A#4:1 | D5:1 C5:.5 D5:.5 A#4:1 | D5:1 C5:.5 D5:.5 A#4:1",
		"pound": "G5:1 G5:.5 G5:.5 F5:.5 D#5:.5 | D5:1 D5:.5 D5:.5 C5:.5 A#4:.5 | C5:1 C5:.5 C5:.5 D5:.5 C5:.5 | G4:1 G4:.5 G4:.5 G4:1",
		"run": "D4:.5 E4:.5 F#4:.5 G4:.5 A4:.5 A#4:.5 | C5:1 A#4:2 | D4:.5 E4:.5 F#4:.5 G4:.5 A4:.5 A#4:.5 | C5:1 A#4:2"},
	# Snow past the window: a slow jazz waltz for piano, bass and brushes.
	"snowfall": {"bpm": 108.0, "swing": 0.14, "beats": 3, "bars": 32,
		"chords": "A#maj7 Gm7 Cm7 F7 Dm7 Gm7 Cm7 F7  D#maj7 D#m A#maj7 G7 Cm7 F7 A#maj7 F7  D#maj7 Dm7 Cm7 A#maj7 D#maj7 Dm7 C7 F7  A#maj7 Gm7 D#maj7 D#m A#maj7 Cm7 F7 A#maj7",
		"tune": "F4:1 A4:1 C5:1 | D5:2 A#4:1 | G4:1 A#4:1 D5:1 | C5:2 A4:1 | F5:1.5 D5:.5 C5:1 | D5:2 A#4:1 | D#5:1 D5:1 C5:1 | A4:2 r:1 | G4:1 A#4:1 D5:1 | D#5:2 F#5:1 | F5:1.5 D5:.5 A#4:1 | B4:2 D5:1 | D#5:1 G5:1 F5:1 | D#5:1 C5:1 A4:1 | A#4:3 | r:3 | G5:2 F5:.5 D#5:.5 | F5:2 D5:1 | D#5:2 D5:.5 C5:.5 | D5:3 | G5:2 A#5:1 | A5:1 F5:1 D5:1 | E5:2 G5:1 | F5:1.5 D#5:.5 C5:1 | F4:1 A4:1 C5:1 | D5:2 A#4:1 | G4:1 A#4:1 D5:1 | D#5:2 F#5:1 | F5:1.5 D5:.5 A#4:1 | D#5:1 D5:1 C5:1 | A4:1 C5:1 D#5:1 | D5:3"},
}

const BASS := {"spring": "x.....x.x...x...", "summer": "x.....x.....x...", "autumn": "x...x...x...x..."}
const COMP := {"spring": "..x...x...x...x.", "summer": "..x..x....x..x..", "autumn": "..x...x...x...x."}


static func chords(season: String) -> PackedStringArray:
	return PIECES[season].chords.split(" ", false)


## The tune bar by bar: [notes, chord] for the whole piece.
static func bars(season: String) -> Array:
	var piece: Dictionary = PIECES[season]
	var lines := PackedStringArray()
	if piece.has("plan"):
		for part in piece.plan.split(" ", false):
			lines.append_array(piece[part].split("|"))
	elif piece.has("tune"):
		lines = piece.tune.split("|")
	else:
		for part in ["a", "a", "b", "c"]:
			lines.append_array(piece[part].split("|"))
	var names := chords(season)
	var out := []
	for i in lines.size():
		out.append([lines[i], names[i] if i < names.size() else ""])
	return out


static func calm(season: String) -> Band:
	if season == "winter":
		return _carol_calm()
	if season == "snowfall":
		return _snowfall_calm()
	var piece: Dictionary = PIECES[season]
	var band := Band.new(piece.bpm, 32, hash(season))
	band.swing = piece.swing
	var names := chords(season)
	var a: PackedStringArray = piece.a.split("|")
	var b: PackedStringArray = piece.b.split("|")
	var c: PackedStringArray = piece.c.split("|")
	for bar in 32:
		var at := bar * 4.0
		var part := bar / 8
		var i := bar % 8
		# The tune.
		match part:
			0:
				band.tune(piece.lead, at, a[i], 0.24, 0.1, 0.3)
			1:
				band.tune(piece.lead, at, a[i], 0.24, 0.1, 0.3)
				# A friend joins in an octave below.
				band.tune("twang" if season == "autumn" else piece.comp, at, a[i], 0.13, -0.35, 0.3, -12)
			2:
				band.tune(piece.second, at, b[i], 0.24, -0.1, 0.35)
				if season != "summer" and i % 2 == 1:
					_twinkle(band, piece.lead, names[bar], at, 0.1)
			3:
				band.tune({"spring": "flute", "summer": "pan", "autumn": "theremin"}[season], at, c[i], 0.2, 0.1, 0.4)
		# The bass and the chords.
		var low := Band.root(names[bar], 38)
		for step in 16:
			if BASS[season][step] == "x":
				var fifth: bool = step >= 8 and season in ["autumn", "summer", "spring"]
				band.play("bass", low + (7 if fifth and low < 45 else (-5 if fifth else 0)), at + step * 0.25, 1.0, 0.3 if part < 3 else 0.22, 0.0, 0.06)
			if COMP[season][step] == "x" and not (part == 3 and i < 4):
				var notes := Band.chord(names[bar], 57)
				for k in 3:
					band.play(piece.comp, notes[k], at + step * 0.25 + k * 0.012, 0.4, 0.085 if piece.comp != "organ" else 0.04, -0.45 + k * 0.1, 0.2)
		for note in Band.chord(names[bar], 55):
			band.play(piece.bed, note, at, 3.9, 0.035 if part == 0 else 0.05, 0.3 if note % 2 == 0 else -0.3, 0.5)
		_calm_drums(band, season, bar, part, i)
	band.mix()
	return band


static func _twinkle(band: Band, who: String, name: String, at: float, gain: float) -> void:
	var notes := Band.chord(name, 72)
	for k in 4:
		band.play(who, notes[[0, 1, 2, 1][k]], at + 2.0 + k * 0.5, 0.4, gain, 0.45, 0.4)


static func _calm_drums(band: Band, season: String, bar: int, part: int, i: int) -> void:
	var thin := part == 3 and i < 4
	match season:
		"spring":
			band.drum("shaker", bar, "o.x.o.x.o.x.o.xo", 0.1, 0.4)
			if not thin:
				band.drum("kick", bar, "x.......x.......", 0.34)
				band.drum("rim", bar, "....x.......x..o", 0.14, -0.2)
			if part in [1, 2]:
				band.drum("block", bar, "..x..x....x..x..", 0.07, 0.5)
		"summer":
			band.drum("clave", bar, "x..x..x...x.x..." if bar % 2 == 0 else "..x.x...x..x..x.", 0.07, 0.45)
			band.drum("shaker", bar, "x.ox.ox.x.ox.ox.", 0.08, -0.4)
			if not thin:
				band.drum("kick", bar, "x.....x.x.......", 0.34)
				band.drum("clap", bar, "....x.......x...", 0.09, 0.1, 0.3)
			if part > 0:
				band.drum("tom", bar, "............x.xo", 0.1, -0.3)
		"autumn":
			# Claps, bones, and a beat to dance to.
			band.drum("clave", bar, "..o..o....o..o..", 0.07, 0.5)
			band.drum("hat", bar, "x.o.x.o.x.o.x.o.", 0.05, 0.35)
			if not thin:
				band.drum("kick", bar, "x...x...x...x...", 0.3)
				band.drum("clap", bar, "....x.......x...", 0.12, -0.1, 0.3)
			if part in [1, 2]:
				band.drum("block", bar, "x..x..x...x.x...", 0.09, -0.5)
	# Little fills lead from one part to the next.
	if i == 7:
		band.drum("tom", bar, "........x.x.xxxx" if part == 3 else "............x.xx", 0.13, -0.2, 0.2)
		if part == 3:
			band.drum("rise", bar, "x...............", 0.07, 0.0, 0.2)


static func battle(season: String) -> Band:
	if PIECES[season].get("beats", 4) == 3:
		return _battle_in_three(season)
	var piece: Dictionary = PIECES[season]
	var band := Band.new(piece.bpm, 32, hash(season) + 1)
	band.swing = piece.swing
	var names := chords(season)
	for bar in 32:
		var at := bar * 4.0
		var i := bar % 8
		var big := bar / 8 in [1, 2]
		var low := Band.root(names[bar], 38)
		var notes := Band.chord(names[bar], 50)
		# Low strings never stop moving.
		for step in 8:
			band.play("drive", low + (12 if step % 4 == 3 else 0), at + step * 0.5, 0.36, 0.2 if step % 2 == 0 else 0.14, -0.1, 0.1)
		for step in 16:
			if "x.xxx.xxx.xxx.xx"[step] == "x":
				band.play("stab", notes[[0, 2, 1, 2][step % 4]], at + step * 0.25, 0.18, 0.1 if step % 4 == 0 else 0.065, 0.35, 0.2)
		if big:
			for note in Band.chord(names[bar], 57):
				band.play("brass", note, at, 0.45, 0.075, -0.25, 0.35)
				band.play("brass", note, at + 1.5, 0.3, 0.06, -0.25, 0.35)
		elif i % 4 == 3:
			for note in Band.chord(names[bar], 57):
				band.play("brass", note, at, 2.6, 0.05, -0.25, 0.4)
		band.drum("boom", bar, "x.....x...x....." if bar % 2 == 0 else "x.....x...x.x...", 0.36, 0.0, 0.15)
		band.drum("snare", bar, "....x.......x..." if i != 7 else "....x...x.x.xxxx", 0.2, 0.1, 0.25)
		band.drum("tom", bar, "..o..x....o..x.o", 0.16, -0.35, 0.2)
		band.drum("hat", bar, "x.xox.xox.xox.xo", 0.06, 0.4)
		if i == 0:
			band.drum("cymbal", bar, "x...............", 0.1, 0.2, 0.3)
	band.mix()
	return band


static func _carol_calm() -> Band:
	var piece: Dictionary = PIECES.winter
	var band := Band.new(piece.bpm, piece.bars, 1916, 3)
	var lines := bars("winter")
	var plan: PackedStringArray = piece.plan.split(" ", false)
	for bar in lines.size():
		var at := bar * 3.0
		var four := bar / 4
		var part := plan[four]
		var name: String = lines[bar][1]
		var thin: bool = four in [0, 15]
		# The four notes: a celesta, joined by chimes once it gets going.
		var lead := "celesta" if part in ["low", "high"] else "strings"
		band.tune(lead, at, lines[bar][0], 0.26 if lead == "celesta" else 0.15, 0.1, 0.35)
		if lead == "strings":
			band.tune("celesta", at, lines[bar][0], 0.16, 0.3, 0.35, 12)
			# The bells themselves go on underneath.
			band.tune("pizzicato", at, piece.low.split("|")[0] if name == "Gm" else "r:3", 0.08, -0.4, 0.3)
		elif four in [8, 9, 10]:
			band.tune("pizzicato", at, lines[bar][0], 0.14, -0.35, 0.3)
			band.tune("celesta", at, lines[bar][0], 0.1, 0.45, 0.4, 12)
		if not thin:
			band.play("bass", Band.root(name, 38), at, 2.0, 0.3, 0.0, 0.08)
			band.play("chime", Band.root(name, 62), at, 2.5, 0.07, -0.3, 0.5)
			for note in Band.chord(name, 55):
				band.play("choir", note, at, 2.9, 0.045 if four < 4 else 0.06, 0.35 if note % 2 == 0 else -0.35, 0.5)
			band.drum("bells", bar, "x...x.o.x...", 0.07, 0.35, 0.2)
			if four >= 2:
				band.drum("kick", bar, "x...........", 0.3)
				band.drum("rim", bar, "....x...x...", 0.08, -0.2)
		else:
			band.drum("bells", bar, "x...........", 0.06, 0.35, 0.2)
		if bar in [31, 55]:
			band.drum("tom", bar, "x.x.x.x.xxxx", 0.12, -0.2, 0.2)
	band.mix()
	return band


static func _snowfall_calm() -> Band:
	var piece: Dictionary = PIECES.snowfall
	var band := Band.new(piece.bpm, piece.bars, 24, 3)
	band.swing = piece.swing
	var lines := bars("snowfall")
	for bar in lines.size():
		var at := bar * 3.0
		var name: String = lines[bar][1]
		var middle := bar / 8 == 2
		band.tune("celesta" if middle else "piano", at, lines[bar][0], 0.26, 0.1, 0.35)
		if middle:
			band.tune("piano", at, lines[bar][0], 0.12, 0.0, 0.3, -12)
		# A walking bass, and the left hand answering on two and three.
		var low := Band.root(name, 36)
		var notes := Band.chord(name, 53)
		band.play("bass", low, at, 1.6, 0.34, 0.0, 0.06)
		if bar % 2 == 1:
			band.play("bass", low + 7 if low < 43 else low - 5, at + 2.0, 0.9, 0.24, 0.0, 0.06)
		for k in notes.size():
			band.play("piano", notes[k], at + 1.0 + k * 0.015, 0.8, 0.085, -0.35, 0.25)
			if bar % 2 == 0:
				band.play("piano", notes[k], at + 2.5, 0.4, 0.055, -0.35, 0.25)
			band.play("pad", notes[k], at, 2.9, 0.03, 0.3 if k % 2 == 0 else -0.3, 0.5)
		band.drum("brush", bar, "o...x...x.o.", 0.1, 0.25, 0.15)
		band.drum("hat", bar, "....x.......", 0.05, 0.4)
		band.drum("kick", bar, "x...........", 0.2)
		if bar % 4 == 3:
			band.drum("bells", bar, "........x...", 0.06, 0.4, 0.3)
	band.mix()
	return band


static func _battle_in_three(season: String) -> Band:
	var piece: Dictionary = PIECES[season]
	var band := Band.new(piece.bpm, piece.bars, hash(season) + 1, 3)
	band.swing = piece.swing
	var names := chords(season)
	for bar in names.size():
		var at := bar * 3.0
		var low := Band.root(names[bar], 38)
		var notes := Band.chord(names[bar], 50)
		var big: bool = bar % 32 >= 12
		for step in 6:
			band.play("drive", low + (12 if step == 5 else 0), at + step * 0.5, 0.36, 0.2 if step % 2 == 0 else 0.14, -0.1, 0.1)
			band.play("stab", notes[[0, 2, 1, 2, 1, 2][step]], at + step * 0.5, 0.3, 0.1 if step == 0 else 0.07, 0.35, 0.2)
		if big or bar % 4 == 0:
			for note in Band.chord(names[bar], 57):
				band.play("brass", note, at, 1.4 if big else 2.6, 0.06, -0.25, 0.35)
		band.drum("boom", bar, "x.......x..." if bar % 2 == 0 else "x.....x.x...", 0.36, 0.0, 0.15)
		band.drum("snare", bar, "....x...x..." if bar % 8 != 7 else "x.x.x.x.xxxx", 0.16, 0.1, 0.25)
		band.drum("tom", bar, "..o...x...xo", 0.16, -0.35, 0.2)
		band.drum("hat", bar, "x.o.x.o.x.o.", 0.06, 0.4)
		if bar % 16 == 0:
			band.drum("cymbal", bar, "x...........", 0.1, 0.2, 0.3)
	band.mix()
	return band
