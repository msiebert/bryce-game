extends Node3D
## Anything the players can hit. Minions use this directly; the boss extends it.

const Data = preload("res://scripts/data.gd")
const Models = preload("res://scripts/models.gd")
const Fx = preload("res://scripts/fx.gd")
const Motion = preload("res://scripts/motion.gd")
const Props = preload("res://scripts/props.gd")
const Gear = preload("res://scripts/gear.gd")
const Zone = preload("res://scripts/zone.gd")
const Icons = preload("res://scripts/icons.gd")

const WIND := 0.45  # seconds between drawing back and biting
const MARKED := Color(1.0, 0.9, 0.15)

var game: Node
var id := "aphid"
var info: Dictionary
var model: Node3D
var motion: Motion
var fall := 0.0
var hp := 10.0
var max_hp := 10.0
var radius := 0.6
var is_boss := false
var flying := false
var stun_time := 0.0
var slow_time := 0.0
var mark_time := 0.0
var mark_boost := 1.0  # how much harder hits land while marked
var fierce := 0.0  # how far into the gathering it was born, 0 to 1
var flash_time := 0.0
var knock := Vector3.ZERO
var bite_timer := 1.0
var prey: Node3D  # who is about to be bitten
var _wind := 0.0
var _alarm: Label3D
var wander := Vector3.ZERO
var wander_timer := 0.0
var hitters := {}
var wave := 0
var age := 0.0
var _naps := 0
var _napped := 0.0
var _nap_for := 1
var hides := ""  # a weapon part inside, like "maul 2"
var roused := 0.0  # seconds left of chasing from further off
var _leap_wait := 1.5
var _leap := Vector3.ZERO
var _buried := false
var _mark_ring: Node3D
var beacon := false  # a Firefly's mark: lit up for the whole yard to see
var _beam: Node3D
var _pulse := 0.0


func setup(p_game: Node, p_id: String) -> void:
	game = p_game
	id = p_id
	info = Data.PROPS.get(id, {}) if Data.PROPS.has(id) else Data.MINIONS[id]
	max_hp = (20.0 + info.health * 14.0) * Data.DIFFICULTY[game.difficulty].health
	if info.has("shape"):
		max_hp = info.health
	elif not info.get("static", false):
		fierce = game.threat()
		max_hp *= 1.0 + 0.8 * fierce
	hp = max_hp
	radius = info.size
	flying = info.get("flying", false)
	if info.has("shape"):
		model = Models._root()
		Props.build(model, info)
	else:
		model = Models.minion(id, info.color, info.size)
	add_child(model)
	Models.S.fade_far(model, 75.0)
	motion = Motion.new(model)
	age = randf() * 10.0
	_buried = info.get("ambush", false)


## How wide and tall the solid part of the body is.
func body_radius() -> float:
	return radius * 0.8


func body_height() -> float:
	return radius * 2.0 + (0.6 if flying else 0.0)


func alive() -> bool:
	return hp > 0.0


