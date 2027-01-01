extends RefCounted
## Each boss brings its season: the colors of the yard and sky, what falls
## through the air, a landmark to climb and decorations to match.

const S = preload("res://scripts/shapes.gd")
const Fx = preload("res://scripts/fx.gd")
const Heights = preload("res://scripts/heights.gd")

const ORDER := ["spring", "summer", "autumn", "winter"]
const LANDMARK := Vector3(36, 0, 43)

## `snow` is how white the ground goes, 0 to 1. `fall` is what drifts down.
const LOOKS := {
	"spring": {"lawn": Color(0.36, 0.64, 0.25), "patch": [Color(0.42, 0.7, 0.28), Color(0.31, 0.57, 0.23)], "blades": [Color(0.42, 0.7, 0.26), Color(0.62, 0.84, 0.36)],
		"tuft": Color(0.46, 0.74, 0.27), "tall": [Color(0.16, 0.42, 0.06), Color(0.38, 0.58, 0.1)], "trees": [Color(0.96, 0.62, 0.76), Color(0.3, 0.6, 0.24), Color(0.99, 0.74, 0.84)], "snow": 0.0,
		"sky": [Color(0.16, 0.42, 0.84), Color(0.42, 0.7, 0.98), Color(0.86, 0.9, 0.97), Color(1.0, 0.82, 0.78)], "sun": Color(1.0, 0.93, 0.84), "shade": Color(0.6, 0.6, 0.95), "haze": Color(0.72, 0.8, 0.96),
		"petals": [Color(0.96, 0.38, 0.55), Color(0.98, 0.9, 0.95), Color(0.62, 0.42, 0.95), Color(1.0, 0.82, 0.25)],
		"fall": {"color": Color(1.0, 0.72, 0.82), "count": 1100, "size": Vector2(0.24, 0.17), "speed": 1.3, "drift": 1.6}},
	"summer": {"lawn": Color(0.33, 0.58, 0.24), "patch": [Color(0.38, 0.64, 0.26), Color(0.29, 0.52, 0.22)], "blades": [Color(0.4, 0.66, 0.24), Color(0.58, 0.78, 0.32)],
		"tuft": Color(0.42, 0.68, 0.24), "tall": [Color(0.16, 0.38, 0.05), Color(0.42, 0.54, 0.08)], "trees": [Color(0.24, 0.5, 0.2)], "snow": 0.0,
		"sky": [Color(0.06, 0.32, 0.82), Color(0.22, 0.58, 0.98), Color(0.74, 0.88, 0.98), Color(1.0, 0.84, 0.5)], "sun": Color(1.0, 0.91, 0.7), "shade": Color(0.56, 0.58, 0.95), "haze": Color(0.6, 0.77, 0.97),
		"petals": [Color(0.96, 0.38, 0.55), Color(0.98, 0.9, 0.95), Color(0.62, 0.42, 0.95), Color(0.95, 0.35, 0.2)],
		"fall": {"color": Color(1.0, 0.97, 0.75), "count": 260, "size": Vector2(0.1, 0.1), "speed": -0.15, "drift": 0.9}},
	"autumn": {"lawn": Color(0.52, 0.5, 0.2), "patch": [Color(0.62, 0.52, 0.2), Color(0.45, 0.45, 0.18)], "blades": [Color(0.58, 0.56, 0.2), Color(0.8, 0.64, 0.24)],
		"tuft": Color(0.66, 0.56, 0.2), "tall": [Color(0.4, 0.27, 0.04), Color(0.66, 0.44, 0.09)], "trees": [Color(0.86, 0.38, 0.08), Color(0.78, 0.2, 0.08), Color(0.92, 0.62, 0.12)], "snow": 0.0,
		"sky": [Color(0.22, 0.22, 0.52), Color(0.6, 0.44, 0.66), Color(0.98, 0.7, 0.48), Color(1.0, 0.5, 0.2)], "sun": Color(1.0, 0.76, 0.5), "shade": Color(0.62, 0.5, 0.86), "haze": Color(0.9, 0.66, 0.56),
		"petals": [Color(0.9, 0.45, 0.1), Color(0.72, 0.16, 0.12), Color(0.95, 0.75, 0.2), Color(0.5, 0.18, 0.4)],
		"fall": {"color": Color(0.9, 0.42, 0.1), "count": 900, "size": Vector2(0.4, 0.28), "speed": 1.7, "drift": 2.2}},
	"winter": {"lawn": Color(0.84, 0.9, 0.98), "patch": [Color(0.92, 0.96, 1.0), Color(0.76, 0.84, 0.95)], "blades": [Color(0.72, 0.84, 0.88), Color(0.93, 0.97, 1.0)],
		"tuft": Color(0.72, 0.84, 0.86), "tall": [Color(0.34, 0.44, 0.38), Color(0.62, 0.72, 0.68)], "trees": [Color(0.86, 0.92, 1.0), Color(0.74, 0.84, 0.95)], "snow": 0.72,
		"sky": [Color(0.24, 0.38, 0.66), Color(0.5, 0.64, 0.86), Color(0.86, 0.9, 0.97), Color(0.98, 0.84, 0.86)], "sun": Color(0.94, 0.95, 1.0), "shade": Color(0.56, 0.62, 0.95), "haze": Color(0.78, 0.85, 0.97),
		"petals": [Color(0.85, 0.12, 0.16), Color(0.95, 0.97, 1.0), Color(0.5, 0.7, 0.98), Color(0.85, 0.12, 0.16)],
		"fall": {"color": Color(1, 1, 1), "count": 3600, "size": Vector2(0.13, 0.13), "speed": 2.4, "drift": 0.8}},
}

