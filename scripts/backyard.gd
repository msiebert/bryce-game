extends Node3D
## The backyard from GAME_DESIGN.md, 150 bug lengths across. North is -Z.

const S = preload("res://scripts/shapes.gd")

const HALF := 75.0

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 7
	_light()
	_ground()
	_patio()
	_flower_bed()
	_tall_grass()
	_sandbox()
	_puddle()
	_details()
	_beyond_the_fence()


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 32, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.32, 0.56, 0.92)
	sky_material.sky_horizon_color = Color(0.82, 0.9, 0.98)
	sky_material.ground_bottom_color = Color(0.25, 0.4, 0.2)
	sky_material.ground_horizon_color = Color(0.82, 0.9, 0.98)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _at(x0: float, x1: float, z0: float, z1: float) -> Vector3:
	return Vector3(rng.randf_range(x0, x1), 0, rng.randf_range(z0, z1))


func _ground() -> void:
	S.box(self, Vector3(HALF * 2 + 60, 1, HALF * 2 + 60), Color(0.33, 0.58, 0.24), Vector3(0, -0.5, 0))
	S.solid_box(self, Vector3(HALF * 2, 1, HALF * 2), Vector3(0, -0.5, 0))
	# Patches of lighter and darker lawn.
	for i in 90:
		var shade := Color(0.38, 0.64, 0.26) if i % 2 == 0 else Color(0.29, 0.52, 0.22)
		var patch := S.cylinder(self, rng.randf_range(2, 6), 0.02, shade, _at(-70, 70, -70, 70) + Vector3(0, 0.005 + i * 0.00008, 0))
		patch.scale.z = rng.randf_range(0.5, 1.3)
	# Fence.
	for side in [-1.0, 1.0]:
		S.solid_box(self, Vector3(HALF * 2, 20, 2), Vector3(0, 10, side * (HALF + 1)))
		S.solid_box(self, Vector3(2, 20, HALF * 2), Vector3(side * (HALF + 1), 10, 0))
	var wood := Color(0.72, 0.53, 0.33)
	var x := -HALF
	while x <= HALF:
		for side in [-1.0, 1.0]:
			var tint := wood.darkened(rng.randf_range(0.0, 0.18))
			var height := rng.randf_range(10.0, 11.0)
			S.box(self, Vector3(3.6, height, 0.8), tint, Vector3(x, height / 2, side * (HALF + 0.6)))
			S.box(self, Vector3(0.8, height, 3.6), tint, Vector3(side * (HALF + 0.6), height / 2, x))
		x += 4.1


func _patio() -> void:
	S.cylinder(self, 17.0, 0.1, Color(0.55, 0.52, 0.48), Vector3(0, 0.03, 0))
	# Paving stones.
	for gx in range(-5, 6):
		for gz in range(-5, 6):
			var pos := Vector3(gx * 3.1 + (gz % 2) * 1.5, 0.06, gz * 3.1)
			if Vector2(pos.x, pos.z).length() < 15.5:
				S.box(self, Vector3(2.9, 0.08, 2.9), Color(0.76, 0.72, 0.65).darkened(rng.randf_range(0.0, 0.14)), pos)
	# Flowerpots for cover, at the edge of the boss arena (players can go out to 25).
	for i in 5:
		var angle := TAU * i / 5.0 + 0.157  # keeps the paths to each zone clear
		var pos := Vector3(cos(angle) * 23.0, 0, sin(angle) * 23.0)
		S.cylinder(self, 1.5, 3.0, Color(0.78, 0.42, 0.26), pos + Vector3(0, 1.5, 0), 0.0, 2.1)
		S.cylinder(self, 2.3, 0.6, Color(0.84, 0.48, 0.3), pos + Vector3(0, 3.0, 0))
		S.cylinder(self, 1.9, 0.1, Color(0.3, 0.2, 0.13), pos + Vector3(0, 3.33, 0))
		for leaf in 7:
			var a := leaf * 0.9
			var blade := S.ball(self, Vector3(0.7, 2.4, 0.25), Color(0.25, 0.6, 0.22), pos + Vector3(cos(a) * 0.8, 4.2, sin(a) * 0.8))
			blade.rotation = Vector3(sin(a) * 0.5, -a, -cos(a) * 0.5)
		S.solid_cylinder(self, 2.1, 8.0, pos + Vector3(0, 4, 0))


func _flower(pos: Vector3, petal: Color, height: float) -> void:
	S.cylinder(self, 0.28, height, Color(0.22, 0.48, 0.16), pos + Vector3(0, height / 2, 0))
	var leaf := S.ball(self, Vector3(2.0, 0.15, 0.9), Color(0.28, 0.58, 0.2), pos + Vector3(0.9, height * 0.35, 0))
	leaf.rotation.z = 0.35
	var head := S.pivot(self, pos + Vector3(0, height, 0))
	head.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
	for i in 7:
		var a := TAU * i / 7.0
		var p := S.ball(head, Vector3(1.5, 0.25, 0.85), petal, Vector3(cos(a) * 1.0, 0, sin(a) * 1.0))
		p.rotation.y = -a
	S.ball(head, Vector3(1.1, 0.7, 1.1), Color(0.98, 0.72, 0.12), Vector3(0, 0.15, 0))
	S.solid_cylinder(self, 0.35, height, pos + Vector3(0, height / 2, 0))


