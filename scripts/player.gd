extends CharacterBody3D
## A player's bug: movement, camera, attacks, combos, health and levels.

const Data = preload("res://scripts/data.gd")
const Models = preload("res://scripts/models.gd")
const Fx = preload("res://scripts/fx.gd")
const Abilities = preload("res://scripts/abilities.gd")

const CAMERA_DISTANCE := 9.5
const MAX_LEVEL := 8

var game: Node
var pad
var index := 0
var bug_id := "mantis"
var info: Dictionary
var role := "front"
var ability_list: Array = []  # [move 1, move 2, shared, ultimate]
var cooldowns := [0.0, 0.0, 0.0, 0.0]
var model: Node3D
var camera: Camera3D
var color := Color.WHITE

var hp := 100.0
var base_max_hp := 100.0
var max_hp := 100.0
var level := 1
var xp := 0
var power_bonus := 0.0
var haste_bonus := 0.0
var health_bonus := 0.0
var speed_bonus := 0.0
var powerups: Array = []

var yaw := 0.0
var pitch := -0.42
var facing := 0.0
var age := 0.0
var swing_time := 0.0
var basic_timer := 0.0
var dodge_timer := 0.0
var dodge_time := 0.0
var dodge_dir := Vector3.ZERO
var invulnerable := 0.0
var shield_time := 0.0
var speed_time := 0.0
var trail_speed_time := 0.0
var damage_buff_time := 0.0
var lifesteal_time := 0.0
var frenzy_time := 0.0
var counter_time := 0.0
var stance_time := 0.0
var ball_time := 0.0
var flurry := 0
var flurry_timer := 0.0
var flurry_target: Node3D
var dash_data := {}
var held_enemy: Node3D
var grab_time := 0.0
var riding: Node3D
var knock := Vector3.ZERO
var downed := false
var down_timer := 0.0
var revive_progress := 0.0
var self_revives := 1
var chain: Array = []  # recent actions, used to spot combos
var combos_known := 0
var card_text := ""
var card_time := 0.0
var subtitle := ""
var subtitle_time := 0.0
var said := {}
var score := {"damage": 0.0, "healing": 0.0, "blocked": 0.0, "assists": 0, "revives": 0, "kills": 0,
		"hits_taken": 0, "loot": 0, "casts": 0, "last_hits": 0, "downs": 0, "combos": 0}
var _ring: Node3D


func setup(p_game: Node, p_pad, p_index: int, p_bug: String, shared: int) -> void:
	game = p_game
	pad = p_pad
	index = p_index
	bug_id = p_bug
	info = Data.BUGS[bug_id]
	role = info.role
	color = Data.PLAYER_COLORS[index]
	ability_list = [info.abilities[0], info.abilities[1], Data.SHARED[shared], info.abilities[2]]
	base_max_hp = 60.0 + info.health * 20.0
	max_hp = base_max_hp
	hp = max_hp


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 8
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.6
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	add_child(shape)
	model = Models.bug(bug_id)
	add_child(model)
	_ring = Fx.hoop(self, Vector3.ZERO, 1.25, Color(color, 0.95))
	var tag := Label3D.new()
	tag.text = "P%d" % (index + 1)
	tag.modulate = color
	tag.outline_size = 12
	tag.font_size = 48
	tag.pixel_size = 0.01
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.9
	# Each camera skips its own player's tag, so it never fills the screen.
	tag.layers = 1 << (10 + index)
	add_child(tag)


func standing() -> bool:
	return not downed


func flying() -> bool:
	return info.get("flying", false)


func power_scale() -> float:
	var buff := 1.3 if damage_buff_time > 0.0 else 1.0
	return (0.5 + info.damage * 0.1) * (1.0 + 0.07 * (level - 1) + power_bonus) * buff


func help_scale() -> float:
	return (0.5 + info.help * 0.08) * (1.0 + 0.07 * (level - 1) + power_bonus)


