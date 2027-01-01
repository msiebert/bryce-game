extends RefCounted
## All tunable numbers. Stats and ranges come from GAME_DESIGN.md.
## Distances are in bug lengths (1 bug length = 1 world unit).

const ROLES := {
	"tank": {"name": "Tank", "color": Color(0.35, 0.6, 1.0)},
	"front": {"name": "Front liner", "color": Color(1.0, 0.45, 0.3)},
	"healer": {"name": "Healer", "color": Color(0.4, 0.9, 0.5)},
	"support": {"name": "Support", "color": Color(0.85, 0.6, 1.0)},
}

const PLAYER_COLORS := [Color(1.0, 0.3, 0.3), Color(0.3, 0.6, 1.0), Color(1.0, 0.85, 0.2), Color(0.75, 0.4, 1.0)]

const BUG_ORDER := [
	"rhino", "goliath", "rolypoly",
	"stag", "mantis", "bombardier",
	"ladybug", "honeybee", "luna",
	"firefly", "spider", "dragonfly",
]

# health, speed, damage are ratings out of 10. help is healing/support (0 = none).
# abilities: [first move, second move, ultimate]
const BUGS := {
	"rhino": {"name": "Rhino Beetle", "role": "tank", "health": 10.0, "speed": 2.0, "damage": 4.0, "help": 0.0,
		"basic": "Headbutt", "reach": 2.6, "line_when": "ult", "lines": ["Out of my way!", "Horns first!", "Make way, make way!"],
		"abilities": [
			{"name": "Horn Charge", "kind": "charge", "cd": 7.0, "dash": 11.0, "dmg": 35.0, "desc": "Charge horn-first and drag enemies along."},
			{"name": "Shell Guard", "kind": "guard", "cd": 12.0, "radius": 2.0, "dur": 4.0, "front": true, "desc": "Front shield. Protects downed friends behind you."},
			{"name": "Stampede", "kind": "stampede", "cd": 45.0, "dash": 20.0, "dmg": 80.0, "desc": "Unstoppable sprint that pulls the boss's attention."},
		]},
	"goliath": {"name": "Goliath Beetle", "role": "tank", "health": 9.0, "speed": 3.0, "damage": 5.0, "help": 0.0,
		"basic": "Shove", "reach": 2.6, "line_when": "ult", "lines": ["Eyes on me, big guy.", "I'm not moving.", "Come and try me."],
		"abilities": [
			{"name": "Ground Pound", "kind": "slam", "cd": 8.0, "radius": 4.0, "dmg": 35.0, "stun": 1.2, "desc": "Slam the ground and stun."},
			{"name": "Bulwark", "kind": "bulwark", "cd": 14.0, "width": 5.0, "dur": 5.0, "desc": "Plant a wall that blocks one direction."},
			{"name": "Titan Stance", "kind": "stance", "cd": 40.0, "radius": 15.0, "dur": 7.0, "desc": "The boss must target you. Take much less damage."},
		]},
	"rolypoly": {"name": "Roly-Poly", "role": "tank", "health": 8.0, "speed": 4.0, "damage": 3.5, "help": 0.0,
		"basic": "Bump", "reach": 2.4, "line_when": "ult", "lines": ["All aboard!", "Hop on, hold tight!", "Rolling out!"],
		"abilities": [
			{"name": "Roll Over", "kind": "roll", "cd": 7.0, "dash": 10.0, "dmg": 30.0, "desc": "Roll into enemies and knock them aside."},
			{"name": "Curl Up", "kind": "guard", "cd": 13.0, "radius": 2.0, "dur": 3.5, "front": false, "desc": "Full guard over yourself and friends close by."},
			{"name": "Fortress Ball", "kind": "ball", "cd": 45.0, "dash": 25.0, "dmg": 40.0, "dur": 5.0, "desc": "Become a rolling fortress. Friends press A to ride."},
		]},
	"stag": {"name": "Stag Beetle", "role": "front", "health": 6.0, "speed": 7.0, "damage": 8.0, "help": 0.0,
		"basic": "Jab", "reach": 2.8, "line_when": "ult", "lines": ["Catch!", "Heads up!", "This one's heavy!"],
		"abilities": [
			{"name": "Pincer Grab", "kind": "grab", "cd": 7.0, "reach": 3.0, "dmg": 20.0, "stun": 1.5, "desc": "Pin an enemy in place."},
			{"name": "Fling", "kind": "fling", "cd": 6.0, "reach": 12.0, "dmg": 40.0, "desc": "Throw what you hold (or a pebble)."},
			{"name": "Titan Throw", "kind": "titan", "cd": 40.0, "reach": 18.0, "radius": 4.0, "dmg": 160.0, "desc": "Hurl something huge."},
		]},
	"mantis": {"name": "Praying Mantis", "role": "front", "health": 5.0, "speed": 10.0, "damage": 9.0, "help": 0.0,
		"basic": "Slash", "reach": 3.0, "line_when": "ult", "lines": ["Hold still. This won't take long.", "Blink and you'll miss it.", "Patience pays."],
		"abilities": [
			{"name": "Scythe Slash", "kind": "slash", "cd": 5.0, "reach": 3.0, "dmg": 16.0, "desc": "Quick three-hit combo."},
			{"name": "Poised Strike", "kind": "counter", "cd": 9.0, "reach": 3.0, "dmg": 55.0, "dur": 0.8, "desc": "Brace. If hit, dodge and strike back hard."},
			{"name": "Thousand Cuts", "kind": "flurry", "cd": 40.0, "reach": 5.0, "dmg": 16.0, "desc": "Rapid slashes on one enemy."},
		]},
	"bombardier": {"name": "Bombardier Beetle", "role": "front", "health": 4.5, "speed": 7.0, "damage": 9.0, "help": 0.0,
		"basic": "Boiling Shots", "reach": 10.0, "ranged": true, "rate": 0.16, "shot": 6.0, "line_when": "ult", "lines": ["Ready, aim... boil!", "Careful. Contents are hot.", "Bottoms up!"],
		"abilities": [
			{"name": "Scald Burst", "kind": "scald", "cd": 6.0, "reach": 7.0, "dmg": 48.0, "desc": "One huge blast up close. Shoves enemies away."},
			{"name": "Steam Jet", "kind": "jet", "cd": 8.0, "dash": 9.0, "dmg": 8.0, "desc": "Rocket off on a jet of steam. The cloud burns."},
			{"name": "Boiling Point", "kind": "boil", "cd": 40.0, "dur": 6.0, "desc": "Fires twice as fast, never overheats, and every shot splashes."},
		]},
	"ladybug": {"name": "Ladybug", "role": "healer", "health": 7.0, "speed": 5.0, "damage": 3.0, "help": 9.0,
		"basic": "Bonk", "reach": 2.4, "line_when": "revive", "lines": ["Up you get. Lucky you.", "Back on your feet.", "Not today, friend."],
		"abilities": [
			{"name": "Dewdrop Shot", "kind": "healshot", "cd": 4.0, "reach": 30.0, "heal": 55.0, "desc": "Lob healing at a friend, even far away."},
			{"name": "Spot Spray", "kind": "cone", "cd": 7.0, "reach": 6.0, "dmg": 25.0, "desc": "Sticky droplets damage and slow."},
			{"name": "Lucky Spots", "kind": "lucky", "cd": 45.0, "radius": 12.0, "heal": 120.0, "desc": "Team heal and revive. Heals you more when hurt."},
		]},
	"honeybee": {"name": "Honeybee", "role": "healer", "health": 6.5, "speed": 6.0, "damage": 3.0, "help": 8.0,
		"basic": "Buzz bump", "reach": 2.4, "line_when": "heal", "lines": ["Sweet relief, coming up!", "Have some honey!", "Patched up and sweet."],
		"abilities": [
			{"name": "Honey Drop", "kind": "honey", "cd": 9.0, "reach": 12.0, "radius": 4.0, "heal": 14.0, "dur": 6.0, "desc": "Puddle that heals friends in it."},
			{"name": "Stinger Jab", "kind": "jab", "cd": 3.0, "reach": 3.0, "dmg": 35.0, "desc": "Quick close poke."},
			{"name": "Hive Swarm", "kind": "swarm", "cd": 45.0, "radius": 10.0, "heal": 14.0, "dmg": 12.0, "dur": 8.0, "desc": "Bees follow you, healing and stinging."},
		]},
	"luna": {"name": "Luna Moth", "role": "healer", "health": 7.5, "speed": 4.0, "damage": 2.0, "help": 7.0,
		"basic": "Flutter slap", "reach": 2.4, "line_when": "ult", "lines": ["Rest in the glow.", "Hush now, stay close.", "The moon's got you."],
		"abilities": [
			{"name": "Moon Dust", "kind": "cloud", "cd": 8.0, "reach": 10.0, "radius": 5.0, "heal": 16.0, "dur": 4.0, "desc": "Cloud that heals over a few seconds."},
			{"name": "Wing Gust", "kind": "gust", "cd": 9.0, "reach": 8.0, "dmg": 20.0, "desc": "Blow enemies back."},
			{"name": "Moonlight Veil", "kind": "veil", "cd": 45.0, "radius": 8.0, "heal": 12.0, "dur": 8.0, "desc": "Dome of safety and slow healing."},
		]},
	"firefly": {"name": "Firefly", "role": "support", "health": 3.0, "speed": 6.0, "damage": 5.0, "help": 8.0,
		"basic": "Light bolt", "reach": 12.0, "ranged": true, "flying": true, "line_when": "first", "lines": ["Found you!", "Lighting you up!", "Nowhere to hide!"],
		"abilities": [
			{"name": "Glow Mark", "kind": "mark", "cd": 8.0, "reach": 20.0, "dur": 7.0, "desc": "Lights a beacon on an enemy for 7 seconds. Everyone does 50% more damage to it."},
			{"name": "Lantern Trail", "kind": "trail", "cd": 9.0, "dash": 12.0, "desc": "Dash, leaving a speed path."},
			{"name": "Flash Nova", "kind": "nova", "cd": 40.0, "radius": 10.0, "dmg": 40.0, "stun": 2.5, "dur": 6.0, "desc": "Stun enemies and boost the team."},
		]},
	"spider": {"name": "Spider", "role": "support", "health": 3.5, "speed": 5.0, "damage": 6.0, "help": 7.0,
		"basic": "Silk dart", "reach": 10.0, "ranged": true, "line_when": "ult", "lines": ["Stick around.", "Caught you all.", "Mind the web."],
		"abilities": [
			{"name": "Silk Line", "kind": "silk", "cd": 10.0, "reach": 15.0, "desc": "Yank a friend out of danger."},
			{"name": "Sticky Shot", "kind": "sticky", "cd": 5.0, "reach": 15.0, "dmg": 30.0, "desc": "Slow an enemy."},
			{"name": "Web Trap", "kind": "web", "cd": 40.0, "reach": 15.0, "radius": 8.0, "dur": 6.0, "desc": "Giant web that holds an area."},
		]},
	"dragonfly": {"name": "Dragonfly", "role": "support", "health": 2.5, "speed": 7.0, "damage": 4.0, "help": 9.0,
		"basic": "Air nip", "reach": 10.0, "ranged": true, "line_when": "first", "lines": ["Weak spot, right there!", "I see it, hit there!", "Eyes up, team!"],
		"abilities": [
			{"name": "Eagle Eye", "kind": "eagle", "cd": 14.0, "reach": 30.0, "dur": 7.0, "desc": "Show weak points to the whole team."},
			{"name": "Air Lift", "kind": "airlift", "cd": 12.0, "reach": 5.0, "carry": 15.0, "desc": "Carry a friend to safety."},
			{"name": "Whirlwind", "kind": "whirl", "cd": 40.0, "reach": 15.0, "radius": 7.0, "dmg": 20.0, "dur": 3.0, "desc": "Pull enemies together."},
		]},
}

