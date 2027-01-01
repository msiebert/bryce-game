extends RefCounted
## Helpers that build meshes in code.

static var _materials := {}


static func material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), glow]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.75
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = Color(color.r, color.g, color.b)
			m.emission_energy_multiplier = glow
		_materials[key] = m
	return _materials[key]


static func add(parent: Node, mesh: Mesh, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, glow)
	node.position = pos
	parent.add_child(node)
	return node


static func box(parent: Node, size: Vector3, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(parent, mesh, color, pos, glow)


## An ellipsoid: size is the full width, height and length.
static func ball(parent: Node, size: Vector3, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var node := add(parent, mesh, color, pos, glow)
	node.scale = size
	return node


static func cylinder(parent: Node, radius: float, height: float, color: Color, pos: Vector3, glow := 0.0, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = 16
	return add(parent, mesh, color, pos, glow)


## A rod from one point to another (legs, antennae, horns).
static func rod(parent: Node, from: Vector3, to: Vector3, radius: float, color: Color, tip := -1.0) -> MeshInstance3D:
	var node := cylinder(parent, radius, from.distance_to(to), color, (from + to) / 2.0, 0.0, tip)
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	node.basis = Basis(side, up, side.cross(up))
	return node


static func pivot(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


static func solid(parent: Node, shape: Shape3D, pos: Vector3, layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = layer
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	parent.add_child(body)
	return body


static func solid_box(parent: Node, size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	solid(parent, shape, pos)


static func solid_cylinder(parent: Node, radius: float, height: float, pos: Vector3) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	solid(parent, shape, pos)
