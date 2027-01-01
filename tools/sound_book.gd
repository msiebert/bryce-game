extends RefCounted
## Every sound effect in the game: what it should sound like, and its recipe.
## Run tools/make_sounds.gd after changing one.

const Synth = preload("res://tools/synth.gd")

# How loud each kind of sound sits, in decibels (loudest 50 ms).
const QUIET := -27.0  # menus
const SOFT := -23.0  # pickups, light moves
const MID := -19.5  # hits, abilities
const BIG := -15.5  # slams, ultimates, bosses

# A pentatonic scale: any two of these sound good together.
const C5 := 523.25
const D5 := 587.33
const E5 := 659.25
const G5 := 783.99
const A5 := 880.0
const C6 := 1046.5
const D6 := 1174.7
const E6 := 1318.5
const G6 := 1568.0

# A dog's throat and a small bug's body.
const THROAT := [[480.0, 4.0, 1.0], [1050.0, 5.0, 0.7], [2500.0, 5.0, 0.3], [180.0, 2.0, 0.7]]
const WINGS := [[420.0, 1.5, 0.8], [1100.0, 2.0, 0.6], [2600.0, 2.0, 0.35]]
# Strong in the middle, so small TV speakers can still play them.
const ENGINE := [[120.0, 1.5, 0.45], [290.0, 2.0, 0.8], [720.0, 2.5, 1.0], [1650.0, 2.0, 0.9], [3100.0, 1.5, 0.5]]

# name: [takes, seconds, loudness, what it is]
const BOOK := {
	# menus
	"move": [3, 0.09, QUIET, "fingernail tap on a twig"],
	"ok": [1, 0.5, QUIET + 3.0, "two thumb-piano notes going up"],
	"start": [1, 1.1, SOFT, "grass parting and four rising notes"],
	# moving about
	"jump": [3, 0.24, SOFT - 1.0, "legs push off grass, quick wing flick"],
	"boing": [3, 0.5, MID, "springy mushroom flings a bug up"],
	"splash": [2, 0.7, MID, "bug belly-flops into the pond"],
	"smash": [4, 0.42, MID, "a pot or pod bursts open and bits scatter"],
	"charm": [1, 0.9, SOFT + 2.0, "wind chime: something magic found"],
	"build": [1, 1.8, BIG - 1.0, "three parts clack together, then a fanfare"],
	"beam": [2, 1.0, BIG, "sunlight focused into a roar"],
	"thunder": [2, 1.5, BIG, "lightning cracks and rolls off"],
	"zap": [3, 0.3, MID - 1.0, "static snap"],
	"blast": [3, 0.5, MID + 1.0, "pepper pops in a puff of fire"],
	"land": [3, 0.2, SOFT - 2.0, "light body drops into grass"],
	"dodge": [3, 0.28, SOFT, "fast tumble through grass"],
	"dodge_heavy": [2, 0.42, MID, "armoured shell rolling past"],
	"dash": [3, 0.55, MID, "galloping feet and rushing air"],
	"legs": [2, 0.6, SOFT, "six feet speeding up to a blur"],
	# hitting
	"swing": [4, 0.17, SOFT - 1.0, "claw through air"],
	"slash": [4, 0.2, SOFT + 1.0, "thin blade, sharp edge"],
	"spit": [3, 0.18, SOFT, "small wet shot"],
	"hit": [5, 0.2, MID, "shell crunches"],
	"hit_heavy": [3, 0.36, MID + 2.0, "big shell crack with weight"],
	"splat": [3, 0.24, MID - 1.0, "sticky glob lands"],
	"sting": [3, 0.18, MID - 1.0, "buzz and a quick jab"],
	"squish": [4, 0.32, MID - 2.0, "small bug pops: crack, then goo"],
	"pebble": [3, 0.3, MID, "stone knocks on shell and bounces"],
	"grab": [2, 0.3, MID, "pincers snap shut"],
	"counter": [2, 0.5, MID + 2.0, "blade rings off shell, then bites"],
	# abilities
	"guard": [2, 0.5, MID, "shell plates lock together"],
	"wall": [2, 0.65, MID + 1.0, "heavy wall drops in the dirt"],
	"block": [3, 0.35, MID, "hit glances off a shell"],
	"ready_blade": [1, 0.45, SOFT, "blade drawn slowly"],
	"slam": [2, 0.9, BIG, "ground cracks, dirt falls"],
	"boulder": [2, 1.2, BIG + 1.0, "boulder lands and crumbles"],
	"roll": [1, 1.5, MID, "stone ball starts to roll"],
	"pop": [5, 0.13, SOFT, "boiling drop pops out of a tail"],
	"scald": [2, 0.7, BIG - 2.0, "deep pop, then a hiss of steam"],
	"swarm": [1, 2.2, MID, "dozens of bees pass around"],
	"spray": [2, 0.5, MID - 1.0, "burst of droplets"],
	"heal": [3, 0.9, SOFT + 1.0, "dew drops and a warm note"],
	"honey": [2, 0.9, SOFT + 1.0, "thick honey glugs out"],
	"dust": [2, 1.1, SOFT, "soft powder drifting down"],
	"moon": [1, 2.2, SOFT + 1.0, "glassy night air"],
	"glow": [2, 0.6, SOFT, "firefly tick and a glint"],
	"focus": [1, 0.8, SOFT + 1.0, "eyes click into focus"],
	"gust": [2, 0.9, MID, "big wing beat pushes air"],
	"silk": [2, 0.45, SOFT + 2.0, "thread zips out and pulls tight"],
	"web": [1, 1.1, MID, "many threads snap tight"],
	"lift": [2, 0.9, MID - 1.0, "wings strain upward"],
	"tornado": [1, 2.6, MID + 1.0, "whirlwind spins up"],
	"flash": [1, 1.4, BIG, "burst of light: crack and shimmer"],
	# growing
	"pickup": [4, 0.4, SOFT, "leaf plucked, two little notes"],
	"dig": [2, 0.6, SOFT + 1.0, "sand scooped aside, a find"],
	"drink": [2, 0.9, SOFT + 1.0, "sip, sip, and a tingle"],
	"levelup": [1, 1.5, MID, "rising thumb-piano run over a leaf shaker"],
	"ult_ready": [1, 1.1, SOFT + 2.0, "wings hum up to a bell"],
	"ult": [2, 1.1, BIG - 1.0, "breath in, then a drum"],
	"team": [1, 1.3, MID + 1.0, "log drums and a full chord"],
	# trouble
	"hurt": [4, 0.26, MID, "shell dented, small squeak"],
	"down": [2, 1.1, MID, "wings sputter out, body drops"],
	"revive": [1, 1.1, MID - 1.0, "wings flutter back to life"],
	"chirp": [4, 0.3, SOFT - 1.0, "cricket says something"],
	# the match
	"wave": [1, 1.7, MID + 1.0, "hundreds of feet coming, a hiss"],
	"event": [1, 1.2, MID - 1.0, "seed rattle and bright notes"],
	"win": [1, 2.8, MID + 1.0, "thumb-piano fanfare, log drums, crickets"],
	"lose": [1, 2.4, MID, "slow falling notes in the wind"],
	# bosses
	"swat": [2, 0.5, MID + 2.0, "something huge swings past"],
	"break": [2, 0.9, BIG, "weak point shatters"],
	"winter_arrive": [1, 2.6, BIG, "howling wind, lake ice cracking"],
	"winter_wind": [2, 1.0, MID, "cold breath drawn in"],
	"ice_fall": [4, 0.6, MID + 1.0, "icicle shatters on the ground"],
	"blizzard": [1, 1.5, BIG, "wall of snow"],
	"frost_slam": [1, 1.1, BIG, "frozen ground splits"],
	"autumn_arrive": [1, 2.6, BIG, "old tree groans, leaves whirl"],
	"autumn_wind": [2, 0.9, MID, "dry leaves rattle, wood creaks"],
	"leaves": [3, 0.55, MID, "gust full of leaves"],
	"vanish": [1, 0.9, MID, "scatters into leaves"],
	"acorn": [4, 0.35, MID + 1.0, "acorn cracks on the ground"],
	"dog_arrive": [1, 2.2, BIG, "growl, then two barks"],
	"dog_wind": [2, 0.9, MID, "low growl"],
	"bark": [2, 0.7, BIG + 1.0, "one enormous bark"],
	"pounce": [1, 0.9, BIG, "big dog lands"],
	"dirt": [2, 0.9, MID + 2.0, "paws throw dirt"],
	"chicken_arrive": [1, 2.4, BIG, "buk, buk, buk, and one giant BAWK"],
	"chicken_wind": [3, 0.8, MID, "suspicious clucking"],
	"cluck": [3, 0.45, BIG - 1.0, "panicked squawk"],
	"peck": [3, 0.4, BIG, "beak stabs the dirt"],
	"egg": [4, 0.5, MID + 1.0, "egg shell cracks and splats"],
	"mower_arrive": [1, 2.9, BIG, "cord pulled, cord pulled, engine catches"],
	"mower_wind": [2, 1.0, MID, "engine revs"],
	"mower_charge": [1, 1.4, BIG, "engine roars past"],
	"blades": [1, 1.1, BIG, "blades chop hard"],
	"clank": [4, 0.45, MID, "scrap bounces on stone"],
	"steam": [1, 2.0, MID + 1.0, "overheated engine hisses and ticks"],
}


