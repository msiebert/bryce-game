extends "res://scripts/pad.gd"
## A computer teammate's brain. It holds a pad like anybody else: it looks at the
## yard, then decides where to push the stick and what to press. It stays with the
## nearest human, and leaves the loot to them.

const Fx = preload("res://scripts/fx.gd")
const Abilities = preload("res://scripts/abilities.gd")
const SLOTS := ["a1", "a2", "shared", "ult"]
const ROLE_ORDER := ["healer", "tank", "front", "support"]
const LEASH := 20.0  # how far from its leader it will go after something

var game
var me: Node3D
var _foe: Node3D
var _think := 0.0
var _cast_wait := 2.0
var _power_wait := 6.0
var _scared := 0.0  # how long it has been standing in something's way
var _nerve := 0.3  # how long it takes to notice
var _flee := Vector3.ZERO
var _last := Vector3.ZERO
var _stuck := 0.0
var _around := 0.0
var _around_way := 1.0
var _lost := 0.0


func _init(p_game = null) -> void:
	super(-100)
	cpu = true
	game = p_game


## Bugs that round out a team: the missing roles first, and nobody twice.
static func line_up(data, taken: Array, count: int, turn := 0) -> Array:
	var roles := {}
	for id in taken:
		roles[data.BUGS[id].role] = true
	var order := ROLE_ORDER.filter(func(r: String) -> bool: return not roles.has(r)) + ROLE_ORDER.filter(func(r: String) -> bool: return roles.has(r))
	var team := []
	for i in count:
		var role: String = order[i % order.size()]
		var choices: Array = data.BUG_ORDER.filter(func(id: String) -> bool: return data.BUGS[id].role == role and not id in taken and not id in team)
		team.append(choices[turn % choices.size()])
	return team


func poll() -> void:
	_before = _now
	_now = {}
	move = Vector2.ZERO
	look = Vector2.ZERO
	if not game or not is_instance_valid(me) or me.downed or game.get_tree().paused or game.inputs_locked():
		return
	var delta := 1.0 / Engine.physics_ticks_per_second
	_cast_wait -= delta
	_power_wait -= delta
	_think -= delta
	var leader := _leader()
	if _think <= 0.0:
		_think = 0.25
		_foe = _pick_foe(leader)
	if not is_instance_valid(_foe) or not _foe.alive():
		_foe = null
	var goal := Vector3.INF
	var near_enough := 0.6
	var friend := _fallen()
	if _in_danger(delta):
		goal = _flee
	elif friend:
		goal = friend.position
		near_enough = 1.9
		if _gap(friend.position) < 2.5:
			_now["interact"] = true
	elif _foe:
		goal = _fight(_foe)
		if goal != Vector3.INF and _foe.has_method("in_ring"):
			goal = _foe.home + (goal - _foe.home).limit_length(_foe.RING - 1.5)
	elif leader:
		goal = _keep_up(leader, delta)
		near_enough = 1.5
	if not friend:
		_use_abilities()
	_walk(goal, near_enough, delta)


func _gap(at: Vector3) -> float:
	return Vector2(at.x - me.position.x, at.z - me.position.z).length()


func _leader() -> Node3D:
	var best: Node3D = null
	for p in game.humans():
		if not p.downed and (not best or _gap(p.position) < _gap(best.position)):
			best = p
	return best


## Somebody who is down, if nobody closer can go.
func _fallen() -> Node3D:
	for p in game.players:
		if p == me or not p.downed or not p.cpu and not game.boss and _gap(p.position) > 30.0:
			continue
		var mine := _gap(p.position)
		if game.players.all(func(other) -> bool: return other == me or not other.cpu or other.downed or other.position.distance_to(p.position) >= mine):
			return p
	return null


