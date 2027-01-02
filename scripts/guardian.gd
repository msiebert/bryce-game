extends "res://scripts/striker.gd"
## The giant bug that holds a camp. It is as tough as whoever came to fight it, so
## one bug can take it alone. Hits only count while somebody stands in its ring.

const RING := 13.0
const NEARBY := 25.0  # a bug this close to the middle has come to fight
const S = preload("res://scripts/shapes.gd")

var camp: Dictionary  # its entry in Data.CAMPS
var zone: Dictionary
var home := Vector3.ZERO
var here := 0  # players in the ring
var crowd := 1.0  # how many players it is fighting; computer ones count for about half
var bite := 1.0  # how hard the best of them hits
var busy := 0.0
var attack_wait := 2.5
var attacks := 0
var root_time := 0.0
var _helpers := 3  # times it still calls for help
var _alone := 0.0
var _said := 0.0
var _charge := Vector3.ZERO


func setup_guardian(p_game: Node, p_zone: Dictionary, spot: Vector3) -> void:
	game = p_game
	zone = p_zone
	camp = Data.CAMPS[zone.name]
	id = camp.bug
	is_boss = true  # too big to shove, grab or carry
	wave = -1
	info = Data.MINIONS[id].duplicate()
	for habit in ["gas", "swarm", "leaps", "ambush", "calm", "flying"]:
		info.erase(habit)
	info.name = camp.name
	info.size = 2.4
	info.xp = 120
	home = spot
	position = spot
	radius = info.size
	var mode: Dictionary = Data.DIFFICULTY[game.difficulty]
	var threat: float = game.threat()
	max_hp = 3200.0 * (1.0 + 0.25 * threat) * (1.0 + 0.85 * (game.team_growth() - 1.0)) * mode.health
	hp = max_hp
	power = 36.0 * (1.0 + 0.3 * threat) * (1.0 + 0.7 * (game.team_toughness() - 1.0)) * mode.damage
	pace = mode.pace
	model = Models.minion(id, info.color.lerp(camp.color, 0.3), info.size)
	add_child(model)
	_crown()
	motion = Motion.new(model)


func _crown() -> void:
	var heads: Array = model.get_meta("heads", [])
	if heads.is_empty():
		return
	var crown := S.pivot(heads[0], Vector3(0, 0.3, 0.05))
	for i in 7:
		var a := i * TAU / 7.0
		var b := (i + 1) * TAU / 7.0
		var at := Vector3(cos(a), 0, sin(a)) * 0.17
		S.rod(crown, at, Vector3(cos(b), 0, sin(b)) * 0.17, 0.05, Color(1.0, 0.8, 0.15))
		S.rod(crown, at, at * 1.3 + Vector3(0, 0.2, 0), 0.05, Color(1.0, 0.8, 0.15), 0.01)
		S.ball(crown, Vector3.ONE * 0.06, camp.color, at * 1.32 + Vector3(0, 0.21, 0), 1.0)


func body_radius() -> float:
	return radius * 0.75


func body_height() -> float:
	return radius * 1.6


func in_ring(p: Node3D) -> bool:
	return in_ring_at(p.position)


func close_by(p: Node3D) -> bool:
	return Vector2(p.position.x - home.x, p.position.z - home.z).length() <= NEARBY


func in_ring_at(at: Vector3) -> bool:
	return Vector2(at.x - home.x, at.z - home.z).length() <= RING


func _physics_process(delta: float) -> void:
	if not alive():
		return
	age += delta
	_timers(delta)
	_watch(delta)
	_run_pending(delta)
	var standing: Array = game.standing_players()
	var close := standing.filter(in_ring)
	here = close.size()
	_size_up(delta)
	_said -= delta
	root_time -= delta
	var busy_now := busy > 0.0
	busy -= delta
	if _charge != Vector3.ZERO:
		position += _charge * delta
	var goal := home
	if close.is_empty():
		_alone += delta
		if _alone > 5.0:
			hp = minf(max_hp, hp + max_hp * 0.08 * delta)
	else:
		_alone = 0.0
		var target: Node3D = close[0]
		for p in close:
			if p.position.distance_to(position) < target.position.distance_to(position):
				target = p
		goal = target.position
		if stun_time <= 0.0 and not busy_now:
			attack_wait -= delta * (0.6 if slow_time > 0.0 else 1.0)
			if attack_wait <= 0.0:
				_attack(target, close)
	var way := Vector3(goal.x - position.x, 0, goal.z - position.z)
	var speed := 0.0
	if stun_time <= 0.0 and not busy_now and way.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), minf(1.0, delta * 5.0))
		if root_time <= 0.0 and way.length() > (radius + 1.2 if here > 0 else 0.5):
			speed = (2.5 + Data.MINIONS[id].speed * 0.35) * (0.5 if slow_time > 0.0 else 1.0)
			position += way.normalized() * speed * delta
	# It never leaves its ring.
	var out := Vector2(position.x - home.x, position.z - home.z).limit_length(RING - 2.0)
	position = Vector3(home.x + out.x, position.y, home.z + out.y)
	_settle(delta, way.normalized() if speed > 0.0 else Vector3.ZERO)
	motion.step(delta, speed if _charge == Vector3.ZERO else 12.0, position.y > game.yard.ground(position) + 0.15, fall, 0.0, stun_time > 0.0)


