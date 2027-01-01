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
static var _bag: Array = []  # carries on into the next match, so they all get a turn
var _next := 0.0
var _falling: Array = []
var _sign: Node3D
var _things: Array = []  # what this event put in the yard
var _spin := 0.0
var _held := 0.0
var _hops := {}  # player -> jets jumped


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
		"parade":
			_parade()
		"sprinkler":
			_sprinkler()
		"wisps":
			for p in game.humans():
				for i in 9:
					_wisp(p.position + Vector3(randf_range(-24, 24), 0, randf_range(-24, 24)))
		"bird":
			_next = 2.0
		"bounty":
			_bounty()
		"tiny":
			for p in game.players:
				p.motion.size = Vector3.ONE * 0.55
				Fx.ring(game.world, p.position, 2.0, Color(0.6, 0.9, 1.0), 0.6)
		"hill":
			var zone: Dictionary = game.ZONES.filter(func(z: Dictionary) -> bool: return z.has("small")).pick_random()
			_point_at(game._open_spot(zone, 5.0), "Hold it!", Color(0.5, 1.0, 0.45), false)
			Fx.hoop(_sign, Vector3.ZERO, 7.0, Color(0.5, 1.0, 0.45, 0.95), 0.4)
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
	else:
		_go_on(delta)
	if left <= 0.0:
		stop()


func stop() -> void:
	match kind:
		"fog":
			_fog(0.0)
		"giant", "tiny":
			for p in game.players:
				p.motion.size = Vector3.ONE
	for thing in _things:
		if is_instance_valid(thing):
			if thing in game.enemies:
				Fx.burst(game.world, thing.position, Color(0.6, 0.5, 0.35), 8, 2.0)
				game.enemies.erase(thing)
			thing.queue_free()
	_things = []
	_hops = {}
	_held = 0.0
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
			game.banner("%s wins the race!" % p.tag(), 3.0)
			game._drop_loot(p.position, "", "charm")
			for i in 2:
				p.add_patch(Icons.STATS.keys().pick_random())
		for i in 2:
			p.add_patch(Icons.STATS.keys().pick_random())
		Fx.ring(game.world, p.position, 4.0, goal.color, 0.6)
		game.sfx.play("charm")
	if game.humans().all(arrived.has):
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


# --- what goes on while one lasts ------------------------------------------

func _go_on(delta: float) -> void:
	_things = _things.filter(func(thing) -> bool: return is_instance_valid(thing))
	match kind:
		"parade":
			_march(delta)
		"sprinkler":
			_spray(delta)
		"wisps":
			_drift(delta)
		"bird":
			_next -= delta
			if _next <= 0.0 and left > 1.5:
				_next = 2.2 / sqrt(game.humans().size())
				_swoop()
		"bounty":
			_hunt()
		"hill":
			_hold(delta)


func _somebody() -> Node3D:
	var standing: Array = game.humans().filter(func(p) -> bool: return not p.downed)
	return standing.pick_random() if not standing.is_empty() else null


## Ants in single file, each with something good on its back. They mind their
## own business until somebody hits one.
func _parade() -> void:
	var p := _somebody()
	if not p:
		return
	var way := Vector3(-p.position.x, 0, -p.position.z).normalized()
	if way == Vector3.ZERO:
		way = Vector3.RIGHT
	var start: Vector3 = p.position * Vector3(1, 0, 1) + way.cross(Vector3.UP) * 9.0 - way * 6.0
	for i in 8 + game.players.size() * 2:
		var at: Vector3 = start - way * i * 2.2
		var ant = game.spawn_enemy("worker", game.yard.push_out(Vector3(clampf(at.x, -94, 94), 0, clampf(at.z, -94, 94)), 0.8, false), -1)
		ant.set_meta("crumb", ant.info)
		ant.set_meta("way", way)
		ant.info = ant.info.duplicate()
		ant.info.calm = true
		ant.info.speed = -2.3
		S.dress(S.ball(ant, Vector3(1.0, 0.8, 1.0), [Color(1.0, 0.5, 0.6), Color(1.0, 0.85, 0.3), Color(0.5, 0.85, 1.0)][i % 3], Vector3(0, 1.7, 0)), "paint")
		_things.append(ant)


func _march(delta: float) -> void:
	for ant in _things:
		if not ant.alive():
			continue
		if ant.roused > 0.0:
			ant.info = ant.get_meta("crumb")
			continue
		var way: Vector3 = ant.get_meta("way")
		var to: Vector3 = ant.position + way * 3.4 * delta
		if maxf(absf(to.x), absf(to.z)) > 93.0:
			ant.set_meta("way", -way)
		ant.position = game.yard.push_out(to, 0.8, false)
		ant.rotation.y = atan2(-way.x, -way.z)


const JET := 20.0