static func make(name: String, take: int) -> Synth:
	var s := Synth.new(BOOK[name][1], hash(name) + take * 7919)
	match name:
		"move":
			s.struck(0.0, Synth.WOOD, 0.8, s.vary(2.4, 0.06))
			s.air(0.0, 0.01, 4000, 2500, 1.0, 0.4, 0.1)
		"ok":
			s.pluck(0.0, G5, 0.7, 0.3)
			s.pluck(0.075, C6, 1.0, 0.42)
		"start":
			s.air(0.0, 0.6, 1800, 5200, 0.8, 0.35, 0.4, 1.5, 0.0, 17.0)
			for i in 4:
				s.pluck(0.1 + i * 0.09, [C5, E5, G5, C6][i], 0.7 + i * 0.1, 0.7)
			s.yard(0.3)
		"jump":
			s.air(0.0, 0.07, 2600, 1500, 0.8, 0.5, 0.1)
			s.thump(0.0, 190, 110, 0.06, 0.4)
			s.rasp(0.02, 0.2, s.vary(120), 210, WINGS, 0.55, 0.3, 0.2, 1.5)
			s.air(0.03, 0.18, 900, 2600, 1.2, 0.5, 0.4)
		"boing":
			s.thump(0.0, 150, 260, 0.2, 1.1)
			s.rasp(0.0, 0.42, s.vary(130), 250, [[300.0, 3.0, 1.0], [620.0, 3.0, 0.7], [1300.0, 3.0, 0.3]], 0.8, 0.02, 0.2, 1.2)
			s.air(0.02, 0.25, 500, 1900, 1.2, 0.45, 0.3)
		"splash":
			s.thump(0.0, 160, 70, 0.14, 0.9)
			s.air(0.0, 0.3, 1400, 500, 0.7, 1.0, 0.03, 1.4)
			s.air(0.05, 0.4, 3600, 1800, 0.7, 0.5, 0.1, 1.3)
			s.drops(0.08, 0.5, 18, 400, 1300, 0.6, 1.3)
		"smash":
			s.thump(0.0, 190, 80, 0.12, 0.9)
			s.struck(0.0, Synth.STONE, 0.8, s.vary(1.1, 0.2))
			s.bits(0.0, 0.1, 14, Synth.SHELL, 0.7, 1.7, 0.45)
			s.air(0.0, 0.1, 3000, 800, 0.7, 0.7, 0.02, 1.8)
			s.bits(0.1, 0.28, 10, Synth.STONE, 1.1, 2.0, 0.12)
		"charm":
			for i in 5:
				s.pluck(i * 0.055, [E5, G5, A5, D6, G6][i], 0.5, 0.7)
			s.air(0.0, 0.4, 3000, 6000, 1.0, 0.15, 0.4)
			s.yard(0.3)
		"build":
			for i in 3:
				s.struck(i * 0.13, Synth.METAL, 0.7, 0.8 + i * 0.15)
				s.thump(i * 0.13, 190, 90, 0.08, 0.7)
			for i in 4:
				s.pluck(0.45 + i * 0.09, [C5, G5, C6, E6][i], 0.7, 1.1)
			s.air(0.4, 0.9, 900, 4200, 0.9, 0.35, 0.3)
			s.yard(0.35)
		"beam":
			s.thump(0.0, 170, 60, 0.3, 1.0)
			s.rasp(0.0, 0.85, 320, 190, [[500.0, 2.0, 1.0], [1200.0, 2.5, 0.8], [2800.0, 2.0, 0.5]], 0.8, 0.25, 0.03, 1.2)
			s.air(0.0, 0.8, 5200, 1100, 0.7, 0.8, 0.03, 1.4)
			s.drive(1.3)
			s.yard(0.25)
		"thunder":
			s.air(0.0, 0.07, 6500, 2200, 0.5, 1.5, 0.02, 1.5)
			s.bits(0.0, 0.18, 24, Synth.STONE, 0.9, 2.2, 0.5, 1.4)
			s.thump(0.02, 170, 45, 0.5, 1.4)
			s.air(0.08, 1.35, 700, 160, 0.9, 1.1, 0.08, 1.5, 0.3, 11.0)
			s.drive(1.5)
			s.yard(0.4)
		"zap":
			s.air(0.0, 0.04, 6500, 3500, 0.6, 1.1, 0.03)
			s.rasp(0.0, 0.24, s.vary(95), 70, [[1500.0, 2.0, 1.0], [3200.0, 2.0, 0.9]], 0.8, 0.6, 0.02, 1.6)
			s.bits(0.02, 0.2, 8, Synth.SHELL, 1.8, 3.0, 0.25)
		"blast":
			s.thump(0.0, 190, 65, 0.25, 1.2)
			s.air(0.0, 0.4, 2400, 450, 0.7, 1.1, 0.03, 1.8)
			s.bits(0.05, 0.35, 12, Synth.SHELL, 1.2, 2.4, 0.2)
			s.drive(1.2)
		"land":
			s.thump(0.0, 150, 75, 0.12, 0.8)
			s.air(0.0, 0.14, 2200, 900, 0.7, 0.5, 0.05)
			s.bits(0.0, 0.08, 5, Synth.SHELL, 0.5, 1.0, 0.1)
		"dodge":
			s.air(0.0, 0.26, 700, 2400, 1.1, 0.8, 0.4, 1.5)
			s.air(0.03, 0.22, 3200, 4600, 0.7, 0.35, 0.3, 1.5, 0.0, 34.0)
		"dodge_heavy":
			s.air(0.0, 0.4, 280, 700, 1.0, 0.9, 0.4, 1.5, 0.4)
			s.bits(0.05, 0.28, 9, Synth.SHELL, 0.35, 0.6, 0.4)
			s.thump(0.04, 110, 60, 0.15, 0.6)
			s.thump(0.22, 100, 55, 0.16, 0.5)
		"dash":
			s.air(0.0, 0.53, 450, 1900, 1.0, 0.8, 0.35, 1.6, 0.3)
			for i in 7:
				s.thump(i * 0.062, s.vary(150), 70, 0.07, 0.55)
				s.air(i * 0.062, 0.03, 1900, 900, 0.8, 0.5, 0.05)
		"legs":
			var at := 0.0
			for i in 22:
				s.struck(at, Synth.SHELL, 0.35 + i * 0.015, s.vary(0.9 + i * 0.03))
				at += 0.05 * pow(0.9, i) + 0.008
			s.air(0.1, 0.5, 900, 4200, 1.3, 0.5, 0.7, 1.2)
		"swing":
			s.air(0.0, 0.16, s.vary(1900, 0.2), s.vary(800, 0.15), 1.4, 1.0, 0.35, 1.5)
			s.air(0.02, 0.1, 5200, 3000, 1.0, 0.25, 0.4)
		"slash":
			s.air(0.0, 0.15, s.vary(4200, 0.15), 1700, 2.2, 1.0, 0.4, 1.7)
			s.struck(0.045, [[4100.0, 0.12, 0.2], [6300.0, 0.1, 0.16], [8900.0, 0.07, 0.12]], 0.5, s.vary(1.0, 0.1))
		"spit":
			s.air(0.0, 0.05, 1500, 3600, 1.0, 0.8, 0.15)
			s.drops(0.015, 0.06, 5, 700, 1700, 0.7)
			s.air(0.04, 0.12, 2600, 1500, 1.4, 0.3, 0.2)
		"hit":
			s.thump(0.0, s.vary(210, 0.12), 85, 0.11, 0.9)
			s.struck(0.0, Synth.SHELL, 0.7, s.vary(0.85, 0.15))
			s.bits(0.004, 0.06, 10, Synth.SHELL, 0.7, 1.8, 0.3, 1.8)
			s.air(0.0, 0.05, 2400, 900, 0.7, 0.8, 0.03)
			s.drive(1.4)
		"hit_heavy":
			s.thump(0.0, 160, 52, 0.26, 1.2)
			s.struck(0.0, Synth.SHELL, 0.9, s.vary(0.55, 0.1))
			s.bits(0.005, 0.16, 20, Synth.SHELL, 0.45, 1.3, 0.38, 1.8)
			s.air(0.0, 0.1, 1800, 500, 0.7, 1.0, 0.03)
			s.drive(1.7)
			s.yard(0.25)
		"splat":
			s.air(0.0, 0.07, 1300, 420, 0.9, 1.0, 0.05, 1.6, 0.5)
			s.drops(0.01, 0.14, 9, 260, 900, 0.6, 1.5)
			s.thump(0.0, 170, 80, 0.09, 0.6)
		"sting":
			s.rasp(0.0, 0.1, 260, 420, WINGS, 0.8, 0.2, 0.3, 1.0)
			s.air(0.05, 0.05, 5200, 2600, 1.6, 0.9, 0.1)
			s.struck(0.07, Synth.SHELL, 0.7, s.vary(1.5))
		"squish":
			s.struck(0.0, Synth.SHELL, 0.8, s.vary(1.05, 0.15))
			s.bits(0.0, 0.05, 8, Synth.SHELL, 0.8, 1.6, 0.35)
			s.air(0.015, 0.12, 900, 300, 1.0, 0.9, 0.1, 1.5, 0.4)
			s.drops(0.03, 0.18, 9, 240, 760, 0.55, 1.4)
			s.thump(0.0, 190, 90, 0.08, 0.6)
		"pebble":
			s.struck(0.0, Synth.STONE, 1.0, s.vary(0.8))
			s.thump(0.0, 200, 90, 0.1, 0.7)
			s.struck(0.11, Synth.STONE, 0.4, s.vary(0.95))
			s.struck(0.18, Synth.STONE, 0.2, s.vary(1.05))
			s.bits(0.01, 0.1, 6, Synth.STONE, 0.8, 1.6, 0.15)
		"grab":
			s.air(0.0, 0.05, 900, 2200, 1.2, 0.5, 0.6)
			s.struck(0.05, Synth.SHELL, 1.0, 0.7)
			s.struck(0.062, Synth.SHELL, 0.9, 0.85)
			s.struck(0.05, Synth.WOOD, 0.7, 0.9)
			s.thump(0.05, 150, 70, 0.16, 0.8)
			s.bits(0.08, 0.15, 7, Synth.SHELL, 0.4, 0.8, 0.2)
		"counter":
			s.struck(0.0, Synth.PLATE, 0.6, 2.1)
			s.struck(0.0, [[3900.0, 0.35, 0.35], [5600.0, 0.3, 0.25]], 0.5)
			s.air(0.07, 0.1, 4800, 1500, 2.0, 1.0, 0.3)
			s.thump(0.14, 190, 65, 0.2, 1.2)
			s.bits(0.14, 0.12, 14, Synth.SHELL, 0.5, 1.4, 0.4, 1.6)
			s.yard(0.25)
		"guard":
			for i in 4:
				s.struck(i * 0.045, Synth.PLATE, 0.5 + i * 0.12, s.vary(0.75 + i * 0.07, 0.03))
				s.struck(i * 0.045, Synth.SHELL, 0.4, 0.6)
			s.thump(0.135, 130, 62, 0.25, 0.8)
			s.yard(0.2)
		"wall":
			s.air(0.0, 0.1, 500, 300, 1.0, 0.4, 0.8)
			s.thump(0.08, 105, 42, 0.4, 1.3)
			s.struck(0.08, Synth.WOOD, 0.9, 0.55)
			s.struck(0.08, Synth.PLATE, 0.5, 0.45)
			s.air(0.08, 0.35, 1300, 400, 0.6, 0.7, 0.04, 2.5)
			s.bits(0.12, 0.4, 14, Synth.STONE, 0.5, 1.2, 0.14, 1.6)
			s.yard(0.3)
		"block":
			s.struck(0.0, Synth.PLATE, 0.8, s.vary(1.25, 0.1))
			s.struck(0.0, Synth.SHELL, 0.8, s.vary(0.8))
			s.thump(0.0, 180, 95, 0.1, 0.6)
			s.air(0.01, 0.16, 2600, 5200, 2.0, 0.3, 0.2)
		"ready_blade":
			s.air(0.0, 0.36, 2300, 6200, 3.0, 0.8, 0.75, 1.0, 0.0, 47.0)
			s.struck(0.27, [[3100.0, 0.17, 0.5], [5200.0, 0.15, 0.4], [7600.0, 0.1, 0.3]], 0.35)
		"slam":
			s.thump(0.0, 140, 36, 0.55, 1.5)
			s.air(0.0, 0.3, 1700, 220, 0.6, 1.0, 0.02, 2.2, 0.5)
			s.bits(0.0, 0.1, 16, Synth.STONE, 0.3, 0.8, 0.35)
			s.air(0.12, 0.7, 2400, 1100, 0.6, 0.2, 0.2, 1.5)
			s.bits(0.15, 0.6, 26, Synth.STONE, 0.6, 1.8, 0.1, 1.3)
			s.drive(1.5)
			s.yard(0.35)
		"boulder":
			s.thump(0.0, 115, 30, 0.75, 1.7)
			s.thump(0.02, 220, 60, 0.2, 0.8)
			s.struck(0.0, Synth.STONE, 1.0, 0.35)
			s.air(0.0, 0.45, 1400, 150, 0.6, 1.1, 0.02, 2.2, 0.6)
			s.bits(0.03, 0.9, 50, Synth.STONE, 0.35, 1.3, 0.25, 1.7)
			s.drive(1.7)
			s.yard(0.45, 1.3)
		"roll":
			s.air(0.0, 1.45, 160, 420, 1.0, 1.1, 0.5, 1.0, 0.4, 7.0)
			s.bits(0.05, 1.3, 90, Synth.STONE, 0.35, 1.0, 0.4)
			for i in 9:
				s.thump(i * 0.145, s.vary(125), 62, 0.12, 0.3 + 0.03 * i)
		"pop":
			s.thump(0.0, s.vary(420, 0.08), 130, 0.035, 1.0)
			s.struck(0.0, Synth.SHELL, 0.35, s.vary(1.9, 0.1))
			s.air(0.004, 0.1, 5200, 2400, 0.8, 0.7, 0.05, 1.8)
		"scald":
			s.thump(0.0, 180, 48, 0.2, 1.5)
			s.struck(0.0, Synth.SHELL, 0.7, s.vary(0.8))
			s.air(0.0, 0.2, 1500, 500, 0.7, 1.0, 0.03, 1.8)
			s.air(0.05, 0.6, 6200, 2800, 0.7, 0.7, 0.08, 1.6)
			s.drops(0.1, 0.45, 16, 500, 1800, 0.3, 1.4)
		"swarm":
			for i in 9:
				var wing := s.rng.randf_range(185.0, 290.0)
				s.rasp(s.rng.randf_range(0.0, 0.7), s.rng.randf_range(0.9, 1.45), wing, wing * s.rng.randf_range(0.88, 1.14), WINGS, 0.4, 0.2, 0.5, 1.0, 1.0, s.rng.randf_range(2.0, 5.0))
			s.air(0.0, 2.1, 900, 1500, 0.8, 0.14, 0.4)
		"spray":
			s.air(0.0, 0.25, 3600, 2000, 0.7, 0.9, 0.1, 1.5)
			s.drops(0.0, 0.35, 26, 700, 2600, 0.35, 1.4)
		"heal":
			s.drops(0.0, 0.3, 6, 800, 2000, 0.45)
			s.pluck(0.05, E5, 0.45, 0.75)
			s.pluck(0.13, A5, 0.4, 0.7)
			s.air(0.0, 0.8, 1300, 3000, 1.0, 0.07, 0.4)
			s.yard(0.3)
		"honey":
			s.drops(0.0, 0.6, 13, 130, 420, 0.9)
			s.air(0.0, 0.5, 260, 520, 1.5, 0.4, 0.3, 1.5)
			s.pluck(0.16, C5, 0.3, 0.65)
			s.pluck(0.28, E5, 0.25, 0.6)
		"dust":
			s.air(0.0, 1.05, 5200, 2600, 0.7, 0.45, 0.25, 1.6, 0.0, 9.0)
			s.bits(0.05, 0.8, 34, Synth.ICE, 0.8, 1.5, 0.045, 1.2)
			s.pluck(0.06, G5, 0.2, 0.8)
		"moon":
			for i in 5:
				s.struck(0.1 + i * 0.22, [[[E5, G5, C6, D6, G6][i], 1.1, 0.5], [[E5, G5, C6, D6, G6][i] * 2.76, 0.6, 0.12]], 0.5)
			s.air(0.0, 2.1, 700, 1500, 2.5, 0.35, 0.5, 1.2, 0.0, 0.9)
			s.bits(0.2, 1.5, 22, Synth.ICE, 0.9, 1.6, 0.03)
			s.yard(0.6, 1.4)
		"glow":
			s.struck(0.0, Synth.SHELL, 0.35, 1.9)
			s.struck(0.05, Synth.SHELL, 0.3, 2.1)
			s.struck(0.09, [[2093.0, 0.45, 0.35], [3322.0, 0.35, 0.2], [5274.0, 0.25, 0.14]], 0.6, s.vary(1.0, 0.03))
			s.air(0.07, 0.35, 3000, 6500, 1.5, 0.14, 0.3)
		"focus":
			for i in 5:
				s.struck(i * 0.045, Synth.WOOD, 0.3, 2.6 + i * 0.3)
			s.air(0.0, 0.3, 900, 4200, 2.5, 0.35, 0.85)
			s.struck(0.27, [[1760.0, 0.5, 0.4], [2637.0, 0.45, 0.3], [4430.0, 0.3, 0.15]], 0.6)
			s.yard(0.3)
		"gust":
			s.air(0.0, 0.88, 320, 850, 0.8, 1.1, 0.22, 1.8, 0.4)
			s.air(0.05, 0.7, 1500, 2900, 1.0, 0.35, 0.3, 1.8)
			s.thump(0.02, 110, 55, 0.25, 0.7)
		"silk":
			s.air(0.0, 0.22, 1500, 6800, 2.5, 0.8, 0.7, 1.0, 0.0, 70.0)
			s.struck(0.2, [[520.0, 0.2, 0.7], [1040.0, 0.15, 0.5], [1565.0, 0.1, 0.4], [2100.0, 0.08, 0.3]], 0.8, s.vary(1.0))
		"web":
			for i in 8:
				s.air(i * 0.06, 0.12, 1800, 6000, 2.5, 0.5, 0.7, 1.0)
				s.struck(0.1 + i * 0.07, [[330.0, 0.25, 0.7], [662.0, 0.2, 0.5], [995.0, 0.13, 0.4], [1660.0, 0.08, 0.3]], 0.6, s.vary(1.0 + i * 0.09, 0.03))
			s.thump(0.08, 120, 55, 0.3, 0.8)
			s.yard(0.25)
		"lift":
			s.rasp(0.0, 0.88, 95, 185, WINGS, 0.9, 0.25, 0.25, 1.3, 0.6, 27.0)
			s.air(0.0, 0.85, 400, 1700, 1.0, 0.7, 0.45, 1.3, 0.2, 14.0)
		"tornado":
			s.air(0.0, 2.55, 240, 620, 1.1, 1.0, 0.45, 1.2, 0.5, 2.6)
			s.air(0.1, 2.4, 900, 2100, 2.0, 0.55, 0.5, 1.2, 0.0, 3.9)
			s.bits(0.3, 2.0, 50, Synth.WOOD, 1.5, 3.5, 0.06)
		"flash":
			s.air(0.0, 0.2, 700, 5000, 1.0, 0.5, 0.9, 1.0)
			s.thump(0.18, 180, 45, 0.45, 1.2)
			s.air(0.18, 0.3, 6000, 900, 0.6, 1.0, 0.02, 2.5)
			s.struck(0.18, Synth.ICE, 0.5, 0.7)
			s.bits(0.2, 0.9, 36, Synth.ICE, 0.7, 1.5, 0.08, 1.4)
			s.yard(0.5)
		"pickup":
			s.air(0.0, 0.03, 3800, 2200, 1.0, 0.5, 0.1)
			s.struck(0.0, Synth.WOOD, 0.35, 2.0)
			var pair: Array = [[E5, A5], [G5, C6], [A5, D6], [C6, E6]][take % 4]
			s.pluck(0.015, pair[0], 0.55, 0.22)
			s.pluck(0.075, pair[1], 0.75, 0.32)
		"dig":
			s.air(0.0, 0.16, 2600, 1300, 0.6, 0.8, 0.3, 1.3)
			s.air(0.15, 0.2, 3000, 1500, 0.6, 0.8, 0.3, 1.5)
			s.bits(0.0, 0.35, 24, Synth.STONE, 1.0, 2.4, 0.07)
			s.pluck(0.26, G5, 0.5, 0.3)
			s.pluck(0.33, D6, 0.6, 0.27)
		"drink":
			for i in 3:
				s.air(i * 0.13, 0.08, 700, 1700, 2.5, 0.5, 0.6, 1.0)
				s.drops(i * 0.13 + 0.07, 0.03, 2, 260, 480, 0.9)
			s.pluck(0.42, A5, 0.4, 0.4)
			s.pluck(0.49, E6, 0.4, 0.4)
			s.bits(0.42, 0.35, 12, Synth.ICE, 0.9, 1.5, 0.05)
		"levelup":
			for i in 6:
				s.pluck(i * 0.085, [C5, E5, G5, A5, C6, E6][i], 0.6 + i * 0.07, 0.9)
			for i in 6:
				s.air(i * 0.085, 0.06, 5200, 4200, 0.9, 0.25, 0.2)
			s.pluck(0.51, C5, 0.5, 0.95)
			s.thump(0.51, 130, 65, 0.3, 0.6)
			s.yard(0.35)
		"ult_ready":
			s.rasp(0.0, 0.5, 110, 262, WINGS, 0.45, 0.2, 0.8, 1.0)
			s.struck(0.42, [[C6, 0.65, 0.5], [C6 * 2.76, 0.45, 0.2], [G6, 0.6, 0.3]], 0.9)
			s.thump(0.42, 140, 70, 0.25, 0.5)
			s.yard(0.3)
		"ult":
			s.air(0.0, 0.24, 300, 2600, 1.0, 0.7, 0.9, 1.0)
			s.thump(0.22, 150, 42, 0.6, 1.5)
			s.struck(0.22, Synth.WOOD, 1.0, 0.45)
			s.air(0.22, 0.5, 2400, 350, 0.6, 0.7, 0.02, 2.2, 0.4)
			s.rasp(0.2, 0.7, 150, 90, WINGS, 0.4, 0.3, 0.1, 1.6)
			s.drive(1.5)
			s.yard(0.4)
		"team":
			for i in 4:
				s.thump([0.0, 0.12, 0.24, 0.3][i], 170, 75, 0.16, 0.9)
				s.struck([0.0, 0.12, 0.24, 0.3][i], Synth.WOOD, 0.8, 0.7 + i * 0.08)
			for note in [C5, E5, G5, C6, E6]:
				s.pluck(0.3, note, 0.5, 0.95)
			s.yard(0.35)
		"hurt":
			s.struck(0.0, Synth.SHELL, 0.8, s.vary(0.65, 0.1))
			s.thump(0.0, 170, 75, 0.12, 0.9)
			s.air(0.0, 0.05, 1900, 700, 0.7, 0.6, 0.03)
			var squeak := s.vary(900.0, 0.12)
			s.rasp(0.03, 0.15, squeak, squeak * 0.62, [[1800.0, 2.0, 0.8], [3300.0, 2.5, 0.5]], 0.5, 0.2, 0.15, 1.3, 1.0, 62.0)
		"down":
			s.rasp(0.0, 0.3, 210, 150, WINGS, 0.8, 0.3, 0.1, 1.0, 1.0, 19.0)
			s.rasp(0.33, 0.2, 165, 105, WINGS, 0.65, 0.35, 0.1, 1.0, 1.0, 16.0)
			s.rasp(0.57, 0.13, 110, 70, WINGS, 0.5, 0.4, 0.1, 1.0)
			s.thump(0.74, 130, 55, 0.25, 1.1)
			s.struck(0.74, Synth.SHELL, 0.6, 0.55)
			s.air(0.74, 0.2, 1800, 700, 0.7, 0.4, 0.05)
		"revive":
			s.rasp(0.0, 0.14, 80, 120, WINGS, 0.45, 0.35, 0.2, 1.0)
			s.rasp(0.17, 0.6, 110, 235, WINGS, 0.6, 0.22, 0.4, 1.3, 0.7, 21.0)
			for i in 3:
				s.pluck(0.3 + i * 0.1, [G5, C6, E6][i], 0.5, 0.5)
			s.yard(0.25)
		"chirp":
			# A cricket's wing scraper: fast pulses inside each short chirp.
			var high := s.vary(3600.0, 0.06)
			for i in [3, 2, 4, 3][take % 4]:
				for tooth in 5:
					s.struck(i * 0.07 + tooth * 0.0085, [[high, 0.02, 1.0], [high * 2.01, 0.012, 0.3], [high * 0.52, 0.01, 0.15]], 0.5 + 0.08 * tooth)
		"wave":
			for i in 75:
				var when := s.rng.randf() * 1.4
				s.struck(when, Synth.WOOD if i % 3 else Synth.SHELL, 0.12 + when * 0.22, s.rng.randf_range(0.7, 1.5))
			for i in 8:
				s.thump(i * 0.17, s.vary(95), 48, 0.16, 0.5 + i * 0.09)
			s.air(0.3, 1.35, 3200, 5600, 0.9, 0.35, 0.7, 1.0, 0.0, 31.0)
			s.yard(0.3)
		"event":
			for i in 9:
				s.air(i * 0.065, 0.045, 6200, 4800, 1.0, 0.45 if i % 3 else 0.8, 0.2)
			for i in 4:
				s.pluck(0.2 + i * 0.13, [A5, E6, D6, G6][i], 0.6, 0.55)
			s.yard(0.35)
		"win":
			var tune := [[0.0, G5], [0.14, G5], [0.28, G5], [0.42, C6], [0.7, A5], [0.84, C6], [1.05, E6]]
			for note in tune:
				s.pluck(note[0], note[1], 0.8, 0.9)
				s.pluck(note[0], note[1] * 0.5, 0.45, 0.9)
				s.struck(note[0], Synth.WOOD, 0.35, 0.8)
				s.thump(note[0], 150, 72, 0.18, 0.5)
			for note in [C5, G5, C6, E6, G6]:
				s.pluck(1.05, note, 0.45, 1.5)
			for i in 7:
				for tooth in 5:
					s.struck(1.45 + i * 0.13 + tooth * 0.009, [[4100.0, 0.02, 1.0]], 0.08)
			s.yard(0.45)
		"lose":
			for i in 4:
				s.pluck(i * 0.34, [E5, D5, C5, A5 * 0.5][i], 0.7, 1.0)
				s.pluck(i * 0.34, [E5, D5, C5, A5 * 0.5][i] * 0.5, 0.4, 1.0)
			s.air(0.0, 2.35, 500, 260, 2.2, 0.4, 0.5, 1.2, 0.0, 0.7)
			s.thump(1.02, 90, 45, 0.5, 0.7)
			s.yard(0.5, 1.4)
		"swat":
			s.air(0.0, 0.46, 210, 620, 1.1, 1.2, 0.5, 1.6, 0.5)
			s.air(0.06, 0.34, 900, 1700, 1.3, 0.5, 0.5, 1.6)
			s.thump(0.2, 95, 45, 0.25, 0.8)
		"break":
			s.thump(0.0, 180, 42, 0.45, 1.3)
			s.struck(0.0, Synth.PLATE, 0.8, 1.1)
			s.bits(0.0, 0.14, 30, Synth.SHELL, 0.4, 1.5, 0.5, 1.4)
			s.air(0.0, 0.16, 3600, 700, 0.6, 1.0, 0.02, 2.0)
			s.bits(0.1, 0.65, 26, Synth.PLATE, 1.2, 2.6, 0.08, 1.4)
			s.drive(1.5)
			s.yard(0.4)
		"winter_arrive":
			s.air(0.0, 2.55, 340, 720, 5.0, 1.3, 0.5, 1.1, 0.1, 0.8)
			s.air(0.2, 2.3, 900, 560, 6.0, 0.6, 0.45, 1.2, 0.0, 1.3)
			s.air(0.0, 2.5, 3600, 5200, 0.7, 0.2, 0.5, 1.2)
			for i in 4:
				var when: float = [0.5, 0.95, 1.2, 1.75][i]
				s.struck(when, Synth.ICE, 0.45, s.vary(0.35, 0.15))
				s.thump(when, 260, 70, 0.3, 0.9)
				s.bits(when, 0.25, 12, Synth.ICE, 0.5, 1.2, 0.12, 1.6)
			s.yard(0.6, 1.5)
		"winter_wind":
			s.air(0.0, 0.97, 380, 1300, 3.0, 1.0, 0.85, 1.0)
			s.air(0.0, 0.97, 2800, 6000, 0.9, 0.3, 0.85, 1.0)
			s.bits(0.3, 0.6, 14, Synth.ICE, 0.7, 1.4, 0.07)
		"ice_fall":
			s.thump(0.0, 190, 70, 0.16, 0.9)
			s.struck(0.0, Synth.ICE, 0.7, s.vary(0.6, 0.15))
			s.air(0.0, 0.1, 5200, 2200, 0.6, 0.8, 0.03)
			s.bits(0.0, 0.4, 32, Synth.ICE, 0.6, 1.5, 0.16, 1.9)
		"blizzard":
			s.air(0.0, 1.47, 260, 620, 0.8, 1.3, 0.25, 1.5, 0.4, 5.0)
			s.air(0.0, 1.45, 2200, 4200, 0.7, 0.6, 0.25, 1.5)
			s.air(0.1, 1.3, 620, 950, 5.0, 0.5, 0.35, 1.3)
		"frost_slam":
			s.thump(0.0, 130, 36, 0.55, 1.5)
			s.air(0.0, 0.25, 2600, 300, 0.6, 1.0, 0.02, 2.0, 0.4)
			s.struck(0.0, Synth.ICE, 0.8, 0.4)
			s.bits(0.0, 0.8, 50, Synth.ICE, 0.4, 1.3, 0.2, 1.8)
			s.drive(1.4)
			s.yard(0.45)
		"autumn_arrive":
			# A trunk creaks in slips and sticks, slower and lower as it leans.
			s.rasp(0.0, 1.6, 46, 21, [[310.0, 5.0, 1.0], [640.0, 6.0, 0.7], [1150.0, 6.0, 0.4]], 1.3, 0.12, 0.2, 1.0)
			s.rasp(0.9, 1.5, 30, 52, [[230.0, 5.0, 1.0], [520.0, 6.0, 0.7], [930.0, 6.0, 0.4]], 1.0, 0.12, 0.5, 1.2)
			s.air(0.0, 2.55, 1900, 3600, 0.8, 0.5, 0.6, 1.1, 0.0, 6.0)
			s.bits(0.3, 2.0, 110, Synth.WOOD, 2.5, 6.0, 0.14)
			s.air(0.0, 2.5, 260, 420, 2.5, 0.8, 0.5, 1.2)
			s.yard(0.5, 1.4)
		"autumn_wind":
			s.air(0.0, 0.88, 2200, 4200, 0.9, 0.5, 0.7, 1.0, 0.0, 13.0)
			s.bits(0.0, 0.8, 50, Synth.WOOD, 2.5, 6.0, 0.18, 0.7)
			s.rasp(0.05, 0.75, 26, 44, [[330.0, 5.0, 1.0], [710.0, 6.0, 0.7]], 0.9, 0.12, 0.5, 1.0)
		"leaves":
			s.air(0.0, 0.53, 500, 1300, 0.9, 0.9, 0.3, 1.6, 0.3)
			s.air(0.0, 0.5, 3600, 2600, 0.8, 0.4, 0.3, 1.6, 0.0, 19.0)
			s.bits(0.02, 0.42, 34, Synth.WOOD, 2.5, 6.5, 0.2)
		"vanish":
			s.air(0.0, 0.6, 700, 4800, 1.3, 0.9, 0.5, 1.4)
			s.bits(0.05, 0.8, 70, Synth.WOOD, 2.5, 7.0, 0.22, 0.9)
		"acorn":
			s.struck(0.0, Synth.WOOD, 1.1, s.vary(1.15, 0.15))
			s.thump(0.0, 190, 75, 0.13, 0.9)
			s.bits(0.0, 0.04, 6, Synth.WOOD, 1.5, 3.0, 0.3)
			s.struck(0.12, Synth.WOOD, 0.4, s.vary(1.3))
			s.struck(0.2, Synth.WOOD, 0.2, s.vary(1.4))
		"dog_arrive":
			s.rasp(0.0, 1.15, 52, 76, THROAT, 1.0, 0.3, 0.5, 0.8, 1.0, 24.0)
			_bark(s, 1.15, 1.25, 1.0)
			_bark(s, 1.6, 1.4, 0.95)
			s.yard(0.5, 1.4)
		"dog_wind":
			s.rasp(0.0, 0.88, s.vary(58), 72, THROAT, 1.0, 0.32, 0.4, 0.9, 1.0, 26.0)
			s.air(0.0, 0.85, 700, 1100, 1.5, 0.2, 0.5)
		"bark":
			_bark(s, 0.0, 1.5, s.vary(0.85, 0.04))
			s.thump(0.0, 130, 45, 0.3, 0.9)
			s.yard(0.55, 1.4)
		"pounce":
			s.thump(0.0, 110, 34, 0.55, 1.6)
			s.thump(0.07, 120, 45, 0.3, 0.9)
			s.air(0.0, 0.35, 1100, 220, 0.6, 1.0, 0.03, 2.2, 0.4)
			s.air(0.1, 0.6, 2600, 1500, 0.7, 0.2, 0.2)
			s.rasp(0.05, 0.25, 130, 80, THROAT, 0.6, 0.4, 0.1, 1.5)
			s.struck(0.1, [[3300.0, 0.25, 0.3], [5100.0, 0.2, 0.25]], 0.25)
			s.yard(0.35)
		"dirt":
			for i in 4:
				s.air(i * 0.14, 0.17, 1700, 750, 0.6, 1.0, 0.15, 1.5, 0.3)
				s.thump(i * 0.14, s.vary(130), 60, 0.1, 0.6)
			s.bits(0.1, 0.75, 44, Synth.STONE, 0.5, 1.6, 0.11)
		"chicken_arrive":
			for i in 3:
				_cluck(s, i * 0.3, 0.12, 0.7, 0.85 + i * 0.05)
			_cluck(s, 1.0, 0.85, 1.4, 0.95)
			s.air(1.2, 1.0, 1400, 500, 0.8, 0.35, 0.3, 1.0, 0.0, 9.0)
			s.yard(0.45, 1.4)
		"chicken_wind":
			for i in 3:
				_cluck(s, i * 0.2 + s.rng.randf_range(0.0, 0.05), 0.11, 0.8, s.vary(0.95, 0.1))
			s.yard(0.2)
		"cluck":
			_cluck(s, 0.0, 0.08, 0.8, s.vary(1.1))
			_cluck(s, 0.11, 0.3, 1.2, s.vary(1.25))
			s.yard(0.25)
		"peck":
			s.struck(0.0, Synth.WOOD, 1.1, s.vary(0.8))
			s.thump(0.0, 190, 55, 0.14, 1.4)
			s.bits(0.02, 0.3, 18, Synth.STONE, 0.6, 1.8, 0.16)
			s.air(0.0, 0.12, 2200, 700, 0.8, 0.7, 0.05)
		"egg":
			s.struck(0.0, Synth.SHELL, 1.0, s.vary(1.3))
			s.bits(0.0, 0.09, 12, Synth.SHELL, 1.0, 2.2, 0.35)
			s.thump(0.0, 220, 80, 0.1, 0.9)
			s.air(0.02, 0.2, 800, 260, 1.0, 0.9, 0.08, 1.5, 0.3)
			s.drops(0.05, 0.3, 10, 220, 700, 0.5, 1.4)
		"mower_arrive":
			for i in 2:
				s.air(i * 0.55, 0.28, 700, 2600, 2.0, 0.6, 0.6, 1.0, 0.0, 38.0)
				s.rasp(i * 0.55 + 0.1, 0.32, 34, 15, ENGINE, 0.8, 0.3, 0.1, 1.2)
			s.rasp(1.1, 1.75, 20, 62, ENGINE, 1.3, 0.25, 0.25, 0.7, 0.4)
			s.rasp(1.1, 1.75, 40, 124, ENGINE, 0.5, 0.3, 0.3, 0.7, 0.4)
			s.air(1.3, 1.5, 500, 1100, 1.0, 0.35, 0.5, 0.8, 0.0, 30.0)
			s.drive(1.8)
			s.yard(0.3, 1.3)
		"mower_wind":
			s.rasp(0.0, 0.97, s.vary(48, 0.04), 100, ENGINE, 1.0, 0.25, 0.75, 0.8)
			s.rasp(0.0, 0.97, 96, 200, ENGINE, 0.4, 0.3, 0.75, 0.8)
			s.drive(1.6)
		"mower_charge":
			# The pitch falls as it goes by.
			s.rasp(0.0, 0.75, 90, 120, ENGINE, 1.2, 0.25, 0.6, 0.5)
			s.rasp(0.6, 0.78, 116, 62, ENGINE, 1.2, 0.25, 0.1, 1.2, 0.5)
			s.air(0.0, 1.35, 500, 1500, 0.8, 0.9, 0.5, 1.4, 0.3, 24.0)
			s.drive(1.8)
		"blades":
			for i in 12:
				s.air(i * 0.075, 0.07, 3000 - i * 90, 1100, 1.0, 1.0, 0.15, 1.3)
				s.struck(i * 0.075, Synth.METAL, 0.16, s.vary(1.5))
				s.thump(i * 0.075, 140, 62, 0.07, 0.8)
			s.rasp(0.0, 1.05, 92, 80, ENGINE, 0.9, 0.25, 0.1, 1.0)
			s.drive(1.5)
		"clank":
			s.struck(0.0, Synth.METAL, 0.9, s.vary(1.1, 0.25))
			s.struck(0.0, Synth.STONE, 0.6, 0.7)
			s.thump(0.0, 180, 80, 0.1, 0.8)
			s.struck(0.13, Synth.METAL, 0.4, s.vary(1.3, 0.2))
			s.struck(0.22, Synth.METAL, 0.2, s.vary(1.5, 0.2))
		"steam":
			s.air(0.0, 1.95, 4200, 2600, 0.7, 0.9, 0.06, 1.1)
			s.air(0.0, 0.5, 1200, 2300, 2.0, 0.4, 0.2, 1.3)
			s.rasp(0.0, 0.6, 70, 18, ENGINE, 0.9, 0.3, 0.05, 1.0)
			for i in 7:
				s.struck(0.65 + i * 0.17, Synth.METAL, 0.16, s.vary(2.2, 0.15))
	s.finish(BOOK[name][2])
	return s