func _physics_process(delta: float) -> void:
	# Far from every player, a bug only thinks now and then.
	_naps += 1
	_napped += delta
	if _naps < _nap_for:
		return
	delta = _napped
	_naps = 0
	_napped = 0.0
	_nap_for = 1 if wave > 0 or is_boss or game.nearest_player(position, 32.0) else 5
	age += delta
	_timers(delta)
	if knock.length() > 0.2:
		position += knock * delta
		knock = knock.move_toward(Vector3.ZERO, 40.0 * delta)
		_clamp_to_yard()
	if info.get("static", false):
		model.rotation.z = sin(age * 1.5) * 0.05
		model.scale = Vector3.ONE * (1.0 + maxf(0.0, flash_time) * 1.8)
		return
	if stun_time > 0.0:
		_calm_down()
		_settle(delta, Vector3.ZERO)
		motion.step(delta, 0.0, false, 0.0, 0.4 if flying else 0.0, true)
		return
	bite_timer -= delta
	roused -= delta
	_leap_wait -= delta
	var sight := 40.0 if wave > 0 or roused > 0.0 else (0.0 if info.get("calm", false) else 12.0)
	var target: Node3D = game.nearest_player(position, sight)
	if _buried:
		# Only its jaws show until somebody comes close.
		motion.step(delta, 0.0)
		model.position.y = -0.62 * radius / 0.55
		if not target or target.position.distance_to(position) > 6.0:
			return
		_buried = false
		_leap_wait = 0.0
		Fx.burst(get_parent(), position + Vector3(0, 0.3, 0), Color(0.95, 0.82, 0.55), 12, 2.5)
		game.sfx.play("dig")
	if _leap != Vector3.ZERO:
		position += _leap * delta
		_clamp_to_yard()
		_settle(delta, Vector3.ZERO)
		motion.step(delta, 0.0, fall != 0.0, fall)
		if fall == 0.0:
			_leap = Vector3.ZERO
			bite_timer = minf(bite_timer, 0.15)
		return
	if prey:
		_bite(delta)
		return
	# Quick enough to be a nuisance: the fast ones catch a bug that just walks off.
	var speed: float = (1.0 + info.speed * 0.4) * (0.45 if slow_time > 0.0 else 1.0)
	if target and not info.get("flees", false):
		speed = (speed * 1.2 + 1.0) * (1.0 + 0.2 * fierce)
	var direction := Vector3.ZERO
	if target and info.get("flees", false):
		direction = Vector3(position.x - target.position.x, 0, position.z - target.position.z).normalized()
	elif target:
		var offset := Vector3(target.position.x - position.x, 0, target.position.z - position.z)
		if info.get("leaps", false) and _leap_wait <= 0.0 and offset.length() > 3.0 and offset.length() < 8.0 and fall == 0.0:
			# Pounces, landing just short of the target.
			_leap_wait = randf_range(2.2, 3.6)
			fall = 9.0
			_leap = offset.normalized() * (offset.length() - 1.7) / (2.0 * fall / 24.0)
			rotation.y = atan2(-offset.x, -offset.z)
			motion.leap()
			position.y += 0.01
			return
		if offset.length() > radius + 1.5:
			direction = offset.normalized()
		elif bite_timer <= 0.0 and absf(target.position.y - position.y) < 2.6:
			_draw_back(target)
	else:
		wander_timer -= delta
		if wander_timer <= 0.0:
			wander_timer = randf_range(1.0, 3.0)
			var angle := randf() * TAU
			wander = Vector3(cos(angle), 0, sin(angle)) * 0.35
		direction = wander
	if direction != Vector3.ZERO:
		position += direction * speed * delta
		_clamp_to_yard()
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 10.0))
	_settle(delta, direction)
	motion.step(delta, direction.length() * speed, position.y > game.yard.ground(position) + 0.15, fall, 0.4 if flying else 0.0)


func winding_up() -> bool:
	return is_instance_valid(prey)


## Rears up under a red "!", so there is a moment to step away.
func _draw_back(target: Node3D) -> void:
	prey = target
	_wind = WIND
	if not _alarm:
		_alarm = Label3D.new()
		_alarm.text = "!"
		_alarm.font = preload("res://fonts/hud.tres")
		_alarm.font_size = 150
		_alarm.outline_size = 36
		_alarm.pixel_size = 0.0045
		_alarm.modulate = Color(1.0, 0.16, 0.1)
		_alarm.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_alarm.no_depth_test = true
		add_child(_alarm)
	_alarm.position.y = body_height() + 0.55
	_alarm.show()


func _bite(delta: float) -> void:
	_wind -= delta
	if not is_instance_valid(prey) or prey.downed:
		_calm_down()
		return
	var offset := Vector3(prey.position.x - position.x, 0, prey.position.z - position.z)
	rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), minf(1.0, delta * 10.0))
	var drawn := 1.0 - maxf(0.0, _wind) / WIND
	motion.rage = drawn
	_alarm.scale = Vector3.ONE * (1.0 + 0.3 * sin(drawn * PI * 3.0))
	_settle(delta, Vector3.ZERO)
	motion.step(delta, 0.0, position.y > game.yard.ground(position) + 0.15, fall, 0.4 if flying else 0.0)
	if _wind > 0.0:
		return
	var target := prey
	_calm_down()
	bite_timer = 0.8
	motion.strike(0.35)
	if offset.length() <= radius + 2.2 and absf(target.position.y - position.y) < 2.6:
		target.take_damage(info.damage * 3.0 * (1.0 + 0.7 * fierce) * Data.DIFFICULTY[game.difficulty].damage, position, "air" if flying else "ground", self)


func _calm_down() -> void:
	prey = null
	motion.rage = 0.0
	if _alarm:
		_alarm.hide()