const LIGHTS := [Color(1.0, 0.2, 0.15), Color(0.25, 0.9, 0.3), Color(0.25, 0.55, 1.0), Color(1.0, 0.8, 0.15)]

var yard: Node3D
var heights


func build(p_yard: Node3D, p_heights) -> void:
	yard = p_yard
	heights = p_heights
	_falling()
	match yard.season:
		"spring":
			_cherry_tree()
			_easter_eggs()
		"summer":
			_pool()
			_beach_things()
		"autumn":
			_great_pumpkin()
			_halloween()
		"winter":
			_snowman()
			_christmas()


## Snow, petals, leaves or specks of pollen over the whole yard.
func _falling() -> void:
	var fall: Dictionary = yard.look.fall
	var air := GPUParticles3D.new()
	air.amount = fall.count
	air.lifetime = 12.0
	air.preprocess = 12.0
	air.fixed_fps = 30
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(100, 12, 100)
	way.direction = Vector3(0.4, -1, 0.15)
	way.spread = 12.0
	way.gravity = Vector3.ZERO
	way.initial_velocity_min = absf(fall.speed) * 0.75
	way.initial_velocity_max = absf(fall.speed) * 1.3
	way.turbulence_enabled = true
	way.turbulence_noise_strength = fall.drift
	way.turbulence_noise_scale = 4.0
	way.turbulence_influence_min = 0.04
	way.turbulence_influence_max = 0.1
	way.angle_min = 0.0
	way.angle_max = 360.0
	way.scale_min = 0.6
	way.scale_max = 1.3
	air.process_material = way
	var bit := QuadMesh.new()
	bit.size = fall.size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = fall.color
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	bit.material = paint
	air.draw_pass_1 = bit
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.visibility_aabb = AABB(Vector3(-110, -25, -110), Vector3(220, 50, 220))
	air.position = Vector3(0, 13, 0)
	yard.add_child(air)


## Free spots for small decorations, clear of everything else.
func _spots(count: int, room: float, from := 27.0) -> Array:
	var found := []
	for i in count * 30:
		var at := Vector3(yard.decor.randf_range(-92, 92), 0, yard.decor.randf_range(-92, 92))
		var sand := absf(at.x) < 26.0 and absf(at.z) > 33.0 and absf(at.z) < 71.0
		if at.length() < from or sand or not yard.open(at, room) or found.any(func(other: Vector3) -> bool: return other.distance_to(at) < 9.0):
			continue
		if yard.routes.values().any(func(way: Array) -> bool: return way.any(func(p: Vector3) -> bool: return at.distance_to(p * Vector3(1, 0, 1)) < 8.0)):
			continue
		if yard.springs.any(func(thing: Dictionary) -> bool: return at.distance_to(thing.at) < 7.0):
			continue
		found.append(at)
		if found.size() >= count:
			break
	return found


