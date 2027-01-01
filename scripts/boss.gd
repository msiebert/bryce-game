extends "res://scripts/striker.gd"
## The five bosses. Every attack shows a red warning on the ground first.

const ARENA := 22.0
const EGG := Color(0.98, 0.93, 0.82)

var attack_timer := 3.0
var busy_time := 0.0
var taunter: Node3D
var taunt_time := 0.0
var focus: Node3D
var focus_time := 0.0
var speed_rating := 5.0
var weak_points: Array = []
var revealed_time := 0.0
var overheat_time := 0.0
var attack_count := 0
var vanish_time := 0.0
var whiteout := false
var whiteout_timer := 0.0
var team_hits := {}
var team_bonus_time := 0.0
var team_cooldown := 0.0
var swipe_timer := 4.0
var root_time := 0.0  # held in place by a web
var act := -1  # the attack being shown, for the animation
var act_age := 0.0
var act_wind := 1.0  # seconds from the warning to the hit
var swipe_age := 10.0
var _was_at := Vector3.ZERO
var haste := 1.0  # below 1 means shorter waits between attacks


var _calls := 2  # times it still calls its bugs


func setup_boss(p_game: Node, p_id: String, team: float) -> void:
	game = p_game
	id = p_id
	is_boss = true
	info = Data.BOSSES[id]
	# Bosses keep pace with what the team gained while gathering, so being strong
	# helps (health, quicker moves) but never makes the fight a formality.
	var might: float = game.team_growth() * game.team_bite()
	var tough: float = 1.0 + 0.7 * (game.team_toughness() - 1.0)
	# Each extra player makes the boss tougher, harder hitting and busier.
	var extra := team - 1.0
	var mode: Dictionary = Data.DIFFICULTY[game.difficulty]
	haste = maxf(0.6, 1.0 - 0.12 * extra) * mode.wait
	max_hp = info.health * 800.0 * (1.0 + 3.2 * extra) * might * mode.health
	hp = max_hp
	pace = mode.pace
	speed_rating = info.speed
	power = info.damage * 4.3 * (1.0 + 0.45 * extra) * tough * mode.damage
	radius = 4.0 if id == "mower" or id == "dog" else (3.5 if id == "chicken" else 3.0)
	model = Models.boss(id)
	if id == "mower":
		model.scale = Vector3.ONE * 0.8
	add_child(model)
	motion = Motion.new(model)
	_was_at = position
	for i in 2:
		var node: Node3D = model.get_meta("weak")[i]
		var label := Label3D.new()
		label.text = "WEAK: " + info.weak[i]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 48
		label.outline_size = 14
		label.pixel_size = 0.014
		label.modulate = Color(1.0, 0.9, 0.2)
		label.position = Vector3(-3.5 if i == 0 else 3.5, 10.0 - i * 1.2, 0)
		label.visible = false
		add_child(label)
		weak_points.append({"name": info.weak[i], "hp": max_hp * 0.08, "max": max_hp * 0.08, "node": node, "label": label, "broken": false})


func _physics_process(delta: float) -> void:
	if not alive():
		return
	age += delta
	_timers(delta)
	revealed_time -= delta
	taunt_time -= delta
	focus_time -= delta
	team_bonus_time -= delta
	team_cooldown -= delta
	for point in weak_points:
		point.label.visible = revealed_time > 0.0 and not point.broken
	root_time -= delta
	_animate(delta)
	_watch(delta)
	_run_pending(delta)
	if overheat_time > 0.0:
		overheat_time -= delta
		return
	if whiteout:
		whiteout_timer -= delta
		if whiteout_timer <= 0.0:
			whiteout_timer = 2.5
			_whiteout_pulse()
	elif id == "winter" and hp < max_hp * 0.35:
		whiteout = true
		game.banner("WHITEOUT! Keep your health up.", 3.0)
	if stun_time > 0.0:
		return
	if busy_time > 0.0:
		busy_time -= delta
		return
	var target := _target()
	if not target:
		return
	_swipe(delta)
	var offset := Vector3(target.position.x - position.x, 0, target.position.z - position.z)
	rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), minf(1.0, delta * 4.0))
	if offset.length() > radius + 3.0 and root_time <= 0.0:
		var speed := (1.0 + speed_rating * 0.4) * (0.5 if slow_time > 0.0 else 1.0)
		if weak_points[0].broken or weak_points[1].broken:
			speed *= 0.8
		position += offset.normalized() * speed * delta
		_keep_in_arena()
	attack_timer -= delta * (0.6 if slow_time > 0.0 else 1.0)
	if attack_timer <= 0.0:
		_attack(target)