## Three jets of water sweep round like the hands of a clock.
func _sprinkler() -> void:
	var p := _somebody()
	if not p:
		return
	var at: Vector3 = p.position * Vector3(1, 0, 1) + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
	var head := S.pivot(game.world, at.limit_length(85.0))
	S.dress(S.cylinder(head, 1.1, 0.5, Color(0.2, 0.55, 0.3), Vector3(0, 0.25, 0)), "plastic")
	S.dress(S.cylinder(head, 0.4, 1.3, Color(0.95, 0.75, 0.2), Vector3(0, 0.9, 0)), "metal")
	for i in 3:
		var a := i * TAU / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		S.rod(head, Vector3(0, 0.9, 0), out * JET + Vector3(0, 0.55, 0), 0.24, Color(0.45, 0.8, 1.0, 0.75), 0.5)
		for k in 9:
			S.ball(head, Vector3.ONE * (0.5 + k * 0.07), Color(0.85, 0.96, 1.0, 0.8), out * (2.0 + k * 2.1) + Vector3(0, 0.75, 0), 0.3)
	_spin = 0.0
	_things.append(head)


func _spray(delta: float) -> void:
	if _things.is_empty():
		return
	var head: Node3D = _things[0]
	var before := _spin
	_spin += delta * (0.75 + 0.5 * (1.0 - left / Data.EVENTS.sprinkler.seconds))
	head.rotation.y = -_spin
	for p in game.humans():
		var off := Vector2(p.position.x - head.position.x, p.position.z - head.position.z)
		if p.downed or off.length() > JET or off.length() < 1.5 or p.position.y > 6.0:
			continue
		var gap := fposmod(off.angle() - before, TAU / 3.0)
		if gap > _spin - before:
			continue
		if p.position.y > game.yard.ground(p.position) + 0.7:
			_hops[p] = _hops.get(p, 0) + 1
			Fx.text(game.world, p.position, "%d!" % _hops[p], Color(0.5, 0.9, 1.0), 80)
			p.heal(12.0, null)
			p.gain_xp(8)
			game.sfx.play("pickup")
			if _hops[p] % 3 == 0:
				game._drop_loot(p.position, "", "charm" if _hops[p] % 6 == 0 else "power")
		else:
			game.sfx.play("splash")
			Fx.burst(game.world, p.position + Vector3(0, 1, 0), Color(0.6, 0.88, 1.0), 12, 3.0)
			if p.take_damage(10.0, head.position, "air", null):
				p.push(Vector3(off.x, 0, off.y).normalized() * 18.0)


func _wisp(at: Vector3) -> void:
	at = game.yard.push_out(Vector3(clampf(at.x, -94, 94), 0, clampf(at.z, -94, 94)), 1.0, false)
	var wisp := S.pivot(game.world, at + Vector3(0, game.yard.ground(at) + 1.5, 0))
	wisp.set_meta("phase", randf() * TAU)
	var tint: Color = [Color(0.55, 1.0, 0.75), Color(0.6, 0.8, 1.0), Color(1.0, 0.75, 1.0)].pick_random()
	S.ball(wisp, Vector3.ONE * 0.9, tint, Vector3.ZERO, 1.6)
	S.ball(wisp, Vector3.ONE * 1.9, Color(tint, 0.25), Vector3.ZERO, 0.6)
	_things.append(wisp)


func _drift(delta: float) -> void:
	for wisp in _things:
		var phase: float = wisp.get_meta("phase") + delta
		wisp.set_meta("phase", phase)
		wisp.position += Vector3(cos(phase * 0.7), cos(phase * 2.0) * 0.5, sin(phase * 0.9)) * 1.6 * delta
		for p in game.humans():
			if p.downed or p.position.distance_to(wisp.position - Vector3(0, 1.2, 0)) > 2.3:
				continue
			p.ult_charge = minf(1.0, p.ult_charge + 0.14)
			p.gain_xp(10)
			Fx.burst(game.world, wisp.position, Color(0.8, 1.0, 0.9), 10, 2.0)
			game.sfx.play("glow")
			wisp.queue_free()
			break
	if _things.size() < game.humans().size() * 5 and left > 6.0:
		var near := _somebody()
		if near:
			_wisp(near.position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)))


