extends Node3D
## An area that lasts a while: healing puddles, webs, guards and trails.

var radius := 3.0
var life := 4.0
var interval := 0.5
var follow: Node3D
var on_tick := Callable()
var on_end := Callable()
var _timer := 0.0


func _physics_process(delta: float) -> void:
	if follow and is_instance_valid(follow):
		position.x = follow.position.x
		position.z = follow.position.z
	life -= delta
	_timer -= delta
	if _timer <= 0.0:
		_timer = interval
		if on_tick.is_valid():
			on_tick.call(self)
	if life <= 0.0:
		if on_end.is_valid():
			on_end.call(self)
		queue_free()


func covers(point: Vector3) -> bool:
	return Vector2(point.x - position.x, point.z - position.z).length() <= radius