func move_speed() -> float:
	var speed: float = (3.8 + info.speed * 0.42) * (1.0 + speed_bonus)
	if speed_time > 0.0:
		speed *= 1.5
	if trail_speed_time > 0.0:
		speed *= 1.35
	return speed


func forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


func camera_forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func face(point: Vector3) -> void:
	var offset := point - position
	if Vector2(offset.x, offset.z).length() > 0.05:
		facing = atan2(-offset.x, -offset.z)


func _physics_process(delta: float) -> void:
	age += delta
	_tick_timers(delta)
	_look(delta)
	if downed:
		_update_downed(delta)
		_update_camera(delta)
		return
	if riding:
		_ride()
		_update_camera(delta)
		return
	var wish := Vector3.ZERO
	if not game.inputs_locked():
		var m: Vector2 = pad.move
		wish = Vector3(m.x, 0, m.y).rotated(Vector3.UP, yaw)
		_actions(delta, wish)
	_move(delta, wish)
	_animate(wish)
	_update_camera(delta)


func _tick_timers(delta: float) -> void:
	for i in 4:
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	swing_time -= delta
	basic_timer -= delta
	dodge_timer -= delta
	invulnerable -= delta
	shield_time -= delta
	speed_time -= delta
	trail_speed_time -= delta
	damage_buff_time -= delta
	lifesteal_time -= delta
	frenzy_time -= delta
	counter_time -= delta
	stance_time -= delta
	card_time -= delta
	subtitle_time -= delta
	if grab_time > 0.0:
		grab_time -= delta
		if grab_time <= 0.0:
			held_enemy = null
	for entry in chain:
		entry.time -= delta
	chain = chain.filter(func(entry: Dictionary) -> bool: return entry.time > 0.0)
	if flurry > 0:
		flurry_timer -= delta
		if flurry_timer <= 0.0:
			Abilities.flurry_hit(self)


func _look(delta: float) -> void:
	yaw -= pad.look.x * 2.8 * pad.sensitivity * delta
	var vertical: float = pad.look.y * (-1.0 if pad.invert_y else 1.0)
	pitch = clampf(pitch - vertical * 1.8 * pad.sensitivity * delta, -1.0, -0.12)


func _actions(delta: float, wish: Vector3) -> void:
	if pad.pressed("dodge") and dodge_timer <= 0.0 and dash_data.is_empty() and ball_time <= 0.0:
		_dodge(wish)
	if pad.held("basic") and basic_timer <= 0.0 and ball_time <= 0.0:
		_basic()
	var buttons := ["a1", "a2", "shared", "ult"]
	for i in 4:
		if pad.pressed(buttons[i]):
			try_ability(i)
	if pad.pressed("power"):
		use_powerup()
	if pad.held("interact"):
		_help_downed(delta)
	if pad.pressed("interact"):
		_try_ride()


func try_ability(slot: int) -> bool:
	if downed or cooldowns[slot] > 0.0 or flurry > 0 or ball_time > 0.0 or not dash_data.is_empty():
		return false
	var ability: Dictionary = ability_list[slot]
	var bonus := _combo_for(ability.kind)
	if not Abilities.cast(self, ability, bonus):
		return false
	cooldowns[slot] = ability.cd * maxf(0.5, 1.0 - haste_bonus - 0.03 * (level - 1))
	score.casts += 1
	swing_time = 0.3
	chain.append({"what": ability.kind, "time": 3.0})
	if slot == 3:
		game.sfx.play("ult")
		pad.rumble(0.8, 0.3)
		if info.line_when == "ult":
			say()
	return true


func _count(what: String) -> int:
	return chain.filter(func(entry: Dictionary) -> bool: return entry.what == what).size()