## Anyone who stays up close gets swatted, so nobody can just stand and trade.
func _swipe(delta: float) -> void:
	swipe_timer -= delta
	if swipe_timer > 0.0:
		return
	var reach := radius + 3.5
	var center := Vector3(position.x, 0, position.z)
	for p in game.standing_players():
		if Vector2(p.position.x - center.x, p.position.z - center.z).length() <= reach:
			swipe_timer = (1.4 if hp < max_hp * 0.4 else 2.0) * haste
			swipe_age = 0.0
			_warn_circle(center, reach, 0.6)
			_later(0.6, func() -> void:
				game.sfx.play("swat")
				_circle_hit(center, reach, power * 0.5, "any", 10.0))
			return


func body_radius() -> float:
	return {"winter": 2.3, "autumn": 2.1, "dog": 2.7, "mower": 2.9, "chicken": 2.3}[id]


func body_height() -> float:
	return 8.0


func _animate(delta: float) -> void:
	var speed := Vector2(position.x - _was_at.x, position.z - _was_at.z).length() / delta
	_was_at = position
	act_age += delta
	swipe_age += delta
	if act_age > act_wind + 1.2:
		act = -1
	var swat := clampf(1.0 - (swipe_age - 0.35) / 0.5, 0.0, 1.0) if swipe_age > 0.35 and swipe_age < 0.85 else 0.0
	motion.step_boss(delta, id, minf(speed, 12.0), act, clampf(act_age / act_wind, 0.0, 1.0), act_age - act_wind, swat, overheat_time > 0.0)


func _keep_in_arena() -> void:
	var flat := Vector2(position.x, position.z)
	if flat.length() > ARENA:
		flat = flat.normalized() * ARENA
		position.x = flat.x
		position.z = flat.y


func _target() -> Node3D:
	if taunt_time > 0.0 and is_instance_valid(taunter) and taunter.standing():
		return taunter
	if focus_time <= 0.0 or not is_instance_valid(focus) or not focus.standing():
		var standing: Array = game.standing_players()
		if standing.is_empty():
			return null
		focus = standing.pick_random()
		focus_time = 6.0
	return focus


func taunt(who: Node3D, seconds: float) -> void:
	taunter = who
	taunt_time = seconds


func reveal(seconds: float) -> void:
	revealed_time = maxf(revealed_time, seconds)


func _cone_hit(dir: Vector3, reach: float, damage: float, shove: float) -> void:
	for p in game.players:
		var offset := Vector3(p.position.x - position.x, 0, p.position.z - position.z)
		if offset.length() <= reach and offset.normalized().dot(dir) > 0.75:
			if p.take_damage(damage, position, "air", self):
				p.push(dir * shove)