# The third basic ability, picked on the select screen.
const SHARED := [
	{"name": "Pebble Toss", "kind": "pebble", "cd": 6.0, "reach": 14.0, "dmg": 35.0, "desc": "Throw a pebble from range."},
	{"name": "Second Wind", "kind": "wind", "cd": 18.0, "heal": 45.0, "desc": "Heal yourself."},
	{"name": "Quick Legs", "kind": "legs", "cd": 14.0, "dur": 4.0, "desc": "Run much faster for a moment."},
]

# health and damage scale every enemy; wait stretches the time between boss attacks,
# and pace the time between the warning for a big attack and the hit.
const DIFFICULTY_ORDER := ["easy", "medium", "hard"]
const DIFFICULTY := {
	"easy": {"name": "Easy", "health": 0.7, "damage": 0.65, "wait": 1.25, "pace": 1.0},
	"medium": {"name": "Medium", "health": 1.0, "damage": 1.0, "wait": 1.0, "pace": 0.8},
	"hard": {"name": "Hard", "health": 1.35, "damage": 1.35, "wait": 0.82, "pace": 0.68},
}

# boss ratings out of 10
const WINTER_CHANCE := 0.25  # the other bosses share the rest equally
const BOSS_ORDER := ["winter", "autumn", "dog", "mower", "chicken"]
const BOSSES := {
	"winter": {"name": "Winter Storm Spirit", "health": 8.0, "speed": 5.0, "damage": 7.0,
		"season": "winter", "minions": ["snowflea", "icemite"], "weak": ["Ice crown", "Ice heart"],
		"forecast": "A storm is on the way. Frost is creeping in."},
	"autumn": {"name": "Autumn Wraith", "health": 7.0, "speed": 8.0, "damage": 6.0,
		"season": "autumn", "minions": ["weevil", "leafcutter"], "weak": ["Acorn mask", "Lantern core"],
		"forecast": "The leaves are turning. Something rustles."},
	"dog": {"name": "The Big Dog", "health": 9.0, "speed": 7.0, "damage": 7.0,
		"season": "summer", "minions": ["flea", "tick"], "weak": ["Front paws", "Collar"],
		"forecast": "Something is barking next door."},
	"mower": {"name": "The Lawnmower", "health": 10.0, "speed": 4.0, "damage": 9.0,
		"season": "spring", "minions": ["angryant", "crawler"], "weak": ["Engine cover", "Fuel cap"],
		"forecast": "Someone is pulling the starter cord."},
	"chicken": {"name": "The Mega Chicken", "health": 8.0, "speed": 8.0, "damage": 7.0,
		"season": "spring", "minions": ["chick", "crawler"], "weak": ["Red comb", "Tail feathers"],
		"forecast": "Bawk. Bawk. Bawk. The coop door is open."},
}