# --- spring ---------------------------------------------------------------------

func _cherry_tree() -> void:
	var at := LANDMARK
	var bark := Color(0.42, 0.26, 0.24)
	S.dress(S.cylinder(yard, 2.1, 15.0, bark, at + Vector3(0, 7.5, 0), 0.0, 1.1), "bark")
	yard._post(1.7, 15.0, at)
	for i in 6:
		var a := i * TAU / 6.0
		S.dress(S.rod(yard, at + Vector3(cos(a) * 1.4, 0.9, sin(a) * 1.4), at + Vector3(cos(a) * 3.6, -0.1, sin(a) * 3.6), 0.6, bark, 0.2), "bark")
	# Boughs of blossom wind up the trunk, each a jump above the last.
	var way := []
	for i in 6:
		var angle := 2.0 + i * deg_to_rad(65.0)
		var out := Vector3(cos(angle), 0, sin(angle))
		var top := at + out * 4.3 + Vector3(0, 2.0 + i * 2.0, 0)
		if i == 0:
			way.append(at + out * 8.5)
		S.dress(S.rod(yard, at + out * 1.2 + Vector3(0, top.y - 1.6, 0), top - Vector3(0, 0.35, 0), 0.4, bark, 0.25), "bark")
		S.dress(S.cylinder(yard, 2.0, 0.4, bark.lightened(0.15), top - Vector3(0, 0.2, 0)), "bark")
		heights._round(2.0, 0.4, top)
		for k in 7:
			var b := k * TAU / 7.0
			S.dress(S.ball(yard, Vector3(1.5, 0.8, 1.5), Color(1.0, 0.66, 0.79).lightened(0.25 * (k % 2)), top + Vector3(cos(b) * 2.0, -0.35, sin(b) * 2.0)), "canopy")
		way.append(top)
	for i in 14:
		var a := i * 2.4
		var r := 1.5 + sqrt(i) * 1.7
		S.dress(S.ball(yard, Vector3(7.5, 5.0, 7.5), [Color(1.0, 0.64, 0.78), Color(1.0, 0.76, 0.86), Color(0.96, 0.55, 0.72)][i % 3], at + Vector3(cos(a) * r, 20.0 - r * 0.35 + (i % 3) * 0.7, sin(a) * r)), "canopy")
	for i in 46:
		var a := i * 2.4
		var r := 2.5 + i * 0.16
		S.dress(S.cylinder(yard, 0.28, 0.02, Color(1.0, 0.75, 0.85), at + Vector3(cos(a) * r, 0.05, sin(a) * r)), "petal")
	yard.routes["cherry tree"] = way
	yard.high.append(way[-1])


func _easter_eggs() -> void:
	var paints := [Color(0.98, 0.55, 0.7), Color(0.45, 0.75, 0.98), Color(1.0, 0.85, 0.35), Color(0.65, 0.9, 0.5), Color(0.75, 0.6, 0.98)]
	var i := 0
	for at in _spots(18, 2.0):
		var color: Color = paints[i % 5]
		var egg := S.pivot(yard, at + Vector3(0, 0.75, 0))
		egg.rotation = Vector3(0.25, i * 1.3, 0.2)
		S.dress(S.ball(egg, Vector3(1.3, 1.75, 1.3), color, Vector3.ZERO), "paint")
		for band in [-0.3, 0.3]:
			var wide: float = 1.3 * sqrt(1.0 - pow(band / 0.875, 2.0)) + 0.03
			S.dress(S.cylinder(egg, wide / 2.0, 0.16, paints[(i + 2) % 5].lightened(0.3), Vector3(0, band, 0)), "paint")
		yard._post(0.65, 1.8, at)
		i += 1


# --- summer ---------------------------------------------------------------------