## Walks round tall things and hops over low ones.
func _settle(delta: float, direction: Vector3) -> void:
	var clear: Vector3 = game.yard.push_out(position, radius, flying or info.get("swims", false))
	position.x = clear.x
	position.z = clear.z
	if flying:
		# Wings reach the high places too.
		var prey: Node3D = game.nearest_player(position, 12.0)
		var floor_here: float = game.yard.ground(position, 2.3)
		position.y = move_toward(position.y, maxf(floor_here, game.yard.ground(prey.position) if prey else 0.0), delta * 4.0)
		return
	var here: float = game.yard.ground(position)
	var ahead: float = game.yard.ground(position + direction.normalized() * (radius + 0.7), 2.3)
	if fall == 0.0 and ahead > position.y + 0.1:
		fall = sqrt(2.0 * 24.0 * (ahead - position.y + 0.45))
		motion.leap()
	if fall != 0.0 or position.y > here:
		fall -= 24.0 * delta
		position.y += fall * delta
	if position.y <= here and fall <= 0.0:
		position.y = here
		fall = 0.0


func _clamp_to_yard() -> void:
	position.x = clampf(position.x, -98.0, 98.0)
	position.z = clampf(position.z, -98.0, 98.0)


func _timers(delta: float) -> void:
	stun_time -= delta
	slow_time -= delta
	mark_time -= delta
	if flash_time > 0.0:
		flash_time -= delta
	if mark_time > 0.0 and not _mark_ring:
		# A ring round its feet, and a target over its head that shows through things.
		_mark_ring = Node3D.new()
		add_child(_mark_ring)
		Fx.hoop(_mark_ring, Vector3.ZERO, radius + 0.5, MARKED).position.y = 0.18
		var sight := Sprite3D.new()
		sight.texture = Icons.badge("mark", MARKED)
		sight.pixel_size = (2.6 if is_boss else 1.2) / sight.texture.get_width()
		sight.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sight.no_depth_test = true
		sight.position.y = body_height() + (2.2 if is_boss else 1.1)
		_mark_ring.add_child(sight)
	elif mark_time <= 0.0 and _mark_ring:
		_mark_ring.queue_free()
		_mark_ring = null
		_beam = null
		beacon = false
	if beacon and _mark_ring:
		_shine(delta)


## A column of light that shows through everything, throbbing, with a ring going
## out from its foot every second.
func _shine(delta: float) -> void:
	if not _beam:
		_beam = Node3D.new()
		_mark_ring.add_child(_beam)
		_beam.position.y = 15.0 + body_height()
		for layer in [[0.75, 0.2], [0.28, 0.6]]:
			var light := MeshInstance3D.new()
			var tube := CylinderMesh.new()
			tube.top_radius = layer[0]
			tube.bottom_radius = layer[0]
			tube.height = 30.0
			tube.cap_top = false
			tube.cap_bottom = false
			light.mesh = tube
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glow.albedo_color = Color(MARKED, layer[1])
			glow.no_depth_test = true
			glow.disable_fog = true  # the fog event is when it's needed most
			light.material_override = glow
			light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_beam.add_child(light)
		_pulse = 0.0
	var wide := 1.0 + 0.3 * sin(Time.get_ticks_msec() / 130.0)
	_beam.scale = Vector3(wide, 1.0, wide)
	_pulse -= delta
	if _pulse <= 0.0:
		_pulse = 1.0
		Fx.ring(get_parent(), position, radius + 5.0, MARKED, 0.8)


## Damage multipliers that apply to any target.
func vulnerability() -> float:
	return mark_boost if mark_time > 0.0 else 1.0


func take_hit(amount: float, attacker: Node, combo := false) -> void:
	if not alive():
		return
	if info.has("stat"):
		# Tough things give way to the right stat: up to 7 times faster.
		var strength: float = attacker.stat_share(info.stat)
		amount *= 0.35 + 2.1 * strength
		if strength < 0.25:
			attacker.hint_stat(info.stat)
	var dealt := minf(hp, amount * vulnerability())
	hp -= dealt
	hitters[attacker] = true
	rouse()
	if not info.has("shape"):  # smashing pots is not a score
		attacker.dealt_damage(self, dealt, combo)
	Fx.text(get_parent(), position, str(int(round(dealt))) + ("!" if mark_time > 0.0 else ""), Color(1.0, 0.85, 0.2) if combo else (MARKED if mark_time > 0.0 else Color.WHITE), 96 if combo else (72 if mark_time > 0.0 else 56))
	motion.flinch()
	flash_time = 0.1
	if hp <= 0.0:
		_die(attacker)


