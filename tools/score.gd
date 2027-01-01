extends RefCounted
## The music: one piece for each season, 32 bars that go round for ever.
## Every piece is played by two groups at once. "calm" is the tune and a light
## beat, for exploring. "battle" is big drums and low strings in the same key,
## faded in on top when a camp or a boss is being fought.
##
## Form: A, A again with more players, B with a new lead, then a thinner C that
## builds back into A.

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
	# A skeleton dance: bones, clarinet and a theremin out in the dark.
	"autumn": {"bpm": 118.0, "swing": 0.1,
		"chords": "Dm Dm Gm A Dm A# A Dm  Dm Dm Gm A Dm A# A Dm  Gm Dm A Dm Gm Dm A# A  Dm C A# A Dm C A# A",
		"a": "D5:.5 F5:.5 A5:.5 F5:.5 D5:.5 F5:.5 A5:1 | A5:.5 G#5:.5 A5:.5 F5:.5 D5:1 r:1 | G5:.5 A#5:.5 D6:.5 A#5:.5 G5:.5 A#5:.5 D6:1 | C#6:.5 A5:.5 E5:.5 G5:.5 A5:1 r:1 | D5:.5 F5:.5 A5:.5 F5:.5 D5:.5 F5:.5 A5:1 | D6:.5 A#5:.5 F5:.5 A#5:.5 D6:1 F6:1 | E6:.5 C#6:.5 A5:.5 G5:.5 E5:1 C#5:1 | D5:1 A5:1 D5:1 r:1",
		"b": "D5:2 A#5:2 | A5:3 r:1 | G5:1 E5:1 C#5:2 | D5:3 r:1 | A#5:2 D6:2 | A5:2 F5:2 | F5:1 A#5:1 D6:2 | C#6:3 r:1",
		"c": "D4:.5 r:.5 F4:.5 r:.5 A4:1 r:1 | C4:.5 r:.5 E4:.5 r:.5 G4:1 r:1 | A#3:.5 r:.5 D4:.5 r:.5 F4:1 r:1 | A3:.5 r:.5 C#4:.5 r:.5 E4:1 r:1 | D4:.5 r:.5 F4:.5 r:.5 A4:1 r:1 | C4:.5 r:.5 E4:.5 r:.5 G4:1 r:1 | A#4:1 A4:1 G4:1 F4:1 | E4:2 r:2",
		"lead": "xylophone", "second": "theremin", "comp": "pizzicato", "bed": "choir"},
	# Cold, quick and glittering. Celesta, sleigh bells and strings.
	"winter": {"bpm": 128.0, "swing": 0.0,
		"chords": "Em C G D Em C Am B  Em C G D Em C Am B  C D Em Em C D G B  Am Em Am Em C G Am B",
		"a": "E5:.5 G5:.5 B5:.5 E6:1 B5:.5 G5:1 | C5:.5 E5:.5 G5:.5 C6:1 G5:.5 E5:1 | D5:.5 G5:.5 B5:.5 D6:1 B5:.5 G5:1 | F#5:.5 A5:.5 D6:1 A5:1 r:1 | E5:.5 G5:.5 B5:.5 E6:1 B5:.5 G5:1 | C6:1 B5:.5 G5:.5 E5:1 G5:1 | A5:.5 C6:.5 E6:1 C6:.5 B5:.5 A5:1 | B5:1.5 A5:.5 F#5:1 D#5:1",
		"b": "E5:2 G5:2 | F#5:2 A5:2 | B5:3 A5:1 | G5:3 r:1 | E5:2 G5:2 | A5:2 D6:2 | B5:3 r:1 | D#6:2 B5:2",
		"c": "C6:2 A5:2 | B5:3 r:1 | E6:2 C6:2 | B5:3 r:1 | G5:2 E5:2 | D5:2 G5:2 | A5:2 C6:2 | B5:2 D#6:2",
		"lead": "celesta", "second": "strings", "comp": "pizzicato", "bed": "choir"},
}

const BASS := {"spring": "x.....x.x...x...", "summer": "x.....x.....x...", "autumn": "x.......x.......", "winter": "x..x..x.x..x..x."}
const COMP := {"spring": "..x...x...x...x.", "summer": "..x..x....x..x..", "autumn": "....x.......x...", "winter": "x.x.x.x.x.x.x.x."}


static func chords(season: String) -> PackedStringArray:
	return PIECES[season].chords.split(" ", false)


static func calm(season: String) -> Band:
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
				band.tune(piece.comp, at, a[i], 0.13, -0.35, 0.3, -12)
			2:
				band.tune(piece.second, at, b[i], 0.24 if piece.second != "strings" else 0.16, -0.1, 0.35)
				if season != "summer" and i % 2 == 1:
					_twinkle(band, piece.lead, names[bar], at, 0.1)
			3:
				band.tune({"spring": "flute", "summer": "pan", "autumn": "clarinet", "winter": "celesta"}[season], at, c[i], 0.2, 0.1, 0.4)
		# The bass and the chords.
		var low := Band.root(names[bar], 38)
		for step in 16:
			if BASS[season][step] == "x":
				var fifth: bool = step >= 8 and season in ["autumn", "summer", "spring"]
				band.play("bass", low + (7 if fifth and low < 45 else (-5 if fifth else 0)), at + step * 0.25, 1.0, 0.3 if part < 3 else 0.22, 0.0, 0.06)
			if COMP[season][step] == "x" and not (part == 3 and i < 4 and season != "winter"):
				var notes := Band.chord(names[bar], 57)
				if season == "winter":
					band.play(piece.comp, notes[[0, 1, 2, 1][(step / 2) % 4]], at + step * 0.25, 0.4, 0.12, -0.4, 0.25)
				else:
					for k in 3:
						band.play(piece.comp, notes[k], at + step * 0.25 + k * 0.012, 0.4, 0.085, -0.45 + k * 0.1, 0.2)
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
			# A clock, and bones.
			band.drum("block", bar, "x.......o.......", 0.1, -0.5)
			band.drum("clave", bar, "....o.......o...", 0.06, 0.5)
			if not thin:
				band.drum("kick", bar, "x.......x.......", 0.32)
				band.drum("rim", bar, "....x..o....x...", 0.14, 0.2)
			if part in [1, 2]:
				band.drum("shaker", bar, "..x...x...x...x.", 0.09, 0.3)
		"winter":
			band.drum("bells", bar, "x...x...x...x..." if thin else "x.o.x.o.x.o.x.o.", 0.07, 0.35, 0.2)
			if not thin:
				band.drum("kick", bar, "x.......x.x.....", 0.34)
				band.drum("rim", bar, "....x.......x...", 0.1, -0.2)
	# Little fills lead from one part to the next.
	if i == 7:
		band.drum("tom", bar, "........x.x.xxxx" if part == 3 else "............x.xx", 0.13, -0.2, 0.2)
		if part == 3:
			band.drum("rise", bar, "x...............", 0.07, 0.0, 0.2)


static func battle(season: String) -> Band:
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