func _pool() -> void:
	var at := LANDMARK
	var blue := Color(0.2, 0.6, 0.98)
	# Three stacked rings of a paddling pool, low enough to jump onto.
	for ring in 3:
		for i in 36:
			var a := i * TAU / 36.0
			var b := (i + 1) * TAU / 36.0
			var y := 0.42 + ring * 0.72
			S.dress(S.rod(yard, at + Vector3(cos(a) * 7.6, y, sin(a) * 7.6), at + Vector3(cos(b) * 7.6, y, sin(b) * 7.6), 0.44, blue if ring != 1 else Color(1.0, 0.95, 0.5)), "plastic")
	S.dress(S.cylinder(yard, 7.5, 0.1, Color(0.2, 0.72, 0.95, 0.9), at + Vector3(0, 1.75, 0)), "water")
	S.dress(S.cylinder(yard, 7.4, 1.6, Color(0.35, 0.8, 1.0), at + Vector3(0, 0.85, 0)), "plastic")
	heights._round(7.9, 1.8, at + Vector3(0, 1.8, 0))
	# The water is bouncy.
	yard.springs.append({"at": at + Vector3(0, 0.5, 0), "radius": 6.3, "cap": null, "speed": 19.5, "wet": true})
	# A rubber duck drifts in the middle, with room on its back.
	var yellow := Color(1.0, 0.82, 0.1)
	var duck := S.pivot(yard, at + Vector3(0, 1.8, 0))
	S.dress(S.ball(duck, Vector3(5.6, 4.6, 7.0), yellow, Vector3(0, 2.0, 0.4)), "plastic")
	S.dress(S.ball(duck, Vector3(3.2, 3.2, 3.2), yellow, Vector3(0, 5.1, -2.2)), "plastic")
	S.dress(S.ball(duck, Vector3(1.9, 0.7, 1.7), Color(1.0, 0.45, 0.1), Vector3(0, 4.9, -3.9)), "plastic")
	S.dress(S.ball(duck, Vector3(1.6, 1.3, 2.2), yellow, Vector3(0, 3.4, 3.7)), "plastic")
	for side in [-1.0, 1.0]:
		S.dress(S.ball(duck, Vector3(0.5, 0.7, 0.4), Color(0.08, 0.07, 0.1), Vector3(side * 0.85, 5.6, -3.45)), "eye")
		S.dress(S.ball(duck, Vector3(1.0, 2.4, 3.6), yellow.darkened(0.06), Vector3(side * 2.6, 2.4, 0.7)), "plastic")
	heights._round(2.3, 3.0, at + Vector3(0, 6.1, 0.8))
	yard._tall.append({"at": Vector2(at.x, at.z), "radius": 2.4, "top": 6.0})
	yard.routes["pool"] = [at + Vector3(0, 0, 12), at + Vector3(0, 1.8, 7.1), at + Vector3(0, 6.1, 1.6)]
	yard.high.append(at + Vector3(0, 6.1, 1.2))
	# A swim ring lying on the rim.
	for i in 16:
		var a := i * TAU / 16.0
		var b := (i + 1) * TAU / 16.0
		S.dress(S.rod(yard, at + Vector3(-4.6 + cos(a) * 1.5, 2.1, -3.2 + sin(a) * 1.5), at + Vector3(-4.6 + cos(b) * 1.5, 2.1, -3.2 + sin(b) * 1.5), 0.5, Color(1.0, 0.35, 0.4) if i / 2 % 2 == 0 else Color.WHITE), "plastic")


