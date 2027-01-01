extends "res://scripts/enemy.gd"
## The four bosses. Every attack shows a red warning on the ground first.

const ARENA := 22.0

var attack_timer := 3.0
var busy_time := 0.0
var pending: Array = []
var taunter: Node3D
var taunt_time := 0.0
var focus: Node3D
var focus_time := 0.0
var speed_rating := 5.0
var power := 30.0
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


func setup_boss(p_game: Node, p_id: String, player_count: int) -> void:
	game = p_game
	id = p_id
	is_boss = true
	info = Data.BOSSES[id]
	max_hp = info.health * 520.0 * (0.4 + 0.6 * player_count)
	hp = max_hp
	speed_rating = info.speed
	power = info.damage * 4.5
	radius = 4.0 if id == "mower" or id == "dog" else 3.0
	model = Models.boss(id)
	if id == "mower":
		model.scale = Vector3.ONE * 0.8
	add_child(model)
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
	_animate()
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
	var offset := Vector3(target.position.x - position.x, 0, target.position.z - position.z)
	rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), minf(1.0, delta * 4.0))
	if offset.length() > radius + 3.0:
		var speed := (1.0 + speed_rating * 0.4) * (0.5 if slow_time > 0.0 else 1.0)
		if weak_points[0].broken or weak_points[1].broken:
			speed *= 0.8
		position += offset.normalized() * speed * delta
		_keep_in_arena()
	attack_timer -= delta * (0.6 if slow_time > 0.0 else 1.0)
	if attack_timer <= 0.0:
		_attack(target)


func _animate() -> void:
	var hover := id == "winter" or id == "autumn"
	model.position.y = sin(age * 2.0) * 0.35 + 0.4 if hover else 0.0
	if id == "mower":
		model.position.x = sin(age * 45.0) * 0.06
	if id == "dog":
		model.position.y = absf(sin(age * 3.0)) * 0.15
	var i := 0
	for arm in model.get_meta("arms"):
		arm.rotation.x = sin(age * 2.5 + i) * 0.25 - (0.9 if busy_time > 0.0 else 0.0)
		i += 1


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


func _later(seconds: float, action: Callable) -> void:
	pending.append({"time": seconds, "action": action})


func _run_pending(delta: float) -> void:
	var due := []
	for item in pending:
		item.time -= delta
		if item.time <= 0.0:
			due.append(item)
	for item in due:
		pending.erase(item)
		item.action.call()


func _circle_hit(center: Vector3, r: float, damage: float, kind: String, shove := 0.0) -> void:
	Fx.ring(get_parent(), center, r, Color(1.0, 0.5, 0.2))
	for p in game.players:
		var offset := Vector3(p.position.x - center.x, 0, p.position.z - center.z)
		if offset.length() <= r + 0.4:
			if p.take_damage(damage, center, kind, self) and shove > 0.0:
				p.push(offset.normalized() * shove)