func _pick_foe(leader: Node3D) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for e in game.targets():
		var d: float = _gap(e.position) - e.radius
		if e.is_boss:
			# Goes to a camp with its leader, and sees it through if either steps out to dodge.
			if e.has_method("in_ring") and not (leader and (e.in_ring(leader) or e == _foe and e.close_by(leader))):
				continue
			d -= 3.0
		elif e.info.get("static", false) or e.info.get("calm", false) and e.roused <= 0.0 or absf(e.position.y - me.position.y) > 3.0:
			continue
		elif leader and e.position.distance_to(leader.position) > LEASH:
			continue
		if d > 45.0 and not e.is_boss:
			continue
		if e.prey and not e.prey.cpu:
			d -= 6.0  # somebody's about to get bitten
		if e.mark_time > 0.0:
			d -= 6.0
		if d < best_score:
			best_score = d
			best = e
	return best


# --- getting about -------------------------------------------------------------

func _covered(at: Vector3) -> bool:
	return game.get_tree().get_nodes_in_group("warnings").any(func(w: Node) -> bool: return w.get_meta("covers").call(at))


## Notices a big attack a moment late, like anybody would, then finds the nearest way out.
func _in_danger(delta: float) -> bool:
	if not _covered(me.position):
		_scared = 0.0
		_nerve = randf_range(0.2, 0.5)
		return false
	_scared += delta
	if _scared < _nerve:
		return false
	var turn := randf() * TAU
	var tries := 0
	var ringed: bool = _foe != null and _foe.has_method("in_ring")
	# At a camp, somewhere inside the ring if there is anywhere.
	for reach in [2.5, 4.5, 7.0, 10.0, 13.0, 2.5, 4.5, 7.0, 10.0, 13.0] if ringed else [2.5, 4.5, 7.0, 10.0, 13.0]:
		tries += 1
		for i in 12:
			var spot: Vector3 = me.position + Vector3(cos(turn + i * TAU / 12.0), 0, sin(turn + i * TAU / 12.0)) * reach
			if ringed and tries <= 5 and not _foe.in_ring_at(spot):
				continue
			if not _covered(spot) and (not game.boss or Vector2(spot.x, spot.z).length() < 26.0):
				if _flee == Vector3.ZERO or _covered(_flee) or _gap(_flee) < 0.8 or _gap(_flee) > 16.0:
					_flee = spot
				if _scared > _nerve + 0.15 and me.dodge_timer <= 0.0 and _gap(_flee) > 2.5:
					_now["dodge"] = true
				return true
	_now["jump"] = true
	return false


func _fight(e: Node3D) -> Vector3:
	var gap: float = _gap(e.position) - e.radius
	var reach: float = me.info.reach
	var want := reach * 0.65 if me.info.get("ranged", false) else maxf(0.9, reach - 1.1)
	_aim(e.position)
	if gap <= reach + 0.3:
		_now["basic"] = true
	if e.prey == me and me.dodge_timer <= 0.0 and randf() < 0.02:
		_now["dodge"] = true
	var away: Vector3 = Vector3(me.position.x - e.position.x, 0, me.position.z - e.position.z).normalized()
	if gap > want + 0.6:
		return e.position + away * (e.radius + want)
	if gap < want - 2.0:
		return me.position + away * 3.0
	# Circles slowly, each one its own way, so the team spreads out around it.
	var side := away.rotated(Vector3.UP, 0.5 if me.index % 2 == 0 else -0.5)
	return e.position + side * (e.radius + want) if e.is_boss else Vector3.INF


func _keep_up(leader: Node3D, delta: float) -> Vector3:
	var away := _gap(leader.position)
	_lost = _lost + delta if away > 45.0 else 0.0
	if _lost > 5.0:
		# Hopelessly far behind: hops back to the team.
		_lost = 0.0
		Fx.ring(game.world, me.position, 2.0, me.color, 0.4)
		me.position = game.yard.push_out(leader.position + Vector3(2.5, 0, 2.5), 0.8, false)
		me.position.y = game.yard.ground(me.position) + 0.1
		me.reset_physics_interpolation()
		Fx.ring(game.world, me.position, 3.0, me.color, 0.5)
	var a: float = leader.yaw + PI * 0.5 + me.index * PI * 0.33
	return leader.position + Vector3(cos(a), 0, -sin(a)) * 3.8