## A beak as big as a bug comes down where somebody is heading.
func _swoop() -> void:
	var p := _somebody()
	if not p:
		return
	var at: Vector3 = p.position + (p.velocity if "velocity" in p else Vector3.ZERO) * Vector3(1, 0, 1) * randf_range(0.0, 0.9)
	at = Vector3(clampf(at.x, -95, 95), p.position.y, clampf(at.z, -95, 95))
	Fx.warn_circle(game.world, at, 4.0, 1.15)
	var bird := S.pivot(game.world, at + Vector3(0, 34, 0))
	_things.append(bird)
	var feather := Color(0.13, 0.14, 0.2)
	S.dress(S.ball(bird, Vector3(5.0, 5.0, 5.0), feather, Vector3(0, 7.0, 0)), "fuzz")
	S.dress(S.ball(bird, Vector3(8.0, 9.0, 8.0), feather.lightened(0.06), Vector3(0, 12.5, 2.0)), "fuzz")
	S.dress(S.rod(bird, Vector3(0, 5.6, 0), Vector3(0, 0.1, 0), 1.3, Color(1.0, 0.66, 0.15), 0.08), "shell")
	for side in [-1.0, 1.0]:
		S.dress(S.ball(bird, Vector3(1.2, 1.2, 0.8), Color(1.0, 0.95, 0.8), Vector3(side * 1.6, 7.2, -1.9)), "eye")
		S.dress(S.ball(bird, Vector3(0.6, 0.6, 0.5), Color(0.05, 0.05, 0.08), Vector3(side * 1.7, 7.0, -2.3)), "eye")
		S.dress(S.ball(bird, Vector3(11.0, 1.2, 5.5), feather, Vector3(side * 8.0, 14.0, 2.0)), "fuzz").rotation.z = side * 0.35
	var tween := bird.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(0.55)
	tween.tween_property(bird, "position:y", at.y, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_strike.bind(at))
	tween.tween_interval(0.25)
	tween.tween_property(bird, "position:y", at.y + 40.0, 0.8).set_ease(Tween.EASE_IN)
	tween.tween_callback(bird.queue_free)


func _strike(at: Vector3) -> void:
	game.sfx.play("peck", 0.8)
	Fx.ring(game.world, at, 4.0, Color(1.0, 0.7, 0.3))
	Fx.burst(game.world, at + Vector3(0, 0.5, 0), Color(0.45, 0.32, 0.2), 12, 3.0)
	var hurt: float = 42.0 * (1.0 + 0.5 * game.threat()) * Data.DIFFICULTY[game.difficulty].damage
	var caught := false
	for p in game.standing_players():
		var off := Vector3(p.position.x - at.x, 0, p.position.z - at.z)
		# Anything overhead keeps the beak off.
		if off.length() > 4.3 or absf(p.position.y - at.y) > 5.0 or game.yard.ground(p.position, 60.0) > p.position.y + 2.5:
			continue
		if p.take_damage(hurt, at, "air", null):
			caught = true
			p.push(off.normalized() * 16.0)
	if not caught:
		game._drop_loot(at, "", "power" if randf() < 0.35 else "stat")


func _bounty() -> void:
	var p := _somebody()
	if not p:
		return
	var a := randf() * TAU
	var at: Vector3 = game.yard.push_out((p.position * Vector3(1, 0, 1) + Vector3(cos(a), 0, sin(a)) * 24.0).limit_length(88.0), 2.0, false)
	var outlaw = game.spawn_enemy(["soldier", "earwig", "jaws", "roach"].pick_random(), at, -1)
	outlaw.max_hp = 750.0 * (1.0 + 0.7 * (game.team_size() - 1.0)) * game.team_growth() * Data.DIFFICULTY[game.difficulty].health
	outlaw.hp = outlaw.max_hp
	outlaw.fierce = 1.0
	outlaw.motion.size = Vector3.ONE * 1.9
	_point_at(at, "Wanted!", Color(1.0, 0.35, 0.25), false)
	_things.append(outlaw)


func _hunt() -> void:
	if not _things.is_empty() and _things[0].alive():
		_things[0].rouse()
		goal.at = _things[0].position
		_sign.position = _things[0].position
		return
	game.banner("Outlaw caught! The reward is yours.", 3.0)
	game.sfx.play("team")
	game._drop_loot(goal.at, "", "charm")
	for i in 2 + game.humans().size():
		game._drop_loot(goal.at + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), "", "power" if i == 0 else "stat")
	left = 0.0


## Every five seconds somebody holds the ring, it pays out and more bugs come.
func _hold(delta: float) -> void:
	var inside: Array = game.humans().filter(func(p) -> bool: return not p.downed and Vector2(p.position.x - goal.at.x, p.position.z - goal.at.z).length() < 7.4)
	if inside.is_empty():
		return
	_held += delta
	if _held < 5.0:
		return
	_held = 0.0
	Fx.ring(game.world, goal.at, 7.0, goal.color, 0.6)
	game.sfx.play("charm")
	for p in inside:
		p.add_patch(Icons.STATS.keys().pick_random())
		p.gain_xp(12)
		if randf() < 0.4:
			p.add_powerup(Data.POWERUPS.keys().pick_random())
	for i in 2 + inside.size():
		var a := randf() * TAU
		var bug = game.spawn_enemy(Data.BOSSES[game.boss_id].minions.pick_random(), game.yard.push_out(goal.at + Vector3(cos(a), 0, sin(a)) * 14.0, 0.8, false), -1)
		bug.rouse()