func _attack(target: Node3D) -> void:
	attack_count += 1
	var enraged := hp < max_hp * 0.5
	attack_timer = ((1.2 if enraged else 1.8) - (0.4 if id == "mower" else 0.0)) * haste
	var world := get_parent()
	# Half the time it goes for where its target is heading, not where it stands.
	var at := _aim(target, 1.1, 0.85 if randf() < 0.55 else 0.0)
	at = Vector3(Vector2(at.x, at.z).limit_length(24.0).x, 0, Vector2(at.x, at.z).limit_length(24.0).y)
	var dir := Vector3(at.x - position.x, 0, at.z - position.z).normalized()
	var pick := attack_count % 3
	# A stuck boss can't lunge, charge or vanish; it uses an attack from where it is.
	var moving_pick: int = {"dog": 1, "mower": 1, "autumn": 2, "chicken": 1}.get(id, -1)
	if root_time > 0.0 and pick == moving_pick:
		pick = 0
	act = pick
	act_age = 0.0
	act_wind = {"winter": [1.1, 1.4, 1.3], "autumn": [1.3, 0.9, 0.2 / pace], "dog": [1.4, 1.2, 1.1], "mower": [1.3, 1.4, 2.0], "chicken": [1.3, 0.8, 1.2]}[id][pick] * pace
	game.sfx.play(id + "_wind")
	match id:
		"winter":
			if pick == 1:
				game.banner("Icicle Rain!", 1.2)
				for p in game.standing_players():
					for lead in [0.0, 1.0]:
						_drop(_aim(p, 1.4, lead), 3.0, 1.4, power, Color(0.7, 0.9, 1.0), Vector3(0.8, 3.0, 0.8), "ice_fall")
				for i in 5:
					var spot := at + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10))
					_drop(spot, 2.5, 1.4 + i * 0.15, power, Color(0.7, 0.9, 1.0), Vector3(0.8, 3.0, 0.8), "ice_fall")
				busy_time = 1.0
			elif pick == 2:
				game.banner("Freezing Gust! Block it or move!", 1.4)
				_warn_line(position, position + dir * 22.0, 10.0, 1.3)
				busy_time = 1.5
				_later(1.3, func() -> void:
					game.sfx.play("blizzard")
					for i in 14:
						Fx.burst(world, position + dir * (3.0 + i * 1.4) + Vector3(0, 1, 0), Color(0.85, 0.95, 1.0), 3, 2.5)
					_cone_hit(dir, 22.0, power * 0.8, 22.0))
			else:
				_slam(at, 5.0, 1.1, power, "Frost slam!")
		"autumn":
			if pick == 1:
				game.banner("Leaf Cyclone!", 1.2)
				var from := Vector3(position.x, 0, position.z)
				for i in 5:
					var spot := from + dir * (4.0 + i * 4.0)
					_warn_circle(spot, 3.0, 0.9 + i * 0.25)
					_later(0.9 + i * 0.25, func() -> void:
						game.sfx.play("leaves")
						Fx.burst(world, spot + Vector3(0, 1.5, 0), Color(0.9, 0.45, 0.1), 14, 3.0)
						_circle_hit(spot, 3.0, power, "air", 10.0))
				busy_time = 1.2
			elif pick == 2:
				game.banner("The Wraith vanishes... watch the leaves!", 1.6)
				visible = false
				game.sfx.play("vanish")
				vanish_time = 2.0
				busy_time = 2.6
				var spot := at
				for i in 4:
					_later(0.2 + i * 0.35, func() -> void:
						Fx.burst(world, spot + Vector3(0, 0.5, 0), Color(0.8, 0.5, 0.15), 8, 2.0))
				_later(1.0, func() -> void: _warn_circle(spot, 4.5, 1.0))
				_later(2.0, func() -> void:
					position = Vector3(spot.x, 0, spot.z)
					vanish_time = 0.0
					visible = true
					_keep_in_arena()
					game.sfx.play("leaves", 0.8)
					_circle_hit(spot, 4.5, power * 1.2, "ground", 14.0))
			else:
				game.banner("Acorn Drop!", 1.2)
				for p in game.standing_players():
					for lead in [0.0, 1.0]:
						_drop(_aim(p, 1.3, lead), 2.8, 1.3, power, Color(0.6, 0.4, 0.2), Vector3(1.6, 1.9, 1.6), "acorn")
				for i in 4:
					_drop(at + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), 2.5, 1.6, power, Color(0.6, 0.4, 0.2), Vector3(1.4, 1.7, 1.4), "acorn")
				busy_time = 0.8
		"dog":
			if pick == 1:
				game.banner("Pounce!", 1.0)
				_warn_circle(at, 6.0, 1.2)
				busy_time = 1.7
				var start := position
				var landing := at - dir * 1.0
				var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				tween.set_speed_scale(1.0 / pace)
				tween.tween_interval(0.6)
				tween.tween_method(func(t: float) -> void:
					position = start.lerp(landing, t) + Vector3(0, sin(t * PI) * 7.0, 0), 0.0, 1.0, 0.6)
				_later(1.2, func() -> void:
					game.sfx.play("pounce")
					_keep_in_arena()
					_circle_hit(at, 6.0, power * 1.2, "ground", 18.0))
			elif pick == 2:
				game.banner("Digging! Dirt incoming!", 1.2)
				_warn_line(position, position + dir * 18.0, 8.0, 1.1)
				busy_time = 1.4
				_later(1.1, func() -> void:
					game.sfx.play("dirt")
					for i in 10:
						Fx.burst(world, position + dir * (4.0 + i * 1.5) + Vector3(0, 0.6, 0), Color(0.45, 0.3, 0.18), 6, 2.5)
					_cone_hit(dir, 18.0, power, 14.0))
			else:
				game.banner("BIG BARK!", 1.2)
				_warn_circle(position, 11.0, 1.4)
				busy_time = 1.6
				_later(1.4, func() -> void:
					game.sfx.play("bark")
					Fx.ring(world, position, 13.0, Color(1, 1, 1), 0.5)
					_circle_hit(Vector3(position.x, 0, position.z), 11.0, power * 0.7, "air", 24.0))
		"chicken":
			if pick == 1 and enraged:
				_rampage(at)
			elif pick == 1:
				game.banner("Peck! Peck! Peck!", 1.2)
				busy_time = 2.9
				for i in 3:
					_later(i * 0.95, _peck)
			elif pick == 2:
				game.banner("Wing Storm! Block it or get aside!", 1.3)
				_warn_line(position, position + dir * 20.0, 10.0, 1.2)
				busy_time = 1.7
				for beat in 3:
					_later(1.2 + beat * 0.2, func() -> void:
						game.sfx.play("gust", 0.75)
						for i in 8:
							Fx.burst(world, position + dir * (3.0 + i * 2.2) + Vector3(0, 1.2, 0), Color(0.97, 0.94, 0.86), 2, 2.5)
						_cone_hit(dir, 20.0, power * 0.35, 13.0))
			else:
				game.banner("Egg Drop!", 1.2)
				for p in game.standing_players():
					for lead in [0.0, 1.0]:
						_drop(_aim(p, 1.3, lead), 2.8, 1.3, power, EGG, Vector3(1.5, 1.9, 1.5), "egg")
				for i in 4:
					var spot := at + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
					_drop(spot, 2.5, 1.6, power, EGG, Vector3(1.4, 1.8, 1.4), "egg")
					if i < 2:
						_later(1.7, _hatch.bind(spot))
				busy_time = 0.8
		"mower":
			if pick == 1:
				game.banner("CHARGE! Get out of the lane!", 1.3)
				var end := Vector3(position.x, 0, position.z) + dir * 28.0
				var flat := Vector2(end.x, end.z).limit_length(ARENA)
				end = Vector3(flat.x, 0, flat.y)
				var start := Vector3(position.x, 0, position.z)
				_warn_line(start, end, 7.0, 1.4)
				busy_time = 2.5
				_later(1.4, func() -> void:
					game.sfx.play("mower_charge")
					var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
					tween.tween_property(self, "position", end, 0.8 * pace)
					_lane_hit(start, end, 4.0, power * 1.2))
			elif pick == 2:
				game.banner("Suction! Run away from the blades!", 1.4)
				_warn_circle(position, 7.0, 2.0)
				busy_time = 2.2
				for i in 16:
					_later(i * 0.12, func() -> void:
						for p in game.standing_players():
							var pull := Vector3(position.x - p.position.x, 0, position.z - p.position.z)
							if pull.length() < 18.0:
								p.push(pull.normalized() * 6.0))
				_later(2.0, func() -> void:
					game.sfx.play("blades")
					_circle_hit(Vector3(position.x, 0, position.z), 7.0, power * 1.3, "ground", 14.0))
			else:
				game.banner("Debris Spray!", 1.2)
				for p in game.standing_players():
					for lead in [0.0, 1.0]:
						_drop(_aim(p, 1.3, lead), 2.8, 1.3, power * 0.8, Color(0.4, 0.4, 0.42), Vector3.ONE * 1.2, "clank")
				for i in 6:
					_drop(at + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)), 2.5, 1.2 + i * 0.12, power * 0.8, Color(0.35, 0.65, 0.2), Vector3.ONE, "clank")
				busy_time = 0.8
			if attack_count % 4 == 0:
				_later(busy_time + 0.1, _overheat)
	if hp < max_hp * 0.6 and not (id == "mower" and attack_count % 4 == 0):
		_later(busy_time + 0.1, _aftershock)
	busy_time *= pace


