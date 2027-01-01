extends "res://scripts/enemy.gd"
## Big enemies with attacks that are marked on the ground first. The bosses and
## the camp guardians both build on this.

var pending: Array = []
var power := 30.0
var pace := 1.0  # below 1 leaves less time to get out of the way
var _going := {}  # player -> which way, and how fast, it has been moving
var _seen := {}


func _later(seconds: float, action: Callable) -> void:
	pending.append({"time": seconds * pace, "action": action})


func _run_pending(delta: float) -> void:
	var due := []
	for item in pending:
		item.time -= delta
		if item.time <= 0.0:
			due.append(item)
	for item in due:
		pending.erase(item)
		item.action.call()


func _warn_circle(center: Vector3, r: float, seconds: float) -> void:
	Fx.warn_circle(get_parent(), center, r, seconds * pace)


func _warn_line(from: Vector3, to: Vector3, width: float, seconds: float) -> void:
	Fx.warn_line(get_parent(), from, to, width, seconds * pace)


## Keeps an eye on where everyone is heading.
func _watch(delta: float) -> void:
	for p in game.players:
		var now: Vector3 = p.position
		var moved: Vector3 = (now - _seen.get(p, now)) / maxf(delta, 0.001)
		moved.y = 0.0
		_going[p] = _going.get(p, Vector3.ZERO).lerp(moved.limit_length(9.0), minf(1.0, delta * 8.0))
		_seen[p] = now


## The floor where a player will be `seconds` from now if it keeps going. `lead`
## of 0 is where it is now.
func _aim(p: Node3D, seconds: float, lead := 1.0) -> Vector3:
	var at: Vector3 = p.position + _going.get(p, Vector3.ZERO) * seconds * pace * lead
	return Vector3(at.x, 0, at.z)


func _circle_hit(center: Vector3, r: float, damage: float, kind: String, shove := 0.0) -> void:
	Fx.ring(get_parent(), center, r, Color(1.0, 0.5, 0.2))
	for p in game.players:
		var offset := Vector3(p.position.x - center.x, 0, p.position.z - center.z)
		if offset.length() <= r + 0.4:
			if p.take_damage(damage, center, kind, self) and shove > 0.0:
				p.push(offset.normalized() * shove)


func _lane_hit(from: Vector3, to: Vector3, half_width: float, damage: float) -> void:
	for p in game.players:
		var point := Vector2(p.position.x, p.position.z)
		var nearest := Geometry2D.get_closest_point_to_segment(point, Vector2(from.x, from.z), Vector2(to.x, to.z))
		if point.distance_to(nearest) <= half_width:
			if p.take_damage(damage, from, "ground", self):
				var side := (point - nearest).normalized()
				p.push(Vector3(side.x, 0, side.y) * 16.0)


## Something falls out of the sky onto a marked spot.
func _drop(center: Vector3, r: float, delay: float, damage: float, color: Color, size: Vector3, sound: String) -> void:
	_warn_circle(center, r, delay)
	var falling := Models.S.ball(get_parent(), size, color, center + Vector3(0, 16, 0), 0.4)
	var tween := falling.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(falling, "position:y", 0.5, delay * pace).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(falling.queue_free)
	_later(delay, func() -> void:
		game.sfx.play(sound)
		_circle_hit(center, r, damage, "air"))
