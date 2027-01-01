extends RefCounted
## Surprises while gathering, in the spirit of City Trial. Some are over at
## once; the rest change the yard for a while. None comes back until every
## other one has been.

const Data = preload("res://scripts/data.gd")
const Fx = preload("res://scripts/fx.gd")
const S = preload("res://scripts/shapes.gd")
const Icons = preload("res://scripts/icons.gd")
const Gear = preload("res://scripts/gear.gd")

const FRUIT := {
	"spring": ["cherries", Color(0.85, 0.08, 0.16)], "summer": ["tennis balls", Color(0.8, 0.95, 0.2)],
	"autumn": ["acorns", Color(0.55, 0.33, 0.14)], "winter": ["snowballs", Color(0.92, 0.96, 1.0)],
}

var game: Node
var kind := ""  # the one going on now
var left := 0.0
var stat := ""  # what everything holds in a jackpot
var goal := {}  # somewhere to go: {at, name, color}
var arrived: Array = []
var _bag: Array = []
var _next := 0.0
var _falling: Array = []
var _sign: Node3D


func _init(p_game: Node) -> void:
	game = p_game


func pick() -> String:
	if _bag.is_empty():
		_bag = Data.EVENTS.keys()
		_bag.shuffle()
	return _bag.pop_back()


func start(which: String) -> void:
	stop()
	var info: Dictionary = Data.EVENTS[which]
	var words: String = info.text
	kind = which if info.seconds > 0.0 else ""
	left = info.seconds
	match which:
		"rain":
			for p in game.players:
				for i in 5:
					game._drop_loot(p.position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
		"golden":
			var a := randf() * TAU
			game.spawn_enemy("golden", Vector3(cos(a) * 26.0, 0, sin(a) * 26.0), -1)
		"feast":
			for i in 12:
				game.spawn_enemy("aphid", game._spot_in(Vector3(0, 0, -24), Vector2(8, 5)))
				game.spawn_enemy("pod", game._spot_in(Vector3(0, 0, -24), Vector2(10, 6)), -1)
		"fruit":
			words = words % FRUIT[game.yard.season][0]
		"fog":
			_fog(0.035)
			for p in game.standing_players():
				var a := randf() * TAU
				for i in 3:
					game.spawn_enemy("wasp", p.position + Vector3(cos(a + i * 0.3), 0, sin(a + i * 0.3)) * 17.0)
		"giant":
			for p in game.players:
				p.motion.size = Vector3.ONE * 1.8
				Fx.ring(game.world, p.position, 4.0, Color(0.6, 1.0, 0.4), 0.6)
		"jackpot":
			stat = Icons.STATS.keys().pick_random()
			words = words % Icons.STATS[stat].name
			for zone in game.ZONES:
				if zone.has("small"):
					game._stock(zone, 7, 1)
		"race":
			var middle := Vector3.ZERO
			for p in game.players:
				middle += p.position / game.players.size()
			var zones: Array = game.ZONES.filter(func(z: Dictionary) -> bool: return z.has("small") and z.at.distance_to(middle) > 38.0)
			var zone: Dictionary = zones.pick_random()
			_point_at(game._open_spot(zone, 3.0), "Finish", Color(1.0, 0.85, 0.2))
			words = words % zone.name
		"treasure":
			var zone: Dictionary = game.ZONES.filter(func(z: Dictionary) -> bool: return z.has("small")).pick_random()
			for i in 8 + 2 * game.players.size():
				game._bury(game._open_spot(zone, 1.5))
			_point_at(zone.at, "Treasure", Color(1.0, 0.75, 0.3), false)
			words = words % zone.name
	game.banner("Event: " + words, 4.5)
	game.sfx.play("event")


func run(delta: float) -> void:
	for item in _falling.duplicate():
		item.time -= delta
		if item.time <= 0.0:
			_falling.erase(item)
			_land(item.at)
	if kind == "":
		return
	left -= delta
	if kind == "fruit":
		_next -= delta
		if _next <= 0.0 and left > 1.5:
			_next = 0.55 / sqrt(game.players.size())
			_fruit()
	elif kind == "race":
		_finish_line()
	if left <= 0.0:
		stop()


func stop() -> void:
	match kind:
		"fog":
			_fog(0.0)
		"giant":
			for p in game.players:
				p.motion.size = Vector3.ONE
	kind = ""
	goal = {}
	arrived = []
	if is_instance_valid(_sign):
		_sign.queue_free()
	_sign = null


func _point_at(at: Vector3, name: String, color: Color, ring := true) -> void:
	goal = {"at": at, "name": name, "color": color}
	_sign = S.pivot(game.world, at)
	Gear.beam(_sign, Color(color, 1.0))
	if ring:
		Fx.hoop(_sign, Vector3.ZERO, 3.5, Color(color, 0.95), 0.4)


## The first one there gets the best of it, but everyone who makes it gets some.
func _finish_line() -> void:
	for p in game.standing_players():
		if arrived.has(p) or Vector2(p.position.x - goal.at.x, p.position.z - goal.at.z).length() > 3.9:
			continue
		arrived.append(p)
		if arrived.size() == 1:
			game.banner("P%d wins the race!" % (p.index + 1), 3.0)
			game._drop_loot(p.position, "", "charm")
			for i in 2:
				p.add_patch(Icons.STATS.keys().pick_random())
		for i in 2:
			p.add_patch(Icons.STATS.keys().pick_random())
		Fx.ring(game.world, p.position, 4.0, goal.color, 0.6)
		game.sfx.play("charm")
	if arrived.size() >= game.players.size():
		left = 0.0


## Lands near somebody, often where they're about to be. Most have something inside.
func _fruit() -> void:
	var standing: Array = game.standing_players()
	if standing.is_empty():
		return
	var p = standing.pick_random()
	var near := 2.5 if randf() < 0.45 else 13.0
	var at: Vector3 = p.position + Vector3(randf_range(-near, near), 0, randf_range(-near, near))
	at = Vector3(clampf(at.x, -95, 95), 0, clampf(at.z, -95, 95))
	Fx.warn_circle(game.world, at, 3.0, 1.15)
	var shot := S.ball(game.world, Vector3.ONE * 2.2, FRUIT[game.yard.season][1], at + Vector3(0, 24, 0))
	var tween := shot.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(shot, "position:y", 0.8, 1.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(shot.queue_free)
	_falling.append({"at": at, "time": 1.15})


func _land(at: Vector3) -> void:
	var color: Color = FRUIT[game.yard.season][1]
	game.sfx.play("acorn", 0.8)
	Fx.ring(game.world, at, 3.0, color)
	Fx.burst(game.world, at + Vector3(0, 0.6, 0), color, 10, 2.5)
	var hurt: float = 26.0 * (1.0 + 0.6 * game.threat()) * Data.DIFFICULTY[game.difficulty].damage
	for p in game.standing_players():
		var off := Vector3(p.position.x - at.x, 0, p.position.z - at.z)
		if off.length() < 3.3 and p.position.y < at.y + 5.0 and p.take_damage(hurt, at, "air", null):
			p.push(off.normalized() * 12.0)
	var luck := randf()
	if luck < 0.65:
		game._drop_loot(at, "", "stat" if luck < 0.5 else "power")


func _fog(extra: float) -> void:
	for node in game.yard.find_children("*", "WorldEnvironment", true, false):
		var air: Environment = node.environment
		if not air.has_meta("clear"):
			air.set_meta("clear", air.fog_density)
		var tween: Tween = node.create_tween().set_parallel()
		tween.tween_property(air, "fog_density", air.get_meta("clear") + extra, 2.0)
		tween.tween_property(air, "fog_sky_affect", 0.85 if extra > 0.0 else 0.0, 2.0)