func _beach_things() -> void:
	# A striped umbrella, a beach ball and a pair of sandals.
	var at := Vector3(-36, 0, 54)
	S.dress(S.cylinder(yard, 0.35, 13.0, Color(0.95, 0.95, 0.95), at + Vector3(0, 6.5, 0)), "plastic")
	yard._post(0.5, 11.0, at)
	for i in 12:
		var a := i * TAU / 12.0
		var b := (i + 1) * TAU / 12.0
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		for point in [Vector3(0, 13.6, 0), Vector3(cos(a) * 7.0, 11.0, sin(a) * 7.0), Vector3(cos(b) * 7.0, 11.0, sin(b) * 7.0)]:
			made.add_vertex(point)
		for point in [Vector3(0, 13.5, 0), Vector3(cos(b) * 7.0, 10.9, sin(b) * 7.0), Vector3(cos(a) * 7.0, 10.9, sin(a) * 7.0)]:
			made.add_vertex(point)
		made.generate_normals()
		S.dress(S.add(yard, made.commit(), Color(1.0, 0.32, 0.25) if i % 2 == 0 else Color(1.0, 0.97, 0.9), at), "plastic")
	S.dress(S.box(yard, Vector3(5.0, 0.12, 9.0), Color(0.25, 0.75, 0.85), at + Vector3(4.5, 0.06, 1.0)), "cloth")
	for i in 3:
		S.dress(S.box(yard, Vector3(5.0, 0.14, 0.9), Color(1.0, 0.95, 0.85), at + Vector3(4.5, 0.06, -1.6 + i * 2.6)), "cloth")
	var ball := S.pivot(yard, Vector3(38, 2.4, -56))
	ball.rotation = Vector3(0.5, 0.4, 0.3)
	S.dress(S.ball(ball, Vector3.ONE * 4.8, Color.WHITE, Vector3.ZERO), "plastic")
	for i in 3:
		var a := i * TAU / 3.0
		var wedge := S.dress(S.ball(ball, Vector3(2.6, 4.7, 3.2), [Color(1.0, 0.25, 0.25), Color(0.2, 0.55, 1.0), Color(1.0, 0.85, 0.15)][i], Vector3(cos(a) * 0.98, 0, sin(a) * 0.98)), "plastic")
		wedge.rotation.y = -a + PI / 2.0
	yard._post(2.2, 4.4, Vector3(38, 0, -56))


# --- autumn ---------------------------------------------------------------------

## A carved pumpkin with a light inside, `size` across, facing +Z.
func _jack(at: Vector3, size: float, turn := 0.0) -> Node3D:
	var g := S.pivot(yard, at)
	g.rotation.y = turn
	g.scale = Vector3.ONE * size
	var orange := Color(0.98, 0.48, 0.07)
	for i in 10:
		var a := i * TAU / 10.0
		S.dress(S.ball(g, Vector3(0.5, 0.78, 0.5), orange.darkened(0.08 * (i % 2)), Vector3(cos(a) * 0.27, 0.39, sin(a) * 0.27)), "paint")
	S.dress(S.rod(g, Vector3(0, 0.74, 0), Vector3(0.08, 0.98, -0.04), 0.075, Color(0.34, 0.42, 0.14), 0.05), "bark")
	var fire := Color(1.0, 0.72, 0.15)
	for side in [-1.0, 1.0]:
		_shape(g, [Vector2(side * 0.16, 0.6), Vector2(side * 0.27, 0.44), Vector2(side * 0.07, 0.44)], fire)
	_shape(g, [Vector2(0, 0.42), Vector2(0.04, 0.35), Vector2(-0.04, 0.35)], fire)
	for i in 5:
		# A zigzag grin.
		var x := -0.28 + i * 0.112
		_shape(g, [Vector2(x, 0.29 - 0.04 * (2 - absf(i - 2))), Vector2(x + 0.112, 0.29 - 0.04 * (2 - absf(i - 1))), Vector2(x + 0.056, 0.15 if i % 2 == 0 else 0.33)], fire)
	return g