## Once it's hurt, the ground bursts under everyone right after each attack.
## Jumping over it works.
func _aftershock() -> void:
	for p in game.standing_players():
		var at := _aim(p, 0.8, 0.5)
		_warn_circle(at, 3.0, 0.8)
		_later(0.8, func() -> void:
			game.sfx.play("slam", 1.2)
			_circle_hit(at, 3.0, power * 0.6, "ground", 8.0))


## Lunges at wherever its target is now and stabs the ground there.
func _peck() -> void:
	var who := _target()
	if not who:
		return
	var at := _aim(who, 0.8, 0.6)
	var from := Vector3(position.x, 0, position.z)
	var dir := (at - from).normalized()
	rotation.y = atan2(-dir.x, -dir.z)
	act = 1
	act_age = 0.0
	act_wind = 0.8 * pace
	_warn_circle(at, 3.4, 0.8)
	if root_time <= 0.0 and from.distance_to(at) > 5.0:
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_property(self, "position", at - dir * 4.6, 0.6 * pace).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(_keep_in_arena)
	_later(0.8, func() -> void:
		game.sfx.play("peck")
		Fx.burst(get_parent(), at + Vector3(0, 0.3, 0), Color(0.45, 0.32, 0.2), 8, 2.0)
		_circle_hit(at, 3.4, power * 0.9, "air", 9.0))