# health, speed, damage as in the design doc
const MINIONS := {
	"aphid": {"name": "Aphid", "health": 1.0, "speed": 3.0, "damage": 1.0, "xp": 6, "color": Color(0.7, 0.95, 0.3), "size": 0.55},
	"grub": {"name": "Beetle grub", "health": 4.0, "speed": 2.0, "damage": 3.0, "xp": 14, "color": Color(0.95, 0.88, 0.7), "size": 0.75},
	"wasp": {"name": "Wasp", "health": 3.0, "speed": 8.0, "damage": 5.0, "xp": 28, "color": Color(1.0, 0.75, 0.1), "size": 0.6, "flying": true},
	"snowflea": {"name": "Snow flea", "health": 2.0, "speed": 7.0, "damage": 2.0, "xp": 6, "color": Color(0.6, 0.75, 0.95), "size": 0.45},
	"icemite": {"name": "Ice mite", "health": 4.0, "speed": 3.0, "damage": 4.0, "xp": 14, "color": Color(0.75, 0.95, 1.0), "size": 0.7},
	"weevil": {"name": "Acorn weevil", "health": 5.0, "speed": 2.0, "damage": 4.0, "xp": 14, "color": Color(0.55, 0.35, 0.18), "size": 0.75},
	"leafcutter": {"name": "Leafcutter ant", "health": 3.0, "speed": 5.0, "damage": 3.0, "xp": 14, "color": Color(0.75, 0.35, 0.15), "size": 0.55},
	"flea": {"name": "Flea", "health": 2.0, "speed": 9.0, "damage": 2.0, "xp": 6, "color": Color(0.35, 0.2, 0.18), "size": 0.45},
	"tick": {"name": "Tick", "health": 5.0, "speed": 2.0, "damage": 5.0, "xp": 28, "color": Color(0.5, 0.18, 0.15), "size": 0.75},
	"chick": {"name": "Baby chick", "health": 2.0, "speed": 6.0, "damage": 2.0, "xp": 9, "color": Color(1.0, 0.84, 0.25), "size": 0.6},
	"angryant": {"name": "Angry ant", "health": 3.0, "speed": 6.0, "damage": 4.0, "xp": 14, "color": Color(0.85, 0.2, 0.12), "size": 0.55},
	# The bugs that live in each area. leaps: pounces from a distance. swarm: one
	# hurt calls the others. calm: leaves you be until hit. ambush: waits buried.
	# gas: bursts into a stinging cloud. swims: crosses the pond.
	"bumble": {"name": "Bumblebee", "health": 4.0, "speed": 6.0, "damage": 4.0, "xp": 18, "color": Color(1.0, 0.76, 0.12), "size": 0.7, "flying": true, "calm": true},
	"worker": {"name": "Worker ant", "health": 2.0, "speed": 6.0, "damage": 2.0, "xp": 8, "color": Color(0.72, 0.2, 0.1), "size": 0.5, "swarm": true},
	"soldier": {"name": "Soldier ant", "health": 6.0, "speed": 4.0, "damage": 5.0, "xp": 24, "color": Color(0.5, 0.11, 0.08), "size": 0.8, "swarm": true},
	"hopper": {"name": "Sand hopper", "health": 2.0, "speed": 4.0, "damage": 2.0, "xp": 9, "color": Color(0.95, 0.72, 0.5), "size": 0.55, "leaps": true},
	"antlion": {"name": "Antlion", "health": 6.0, "speed": 5.0, "damage": 6.0, "xp": 26, "color": Color(0.72, 0.55, 0.34), "size": 0.85, "leaps": true, "ambush": true},
	"strider": {"name": "Water strider", "health": 3.0, "speed": 9.0, "damage": 3.0, "xp": 12, "color": Color(0.25, 0.36, 0.45), "size": 0.6, "swims": true},
	"boatman": {"name": "Water boatman", "health": 5.0, "speed": 4.0, "damage": 4.0, "xp": 18, "color": Color(0.3, 0.45, 0.3), "size": 0.75, "swims": true},
	"termite": {"name": "Termite", "health": 2.0, "speed": 4.0, "damage": 2.0, "xp": 8, "color": Color(0.88, 0.66, 0.4), "size": 0.5, "swarm": true},
	"jaws": {"name": "Termite soldier", "health": 7.0, "speed": 3.0, "damage": 6.0, "xp": 26, "color": Color(0.8, 0.55, 0.3), "size": 0.85, "swarm": true},
	"hornworm": {"name": "Tomato hornworm", "health": 7.0, "speed": 1.0, "damage": 3.0, "xp": 20, "color": Color(0.45, 0.78, 0.25), "size": 0.8},
	"stinkbug": {"name": "Stinkbug", "health": 5.0, "speed": 3.0, "damage": 3.0, "xp": 20, "color": Color(0.36, 0.55, 0.25), "size": 0.75, "gas": true},
	"fly": {"name": "Housefly", "health": 2.0, "speed": 9.0, "damage": 2.0, "xp": 10, "color": Color(0.24, 0.28, 0.34), "size": 0.55, "flying": true},
	"roach": {"name": "Cockroach", "health": 5.0, "speed": 8.0, "damage": 4.0, "xp": 20, "color": Color(0.52, 0.23, 0.09), "size": 0.75},
	"earwig": {"name": "Earwig", "health": 4.0, "speed": 6.0, "damage": 5.0, "xp": 16, "color": Color(0.5, 0.24, 0.13), "size": 0.65},
	"jumper": {"name": "Jumping spider", "health": 4.0, "speed": 5.0, "damage": 5.0, "xp": 22, "color": Color(0.35, 0.34, 0.42), "size": 0.7, "leaps": true},
	# Breakable seed pods and the golden beetle event, in the spirit of City Trial boxes.
	"pod": {"name": "Seed pod", "health": 2.0, "speed": 0.0, "damage": 0.0, "xp": 4, "color": Color(0.78, 0.55, 0.25), "size": 0.8, "static": true},
	"golden": {"name": "Golden beetle", "health": 9.0, "speed": 8.0, "damage": 0.0, "xp": 40, "color": Color(1.0, 0.82, 0.15), "size": 0.9, "flees": true},
	"crawler": {"name": "Grass-clipping crawler", "health": 4.0, "speed": 4.0, "damage": 3.0, "xp": 14, "color": Color(0.35, 0.75, 0.2), "size": 0.65},
}

