extends RefCounted
## Short-lived visual effects. Each one cleans itself up.

const S = preload("res://scripts/shapes.gd")


static var yard: Node3D  # set by the game, so marks lie on whatever is below them


## The floor under a point.
static func floor_at(pos: Vector3) -> float:
	return yard.ground(pos) if is_instance_valid(yard) else 0.0


## Self-lit colors, deepened so film tonemapping does not fade red to salmon.
## They stay under the bloom threshold, so warnings keep crisp edges.
static func lit(color: Color) -> Color:
	var top := maxf(0.001, maxf(color.r, maxf(color.g, color.b)))
	var deepen := func(channel: float) -> float: return channel * (0.45 + 0.55 * channel / top) * 1.12
	return Color(deepen.call(color.r), deepen.call(color.g), deepen.call(color.b), color.a)


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = lit(color)
	m.disable_fog = true  # warnings stay clear at any distance
	return m


static func disc(parent: Node, pos: Vector3, radius: float, color: Color, height := 0.06) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _flat(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(pos.x, floor_at(pos) + 0.13, pos.z)
	parent.add_child(node)
	return node


static func hoop(parent: Node, pos: Vector3, radius: float, color: Color, thickness := 0.18) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(0.05, radius - thickness)
	mesh.outer_radius = radius
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _flat(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(pos.x, floor_at(pos) + 0.18, pos.z)
	parent.add_child(node)
	return node


## An expanding ring that fades out.
static func ring(parent: Node, pos: Vector3, radius: float, color: Color, seconds := 0.45) -> void:
	var node := hoop(parent, pos, radius, color, maxf(0.15, radius * 0.07))
	node.scale = Vector3.ONE * 0.2
	var tween := node.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	tween.tween_property(node, "scale", Vector3.ONE, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(node.material_override, "albedo_color:a", 0.0, seconds)
	tween.chain().tween_callback(node.queue_free)


## Warning marker for a boss attack. The inner disc fills as the hit gets close.
static func warn_circle(parent: Node, pos: Vector3, radius: float, seconds: float) -> void:
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.add_to_group("warnings")
	holder.set_meta("covers", func(at: Vector3) -> bool: return Vector2(at.x - pos.x, at.z - pos.z).length() < radius + 0.4)
	hoop(holder, pos, radius, Color(1.0, 0.15, 0.1, 0.95), 0.25)
	var fill := disc(holder, pos, radius, Color(1.0, 0.2, 0.1, 0.3))
	fill.scale = Vector3(0.05, 1, 0.05)
	var tween := holder.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(fill, "scale", Vector3.ONE, seconds)
	tween.tween_callback(holder.queue_free)


static func warn_line(parent: Node, from: Vector3, to: Vector3, width: float, seconds: float) -> void:
	var holder := Node3D.new()
	holder.position = Vector3((from.x + to.x) / 2.0, 0.14, (from.z + to.z) / 2.0)
	parent.add_child(holder)
	holder.add_to_group("warnings")
	holder.set_meta("covers", func(at: Vector3) -> bool:
		var flat := Vector2(at.x, at.z)
		return flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, Vector2(from.x, from.z), Vector2(to.x, to.z))) < width / 2.0 + 0.4)
	var dir := to - from
	holder.rotation.y = atan2(dir.x, dir.z)
	var length := Vector2(dir.x, dir.z).length()
	var base := S.box(holder, Vector3(width, 0.04, length), Color.WHITE, Vector3.ZERO)
	base.material_override = _flat(Color(1.0, 0.2, 0.1, 0.28))
	var fill := S.box(holder, Vector3(width, 0.06, length), Color.WHITE, Vector3.ZERO)
	fill.material_override = _flat(Color(1.0, 0.15, 0.1, 0.4))
	fill.scale.x = 0.05
	var tween := holder.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(fill, "scale:x", 1.0, seconds)
	tween.tween_callback(holder.queue_free)


static func burst(parent: Node, pos: Vector3, color: Color, count := 7, spread := 1.5) -> void:
	for i in count:
		var bit := S.ball(parent, Vector3.ONE * randf_range(0.15, 0.35), color, pos, 1.2)
		var to := pos + Vector3(randf_range(-1, 1), randf_range(0.0, 1.2), randf_range(-1, 1)) * spread
		var tween := bit.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
		tween.tween_property(bit, "position", to, 0.35).set_ease(Tween.EASE_OUT)
		tween.tween_property(bit, "scale", Vector3.ONE * 0.01, 0.35)
		tween.chain().tween_callback(bit.queue_free)


## A curved swipe in front of an attacker.
static func swipe(parent: Node, pos: Vector3, yaw: float, reach: float, color: Color) -> void:
	var holder := Node3D.new()
	holder.position = pos + Vector3(0, 1.0, 0)
	holder.rotation.y = yaw
	parent.add_child(holder)
	var material := _flat(Color(color, 0.85))
	for i in 9:
		var a := lerpf(-0.9, 0.9, i / 8.0)
		var bit := S.box(holder, Vector3(reach * 0.24, 0.08, 0.3 - absf(a) * 0.2), color,
				Vector3(sin(a) * reach * 0.8, 0, -cos(a) * reach * 0.8))
		bit.rotation.y = -a
		bit.material_override = material
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := holder.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	tween.tween_property(holder, "scale", Vector3.ONE * 1.2, 0.18)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.18)
	tween.chain().tween_callback(holder.queue_free)


static func text(parent: Node, pos: Vector3, value: String, color: Color, size := 64) -> void:
	var label := Label3D.new()
	label.text = value
	label.font = preload("res://fonts/hud.tres")
	label.modulate = lit(color)
	label.outline_size = 16
	label.font_size = size
	# The same size on screen from near or far, so it never covers the view.
	label.fixed_size = true
	label.pixel_size = 0.00105
	label.visibility_range_end = 45.0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = pos + Vector3(randf_range(-0.5, 0.5), 2.2, randf_range(-0.5, 0.5))
	parent.add_child(label)
	var tween := label.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 1.6, 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


## Throws a ball along an arc, then calls `landed`.
static func lob(parent: Node, from: Vector3, to: Vector3, color: Color, size: float, seconds: float, landed: Callable, arc := 2.0) -> void:
	var shot := S.ball(parent, Vector3.ONE * size, color, from, 0.8)
	var tween := shot.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		shot.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * arc, 0), 0.0, 1.0, seconds)
	tween.tween_callback(func() -> void:
		landed.call()
		shot.queue_free())