## Hurt and out of its mind: tears about the yard in zigzags.
func _rampage(at: Vector3) -> void:
	game.banner("It's lost its head! RUN!", 1.6)
	var stops := [Vector3(position.x, 0, position.z)]
	for i in 3:
		var last: Vector3 = stops[-1]
		var to: Vector3 = at if i == 0 else _aim(game.standing_players().pick_random(), 1.0 + i * 0.5, 0.5)
		var way := (to - last).normalized()
		if way == Vector3.ZERO:
			way = Vector3.FORWARD
		var flat := Vector2(last.x + way.x * 20.0, last.z + way.z * 20.0).limit_length(ARENA)
		stops.append(Vector3(flat.x, 0, flat.y))
	for i in 3:
		var from: Vector3 = stops[i]
		var end: Vector3 = stops[i + 1]
		_later(0.01 + i * 0.35, func() -> void: _warn_line(from, end, 5.5, 1.1 + i * 0.35))
		_later(1.1 + i * 0.7, func() -> void:
			game.sfx.play("cluck", randf_range(1.0, 1.25))
			rotation.y = atan2(from.x - end.x, from.z - end.z)
			var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			tween.tween_property(self, "position", end, 0.55 * pace)
			_lane_hit(from, end, 3.2, power))
	busy_time = 3.3


## An egg that lands with somebody inside.
func _hatch(at: Vector3) -> void:
	if game.enemies.size() >= 3 + game.players.size() * 2:
		return
	var chick = game.spawn_enemy("chick", at, 1)
	chick.motion.leap()
	Fx.burst(get_parent(), at + Vector3(0, 0.5, 0), EGG, 10, 2.0)
	game.sfx.play("chirp", 1.7)


func _slam(at: Vector3, r: float, delay: float, damage: float, shout: String) -> void:
	game.banner(shout, 1.0)
	_warn_circle(at, r, delay)
	busy_time = delay + 0.3
	_later(delay, func() -> void:
		game.sfx.play("frost_slam")
		_circle_hit(at, r, damage, "ground", 12.0))