## Things that break open. The ones with a `stat` are tough, and give way faster
## the more of that stat a bug has collected.
const PROPS := {
	"puff": {"name": "Puffball", "shape": "puff", "health": 26.0, "xp": 4, "speed": 0.0, "damage": 0.0, "static": true, "size": 0.8, "color": Color(0.95, 0.9, 0.8)},
	"bulb": {"name": "Giant bulb", "shape": "bulb", "health": 190.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.3, "color": Color(0.96, 0.42, 0.62), "stat": "heart"},
	"nest": {"name": "Ant nest", "shape": "nest", "health": 190.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.4, "color": Color(0.66, 0.42, 0.24), "stat": "cap"},
	"sand": {"name": "Sand bucket tower", "shape": "sand", "health": 26.0, "xp": 4, "speed": 0.0, "damage": 0.0, "static": true, "size": 0.8, "color": Color(0.95, 0.8, 0.5)},
	"fort": {"name": "Sand fort", "shape": "fort", "health": 190.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.4, "color": Color(0.9, 0.74, 0.44), "stat": "dew"},
	"snail": {"name": "Snail shell", "shape": "snail", "health": 30.0, "xp": 4, "speed": 0.0, "damage": 0.0, "static": true, "size": 0.8, "color": Color(0.85, 0.5, 0.35)},
	"clam": {"name": "Pearl clam", "shape": "clam", "health": 190.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.3, "color": Color(0.55, 0.5, 0.85), "stat": "wing"},
	"shroom": {"name": "Spotted mushroom", "shape": "shroom", "health": 26.0, "xp": 4, "speed": 0.0, "damage": 0.0, "static": true, "size": 0.8, "color": Color(0.5, 0.36, 0.75)},
	"log": {"name": "Hollow log", "shape": "log", "health": 210.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.3, "color": Color(0.45, 0.3, 0.19), "stat": "cap"},
	"tomato": {"name": "Ripe tomato", "shape": "tomato", "health": 26.0, "xp": 4, "speed": 0.0, "damage": 0.0, "static": true, "size": 0.85, "color": Color(0.92, 0.2, 0.13)},
	"pumpkin": {"name": "Pumpkin", "shape": "pumpkin", "health": 210.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.5, "color": Color(0.98, 0.52, 0.1), "stat": "heart"},
	"cube": {"name": "Sugar cubes", "shape": "cube", "health": 26.0, "xp": 4, "speed": 0.0, "damage": 0.0, "static": true, "size": 0.8, "color": Color(0.97, 0.97, 1.0)},
	"jar": {"name": "Cookie jar", "shape": "jar", "health": 210.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.4, "color": Color(0.35, 0.62, 0.85), "stat": "dew"},
	"pot": {"name": "Little pot", "shape": "pot", "health": 28.0, "xp": 4, "speed": 0.0, "damage": 0.0, "static": true, "size": 0.85, "color": Color(0.85, 0.46, 0.28)},
	"urn": {"name": "Old urn", "shape": "urn", "health": 210.0, "xp": 18, "speed": 0.0, "damage": 0.0, "static": true, "size": 1.4, "color": Color(0.3, 0.52, 0.66), "stat": "wing"},
}

