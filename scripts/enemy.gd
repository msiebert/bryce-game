extends Node3D
## Anything the players can hit. Minions use this directly; the boss extends it.

const Data = preload("res://scripts/data.gd")
const Models = preload("res://scripts/models.gd")
const Fx = preload("res://scripts/fx.gd")

var game: Node
var id := "aphid"
var info: Dictionary
var model: Node3D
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
	max_hp = 20.0 + info.health * 14.0
	hp = max_hp
	radius = info.size
	flying = info.get("flying", false)
	model = Models.minion(id, info.color, info.size)
	add_child(model)
	age = randf() * 10.0


func alive() -> bool:
	return hp > 0.0


func _physics_process(delta: float) -> void:
	age += delta
	_timers(delta)
	if knock.length() > 0.2:
		position += knock * delta
		knock = knock.move_toward(Vector3.ZERO, 40.0 * delta)
		_clamp_to_yard()
	if stun_time > 0.0 or info.get("static", false):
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
			target.take_damage(info.damage * 2.4, position, "air" if flying else "ground", self)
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
	model.position.y = 0.4 + sin(age * 6.0) * 0.15 if flying else absf(sin(age * 9.0)) * 0.08
	for wing in model.get_meta("wings"):
		wing.rotation.z = wing.get_meta("side") * sin(age * 40.0) * 0.6


func _clamp_to_yard() -> void:
	position.x = clampf(position.x, -73.0, 73.0)
	position.z = clampf(position.z, -73.0, 73.0)


func _timers(delta: float) -> void:
	stun_time -= delta
	slow_time -= delta
	mark_time -= delta
	if flash_time > 0.0:
		flash_time -= delta
		if flash_time <= 0.0:
			model.scale = Vector3.ONE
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
	model.scale = Vector3.ONE * 1.18
	flash_time = 0.1
	if hp <= 0.0:
		_die(attacker)


func _die(attacker: Node) -> void:
	Fx.burst(get_parent(), position + Vector3(0, 0.6, 0), info.color, 9)
	game.enemy_died(self, attacker)
	queue_free()


func stun(seconds: float) -> void:
	stun_time = maxf(stun_time, seconds)


func slow(seconds: float) -> void:
	slow_time = maxf(slow_time, seconds)


func mark(seconds: float) -> void:
	mark_time = maxf(mark_time, seconds)


func push(velocity: Vector3) -> void:
	knock = Vector3(velocity.x, 0, velocity.z)