func _die(attacker: Node) -> void:
	game.sfx.play("break" if is_boss else ("smash" if info.has("shape") else "squish"))
	Fx.burst(get_parent(), position + Vector3(0, 0.6, 0), info.color, 9)
	if info.has("shape"):
		_shatter()
	else:
		_tumble()
	if info.get("gas", false):
		_gas()
	game.enemy_died(self, attacker)
	queue_free()


## Something glows inside: break it to get the part out.
func hide_part(kind: String) -> void:
	hides = kind
	var light := Node3D.new()
	add_child(light)
	Gear.beam(light, Color(Gear.WEAPONS[kind.get_slice(" ", 0)].color, 1.0))


## Chunks of the thing fly off and bounce.
func _shatter() -> void:
	for i in 8 if info.has("stat") else 5:
		var bit := Models.S.ball(get_parent(), Vector3(0.5, 0.3, 0.4) * radius * randf_range(0.7, 1.4), info.color.darkened(randf_range(0.0, 0.3)), position + Vector3(0, radius, 0))
		var a := randf() * TAU
		var to := position + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 3.0) * radius
		to.y = game.yard.ground(to)
		var from := bit.position
		var spin := Vector3(randf(), randf(), randf()) * 9.0
		var high := randf_range(1.2, 2.6)
		var tween := bit.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_method(func(t: float) -> void:
			bit.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * high, 0)
			bit.rotation = spin * t, 0.0, 1.0, 0.5)
		tween.tween_property(bit, "scale", Vector3.ONE * 0.01, 0.35).set_delay(0.3)
		tween.tween_callback(bit.queue_free)


## A hurt bug fights back, and a colony bug calls the rest.
func rouse() -> void:
	_buried = false
	if info.get("static", false) or is_boss:
		return
	var first := roused <= 0.0
	roused = 9.0
	if first and info.get("swarm", false):
		for e in game.enemies:
			if e != self and e.info.get("swarm", false) and e.position.distance_to(position) < 11.0:
				e.roused = 9.0


## A cloud that stings anyone who stays in it. Jumping doesn't help.
func _gas() -> void:
	var cloud := Zone.new()
	cloud.radius = 3.4
	cloud.life = 3.2
	cloud.interval = 0.6
	cloud.position = Vector3(position.x, game.yard.ground(position), position.z)
	get_parent().add_child(cloud)
	var green := Color(0.65, 0.85, 0.2)
	Fx.hoop(cloud, Vector3.ZERO, cloud.radius, Color(green, 0.9), 0.15)
	for i in 12:
		var a := randf() * TAU
		var r := sqrt(randf()) * cloud.radius * 0.8
		Models.S.ball(cloud, Vector3.ONE * randf_range(0.7, 1.5), Color(green, 0.35), Vector3(cos(a) * r, randf_range(0.4, 1.6), sin(a) * r))
	var hurt: float = info.damage * 2.0 * Data.DIFFICULTY[game.difficulty].damage
	var world := game
	cloud.on_tick = func(area: Node) -> void:
		for p in world.standing_players():
			if area.covers(p.position) and p.position.y < area.position.y + 3.0:
				p.take_damage(hurt, area.position, "gas", null)
	game.sfx.play("spray")


## The body flips over and shrinks away after the bug itself is gone.
func _tumble() -> void:
	var body := Node3D.new()
	get_parent().add_child(body)
	body.transform = transform
	remove_child(model)
	body.add_child(model)
	var tween := body.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	tween.tween_property(model, "rotation:z", PI, 0.35).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "position:y", 1.3, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "position:y", 0.5, 0.2).set_ease(Tween.EASE_IN).set_delay(0.2)
	tween.tween_property(model, "scale", Vector3.ONE * 0.02, 0.3).set_delay(0.45)
	tween.chain().tween_callback(body.queue_free)


func stun(seconds: float) -> void:
	stun_time = maxf(stun_time, seconds)


func slow(seconds: float) -> void:
	slow_time = maxf(slow_time, seconds)


## Marked enemies take `boost` times the damage from everyone.
func mark(seconds: float, boost := 1.35) -> void:
	mark_boost = maxf(boost, mark_boost if mark_time > 0.0 else 1.0)
	mark_time = maxf(mark_time, seconds)
	beacon = beacon or boost >= 1.5


func push(velocity: Vector3) -> void:
	knock = Vector3(velocity.x, 0, velocity.z)