func _flower_bed() -> void:
	S.box(self, Vector3(58, 0.1, 34), Color(0.38, 0.25, 0.16), Vector3(0, 0.04, -52))
	for x in range(-29, 30, 3):
		for z in [-34.5, -69.5]:
			S.ball(self, Vector3(2.6, 1.0, 1.7), Color(0.65, 0.62, 0.58).darkened(rng.randf_range(0, 0.2)), Vector3(x, 0.15, z))
	var petals := [Color(0.96, 0.38, 0.55), Color(0.98, 0.9, 0.95), Color(0.62, 0.42, 0.95), Color(0.95, 0.35, 0.2)]
	var i := 0
	for x in range(-24, 25, 8):
		for z in [-62, -52, -42]:
			_flower(Vector3(x, 0, z) + _at(-2.5, 2.5, -2.5, 2.5), petals[i % petals.size()], rng.randf_range(4.5, 8.0))
			i += 1


func _tall_grass() -> void:
	var blade := CylinderMesh.new()
	blade.bottom_radius = 0.2
	blade.top_radius = 0.01
	blade.height = 3.4
	blade.radial_segments = 5
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = blade
	multi.instance_count = 1100
	for i in multi.instance_count:
		var pos := _at(30, 70, -26, 26) + Vector3(0, 1.5, 0)
		var tilt := Basis(Vector3(1, 0, 0), rng.randf_range(-0.3, 0.3)) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.3, 0.3))
		multi.set_instance_transform(i, Transform3D(tilt.scaled_local(Vector3(1, rng.randf_range(0.7, 1.2), 1)), pos))
		multi.set_instance_color(i, Color(0.16, 0.38, 0.05).lerp(Color(0.36, 0.52, 0.08), rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	node.material_override = material
	add_child(node)


func _sandbox() -> void:
	var sand := Color(0.92, 0.81, 0.55)
	S.box(self, Vector3(46, 0.1, 32), sand, Vector3(0, 0.05, 52))
	var wood := Color(0.65, 0.4, 0.22)
	for z in [35.6, 68.4]:
		for side in [-1.0, 1.0]:
			S.box(self, Vector3(17, 1.2, 1.2), wood, Vector3(side * 15, 0.5, z))
	for x in [-23.6, 23.6]:
		S.box(self, Vector3(1.2, 1.2, 32), wood, Vector3(x, 0.5, 52))
	for i in 9:
		var dune := S.ball(self, Vector3.ONE * rng.randf_range(4, 8), sand.darkened(0.07), _at(-19, 19, 40, 64) + Vector3(0, -0.4, 0))
		dune.scale.y *= 0.3
	# A forgotten toy bucket and spade.
	S.cylinder(self, 2.2, 4.0, Color(0.2, 0.55, 0.95), Vector3(15, 2.0, 61), 0.0, 2.8)
	S.cylinder(self, 2.9, 0.4, Color(0.15, 0.45, 0.85), Vector3(15, 4.0, 61))
	S.solid_cylinder(self, 2.6, 8.0, Vector3(15, 4, 61))
	S.rod(self, Vector3(-16, 0.4, 60), Vector3(-9, 0.6, 63), 0.35, Color(0.95, 0.3, 0.2))
	S.box(self, Vector3(2.6, 0.3, 3.0), Color(0.95, 0.3, 0.2), Vector3(-8, 0.35, 63.4))


func _puddle() -> void:
	# Water in two halves, with the garden hose area as a crossing between them.
	for side in [-1.0, 1.0]:
		var center := Vector3(-48, 0, side * 14)
		for i in 5:
			var pool := S.cylinder(self, rng.randf_range(7, 9), 0.08, Color(0.25, 0.55, 0.92, 0.85), center + Vector3(rng.randf_range(-4, 4), 0.07 + i * 0.004, rng.randf_range(-2, 2)))
			pool.scale.z = 0.8
		var shape := BoxShape3D.new()
		shape.size = Vector3(20, 6, 17)
		# Layer 8 stops bugs but not the camera.
		S.solid(self, shape, center + Vector3(0, 3, 0), 8)
		for i in 12:
			var a := TAU * i / 12.0
			S.ball(self, Vector3(2.2, 1.4, 2.0), Color(0.6, 0.6, 0.62).darkened(rng.randf_range(0, 0.25)), center + Vector3(cos(a) * 11, 0.2, sin(a) * 9.5))
		for i in 3:
			var pad := center + Vector3(rng.randf_range(-6, 6), 0.18, rng.randf_range(-5, 5))
			S.cylinder(self, 1.6, 0.1, Color(0.2, 0.62, 0.3), pad)
			S.ball(self, Vector3(0.9, 0.7, 0.9), Color(0.98, 0.7, 0.8), pad + Vector3(0.3, 0.35, 0.2))
	var hose := Color(0.12, 0.62, 0.34)
	var points := [Vector3(-74, 0.7, -3), Vector3(-66, 0.7, 2), Vector3(-56, 0.7, 3.4), Vector3(-46, 0.7, 3.2), Vector3(-37, 0.7, 4.5), Vector3(-31, 0.7, 10), Vector3(-29, 0.7, 18)]
	for i in points.size() - 1:
		S.rod(self, points[i], points[i + 1], 0.7, hose)
		S.ball(self, Vector3.ONE * 1.4, hose, points[i + 1])


func _details() -> void:
	var grass := CylinderMesh.new()
	grass.bottom_radius = 0.09
	grass.top_radius = 0.0
	grass.height = 0.9
	grass.radial_segments = 4
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = grass
	multi.instance_count = 2400
	for i in multi.instance_count:
		var pos := _at(-72, 72, -72, 72)
		if pos.length() < 18.0:
			pos = pos.normalized() * rng.randf_range(18, 30) if pos.length() > 0.1 else Vector3(20, 0, 0)
		# No grass tufts on the sand, water or flower bed.
		if absf(pos.x) < 30.0 and (absf(pos.z - 52.0) < 18.0 or absf(pos.z + 52.0) < 18.0):
			pos.x += 40.0 * signf(pos.x + 0.01)
		if absf(pos.x + 48.0) < 14.0 and absf(pos.z) < 26.0:
			pos.x += 22.0
		var tilt := Basis(Vector3(1, 0, 0), rng.randf_range(-0.4, 0.4))
		multi.set_instance_transform(i, Transform3D(tilt, pos + Vector3(0, 0.4, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = S.material(Color(0.42, 0.68, 0.24))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# Landmarks: mushrooms, pebbles and a dropped bottle cap.
	for spot in [Vector3(-26, 0, -24), Vector3(28, 0, 34), Vector3(-30, 0, 38), Vector3(36, 0, -44), Vector3(-55, 0, -50), Vector3(55, 0, 52)]:
		for k in 3:
			var pos: Vector3 = spot + Vector3(k * 2.2 - 2.0, 0, rng.randf_range(-1.5, 1.5))
			var size := rng.randf_range(0.7, 1.4)
			S.cylinder(self, 0.35 * size, 1.8 * size, Color(0.95, 0.9, 0.8), pos + Vector3(0, 0.9 * size, 0))
			S.ball(self, Vector3(2.4, 1.4, 2.4) * size, Color(0.88, 0.2, 0.15), pos + Vector3(0, 1.9 * size, 0))
			for d in 4:
				var a := d * TAU / 4.0 + k
				S.ball(self, Vector3.ONE * 0.35 * size, Color.WHITE, pos + Vector3(cos(a) * 0.7, 2.4, sin(a) * 0.7) * Vector3(size, size, size))
			S.solid_cylinder(self, 0.5 * size, 6.0, pos + Vector3(0, 3, 0))
	for i in 60:
		var pos := _at(-70, 70, -70, 70)
		if pos.length() > 27.0:
			S.ball(self, Vector3(1.4, 0.7, 1.1) * rng.randf_range(0.5, 1.4), Color(0.62, 0.6, 0.57), pos + Vector3(0, 0.1, 0))
	S.cylinder(self, 2.4, 0.7, Color(0.75, 0.78, 0.82), Vector3(32, 0.35, -28))
	S.cylinder(self, 1.9, 0.75, Color(0.85, 0.2, 0.25), Vector3(32, 0.38, -28))


func _beyond_the_fence() -> void:
	# A house to the south-east and some trees, so the yard feels like a yard.
	var wall := Color(0.95, 0.9, 0.78)
	S.box(self, Vector3(60, 44, 20), wall, Vector3(45, 22, 100))
	var roof := S.box(self, Vector3(66, 5, 30), Color(0.62, 0.28, 0.22), Vector3(45, 46, 98))
	roof.rotation.x = -0.18
	for x in [28, 48, 66]:
		S.box(self, Vector3(9, 11, 0.5), Color(0.45, 0.65, 0.85), Vector3(x, 26, 89.8), 0.3)
		S.box(self, Vector3(9.6, 0.6, 0.7), Color.WHITE, Vector3(x, 26, 89.7))
	for spot in [Vector3(-92, 0, -40), Vector3(-60, 0, -96), Vector3(40, 0, -98), Vector3(96, 0, -20), Vector3(-95, 0, 55)]:
		S.cylinder(self, 3.0, 24.0, Color(0.45, 0.3, 0.18), spot + Vector3(0, 12, 0))
		for k in 5:
			var a := k * TAU / 5.0
			S.ball(self, Vector3.ONE * 19.0, Color(0.24, 0.5, 0.2).lightened(k * 0.025), spot + Vector3(cos(a) * 7, 27 + (k % 2) * 5, sin(a) * 7))