## The guardian that holds a camp in each area, and the bonus for beating it.
const CAMPS := {
	"The Flower Bed": {"bug": "bumble", "name": "the Bumble Queen", "boon": "sap", "color": Color(1.0, 0.72, 0.2)},
	"The Ant Hill": {"bug": "soldier", "name": "the Ant Queen", "boon": "might", "color": Color(1.0, 0.3, 0.22)},
	"The Sandbox": {"bug": "antlion", "name": "the Sand King", "boon": "hearty", "color": Color(0.35, 0.88, 0.42)},
	"The Pond": {"bug": "boatman", "name": "the Pond Captain", "boon": "swift", "color": Color(0.3, 0.75, 1.0)},
	"The Woodpile": {"bug": "jaws", "name": "the Termite King", "boon": "fury", "color": Color(1.0, 0.45, 0.15)},
	"The Vegetable Patch": {"bug": "stinkbug", "name": "the Stink Baron", "boon": "spirit", "color": Color(0.8, 0.45, 1.0)},
	"The Picnic Table": {"bug": "roach", "name": "the Roach Boss", "boon": "focus", "color": Color(1.0, 0.85, 0.25)},
	"The Potting Corner": {"bug": "jumper", "name": "Old Eight-Eyes", "boon": "shell", "color": Color(0.6, 0.75, 1.0)},
}