func _attack(target: Node3D, close: Array) -> void:
	var power := self.power * (1.0 + 0.15 * (crowd - 1.0))
	attacks += 1
	attack_wait = 1.5 if hp > max_hp * 0.5 else 1.0
	match attacks % 4:
		1:  # slams down where somebody is going
			var at := _aim(target, 1.0, 0.8 if randf() < 0.6 else 0.0)
			_warn_circle(at, 4.5, 1.0)
			busy = 1.2 * pace
			_later(0.8, motion.strike.bind(0.4))
			_later(1.0, func() -> void:
				game.sfx.play("slam")
				_circle_hit(at, 4.5, power, "ground", 12.0))
			if hp < max_hp * 0.5:
				# Angry now: straight into another one.
				_later(1.05, func() -> void:
					var next := _aim(target, 0.8, 0.6)
					_warn_circle(next, 4.5, 0.8)
					_later(0.8, func() -> void:
						motion.strike(0.3)
						game.sfx.play("slam", 1.1)
						_circle_hit(next, 4.5, power, "ground", 12.0)))
				busy = 2.1 * pace
		2:  # something falls on everyone, where they stand and where they're heading
			for p in close:
				_drop(_aim(p, 1.2, 0.0), 2.6, 1.2, power * 0.8, camp.color, Vector3.ONE * 1.4, "boulder")
				_drop(_aim(p, 1.2, 1.0), 2.6, 1.3, power * 0.8, camp.color, Vector3.ONE * 1.4, "boulder")
			busy = 0.7 * pace
		3:  # charges
			var from := Vector3(position.x, 0, position.z)
			var to := _aim(target, 1.0, 0.7)
			var way := (to - from).normalized()
			var flat := Vector2(from.x - home.x + way.x * 16.0, from.z - home.z + way.z * 16.0).limit_length(RING - 2.0)
			var end := home + Vector3(flat.x, 0, flat.y)
			rotation.y = atan2(-way.x, -way.z)
			_warn_line(from, end, 5.0, 1.0)
			busy = 1.5 * pace
			_later(1.0, func() -> void:
				if root_time > 0.0:
					return
				game.sfx.play("dash")
				_charge = (end - from) / (0.35 * pace)
				_lane_hit(from, end, 2.9, power * 1.1))
			_later(1.35, func() -> void: _charge = Vector3.ZERO)
		_:  # shakes the ground all around itself
			var at := Vector3(position.x, 0, position.z)
			_warn_circle(at, 7.0, 1.1)
			busy = 1.3 * pace
			_later(1.1, func() -> void:
				game.sfx.play("slam", 0.8)
				_circle_hit(at, 7.0, power * 0.9, "ground", 18.0))
			if hp < max_hp * 0.5:
				# The ground heaves again, further out. Stay close or jump.
				_later(1.2, _warn_circle.bind(at, 11.0, 0.9))
				_later(2.1, func() -> void:
					game.sfx.play("slam", 0.65)
					_circle_hit(at, 11.0, power * 0.7, "ground", 14.0))
				busy = 2.3 * pace
	game.sfx.play("swat", 0.7)


## Matches itself to whoever is near: at once when they come, slowly when they
## leave, so nobody wins by stepping out for a moment.
func _size_up(delta: float) -> void:
	var near: Array = game.players.filter(close_by)
	if near.is_empty():
		return
	crowd = maxf(maxf(1.0, game.team_size(near)), crowd - 0.3 * delta)
	bite = game.team_bite(near)


## Somebody in the ring: full damage. Nobody: mostly wasted.
func guard() -> float:
	return 1.0 if here > 0 else 0.1


func vulnerability() -> float:
	return super.vulnerability() * guard() / (bite * (1.0 + 1.3 * (crowd - 1.0)))


func take_hit(amount: float, attacker: Node, combo := false) -> void:
	if not alive():
		return
	if guard() < 1.0 and _said <= 0.0:
		_said = 1.6
		Fx.text(get_parent(), position + Vector3(0, 2.5, 0), "GUARDED! Step into the ring", Color(0.6, 0.8, 1.0), 64)
	super.take_hit(amount, attacker, combo)
	if alive() and _helpers > 0 and hp < max_hp * 0.25 * _helpers:
		_helpers -= 1
		call_help(2 + roundi(crowd))


func call_help(count: int) -> void:
	for i in count:
		var a := TAU * i / count + age
		var spot: Vector3 = game.yard.push_out(home + Vector3(cos(a), 0, sin(a)) * 8.0, 1.0, false)
		var bug = game.spawn_enemy(zone.bugs.pick_random(), spot, -1)
		bug.rouse()


func rouse() -> void:
	pass


func push(_velocity: Vector3) -> void:
	pass


func stun(seconds: float) -> void:
	super.stun(seconds * 0.35)


func root(seconds: float) -> void:
	root_time = maxf(root_time, seconds)


func _die(attacker: Node) -> void:
	pending.clear()
	super._die(attacker)
