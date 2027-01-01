extends RefCounted
## Helpers that build meshes in code.

const SURFACE := preload("res://shaders/surface.gdshader")
const EDGED := preload("res://shaders/surface_edged.gdshader")
const LEAFY := preload("res://shaders/leafy.gdshader")
const FOLIAGE := preload("res://shaders/foliage.gdshader")
const CLEAR := preload("res://shaders/clear.gdshader")
const CLEAR_SOLID := preload("res://shaders/clear_solid.gdshader")
const LAWN_PATCH := preload("res://shaders/lawn_patch.gdshader")
const WATER := preload("res://shaders/water.gdshader")

## From this glow up, a part is a light source: bright enough to bloom.
const LAMP := 0.8

## What each finish is made of, as settings for surface.gdshaderinc.
const FINISHES := {
	"shell": {"detail_scale": 0.8, "variation": 0.16, "bump": 0.16, "rough_low": 0.24, "rough_high": 0.58, "wear": 0.35},
	"eye": {"detail_scale": 0.5, "variation": 0.0, "bump": 0.0, "rough_low": 0.12, "rough_high": 0.16},
	"fur": {"detail_scale": 0.55, "variation": 0.4, "bump": 0.9, "rough_low": 0.85, "rough_high": 1.0, "shine": 0.2},
	"cloth": {"detail_scale": 0.6, "variation": 0.35, "bump": 0.6, "rough_low": 0.75, "rough_high": 0.95, "shine": 0.3, "wear": 0.3},
	"ice": {"detail_scale": 0.35, "variation": 0.18, "bump": 0.3, "rough_low": 0.08, "rough_high": 0.4, "shine": 0.6, "wear": 0.5},
	"paint": {"detail_scale": 0.35, "variation": 0.14, "bump": 0.1, "rough_low": 0.25, "rough_high": 0.6, "wear": 0.9},
	"metal": {"detail_scale": 0.4, "variation": 0.2, "bump": 0.15, "rough_low": 0.3, "rough_high": 0.65, "metal": 0.8, "wear": 0.7},
	"rubber": {"detail_scale": 0.6, "variation": 0.2, "bump": 0.3, "rough_low": 0.7, "rough_high": 0.95, "shine": 0.3, "wear": 0.3},
	"lawn": {"detail_scale": 0.16, "variation": 0.42, "bump": 0.75, "rough_low": 0.8, "rough_high": 1.0, "shine": 0.2, "anchor": 1.0, "pixel": 0.12},
	"soil": {"detail_scale": 0.22, "variation": 0.5, "bump": 1.1, "rough_low": 0.8, "rough_high": 1.0, "shine": 0.25, "anchor": 1.0},
	"sand": {"detail_scale": 0.2, "variation": 0.14, "bump": 0.5, "rough_low": 0.8, "rough_high": 1.0, "shine": 0.25, "anchor": 1.0},
	"stone": {"detail_scale": 0.3, "variation": 0.32, "bump": 0.55, "rough_low": 0.55, "rough_high": 0.95, "shine": 0.4, "wear": 0.6, "anchor": 1.37},
	"wood": {"detail_scale": 0.28, "variation": 0.5, "bump": 0.45, "rough_low": 0.6, "rough_high": 0.95, "shine": 0.35, "grain": 9.0, "wear": 0.6, "anchor": 1.37},
	"clay": {"detail_scale": 0.3, "variation": 0.3, "bump": 0.3, "rough_low": 0.6, "rough_high": 0.95, "shine": 0.35, "wear": 0.6, "anchor": 1.37},
	"plastic": {"detail_scale": 0.3, "variation": 0.12, "bump": 0.12, "rough_low": 0.3, "rough_high": 0.6, "wear": 0.6, "anchor": 1.37},
	"plant": {"detail_scale": 0.45, "variation": 0.32, "bump": 0.3, "rough_low": 0.45, "rough_high": 0.75, "shine": 0.35, "translucency": 0.45, "anchor": 1.37},
	"canopy": {"detail_scale": 0.07, "variation": 0.75, "bump": 1.7, "rough_low": 0.75, "rough_high": 1.0, "shine": 0.2, "translucency": 0.2, "anchor": 1.0},
	"patch": {"detail_scale": 0.16, "variation": 0.42, "bump": 0.75, "rough_low": 0.8, "rough_high": 1.0, "shine": 0.2, "anchor": 1.0},
	# Sculpted parts: pixel texture on natural shapes.
	"chitin": {"detail_scale": 0.9, "variation": 0.2, "bump": 0.3, "rough_low": 0.28, "rough_high": 0.55, "pixel": 0.035},
	"fuzz": {"detail_scale": 0.9, "variation": 0.3, "bump": 0.5, "rough_low": 0.7, "rough_high": 0.95, "shine": 0.25, "pixel": 0.035},
	"petal": {"detail_scale": 0.5, "variation": 0.16, "bump": 0.3, "rough_low": 0.45, "rough_high": 0.75, "shine": 0.35, "translucency": 0.6, "pixel": 0.07},
	"grass": {"detail_scale": 0.5, "variation": 0.16, "bump": 0.2, "rough_low": 0.6, "rough_high": 0.85, "shine": 0.25, "translucency": 0.8, "soften": 0.8, "sway": 0.1},
	"bark": {"detail_scale": 0.5, "variation": 0.5, "bump": 0.9, "rough_low": 0.7, "rough_high": 1.0, "shine": 0.25, "pixel": 0.08},
	"earth": {"detail_scale": 0.22, "variation": 0.5, "bump": 0.9, "rough_low": 0.8, "rough_high": 1.0, "shine": 0.25, "anchor": 1.0, "pixel": 0.12},
	"rock": {"detail_scale": 0.3, "variation": 0.3, "bump": 0.5, "rough_low": 0.6, "rough_high": 0.95, "shine": 0.35, "anchor": 1.37, "pixel": 0.1},
	"water": {},
}