func _drop(center: Vector3, r: float, delay: float, damage: float, color: Color, size: Vector3) -> void:
	Fx.warn_circle(get_parent(), center, r, delay)
	var falling := Models.S.ball(get_parent(), size, color, center + Vector3(0, 16, 0), 0.4)
	var tween := falling.create_tween()
	tween.tween_property(falling, "position:y", 0.5, delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(falling.queue_free)
	_later(delay, func() -> void:
		game.sfx.play("boom", 1.4)
		_circle_hit(center, r, damage, "air"))


func _cone_hit(dir: Vector3, reach: float, damage: float, shove: float) -> void:
	for p in game.players:
		var offset := Vector3(p.position.x - position.x, 0, p.position.z - position.z)
		if offset.length() <= reach and offset.normalized().dot(dir) > 0.75:
			if p.take_damage(damage, position, "air", self):
				p.push(dir * shove)


func _attack(target: Node3D) -> void:
	attack_count += 1
	var enraged := hp < max_hp * 0.4
	attack_timer = (2.2 if enraged else 3.0) - (0.8 if id == "mower" else 0.0)
	var world := get_parent()
	var at := Vector3(target.position.x, 0, target.position.z)
	var dir := Vector3(at.x - position.x, 0, at.z - position.z).normalized()
	var pick := attack_count % 3
	game.sfx.play("cast", 0.5)
	match id:
		"winter":
			if pick == 1:
				game.banner("Icicle Rain!", 1.2)
				for p in game.standing_players():
					_drop(Vector3(p.position.x, 0, p.position.z), 3.0, 1.4, power, Color(0.7, 0.9, 1.0), Vector3(0.8, 3.0, 0.8))
				for i in 5:
					var spot := at + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10))
					_drop(spot, 2.5, 1.4 + i * 0.15, power, Color(0.7, 0.9, 1.0), Vector3(0.8, 3.0, 0.8))
				busy_time = 1.0
			elif pick == 2:
				game.banner("Freezing Gust! Block it or move!", 1.4)
				Fx.warn_line(world, position, position + dir * 22.0, 10.0, 1.3)
				busy_time = 1.5
				_later(1.3, func() -> void:
					game.sfx.play("dodge", 0.4)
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
					Fx.warn_circle(world, spot, 3.0, 0.9 + i * 0.25)
					_later(0.9 + i * 0.25, func() -> void:
						Fx.burst(world, spot + Vector3(0, 1.5, 0), Color(0.9, 0.45, 0.1), 14, 3.0)
						_circle_hit(spot, 3.0, power, "air", 10.0))
				busy_time = 1.2
			elif pick == 2:
				game.banner("The Wraith vanishes... watch the leaves!", 1.6)
				visible = false
				vanish_time = 2.0
				busy_time = 2.6
				var spot := at
				for i in 4:
					_later(0.2 + i * 0.35, func() -> void:
						Fx.burst(world, spot + Vector3(0, 0.5, 0), Color(0.8, 0.5, 0.15), 8, 2.0))
				_later(1.0, func() -> void: Fx.warn_circle(world, spot, 4.5, 1.0))
				_later(2.0, func() -> void:
					position = Vector3(spot.x, 0, spot.z)
					vanish_time = 0.0
					visible = true
					_keep_in_arena()
					_circle_hit(spot, 4.5, power * 1.2, "ground", 14.0))
			else:
				game.banner("Acorn Drop!", 1.2)
				for p in game.standing_players():
					_drop(Vector3(p.position.x, 0, p.position.z), 2.8, 1.3, power, Color(0.6, 0.4, 0.2), Vector3(1.6, 1.9, 1.6))
				for i in 4:
					_drop(at + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), 2.5, 1.6, power, Color(0.6, 0.4, 0.2), Vector3(1.4, 1.7, 1.4))
				busy_time = 0.8
		"dog":
			if pick == 1:
				game.banner("Pounce!", 1.0)
				Fx.warn_circle(world, at, 6.0, 1.2)
				busy_time = 1.7
				var start := position
				var landing := at - dir * 1.0
				var tween := create_tween()
				tween.tween_interval(0.6)
				tween.tween_method(func(t: float) -> void:
					position = start.lerp(landing, t) + Vector3(0, sin(t * PI) * 7.0, 0), 0.0, 1.0, 0.6)
				_later(1.2, func() -> void:
					game.sfx.play("boom", 0.7)
					_keep_in_arena()
					_circle_hit(at, 6.0, power * 1.2, "ground", 18.0))
			elif pick == 2:
				game.banner("Digging! Dirt incoming!", 1.2)
				Fx.warn_line(world, position, position + dir * 18.0, 8.0, 1.1)
				busy_time = 1.4
				_later(1.1, func() -> void:
					game.sfx.play("boom", 1.0)
					for i in 10:
						Fx.burst(world, position + dir * (4.0 + i * 1.5) + Vector3(0, 0.6, 0), Color(0.45, 0.3, 0.18), 6, 2.5)
					_cone_hit(dir, 18.0, power, 14.0))
			else:
				game.banner("BIG BARK!", 1.2)
				Fx.warn_circle(world, position, 11.0, 1.4)
				busy_time = 1.6
				_later(1.4, func() -> void:
					game.sfx.play("boss", 2.0)
					Fx.ring(world, position, 13.0, Color(1, 1, 1), 0.5)
					_circle_hit(Vector3(position.x, 0, position.z), 11.0, power * 0.7, "air", 24.0))
		"mower":
			if pick == 1:
				game.banner("CHARGE! Get out of the lane!", 1.3)
				var end := Vector3(position.x, 0, position.z) + dir * 28.0
				var flat := Vector2(end.x, end.z).limit_length(ARENA)
				end = Vector3(flat.x, 0, flat.y)
				var start := Vector3(position.x, 0, position.z)
				Fx.warn_line(world, start, end, 7.0, 1.4)
				busy_time = 2.5
				_later(1.4, func() -> void:
					game.sfx.play("boss", 1.5)
					var tween := create_tween()
					tween.tween_property(self, "position", end, 0.8)
					_lane_hit(start, end, 4.0, power * 1.2))
			elif pick == 2:
				game.banner("Suction! Run away from the blades!", 1.4)
				Fx.warn_circle(world, position, 7.0, 2.0)
				busy_time = 2.2
				for i in 16:
					_later(i * 0.12, func() -> void:
						for p in game.standing_players():
							var pull := Vector3(position.x - p.position.x, 0, position.z - p.position.z)
							if pull.length() < 18.0:
								p.push(pull.normalized() * 6.0))
				_later(2.0, func() -> void:
					game.sfx.play("boom", 0.8)
					_circle_hit(Vector3(position.x, 0, position.z), 7.0, power * 1.3, "ground", 14.0))
			else:
				game.banner("Debris Spray!", 1.2)
				for p in game.standing_players():
					_drop(Vector3(p.position.x, 0, p.position.z), 2.8, 1.3, power * 0.8, Color(0.4, 0.4, 0.42), Vector3.ONE * 1.2)
				for i in 6:
					_drop(at + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)), 2.5, 1.2 + i * 0.12, power * 0.8, Color(0.35, 0.65, 0.2), Vector3.ONE)
				busy_time = 0.8
			if attack_count % 4 == 0:
				_later(busy_time + 0.1, _overheat)