func _overheat() -> void:
	overheat_time = 5.0
	game.sfx.play("steam")
	game.banner("Overheated! Smash the engine cover!", 2.5)
	revealed_time = maxf(revealed_time, 5.0)
	Fx.burst(get_parent(), position + Vector3(0, 5, 0), Color(0.75, 0.75, 0.75), 20, 3.0)


func _whiteout_pulse() -> void:
	game.sfx.play("gust", 1.1)
	Fx.ring(get_parent(), position, 24.0, Color(0.9, 0.97, 1.0), 1.0)
	for p in game.standing_players():
		p.take_damage(power * 0.18, position, "air", self)


func vulnerability() -> float:
	var total := super.vulnerability()
	for point in weak_points:
		if point.broken:
			total *= 1.15
	if game.boons.has("fury"):
		total *= 1.15
	if overheat_time > 0.0:
		total *= 1.6
	if team_bonus_time > 0.0:
		total *= 1.3
	return total


func take_hit(amount: float, attacker: Node, combo := false) -> void:
	if not alive() or vanish_time > 0.0:
		return
	super.take_hit(amount, attacker, combo)
	if alive() and _calls > 0 and hp < max_hp * (0.66 if _calls == 2 else 0.33):
		_calls -= 1
		_call_help()
	_crack(amount * (2.5 if combo else 0.5) * (2.0 if revealed_time > 0.0 else 1.0))
	_team_combo(attacker)


## Twice in a fight its own bugs come running.
func _call_help() -> void:
	var count: int = 2 + game.players.size()
	for i in count:
		var a := TAU * i / count + age
		var bug = game.spawn_enemy(info.minions[i % info.minions.size()], Vector3(cos(a), 0, sin(a)) * 20.0, 1)
		bug.rouse()
	game.banner("%s calls for help!" % info.name, 2.0)
	game.sfx.play("wave")


func _crack(amount: float) -> void:
	for point in weak_points:
		if point.broken:
			continue
		point.hp -= amount
		if point.hp <= 0.0:
			point.broken = true
			point.node.visible = false
			game.banner(point.name + " broken!", 2.0)
			game.sfx.play("break")
			Fx.burst(get_parent(), point.node.global_position, Color(1.0, 0.9, 0.3), 25, 4.0)
		return


## Different roles hitting the boss close together earns a team bonus.
func _team_combo(attacker: Node) -> void:
	var now := age
	team_hits[attacker.role] = now
	var needed := mini(3, game.roles_in_play())
	if needed < 2 or team_cooldown > 0.0:
		return
	var recent := 0
	for role in team_hits:
		if now - team_hits[role] < 4.0:
			recent += 1
	if recent >= needed:
		team_bonus_time = 6.0
		team_cooldown = 18.0
		game.banner("TEAM COMBO! +30% damage", 2.0)
		game.sfx.play("team")
		for p in game.players:
			p.score.assists += 1


func mark(seconds: float, boost := 1.35) -> void:
	super.mark(seconds, boost)
	if id == "autumn" and vanish_time > 0.0:
		visible = true


## Holds the boss where it stands. It can still turn and attack.
func root(seconds: float) -> void:
	if root_time <= 0.0:
		game.banner("%s is stuck in the web!" % info.name, 2.0)
	root_time = maxf(root_time, seconds)


func stun(seconds: float) -> void:
	super.stun(seconds * 0.4)


func push(_velocity: Vector3) -> void:
	pass


func _die(_attacker: Node) -> void:
	pending.clear()
	# Topple over before vanishing.
	visible = true
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "rotation:z", 1.5, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	tween.tween_property(model, "scale", Vector3.ONE * 0.02, 0.5).set_ease(Tween.EASE_IN)
	tween.tween_callback(hide)
	Fx.burst(get_parent(), position + Vector3(0, 4, 0), Color(1.0, 0.85, 0.3), 60, 9.0)
	game.boss_died()