func _aim(at: Vector3) -> void:
	me.yaw = lerp_angle(me.yaw, atan2(me.position.x - at.x, me.position.z - at.z), 0.22)


func _walk(goal: Vector3, near_enough: float, delta: float) -> void:
	if goal == Vector3.INF:
		_stuck = 0.0
		return
	var way := Vector3(goal.x - me.position.x, 0, goal.z - me.position.z)
	if way.length() < near_enough:
		_stuck = 0.0
		return
	if not _foe:
		_aim(goal)
	# Not getting anywhere: hop, and go round.
	var moved := Vector2(me.position.x - _last.x, me.position.z - _last.z).length()
	_last = me.position
	_stuck = _stuck + delta if moved < 0.02 else maxf(0.0, _stuck - delta * 2.0)
	if _stuck > 0.3:
		_stuck = 0.0
		_around = 0.8
		_around_way = -_around_way
		_now["jump"] = true
	_around -= delta
	if not _covered(me.position) and _covered(me.position + way.normalized() * 1.6):
		_stuck = 0.0
		return  # waits outside until the danger has passed
	var wish := way.normalized()
	if _around > 0.0:
		wish = wish.rotated(Vector3.UP, 1.1 * _around_way)
	wish = wish.rotated(Vector3.UP, -me.yaw)
	move = Vector2(wish.x, wish.z) * clampf(way.length() / 1.5, 0.4, 1.0)


# --- abilities -----------------------------------------------------------------

func _use_abilities() -> void:
	if _power_wait <= 0.0 and not me.powerups.is_empty() and (me.hp < me.max_hp * 0.5 or _foe and _foe.is_boss):
		_power_wait = randf_range(7.0, 12.0)
		_now["power"] = true
	if _cast_wait > 0.0:
		return
	var hurt: Node3D = me
	for p in game.standing_players():
		if _gap(p.position) < 24.0 and p.hp / p.max_hp < hurt.hp / hurt.max_hp:
			hurt = p
	for slot in [3, 0, 1, 2]:
		if me.cooldowns[slot] > 0.0 or slot == 3 and me.ult_charge < 1.0:
			continue
		if _worth_it(me.ability_list[slot], slot == 3, hurt):
			_now[SLOTS[slot]] = true
			_cast_wait = randf_range(0.7, 1.5)
			return


func _worth_it(ability: Dictionary, ultimate: bool, hurt: Node3D) -> bool:
	var need: float = hurt.hp / hurt.max_hp
	var gap: float = _gap(_foe.position) - _foe.radius if _foe else INF
	match ability.kind:
		"healshot", "honey", "cloud":
			if need < 0.75 and _gap(hurt.position) < ability.reach:
				if hurt != me:
					me.yaw = atan2(me.position.x - hurt.position.x, me.position.z - hurt.position.z)
				return true
			return false
		"lucky", "veil":
			return need < 0.5 or game.players.any(func(p) -> bool: return p.downed and _gap(p.position) < 12.0)
		"wind":
			return me.hp < me.max_hp * 0.5
		"legs", "silk", "airlift", "trail":
			return false  # no dragging friends about
		"counter":
			return _foe != null and _foe.prey == me
		"guard", "bulwark":
			return _covered(me.position) or _foe != null and _foe.prey != null and gap < 4.0
		"stance":
			return _foe != null and _foe == game.boss
		"charge", "stampede", "roll":
			return gap < ability.dash and (ultimate or gap > 1.5)
		"jet":
			return false if not _foe else gap < 2.5 and not _foe.is_boss
		"mark", "eagle":
			return gap < ability.reach and (_foe.is_boss or _foe.hp > 120.0)
	if gap > ability.get("reach", ability.get("radius", 6.0)):
		return false
	if ultimate:
		return _foe.is_boss or game.targets().filter(func(e) -> bool: return not e.info.get("static", false) and _gap(e.position) < 10.0).size() >= 4
	return true