## A glowing flat shape bent round the front of a pumpkin.
func _shape(g: Node3D, points: Array, color: Color) -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for order in [[0, 1, 2], [0, 2, 1]]:
		for k in order:
			var p: Vector2 = points[k]
			made.add_vertex(Vector3(p.x, p.y, 0.545 - absf(p.x) * 0.32 - pow(p.y - 0.4, 2.0) * 0.55))
	made.generate_normals()
	S.add(g, made.commit(), color, Vector3.ZERO, 1.4).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _great_pumpkin() -> void:
	var at := LANDMARK
	_jack(at, 11.0)
	heights._round(4.4, 8.0, at + Vector3(0, 8.0, 0))
	yard._tall.append({"at": Vector2(at.x, at.z), "radius": 5.4, "top": 7.9})
	# Smaller ones, stacked beside it like stairs.
	var way := [at + Vector3(-4.0, 0, 13.0)]
	var steps := [[Vector3(-6.4, 2.0, 8.0), 2.0, Color(0.95, 0.86, 0.66)], [Vector3(-8.2, 4.0, 4.2), 2.1, Color(0.95, 0.5, 0.1)], [Vector3(-7.4, 6.0, 0.2), 2.2, Color(0.5, 0.62, 0.42)]]
	for step in steps:
		var top: Vector3 = at + step[0]
		var r: float = step[1]
		for i in 9:
			var a := i * TAU / 9.0
			S.dress(S.ball(yard, Vector3(r * 1.25, top.y + 0.25, r * 1.25), step[2].darkened(0.08 * (i % 2)), Vector3(top.x + cos(a) * r * 0.55, top.y / 2.0 - 0.08, top.z + sin(a) * r * 0.55)), "paint")
		heights._round(r * 0.9, top.y, top)
		way.append(top)
	way.append(at + Vector3(-1.5, 8.0, 0))
	yard.routes["great pumpkin"] = way
	yard.high.append(at + Vector3(1.0, 8.0, 0))


func _halloween() -> void:
	for at in _spots(16, 2.2):
		var size: float = yard.decor.randf_range(2.0, 3.2)
		_jack(at, size, yard.decor.randf() * TAU)
		yard._post(size * 0.48, size * 0.8, at)
	# On the flowerpots round the patio too.
	for i in 5:
		var angle := TAU * i / 5.0 + 0.157
		_jack(Vector3(cos(angle) * 20.0, 0, sin(angle) * 20.0), 1.7, -angle - PI / 2.0)
	var stone := Color(0.56, 0.56, 0.62)
	for at in _spots(9, 2.5):
		var grave := S.pivot(yard, at)
		grave.rotation = Vector3(yard.decor.randf_range(-0.1, 0.1), yard.decor.randf_range(-0.4, 0.4), yard.decor.randf_range(-0.12, 0.12))
		S.dress(S.box(grave, Vector3(2.4, 2.4, 0.5), stone, Vector3(0, 1.2, 0)), "stone")
		S.dress(S.cylinder(grave, 1.2, 0.5, stone, Vector3(0, 2.4, 0)), "stone").rotation.x = PI / 2.0
		S.dress(S.box(grave, Vector3(0.22, 1.3, 0.1), stone.darkened(0.45), Vector3(0, 2.0, 0.26)), "stone")
		S.dress(S.box(grave, Vector3(0.9, 0.22, 0.1), stone.darkened(0.45), Vector3(0, 2.25, 0.26)), "stone")
		S.dress(S.ball(grave, Vector3(2.8, 0.5, 3.2), Color(0.36, 0.24, 0.16), Vector3(0, 0, 1.7)), "earth")
		yard._post(1.1, 3.4, at)
	for at in _spots(8, 2.0, 30.0):
		_ghost(at + Vector3(0, yard.decor.randf_range(3.6, 5.5), 0))
	# Fallen leaves all over the lawn.
	var leaf := CylinderMesh.new()
	leaf.top_radius = 0.34
	leaf.bottom_radius = 0.34
	leaf.height = 0.02
	leaf.radial_segments = 5
	leaf.rings = 0
	for tint in yard.look.trees:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = leaf
		multi.instance_count = 420
		for i in multi.instance_count:
			var turn := Basis.from_euler(Vector3(yard.decor.randf_range(-0.25, 0.25), yard.decor.randf() * TAU, yard.decor.randf_range(-0.25, 0.25)))
			multi.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(1.0, 1.0, 1.6) * yard.decor.randf_range(0.7, 1.4)), Vector3(yard.decor.randf_range(-98, 98), yard.decor.randf_range(0.12, 0.3), yard.decor.randf_range(-98, 98))))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = S.material(tint, 0.0, "petal")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		yard.add_child(node)