## Returns the name of the combo this ability finishes, or "" for none.
func _combo_for(kind: String) -> String:
	var found := ""
	match bug_id:
		"mantis":
			if kind == "slash" and combos_known >= 1 and _count("basic") >= 2:
				found = "spin"
			elif kind == "slash" and combos_known >= 2 and _count("countered") >= 1:
				found = "flurry"
		"stag":
			if kind == "grab" and combos_known >= 1 and _count("basic") >= 1:
				found = "longgrab"
			elif kind == "fling" and combos_known >= 2 and held_enemy:
				found = "explode"
		"hornet":
			if kind == "rush" and combos_known >= 1 and _count("basic") >= 2:
				found = "pierce"
			elif kind == "rush" and combos_known >= 2 and frenzy_time > 0.0:
				found = "trail"
		_:
			if role == "tank" and combos_known >= 1 and (kind == "guard" or kind == "bulwark") and _count("basic") >= 1:
				found = "bash"
			elif role == "healer" and combos_known >= 1 and kind in ["healshot", "honey", "cloud"] and _count("basic") >= 1:
				found = "pulse"
	if found != "":
		score.combos += 1
		Fx.text(get_parent(), position, "COMBO!", Color(1.0, 0.75, 0.1), 110)
		chain.clear()
	return found


func combo_cards() -> Array:
	var a: String = pad.label("basic")
	var b: String = pad.label("a1")
	var c: String = pad.label("a2")
	match bug_id:
		"mantis":
			return ["Spin finisher: %s, %s, then %s" % [a, a, b], "Counter flurry: land a Poised Strike, then %s" % b]
		"stag":
			return ["Long grab: %s, then %s" % [a, b], "Explosive throw: %s, then %s" % [b, c]]
		"hornet":
			return ["Piercing dash: %s, %s, then %s" % [a, a, b], "Stinging trail: %s (Frenzy), then %s" % [c, b]]
	if role == "tank":
		return ["Counter bash: %s, then %s" % [a, c]]
	if role == "healer":
		return ["Bonus pulse: %s, then %s" % [a, b]]
	return []


func _basic() -> void:
	var rate := 0.42
	if frenzy_time > 0.0:
		rate *= lerpf(0.4, 0.75, hp / max_hp)
	basic_timer = rate
	swing_time = 0.22
	chain.append({"what": "basic", "time": 2.0})
	Abilities.basic(self)


func _dodge(wish: Vector3) -> void:
	var nimble := bug_id == "mantis"
	var heavy := role == "tank"
	dodge_timer = 1.1
	dodge_time = 0.14 if heavy else (0.26 if nimble else 0.2)
	invulnerable = maxf(invulnerable, 0.25 if heavy else (0.5 if nimble else 0.35))
	dodge_dir = (wish if wish.length() > 0.2 else forward()).normalized() * (11.0 if heavy else (20.0 if nimble else 17.0))
	game.sfx.play("dodge", 0.7 if heavy else 1.0)


func dash(data: Dictionary) -> void:
	# data: dir, distance, speed, dmg, stop_on_hit, drag, trail
	data["left"] = data.distance
	data["hit"] = []
	data["stuck"] = 0.0
	dash_data = data
	facing = atan2(-data.dir.x, -data.dir.z)


func _move(delta: float, wish: Vector3) -> void:
	var motion := wish * move_speed()
	if wish.length() > 0.15:
		facing = lerp_angle(facing, atan2(-wish.x, -wish.z), minf(1.0, delta * 14.0))
	if ball_time > 0.0:
		motion = _ball(delta, wish)
	if counter_time > 0.0 or flurry > 0:
		motion *= 0.1
	if dodge_time > 0.0:
		dodge_time -= delta
		motion = dodge_dir
	if not dash_data.is_empty():
		motion = dash_data.dir * dash_data.speed
	velocity = motion + knock
	velocity.y = 0.0
	knock = knock.move_toward(Vector3.ZERO, 55.0 * delta)
	var before := position
	move_and_slide()
	position.y = 0.0
	position.x = clampf(position.x, -73.5, 73.5)
	position.z = clampf(position.z, -73.5, 73.5)
	if game.in_arena_lock():
		var flat := Vector2(position.x, position.z).limit_length(25.0)
		position = Vector3(flat.x, 0, flat.y)
	if not dash_data.is_empty():
		var moved := Vector2(position.x - before.x, position.z - before.z).length()
		dash_data.left -= dash_data.speed * delta
		dash_data.stuck = dash_data.stuck + delta if moved < 0.02 else 0.0
		Abilities.dash_step(self, delta)
		if not dash_data.is_empty() and (dash_data.left <= 0.0 or dash_data.stuck > 0.15):
			Abilities.dash_end(self)