## Camp bonuses. The whole team keeps them for the rest of the match, boss included.
const BOONS := {
	"might": {"name": "Queen's Might", "desc": "15% more damage and healing", "icon": "stat_cap", "color": Color(1.0, 0.32, 0.25)},
	"hearty": {"name": "King's Heart", "desc": "20% more health", "icon": "stat_heart", "color": Color(0.35, 0.88, 0.42)},
	"swift": {"name": "Captain's Stride", "desc": "10% faster", "icon": "stat_wing", "color": Color(0.3, 0.75, 1.0)},
	"focus": {"name": "Boss's Hustle", "desc": "12% shorter cooldowns", "icon": "stat_dew", "color": Color(1.0, 0.72, 0.15)},
	"shell": {"name": "Eight-Eyed Guard", "desc": "15% less damage taken", "icon": "guard", "color": Color(0.5, 0.65, 1.0)},
	"sap": {"name": "Royal Honey", "desc": "health slowly comes back", "icon": "nectar", "color": Color(1.0, 0.7, 0.2)},
	"spirit": {"name": "Baron's Spirit", "desc": "ultimates charge 35% faster", "icon": "sugar", "color": Color(1.0, 0.5, 0.8)},
	"fury": {"name": "King's Fury", "desc": "15% more damage to the boss", "icon": "stance", "color": Color(1.0, 0.45, 0.15)},
}