func _ghost(at: Vector3) -> void:
	var g := S.pivot(yard, at)
	g.rotation.y = yard.decor.randf() * TAU
	var sheet := Color(0.96, 0.96, 1.0)
	S.dress(S.ball(g, Vector3(2.0, 2.0, 2.0), sheet, Vector3(0, 0.6, 0)), "cloth")
	S.dress(S.cylinder(g, 1.35, 2.2, sheet, Vector3(0, -0.6, 0), 0.0, 0.98), "cloth")
	for i in 7:
		var a := i * TAU / 7.0
		S.dress(S.ball(g, Vector3(1.0, 0.9, 1.0), sheet, Vector3(cos(a) * 1.0, -1.7, sin(a) * 1.0)), "cloth")
	for side in [-1.0, 1.0]:
		S.dress(S.ball(g, Vector3(0.42, 0.62, 0.3), Color(0.06, 0.05, 0.1), Vector3(side * 0.38, 0.8, -0.88)), "eye")
	S.dress(S.ball(g, Vector3(0.45, 0.6, 0.3), Color(0.06, 0.05, 0.1), Vector3(0, 0.1, -0.98)), "eye")
	var bob := g.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_loops().set_trans(Tween.TRANS_SINE)
	var beat: float = yard.decor.randf_range(1.6, 2.4)
	bob.tween_property(g, "position:y", at.y + 0.8, beat)
	bob.tween_property(g, "position:y", at.y, beat)


# --- winter ---------------------------------------------------------------------

func _snowman() -> void:
	var at := LANDMARK
	var snow := Color(0.95, 0.97, 1.0)
	var coal := Color(0.1, 0.1, 0.13)
	for ball in [[9.4, 7.8, 3.4], [6.8, 6.0, 9.0], [4.8, 4.6, 13.2]]:
		S.dress(S.ball(yard, Vector3(ball[0], ball[1], ball[0]), snow, at + Vector3(0, ball[2], 0)), "sand")
	yard._post(4.4, 7.0, at)
	yard._post(2.9, 15.0, at)
	S.dress(S.cylinder(yard, 3.0, 0.35, coal, at + Vector3(0, 15.2, 0)), "cloth")
	S.dress(S.cylinder(yard, 1.9, 3.0, coal, at + Vector3(0, 16.8, 0)), "cloth")
	S.dress(S.cylinder(yard, 1.95, 0.6, Color(0.85, 0.12, 0.15), at + Vector3(0, 15.8, 0)), "cloth")
	S.dress(S.rod(yard, at + Vector3(0, 13.2, -2.2), at + Vector3(0, 13.0, -4.6), 0.42, Color(1.0, 0.5, 0.1), 0.04), "paint")
	for side in [-1.0, 1.0]:
		S.dress(S.ball(yard, Vector3(0.6, 0.7, 0.4), coal, at + Vector3(side * 0.85, 14.0, -2.05)), "eye")
		var hand := at + Vector3(side * 7.2, 11.4, -0.8)
		S.dress(S.rod(yard, at + Vector3(side * 2.8, 9.6, 0), hand, 0.28, Heights.BARK, 0.14), "bark")
		for k in 3:
			S.dress(S.rod(yard, hand, hand + Vector3(side * 0.9, 0.9 - k * 0.7, -0.4), 0.14, Heights.BARK, 0.05), "bark")
	for i in 5:
		S.dress(S.ball(yard, Vector3.ONE * 0.36, coal, at + Vector3((i - 2) * 0.45, 12.2 + absf(i - 2) * 0.2, -2.1)), "eye")
	for i in 3:
		S.dress(S.ball(yard, Vector3.ONE * 0.62, coal, at + Vector3(0, 10.6 - i * 1.2, -3.1 - i * 0.14)), "eye")
	S.dress(S.cylinder(yard, 2.5, 1.0, Color(0.85, 0.12, 0.15), at + Vector3(0, 11.5, 0)), "cloth")
	S.dress(S.box(yard, Vector3(1.1, 3.4, 0.4), Color(0.85, 0.12, 0.15), at + Vector3(1.7, 9.9, -2.9)), "cloth")
	# Presents piled up like stairs to his shoulder.
	var way := [at + Vector3(12.5, 0, 6.5)]
	var gifts := [[Vector3(8.2, 2.0, 5.2), 3.4, Color(0.85, 0.14, 0.2), Color(1.0, 0.85, 0.3)], [Vector3(4.4, 4.0, 6.6), 3.6, Color(0.15, 0.55, 0.3), Color(0.95, 0.95, 0.95)],
		[Vector3(0.0, 6.0, 7.0), 4.0, Color(0.25, 0.45, 0.9), Color(1.0, 0.85, 0.3)], [Vector3(-4.8, 8.0, 5.6), 4.4, Color(0.6, 0.25, 0.75), Color(0.95, 0.95, 0.95)]]
	for gift in gifts:
		var top: Vector3 = at + gift[0]
		_present(top, gift[1], gift[2], gift[3])
		heights._deck(Vector3(gift[1], top.y, gift[1]), top)
		way.append(top)
	yard.routes["snowman"] = way
	yard.high.append(at + Vector3(-4.8, 8.0, 5.6))