func _slam(at: Vector3, r: float, delay: float, damage: float, shout: String) -> void:
	game.banner(shout, 1.0)
	Fx.warn_circle(get_parent(), at, r, delay)
	busy_time = delay + 0.3
	_later(delay, func() -> void:
		game.sfx.play("boom")
		_circle_hit(at, r, damage, "ground", 12.0))


func _lane_hit(from: Vector3, to: Vector3, half_width: float, damage: float) -> void:
	for p in game.players:
		var point := Vector2(p.position.x, p.position.z)
		var nearest := Geometry2D.get_closest_point_to_segment(point, Vector2(from.x, from.z), Vector2(to.x, to.z))
		if point.distance_to(nearest) <= half_width:
			if p.take_damage(damage, from, "ground", self):
				var side := (point - nearest).normalized()
				p.push(Vector3(side.x, 0, side.y) * 16.0)


func _overheat() -> void:
	overheat_time = 5.0
	game.banner("Overheated! Smash the engine cover!", 2.5)
	revealed_time = maxf(revealed_time, 5.0)
	Fx.burst(get_parent(), position + Vector3(0, 5, 0), Color(0.75, 0.75, 0.75), 20, 3.0)


func _whiteout_pulse() -> void:
	Fx.ring(get_parent(), position, 24.0, Color(0.9, 0.97, 1.0), 1.0)
	for p in game.standing_players():
		p.take_damage(power * 0.18, position, "air", self)


func vulnerability() -> float:
	var total := super.vulnerability()
	for point in weak_points:
		if point.broken:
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
	_crack(amount * (2.5 if combo else 0.5) * (2.0 if revealed_time > 0.0 else 1.0))
	_team_combo(attacker)


func _crack(amount: float) -> void:
	for point in weak_points:
		if point.broken:
			continue
		point.hp -= amount
		if point.hp <= 0.0:
			point.broken = true
			point.node.visible = false
			game.banner(point.name + " broken!", 2.0)
			game.sfx.play("boom", 1.8)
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
		game.sfx.play("levelup", 1.3)
		for p in game.players:
			p.score.assists += 1


func mark(seconds: float) -> void:
	super.mark(seconds)
	if id == "autumn" and vanish_time > 0.0:
		visible = true


func stun(seconds: float) -> void:
	super.stun(seconds * 0.4)


func push(_velocity: Vector3) -> void:
	pass


func _die(_attacker: Node) -> void:
	pending.clear()
	visible = false
	Fx.burst(get_parent(), position + Vector3(0, 4, 0), Color(1.0, 0.85, 0.3), 60, 9.0)
	game.boss_died()