func _ball(delta: float, wish: Vector3) -> Vector3:
	ball_time -= delta
	var dir := wish.normalized() if wish.length() > 0.2 else forward()
	Abilities.ball_step(self, delta)
	if ball_time <= 0.0:
		model.scale = Vector3.ONE
		for p in game.players:
			if p.riding == self:
				p.riding = null
				p.position = position + Vector3(randf_range(-1.5, 1.5), 0, 1.5)
	return dir * ability_list[3].dash / ability_list[3].dur


func _try_ride() -> void:
	for p in game.players:
		if p != self and p.ball_time > 0.0 and position.distance_to(p.position) < 4.0:
			riding = p
			return


func _ride() -> void:
	if not is_instance_valid(riding) or riding.ball_time <= 0.0 or pad.pressed("dodge"):
		riding = null
		position.y = 0.0
		return
	var seat := index * TAU / 4.0
	position = riding.position + Vector3(cos(seat) * 0.6, 2.3, sin(seat) * 0.6)
	invulnerable = maxf(invulnerable, 0.2)
	if pad.held("basic") and basic_timer <= 0.0:
		_basic()


func _animate(wish: Vector3) -> void:
	model.rotation.y = facing
	var walking := wish.length() > 0.15
	var hover: float = 0.35 + sin(age * 4.0) * 0.15 if bug_id in ["firefly", "dragonfly", "hornet", "honeybee", "luna"] else 0.0
	model.position.y = hover + (absf(sin(age * 14.0)) * 0.12 if walking and hover == 0.0 else 0.0)
	var i := 0
	for leg in model.get_meta("legs"):
		leg.rotation.x = sin(age * 16.0 + (i % 2) * PI) * 0.4 if walking else 0.0
		i += 1
	for wing in model.get_meta("wings"):
		var speed := 8.0 if bug_id == "luna" else 38.0
		wing.rotation.z = wing.get_meta("side") * sin(age * speed) * (0.45 if bug_id == "luna" else 0.5)
	var attacking := swing_time > 0.0 or flurry > 0
	var n := 0
	for arm in model.get_meta("arms"):
		arm.rotation.x = -sin(age * 30.0 + n * PI) * 0.8 if attacking else 0.0
		n += 1
	model.rotation.x = -0.18 if swing_time > 0.1 and model.get_meta("arms").is_empty() else 0.0
	if ball_time > 0.0:
		model.scale = Vector3.ONE * 2.1
		model.rotation.x = -age * 9.0
		model.position.y = 1.4
	if stance_time > 0.0:
		model.scale = Vector3.ONE * (1.35 + sin(age * 8.0) * 0.03)
	elif ball_time <= 0.0:
		model.scale = Vector3.ONE