## Events while gathering. Those with no seconds are over at once.
const EVENTS := {
	"rain": {"name": "Nectar rain", "seconds": 0.0, "text": "Nectar rain! Grab the goodies."},
	"golden": {"name": "Golden beetle", "seconds": 0.0, "text": "A golden beetle is loose! Catch it."},
	"feast": {"name": "Feast", "seconds": 0.0, "text": "Feast by the flower bed!"},
	"fruit": {"name": "Look up!", "seconds": 20.0, "text": "It's raining %s! Dodge, then grab what's inside."},
	"fog": {"name": "Fog", "seconds": 32.0, "text": "Thick fog! The bugs in it all carry loot."},
	"giant": {"name": "Giant bugs", "seconds": 25.0, "text": "You're GIANT! Hit harder, shrug off more."},
	"springy": {"name": "Springy lawn", "seconds": 30.0, "text": "Springy lawn! Jump to the high places."},
	"jackpot": {"name": "Jackpot", "seconds": 30.0, "text": "Jackpot! Everything you break holds %s."},
	"race": {"name": "Race", "seconds": 40.0, "text": "Race to %s! First one there wins a charm."},
	"treasure": {"name": "Treasure", "seconds": 40.0, "text": "Treasure is buried in %s! Dig it up."},
	"lesson": {"name": "Double experience", "seconds": 30.0, "text": "Double experience! Get hunting."},
	"parade": {"name": "Ant parade", "seconds": 30.0, "text": "An ant parade! They're carrying prizes."},
	"sprinkler": {"name": "Sprinkler", "seconds": 28.0, "text": "Sprinkler! Jump over the jets for prizes."},
	"wisps": {"name": "Wisps", "seconds": 32.0, "text": "Glowing wisps! Each one charges your ultimate."},
	"bird": {"name": "Hungry bird", "seconds": 26.0, "text": "A hungry bird! Dodge its beak or hide under something."},
	"bounty": {"name": "Wanted", "seconds": 50.0, "text": "WANTED: a giant outlaw! Beat it before it gets away."},
	"tiny": {"name": "Tiny bugs", "seconds": 25.0, "text": "You're TINY! Quick as lightning and hard to hurt."},
	"hill": {"name": "Hold the hill", "seconds": 40.0, "text": "Hold the ring in %s! Stay in it for prizes."},
}

const POWERUPS := {
	"nectar": {"name": "Nectar", "desc": "Full heal", "color": Color(1.0, 0.7, 0.2)},
	"cap": {"name": "Bottle Cap", "desc": "Shield for 6 seconds", "color": Color(0.75, 0.8, 0.9)},
	"sugar": {"name": "Sugar Rush", "desc": "Cooldowns ready, faster, ultimate charge", "color": Color(1.0, 0.5, 0.8)},
}