func _present(top: Vector3, wide: float, paper: Color, ribbon: Color) -> void:
	var middle := Vector3(top.x, top.y / 2.0, top.z)
	S.dress(S.box(yard, Vector3(wide, top.y, wide), paper, middle), "paint")
	S.dress(S.box(yard, Vector3(0.6, top.y + 0.06, wide + 0.08), ribbon, middle), "cloth")
	S.dress(S.box(yard, Vector3(wide + 0.08, top.y + 0.06, 0.6), ribbon, middle), "cloth")


func _christmas() -> void:
	# Strings of colored lights sag between the fence posts.
	var spots := [[], [], [], []]
	var wire := Color(0.1, 0.22, 0.14)
	var number := 0
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for span in 12:
			var from := -96.0 + span * 16.0
			var last := Vector3.ZERO
			for i in 9:
				var t := i / 8.0
				var at := turn * Vector3(from + t * 16.0, 9.4 - sin(t * PI) * 1.9, 99.4)
				if i > 0:
					S.rod(yard, last, at, 0.06, wire).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				last = at
				if i < 8:
					spots[number % 4].append(at - Vector3(0, 0.35, 0))
					number += 1
	# And round the trellis, the picnic table and the sandbox.
	for i in 60:
		var t := i / 59.0
		spots[i % 4].append(Vector3(50.8 + t * 14.4, 11.3 - absf(sin(t * PI * 4.0)) * 0.8, -85.3))
		var x := lerpf(58.0, 86.0, t)
		for z in [62.9, 77.1]:
			spots[(i + 1) % 4].append(Vector3(x, 11.2 - absf(sin(t * PI * 6.0)) * 0.7, z))
	var bulb := SphereMesh.new()
	bulb.radius = 0.3
	bulb.height = 0.75
	bulb.radial_segments = 10
	bulb.rings = 6
	for c in 4:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = bulb
		multi.instance_count = spots[c].size()
		for i in spots[c].size():
			multi.set_instance_transform(i, Transform3D(Basis(), spots[c][i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = S.material(LIGHTS[c], 1.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		yard.add_child(node)
	# Candy canes.
	for at in _spots(10, 2.0):
		var turn: float = yard.decor.randf() * TAU
		var last: Vector3 = at
		for i in range(1, 17):
			var here := Vector3(0, i * 0.5, 0)
			if i > 10:
				var a := (i - 10) / 6.0 * PI
				here = Vector3(0.95 - cos(a) * 0.95, 5.0 + sin(a) * 1.1, 0)
			here = at + here.rotated(Vector3.UP, turn)
			S.dress(S.rod(yard, last, here, 0.34, Color(0.9, 0.12, 0.16) if i % 2 == 0 else Color.WHITE), "paint")
			last = here
		yard._post(0.45, 6.0, at)
	for at in _spots(9, 2.5):
		var size: float = yard.decor.randf_range(1.6, 2.6)
		var k: int = yard.decor.randi() % 4
		_present(at + Vector3(0, size * 0.8, 0), size, LIGHTS[k].darkened(0.15), Color(0.97, 0.95, 0.9))
		yard._hurdle(Vector3(size, size * 0.8, size), at)
