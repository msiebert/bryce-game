extends Node3D
## Anything the players can hit. Minions use this directly; the boss extends it.

const Data = preload("res://scripts/data.gd")
const Models = preload("res://scripts/models.gd")
const Fx = preload("res://scripts/fx.gd")
const Motion = preload("res://scripts/motion.gd")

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
var flash_time := 0.0
var knock := Vector3.ZERO
var bite_timer := 1.0
var wander := Vector3.ZERO
var wander_timer := 0.0
var hitters := {}
var wave := 0
var age := 0.0
var _mark_ring: Node3D


func setup(p_game: Node, p_id: String) -> void:
	game = p_game
	id = p_id
	info = Data.MINIONS[id]
	max_hp = (20.0 + info.health * 14.0) * Data.DIFFICULTY[game.difficulty].health
	hp = max_hp
	radius = info.size
	flying = info.get("flying", false)
	model = Models.minion(id, info.color, info.size)
	add_child(model)
	motion = Motion.new(model)
	age = randf() * 10.0


## How wide and tall the solid part of the body is.
func body_radius() -> float:
	return radius * 0.8


func body_height() -> float:
	return radius * 2.0 + (0.6 if flying else 0.0)


func alive() -> bool:
	return hp > 0.0


func _physics_process(delta: float) -> void:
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
		_settle(delta, Vector3.ZERO)
		motion.step(delta, 0.0, false, 0.0, 0.4 if flying else 0.0, true)
		return
	bite_timer -= delta
	var target: Node3D = game.nearest_player(position, 40.0 if wave > 0 else 12.0)
	var speed: float = (1.0 + info.speed * 0.4) * (0.45 if slow_time > 0.0 else 1.0)
	var direction := Vector3.ZERO
	if target and info.get("flees", false):
		direction = Vector3(position.x - target.position.x, 0, position.z - target.position.z).normalized()
	elif target:
		var offset := Vector3(target.position.x - position.x, 0, target.position.z - position.z)
		if offset.length() > radius + 0.9:
			direction = offset.normalized()
		elif bite_timer <= 0.0:
			bite_timer = 1.4
			motion.strike(0.35)
			target.take_damage(info.damage * 2.4 * Data.DIFFICULTY[game.difficulty].damage, position, "air" if flying else "ground", self)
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


## Walks round tall things and hops over low ones.
func _settle(delta: float, direction: Vector3) -> void:
	var clear: Vector3 = game.yard.push_out(position, radius, flying)
	position.x = clear.x
	position.z = clear.z
	if flying:
		position.y = move_toward(position.y, game.yard.ground(position), delta * 4.0)
		return
	var here: float = game.yard.ground(position)
	var ahead: float = game.yard.ground(position + direction.normalized() * (radius + 0.7))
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
	position.x = clampf(position.x, -73.0, 73.0)
	position.z = clampf(position.z, -73.0, 73.0)


func _timers(delta: float) -> void:
	stun_time -= delta
	slow_time -= delta
	mark_time -= delta
	if flash_time > 0.0:
		flash_time -= delta
	if mark_time > 0.0 and not _mark_ring:
		_mark_ring = Fx.hoop(self, Vector3.ZERO, radius + 0.5, Color(1.0, 0.95, 0.2, 0.9))
	elif mark_time <= 0.0 and _mark_ring:
		_mark_ring.queue_free()
		_mark_ring = null


## Damage multipliers that apply to any target.
func vulnerability() -> float:
	return 1.35 if mark_time > 0.0 else 1.0


func take_hit(amount: float, attacker: Node, combo := false) -> void:
	if not alive():
		return
	var dealt := minf(hp, amount * vulnerability())
	hp -= dealt
	hitters[attacker] = true
	attacker.dealt_damage(self, dealt, combo)
	Fx.text(get_parent(), position, str(int(round(dealt))), Color(1.0, 0.85, 0.2) if combo else Color.WHITE, 96 if combo else 56)
	motion.flinch()
	flash_time = 0.1
	if hp <= 0.0:
		_die(attacker)


func _die(attacker: Node) -> void:
	game.sfx.play("break" if is_boss else "squish")
	Fx.burst(get_parent(), position + Vector3(0, 0.6, 0), info.color, 9)
	_tumble()
	game.enemy_died(self, attacker)
	queue_free()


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


func mark(seconds: float) -> void:
	mark_time = maxf(mark_time, seconds)


func push(velocity: Vector3) -> void:
	knock = Vector3(velocity.x, 0, velocity.z)