## A dog's bark: a hard breathy start, pitch up then down, mouth opening.
## A hen's voice: a nasal, rough note that flicks up and falls away.
static func _cluck(s: Synth, at: float, secs: float, gain: float, size: float) -> void:
	var beak := [[950.0 * size, 5.0, 1.0], [1750.0 * size, 5.0, 0.9], [3200.0, 4.0, 0.4]]
	s.air(at, 0.02, 2600, 1400, 1.2, gain * 0.5, 0.1)
	s.rasp(at, minf(0.06, secs * 0.4), 260 * size, 520 * size, beak, gain, 0.12, 0.2, 0.6)
	s.rasp(at + minf(0.05, secs * 0.35), secs, 540 * size, 330 * size, beak, gain, 0.2, 0.06, 1.4, 0.7, 31.0 if secs > 0.4 else 0.0)


static func _bark(s: Synth, at: float, gain: float, size: float) -> void:
	s.air(at, 0.05, 1800, 900, 0.8, gain * 0.9, 0.1, 1.5)
	s.rasp(at, 0.08, 190 * size, 330 * size, [[620.0 * size, 3.0, 1.0], [1250.0 * size, 4.0, 0.8], [2700.0, 4.0, 0.4]], gain, 0.22, 0.15, 0.6)
	s.rasp(at + 0.065, 0.24, 330 * size, 150 * size, [[560.0 * size, 3.5, 1.0], [1020.0 * size, 4.0, 0.8], [2500.0, 4.0, 0.35], [240.0, 2.0, 0.7]], gain, 0.3, 0.06, 1.8, 0.7)