## Finishes that catch a bright edge in the comic look: characters and props,
## not the ground, where a low view would light it all.
const RIMMED := ["shell", "chitin", "fuzz", "fur", "cloth", "ice", "paint", "metal", "rubber", "petal", "eye"]

static var comic := true  # cel shading, or the realistic look
static var _toon := {}  # each shader's comic version
static var _materials := {}
static var _noise: NoiseTexture2D
static var _noise_bumps: NoiseTexture2D
static var _sphere: SphereMesh


static func _make_noise(bumps: bool) -> NoiseTexture2D:
	var source := FastNoiseLite.new()
	source.seed = 11
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency = 0.018
	source.fractal_octaves = 5
	source.fractal_gain = 0.55
	var map := NoiseTexture2D.new()
	map.width = 512
	map.height = 512
	map.seamless = true
	map.as_normal_map = bumps
	map.bump_strength = 6.0
	map.noise = source
	return map


## One tiling noise picture, shared by every surface and the sky.
static func noise_map() -> NoiseTexture2D:
	if not _noise:
		_noise = _make_noise(false)
	return _noise


static func noise_bumps() -> NoiseTexture2D:
	if not _noise_bumps:
		_noise_bumps = _make_noise(true)
	return _noise_bumps


static func _shader_for(finish: String, clear: bool, edged: bool) -> Shader:
	match finish:
		"water":
			return WATER
		"patch":
			return LAWN_PATCH
		"petal", "grass":
			return FOLIAGE
		"plant", "canopy":
			return LEAFY
	if clear:
		return CLEAR_SOLID if finish == "ice" else CLEAR
	return EDGED if edged else SURFACE


## Switches looks. Anything already built keeps its old one.
static func set_comic(on: bool) -> void:
	comic = on
	_materials.clear()


static func _styled(shader: Shader) -> Shader:
	if not comic:
		return shader
	if not _toon.has(shader):
		var made := Shader.new()
		made.code = shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define TOON")
		_toon[shader] = made
	return _toon[shader]


static func material(color: Color, glow := 0.0, finish := "shell", edged := false) -> ShaderMaterial:
	var key := "%s_%s_%s_%s" % [color.to_html(), glow, finish, edged]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = _styled(_shader_for(finish, color.a < 1.0, edged))
		if comic:
			m.set_shader_parameter("edge_light", 1.0 if finish in RIMMED else 0.0)
		if finish == "water":
			m.set_shader_parameter("ripple_map", noise_map())
		m.set_shader_parameter("albedo", color)
		m.set_shader_parameter("noise_map", noise_map())
		m.set_shader_parameter("noise_normal", noise_bumps())
		m.set_shader_parameter("glow", glow if glow < LAMP else 3.2 + glow * 0.7)
		for setting in FINISHES[finish]:
			m.set_shader_parameter(setting, FINISHES[finish][setting])
		m.set_meta("look", [color, glow, finish, edged])
		_materials[key] = m
	return _materials[key]


## Gives a part made by the helpers below another finish, keeping its color.
static func dress(node: MeshInstance3D, finish: String) -> MeshInstance3D:
	var look: Array = node.material_override.get_meta("look")
	node.material_override = material(look[0], look[1], finish, look[3])
	return node


## Gives a finish to every part of a model that still has the plain one.
static func dress_all(root: Node, finish: String) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		if node.material_override.get_meta("look")[2] == "shell":
			dress(node, finish)


static func add(parent: Node, mesh: Mesh, color: Color, pos: Vector3, glow := 0.0, form := Vector4.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, glow, "shell", form.w > 0.0)
	if form.w > 0.0:
		node.set_instance_shader_parameter("form", form)
	node.position = pos
	parent.add_child(node)
	return node


static func box(parent: Node, size: Vector3, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(parent, mesh, color, pos, glow, Vector4(size.x / 2.0, size.y / 2.0, size.z / 2.0, 1.0))


## An ellipsoid: size is the full width, height and length.
static func ball(parent: Node, size: Vector3, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	if not _sphere:
		_sphere = SphereMesh.new()
		_sphere.radius = 0.5
		_sphere.height = 1.0
		_sphere.radial_segments = 32
		_sphere.rings = 16
	var node := add(parent, _sphere, color, pos, glow)
	node.scale = size
	return node


static func _tube(radius: float, height: float, top: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = sides
	return mesh


static func cylinder(parent: Node, radius: float, height: float, color: Color, pos: Vector3, glow := 0.0, top := -1.0) -> MeshInstance3D:
	var mesh := _tube(radius, height, top, 40)
	return add(parent, mesh, color, pos, glow, Vector4(radius, height / 2.0, mesh.top_radius, 2.0))


## A rod from one point to another (legs, antennae, horns).
static func rod(parent: Node, from: Vector3, to: Vector3, radius: float, color: Color, tip := -1.0) -> MeshInstance3D:
	# Thin and numerous, so no edge wear: that needs a slot per part.
	var node := add(parent, _tube(radius, from.distance_to(to), tip, 16), color, (from + to) / 2.0)
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	node.basis = Basis(side, up, side.cross(up))
	return node


## Small parts aren't drawn from so far off that they'd be specks.
static func fade_far(root: Node3D, furthest := 400.0) -> void:
	var parts: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		parts.append(root)
	for part in parts:
		var size: float = (part.mesh.get_aabb().size * part.scale).length()
		var reach := 30.0 + size * 14.0
		if reach < 150.0 or furthest < 150.0:
			part.visibility_range_end = minf(reach, furthest)
		if size < 0.8:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