func _update_camera(delta: float) -> void:
	if not camera:
		return
	var back := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, 1)
	var distance := CAMERA_DISTANCE * (1.6 if game.boss else 1.0)
	var pivot := position + Vector3(0, 2.0, 0)
	var wanted := pivot + back * distance
	var query := PhysicsRayQueryParameters3D.create(pivot, wanted, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		wanted = pivot + (hit.position - pivot) * 0.9
		# Pushed in close by a wall: rise to look over the bug instead.
		wanted.y += maxf(0.0, 5.0 - pivot.distance_to(wanted))
	camera.position = camera.position.lerp(wanted, minf(1.0, delta * 14.0))
	var aim := pivot + camera_forward() * 1.0
	if camera.position.distance_to(aim) > 0.1:
		camera.look_at(aim)


func snap_camera() -> void:
	if camera:
		camera.position = position + Vector3(0, 6, 10).rotated(Vector3.UP, yaw)
		camera.look_at(position + Vector3(0, 2, 0))


func push(velocity_change: Vector3) -> void:
	if ball_time <= 0.0 and stance_time <= 0.0:
		knock = velocity_change


## Returns true if the hit landed.
func take_damage(amount: float, from: Vector3, kind: String, attacker: Node) -> bool:
	if downed or invulnerable > 0.0 or riding:
		return false
	if flying() and kind == "ground":
		return false
	if flying() and kind == "air":
		amount *= 1.25
	if counter_time > 0.0:
		Abilities.counter(self, attacker)
		return false
	var blocker: Node = game.blocker_for(self, from)
	if blocker:
		blocker.score.blocked += amount
		Fx.text(get_parent(), position, "BLOCKED", Color(0.6, 0.8, 1.0), 56)
		game.sfx.play("shield", 1.6)
		return false
	if shield_time > 0.0:
		score.blocked += amount
		return false
	var reduction := 1.0
	if stance_time > 0.0:
		reduction = 0.35
	elif ball_time > 0.0:
		reduction = 0.3
	reduction *= game.veil_factor(position)
	if role == "tank":
		score.blocked += amount * (1.0 - reduction) + amount * 0.25
	amount *= reduction
	hp -= amount
	score.hits_taken += 1
	invulnerable = 0.25
	game.sfx.play("hurt")
	pad.rumble(0.4, 0.15)
	Fx.text(get_parent(), position, "-%d" % int(amount), Color(1.0, 0.35, 0.3), 56)
	if hp <= 0.0:
		_go_down()
	elif hp < max_hp * 0.3 and info.line_when == "low":
		say()
	return true


func _go_down() -> void:
	hp = 0.0
	downed = true
	down_timer = 0.0
	revive_progress = 0.0
	flurry = 0
	counter_time = 0.0
	stance_time = 0.0
	ball_time = 0.0
	dash_data = {}
	held_enemy = null
	score.downs += 1
	model.scale = Vector3.ONE
	model.rotation = Vector3(0, facing, PI)
	model.position.y = 1.4
	game.sfx.play("down")


func _update_downed(delta: float) -> void:
	down_timer += delta
	velocity = Vector3.ZERO
	# Gathering phase: get back up on your own. Boss fight: a friend must help,
	# except that a solo player gets one free recovery.
	if not game.boss and down_timer > 8.0:
		revive(0.6)
	elif game.boss and game.players.size() == 1 and self_revives > 0 and down_timer > 4.0:
		self_revives -= 1
		revive(0.5)


func _help_downed(delta: float) -> void:
	for p in game.players:
		if p != self and p.downed and position.distance_to(p.position) < 2.8:
			p.revive_progress += delta / 2.5
			if p.revive_progress >= 1.0:
				p.revive(0.5)
				score.revives += 1
				if info.line_when == "revive":
					say()
			return


func revive(fraction: float) -> void:
	if not downed:
		return
	downed = false
	hp = max_hp * fraction
	invulnerable = 2.0
	model.rotation = Vector3(0, facing, 0)
	model.position.y = 0.0
	Fx.ring(get_parent(), position, 2.5, Color(0.5, 1.0, 0.6))
	game.sfx.play("revive")


## Heals this bug; `healer` gets the credit.
func heal(amount: float, healer: Node) -> void:
	if downed or hp >= max_hp:
		return
	var gained := minf(amount, max_hp - hp)
	hp += gained
	if healer:
		healer.score.healing += gained
	if gained >= 8.0:
		Fx.text(get_parent(), position, "+%d" % int(gained), Color(0.45, 1.0, 0.5), 52)


func dealt_damage(target: Node3D, amount: float, _combo: bool) -> void:
	score.damage += amount
	if lifesteal_time > 0.0:
		heal(amount * 0.35, null)
	if target.is_boss and info.line_when == "first":
		say(20.0)


## Says one of this bug's lines, never the same one twice running.
func say(wait := 12.0) -> void:
	if said.get("at", -100.0) + wait > age:
		return
	if game.claim_voice():
		var choices: Array = info.lines.filter(func(l: String) -> bool: return l != said.get("last", ""))
		var line: String = choices.pick_random()
		said["at"] = age
		said["last"] = line
		subtitle = '%s: "%s"' % [info.name, line]
		subtitle_time = 2.8
		game.sfx.play("chirp", 0.7 + Data.BUG_ORDER.find(bug_id) * 0.06)


func xp_needed() -> int:
	return 40 + 30 * (level - 1)


func gain_xp(amount: int) -> void:
	if level >= MAX_LEVEL:
		return
	xp += amount
	while xp >= xp_needed() and level < MAX_LEVEL:
		xp -= xp_needed()
		level += 1
		max_hp = base_max_hp * (1.0 + 0.07 * (level - 1) + health_bonus)
		hp = minf(max_hp, hp + max_hp * 0.35)
		Fx.ring(get_parent(), position, 3.0, Color(1.0, 0.9, 0.3))
		game.sfx.play("levelup")
		var cards := combo_cards()
		var unlock := level / 2 if level % 2 == 0 else 0
		if unlock > 0 and unlock <= cards.size() and unlock > combos_known:
			combos_known = unlock
			card_text = "LEVEL %d - NEW COMBO\n%s" % [level, cards[unlock - 1]]
		else:
			card_text = "LEVEL %d\nStronger, tougher, quicker cooldowns" % level
		card_time = 5.0


## City Trial style patches picked up around the yard.
func add_patch(kind: String) -> String:
	score.loot += 1
	match kind:
		"cap":
			power_bonus = minf(0.6, power_bonus + 0.04)
			return "Power up!"
		"dew":
			haste_bonus = minf(0.3, haste_bonus + 0.025)
			heal(15.0, null)
			return "Quicker cooldowns!"
		"heart":
			health_bonus = minf(0.5, health_bonus + 0.05)
			max_hp += base_max_hp * 0.05
			hp = minf(max_hp, hp + base_max_hp * 0.1)
			return "Health up!"
		_:
			speed_bonus = minf(0.3, speed_bonus + 0.03)
			return "Speed up!"


func add_powerup(kind: String) -> void:
	if powerups.size() < 3:
		powerups.append(kind)


func use_powerup() -> void:
	if powerups.is_empty() or downed:
		return
	var kind: String = powerups.pop_front()
	match kind:
		"nectar":
			heal(max_hp, self)
		"cap":
			shield_time = 6.0
			Fx.ring(get_parent(), position, 2.0, Color(0.8, 0.85, 1.0), 0.8)
		"sugar":
			cooldowns = [0.0, 0.0, 0.0, cooldowns[3] * 0.5]
			speed_time = 6.0
	Fx.text(get_parent(), position, Data.POWERUPS[kind].name + "!", Data.POWERUPS[kind].color, 72)
	game.sfx.play("heal", 1.3)


func total_score() -> int:
	var help := 1.0 if role in ["healer", "support"] else 0.8
	return int(score.damage * (0.7 if role == "front" else 1.0)
			+ score.healing * 1.4 * help + score.blocked * 1.2
			+ score.assists * 60 + score.revives * 200 + score.combos * 25 + score.casts * (6 if role == "support" else 2))
