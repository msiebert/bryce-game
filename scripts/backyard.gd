extends Node3D
## The backyard from GAME_DESIGN.md, 200 bug lengths across. North is -Z.

const S = preload("res://scripts/shapes.gd")
const Sculpt = preload("res://scripts/sculpt.gd")
const Atmosphere = preload("res://scripts/atmosphere.gd")
const Heights = preload("res://scripts/heights.gd")
const Seasons = preload("res://scripts/seasons.gd")

const HALF := 100.0

# Turned soil, wood chips and gravel, so each corner has its own floor.
const PLOTS := [
	{"at": Vector2(68, -74), "half": Vector2(25, 23), "color": Color(0.36, 0.23, 0.15), "finish": "earth"},
	{"at": Vector2(-70, -79), "half": Vector2(27, 19), "color": Color(0.5, 0.34, 0.22), "finish": "bark"},
	{"at": Vector2(-72, 72), "half": Vector2(22, 20), "color": Color(0.66, 0.63, 0.6), "finish": "stone"},
]

var season := "summer"
var look: Dictionary  # its entry in Seasons.LOOKS

var rng := RandomNumberGenerator.new()
## For looks only. Using `rng` would move the yard's obstacles.
var decor := RandomNumberGenerator.new()
var _heads := {}
# What minions steer by. They have no physics bodies, so they ask the yard.
var _low := {}  # grid cell -> things to hop: {at, turn, half, top}
var _tall: Array = []  # things to walk round: {at, radius, top}
var _tall_near := {}  # the same, by grid cell
var _high := {}  # grid cell -> things to climb, see add_height

var climbs: Array = []  # walls of ivy: {at, out, half, top}
var springs: Array = []  # bouncy mushrooms: {at, radius, cap, speed}
var routes := {}  # name of a high place -> the way up, for the tests
var high: Array = []  # spots worth climbing to



func _ready() -> void:
	look = Seasons.LOOKS[season]
	rng.seed = 7
	decor.seed = 21
	var air := Atmosphere.new()
	air.look = look
	add_child(air)
	_ground()
	_patio()
	_flower_bed()
	_tall_grass()
	_sandbox()
	_puddle()
	var heights := Heights.new()
	heights.build(self)
	Seasons.new().build(self, heights)
	_details()
	_obstacles()
	_beyond_the_fence()
	for child in get_children():
		if child is Node3D:
			S.fade_far(child)



## A low obstacle: blocks bugs, can be jumped over or stood on, and leaves the
## camera alone (layer 8).
func _hurdle(size: Vector3, pos: Vector3, turn := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	S.solid(self, shape, pos + Vector3(0, size.y / 2.0, 0), 8).rotation.y = turn
	var thing := {"at": Vector2(pos.x, pos.z), "turn": turn, "half": Vector2(size.x, size.z) / 2.0, "top": pos.y + size.y}
	var reach := int(ceil(maxf(size.x, size.z) / 16.0))
	var cell := Vector2i((thing.at / 8.0).floor())
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var key := cell + Vector2i(x, z)
			if not _low.has(key):
				_low[key] = []
			_low[key].append(thing)


## A platform, ramp or solid block: {at, turn, half, from, to, bottom}. Its top
## runs from `from` at one end to `to` at the other.
func add_height(thing: Dictionary) -> void:
	var reach := int(ceil((maxf(thing.half.x, thing.half.y) * 2.0 + 3.0) / 16.0))
	var cell := Vector2i((thing.at / 8.0).floor())
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var key := cell + Vector2i(x, z)
			if not _high.has(key):
				_high[key] = []
			_high[key].append(thing)


## Height of whatever a body here is standing on, or could step up to.
func ground(pos: Vector3, step := 0.9) -> float:
	var flat := Vector2(pos.x, pos.z)
	var cell := Vector2i((flat / 8.0).floor())
	var top := 0.0
	for thing in _low.get(cell, []):
		var local: Vector2 = (flat - thing.at).rotated(thing.turn)
		if absf(local.x) < thing.half.x and absf(local.y) < thing.half.y:
			top = maxf(top, thing.top)
	for thing in _high.get(cell, []):
		var local: Vector2 = (flat - thing.at).rotated(thing.turn)
		if absf(local.x) < thing.half.x and absf(local.y) < thing.half.y:
			var here := lerpf(thing.from, thing.to, local.x / thing.half.x / 2.0 + 0.5)
			if here <= pos.y + step:
				top = maxf(top, here)
	return top


## Moves a point out of pots, stems, mushrooms, walls and (unless it flies)
## the pond.
func push_out(pos: Vector3, radius: float, flies: bool) -> Vector3:
	for thing in _tall_near.get(Vector2i(floori(pos.x / 8.0), floori(pos.z / 8.0)), []):
		if pos.y > thing.top - 0.2:
			continue
		var away: Vector2 = Vector2(pos.x, pos.z) - thing.at
		var gap: float = thing.radius + radius * 0.7
		if away.length_squared() < gap * gap and away.length_squared() > 0.0001:
			away = thing.at + away.normalized() * gap
			pos = Vector3(away.x, pos.y, away.y)
	var flat := Vector2(pos.x, pos.z)
	for thing in _high.get(Vector2i((flat / 8.0).floor()), []):
		if thing.bottom > pos.y + 1.2:
			continue
		var local: Vector2 = (flat - thing.at).rotated(thing.turn)
		var out: Vector2 = thing.half + Vector2.ONE * radius * 0.7 - local.abs()
		if out.x <= 0.0 or out.y <= 0.0:
			continue
		if lerpf(thing.from, thing.to, clampf(local.x / thing.half.x / 2.0 + 0.5, 0.0, 1.0)) <= pos.y + 2.3:
			continue
		if out.x < out.y:
			local.x += out.x * (1.0 if local.x >= 0.0 else -1.0)
		else:
			local.y += out.y * (1.0 if local.y >= 0.0 else -1.0)
		flat = thing.at + local.rotated(-thing.turn)
		pos = Vector3(flat.x, pos.y, flat.y)
	if not flies and pos.y < 2.0:
		pos += shore(pos)
	return pos


## In winter the pond is ice, and anyone can walk on it.
func frozen() -> bool:
	return look.snow > 0.0


## The way out of the pond from here. Zero on dry land.
func shore(pos: Vector3) -> Vector3:
	if frozen():
		return Vector3.ZERO
	for side in [-1.0, 1.0]:
		var x := pos.x + 48.0
		var z: float = pos.z - side * 14.0
		var out_x := 10.0 - absf(x)
		var out_z := 8.5 - absf(z)
		if out_x > 0.0 and out_z > 0.0:
			if out_x < out_z:
				return Vector3(out_x * (1.0 if x >= 0.0 else -1.0), 0, 0)
			return Vector3(0, 0, out_z * (1.0 if z >= 0.0 else -1.0))
	return Vector3.ZERO


## True if nothing stands on, or hangs low over, this spot on the lawn.
func open(spot: Vector3, radius := 1.2) -> bool:
	var flat := Vector3(spot.x, 0, spot.z)
	return ground(flat, 3.5) <= 0.0 and push_out(flat, radius, false).is_equal_approx(flat)


func _post(radius: float, height: float, pos: Vector3) -> void:
	S.solid_cylinder(self, radius, height, pos + Vector3(0, height / 2.0, 0))
	var thing := {"at": Vector2(pos.x, pos.z), "radius": radius, "top": pos.y + height}
	_tall.append(thing)
	var cell := Vector2i((thing.at / 8.0).floor())
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			var key := cell + Vector2i(x, z)
			if not _tall_near.has(key):
				_tall_near[key] = []
			_tall_near[key].append(thing)


## Rocks and fallen twigs on the open lawn, outside the boss arena.
func _obstacles() -> void:
	var placed: Array[Vector2] = []
	while placed.size() < 46:
		var spot := Vector2(decor.randf_range(-92, 92), decor.randf_range(-92, 92))
		var bed := absf(spot.x) < 33.0 and absf(spot.y) > 30.0 and absf(spot.y) < 73.0
		var pond := spot.x < -32.0 and absf(spot.y) < 28.0
		var crowded := placed.any(func(other: Vector2) -> bool: return other.distance_to(spot) < 10.0)
		var blocked := _tall.any(func(thing: Dictionary) -> bool: return thing.at.distance_to(spot) < 7.0)
		var at := Vector3(spot.x, 0, spot.y)
		# Keeps the ways up, and a run-up to them, clear.
		var path := routes.values().any(func(way: Array) -> bool: return way.any(func(p: Vector3) -> bool: return at.distance_to(p * Vector3(1, 0, 1)) < 9.0))
		var bouncy := springs.any(func(thing: Dictionary) -> bool: return at.distance_to(thing.at) < 8.0)
		if spot.length() < 31.0 or bed or pond or crowded or blocked or path or bouncy or not open(at, 9.0):
			continue
		placed.append(spot)
		var pos := Vector3(spot.x, 0, spot.y)
		var turn := decor.randf() * PI
		if placed.size() % 2 == 0:
			_twig(pos, turn, decor.randf_range(6.0, 10.0), decor.randf_range(0.45, 0.65))
		else:
			var size := Vector3(decor.randf_range(2.4, 4.2), decor.randf_range(1.0, 1.7), decor.randf_range(1.8, 3.0))
			var stone := Sculpt.new()
			stone.rock(size * Vector3(1, 1.5, 1), Color(0.58, 0.57, 0.55).darkened(decor.randf_range(0, 0.25)), decor)
			stone.place(self, "rock", pos + Vector3(0, size.y * 0.25, 0)).rotation.y = turn
			_hurdle(Vector3(size.x * 0.92, size.y * 0.95, size.z * 0.92), pos, turn)


func _twig(pos: Vector3, turn: float, length: float, thick: float) -> void:
	var bark := Color(0.4, 0.28, 0.18)
	var made := Sculpt.new()
	var none := Color(0, 0, 0, 0)
	var end := length / 2.0
	made.body([Vector3(-end, thick, 0), Vector3(-end * 0.3, thick * 0.95, thick * 0.35), Vector3(end * 0.4, thick, -thick * 0.3), Vector3(end, thick * 0.9, 0)],
			[Vector2(thick, thick), Vector2(thick * 1.05, thick), Vector2(thick * 0.9, thick * 0.95), Vector2(thick * 0.7, thick * 0.7)], bark, none, 0, 12)
	for side in [-1.0, 1.0]:
		made.body([Vector3(side * end, thick * 0.97, 0), Vector3(side * (end + 0.03), thick * 0.97, 0)], [Vector2(thick, thick) * (1.0 if side < 0.0 else 0.7), Vector2(0.01, 0.01)], Color(0.78, 0.62, 0.42), none, 0, 12)
	for i in 3:
		var at := Vector3(lerpf(-end * 0.5, end * 0.7, i / 2.0), thick * 1.4, 0)
		var way := Vector3(0.5, 0.8, -1.0 if i % 2 == 0 else 1.0)
		made.body([at, at + way * 0.6, at + way * 1.1 + Vector3(0.3, 0, 0)], [Vector2(0.17, 0.17), Vector2(0.11, 0.11), Vector2(0.03, 0.03)], bark.lightened(0.08), none, 0, 8)
		made.blade(Transform3D(Basis(Vector3.UP, i * 2.0) * Basis(Vector3.RIGHT, 0.8), at + way * 1.05), 1.1, 0.6, 0.8, 0.45, 0.3, Color(0.5, 0.42, 0.12), Color(0.75, 0.45, 0.14), 5)
	made.place(self, "bark", pos).rotation.y = turn
	_hurdle(Vector3(length * 0.97, thick * 1.95, thick * 1.7), pos, turn)


func _at(x0: float, x1: float, z0: float, z1: float) -> Vector3:
	return Vector3(rng.randf_range(x0, x1), 0, rng.randf_range(z0, z1))


## Bare ground with this season's dusting of snow on it.
func _snowy(color: Color, share := 1.0) -> Color:
	return color.lerp(Color(0.9, 0.94, 1.0), look.snow * share)


func _ground() -> void:
	S.dress(S.box(self, Vector3(HALF * 2 + 60, 1, HALF * 2 + 60), look.lawn, Vector3(0, -0.5, 0)), "lawn")
	S.solid_box(self, Vector3(HALF * 2, 1, HALF * 2), Vector3(0, -0.5, 0))
	# Patches of lighter and darker lawn.
	for i in 150:
		var shade: Color = look.patch[i % 2]
		var patch := S.dress(S.cylinder(self, rng.randf_range(2, 6), 0.02, shade, _at(-95, 95, -95, 95) + Vector3(0, 0.005 + i * 0.00008, 0)), "patch")
		patch.scale.z = rng.randf_range(0.5, 1.3)
	for plot in PLOTS:
		var size := Vector3(plot.half.x * 2.0, 0.1, plot.half.y * 2.0)
		S.dress(S.box(self, size, _snowy(plot.color), Vector3(plot.at.x, 0.04, plot.at.y)), plot.finish)
	# Fence. Its wall is taller than it looks: nobody leaves.
	for side in [-1.0, 1.0]:
		S.solid_box(self, Vector3(HALF * 2, 60, 2), Vector3(0, 30, side * (HALF + 1)))
		S.solid_box(self, Vector3(2, 60, HALF * 2), Vector3(side * (HALF + 1), 30, 0))
	var wood := Color(0.72, 0.53, 0.33)
	var x := -HALF
	while x <= HALF:
		for side in [-1.0, 1.0]:
			var tint := wood.darkened(rng.randf_range(0.0, 0.18))
			var height := rng.randf_range(10.0, 11.0)
			S.dress(S.box(self, Vector3(3.6, height, 0.8), tint, Vector3(x, height / 2, side * (HALF + 0.6))), "wood")
			S.dress(S.box(self, Vector3(0.8, height, 3.6), tint, Vector3(side * (HALF + 0.6), height / 2, x)), "wood")
			if look.snow > 0.0:
				S.dress(S.box(self, Vector3(3.7, 0.5, 1.1), Color(0.95, 0.97, 1.0), Vector3(x, height + 0.15, side * (HALF + 0.6))), "sand")
				S.dress(S.box(self, Vector3(1.1, 0.5, 3.7), Color(0.95, 0.97, 1.0), Vector3(side * (HALF + 0.6), height + 0.15, x)), "sand")
		x += 4.1


func _patio() -> void:
	S.dress(S.cylinder(self, 17.0, 0.1, Color(0.55, 0.52, 0.48), Vector3(0, 0.03, 0)), "stone")
	# Paving stones.
	for gx in range(-5, 6):
		for gz in range(-5, 6):
			var pos := Vector3(gx * 3.1 + (gz % 2) * 1.5, 0.06, gz * 3.1)
			if Vector2(pos.x, pos.z).length() < 15.5:
				S.dress(S.box(self, Vector3(2.9, 0.08, 2.9), _snowy(Color(0.76, 0.72, 0.65).darkened(rng.randf_range(0.0, 0.14)), 0.5), pos), "stone")
	# Flowerpots for cover, at the edge of the boss arena (players can go out to 25).
	for i in 5:
		var angle := TAU * i / 5.0 + 0.157  # keeps the paths to each zone clear
		var pos := Vector3(cos(angle) * 23.0, 0, sin(angle) * 23.0)
		S.dress(S.cylinder(self, 1.5, 3.0, Color(0.78, 0.42, 0.26), pos + Vector3(0, 1.5, 0), 0.0, 2.1), "clay")
		S.dress(S.cylinder(self, 2.3, 0.6, Color(0.84, 0.48, 0.3), pos + Vector3(0, 3.0, 0)), "clay")
		S.dress(S.cylinder(self, 1.9, 0.1, Color(0.3, 0.2, 0.13), pos + Vector3(0, 3.33, 0)), "soil")
		for leaf in 7:
			var a := leaf * 0.9
			var blade := S.dress(S.ball(self, Vector3(0.7, 2.4, 0.25), Color(0.25, 0.6, 0.22), pos + Vector3(cos(a) * 0.8, 4.2, sin(a) * 0.8)), "plant")
			blade.rotation = Vector3(sin(a) * 0.5, -a, -cos(a) * 0.5)
		_post(2.1, 8.0, pos)


func _flower(pos: Vector3, petal: Color, height: float) -> void:
	S.dress(S.add(self, Sculpt.stem(height, 0.07 + fmod(height, 0.06)), Color.WHITE, pos), "petal")
	var head := S.pivot(self, pos + Vector3(0, height, 0))
	head.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
	if not _heads.has(petal):
		_heads[petal] = Sculpt.flower_head(petal)
	S.dress(S.add(head, _heads[petal], Color.WHITE, Vector3.ZERO), "petal")
	_post(0.35, height, pos)


## Lumps of turned soil: the chunky, blocky part of the flower bed.
func _clods() -> void:
	var lump := BoxMesh.new()
	lump.size = Vector3.ONE * 0.5
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = lump
	multi.instance_count = 420
	for i in multi.instance_count:
		var pos := Vector3(decor.randf_range(-28, 28), 0.15, decor.randf_range(-68, -36))
		var turn := Basis(Vector3.UP, decor.randf() * TAU) * Basis(Vector3.RIGHT, decor.randf_range(-0.15, 0.15))
		multi.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(1, 0.7, 1) * decor.randf_range(0.3, 1.1)), pos))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = S.material(Color(0.36, 0.23, 0.15), 0.0, "earth")
	add_child(node)


func _flower_bed() -> void:
	S.dress(S.box(self, Vector3(58, 0.1, 34), _snowy(Color(0.38, 0.25, 0.16)), Vector3(0, 0.04, -52)), "earth")
	_clods()
	for x in range(-29, 30, 3):
		for z in [-34.5, -69.5]:
			var stone := Sculpt.new()
			stone.rock(Vector3(2.7, decor.randf_range(1.2, 1.9), 1.8), Color(0.65, 0.62, 0.58).darkened(rng.randf_range(0, 0.2)), decor)
			stone.place(self, "rock", Vector3(x, 0.2, z)).rotation.y = decor.randf_range(-0.25, 0.25)
			_hurdle(Vector3(2.75, 0.85, 1.5), Vector3(x, 0, z))
	var petals: Array = look.petals
	var i := 0
	for x in range(-24, 25, 8):
		for z in [-62, -52, -42]:
			_flower(Vector3(x, 0, z) + _at(-2.5, 2.5, -2.5, 2.5), petals[i % petals.size()], rng.randf_range(4.5, 8.0))
			i += 1


## Grass that darkens toward the soil and lets the low sun through.
func _blades(color: Color, height: float) -> ShaderMaterial:
	var material: ShaderMaterial = S.material(color, 0.0, "grass").duplicate()
	material.set_shader_parameter("root_shade", height)
	return material


func _tall_grass() -> void:
	var height := 3.4
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = Sculpt.tuft(height, 6, 0.3, 0.3, 5, 3)
	multi.instance_count = 1700
	for i in multi.instance_count:
		var pos := _at(36, 97, -32, 32) + Vector3(0, 1.5, 0)
		var hill := Vector2(pos.x - 66.0, pos.z)
		if hill.length() < 11.5:
			hill = hill.normalized() * rng.randf_range(11.5, 15.0)
			pos = Vector3(hill.x + 66.0, pos.y, hill.y)
		var tilt := Basis(Vector3(1, 0, 0), rng.randf_range(-0.3, 0.3)) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.3, 0.3))
		multi.set_instance_transform(i, Transform3D(tilt.scaled_local(Vector3(1, rng.randf_range(0.7, 1.2), 1)), pos))
		multi.set_instance_color(i, look.tall[0].lerp(look.tall[1], rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = _blades(Color.WHITE, height)
	add_child(node)


func _sandbox() -> void:
	var sand := _snowy(Color(0.92, 0.81, 0.55), 0.7)
	S.dress(S.box(self, Vector3(46, 0.1, 32), sand, Vector3(0, 0.05, 52)), "sand")
	var wood := Color(0.65, 0.4, 0.22)
	for z in [35.6, 68.4]:
		for side in [-1.0, 1.0]:
			S.dress(S.box(self, Vector3(17, 1.2, 1.2), wood, Vector3(side * 15, 0.5, z)), "wood")
			_hurdle(Vector3(17, 1.1, 1.2), Vector3(side * 15, 0, z))
	for x in [-23.6, 23.6]:
		S.dress(S.box(self, Vector3(1.2, 1.2, 32), wood, Vector3(x, 0.5, 52)), "wood")
		_hurdle(Vector3(1.2, 1.1, 32), Vector3(x, 0, 52))
	for i in 9:
		var dune := S.dress(S.ball(self, Vector3.ONE * rng.randf_range(4, 8), sand.darkened(0.07), _at(-19, 19, 40, 64) + Vector3(0, -0.4, 0)), "sand")
		dune.scale.y *= 0.3
	# A forgotten toy bucket and spade.
	S.dress(S.cylinder(self, 2.2, 4.0, Color(0.2, 0.55, 0.95), Vector3(15, 2.0, 61), 0.0, 2.8), "plastic")
	S.dress(S.cylinder(self, 2.9, 0.4, Color(0.15, 0.45, 0.85), Vector3(15, 4.0, 61)), "plastic")
	_post(2.6, 8.0, Vector3(15, 0, 61))
	S.dress(S.rod(self, Vector3(-16, 0.4, 60), Vector3(-9, 0.6, 63), 0.35, Color(0.95, 0.3, 0.2)), "plastic")
	S.dress(S.box(self, Vector3(2.6, 0.3, 3.0), Color(0.95, 0.3, 0.2), Vector3(-8, 0.35, 63.4)), "plastic")


func _puddle() -> void:
	# Water in two halves, with the garden hose area as a crossing between them.
	for side in [-1.0, 1.0]:
		var center := Vector3(-48, 0, side * 14)
		for i in 5:
			var pool := S.dress(S.cylinder(self, rng.randf_range(7, 9), 0.08, Color(0.68, 0.86, 0.98) if frozen() else Color(0.25, 0.55, 0.92, 0.85), center + Vector3(rng.randf_range(-4, 4), 0.07 + i * 0.004, rng.randf_range(-2, 2))), "ice" if frozen() else "water")
			pool.scale.z = 0.8
		for i in 12:
			var a := TAU * i / 12.0
			S.dress(S.ball(self, Vector3(2.2, 1.4, 2.0), Color(0.6, 0.6, 0.62).darkened(rng.randf_range(0, 0.25)), center + Vector3(cos(a) * 11, 0.2, sin(a) * 9.5)), "stone")
		for i in 3:
			var pad := center + Vector3(rng.randf_range(-6, 6), 0.18, rng.randf_range(-5, 5))
			S.dress(S.cylinder(self, 1.6, 0.1, Color(0.2, 0.62, 0.3), pad), "plant")
			S.dress(S.ball(self, Vector3(0.9, 0.7, 0.9), Color(0.98, 0.7, 0.8), pad + Vector3(0.3, 0.35, 0.2)), "plant")
	var hose := Color(0.12, 0.62, 0.34)
	var points := [Vector3(-99, 0.7, -5), Vector3(-82, 0.7, -3), Vector3(-66, 0.7, 2), Vector3(-56, 0.7, 3.4), Vector3(-46, 0.7, 3.2), Vector3(-37, 0.7, 4.5), Vector3(-31, 0.7, 10), Vector3(-29, 0.7, 18)]
	for i in points.size() - 1:
		S.dress(S.rod(self, points[i], points[i + 1], 0.7, hose), "rubber")
		S.dress(S.ball(self, Vector3.ONE * 1.4, hose, points[i + 1]), "rubber")
		var span: Vector3 = points[i + 1] - points[i]
		_hurdle(Vector3(span.length() + 0.6, 1.35, 1.25), (points[i] + points[i + 1]) / 2.0 * Vector3(1, 0, 1), atan2(-span.z, span.x))


func _in_plot(pos: Vector3) -> bool:
	return PLOTS.any(func(plot: Dictionary) -> bool: return absf(pos.x - plot.at.x) < plot.half.x and absf(pos.z - plot.at.y) < plot.half.y)


## Short grass over the open lawn. Low enough that it never hides a bug. It is
## laid in squares, so a camera only draws the ones it can see.
func _lawn_blades() -> void:
	var height := 0.5
	var squares := {}
	var count := 0
	while count < 40000:
		var pos := Vector3(decor.randf_range(-99, 99), height * 0.42, decor.randf_range(-99, 99))
		var flat := Vector2(pos.x, pos.z)
		var bed := absf(pos.x) < 29.5 and pos.z < -34.5 and pos.z > -69.5
		var sand := absf(pos.x) < 24.5 and pos.z > 35.0 and pos.z < 69.0
		var pond := (flat - Vector2(-48, signf(pos.z) * 14.0)).length() < 12.5
		count += 1
		if flat.length() < 17.3 or bed or sand or pond or _in_plot(pos) or (flat - Vector2(66, 0)).length() < 10.5:
			continue
		var key := Vector2i((flat / 25.0).floor())
		if not squares.has(key):
			squares[key] = []
		squares[key].append(pos)
	var mesh := Sculpt.tuft(height, 6, 0.3, 0.1, 3, 8)
	var material := _blades(Color.WHITE, height)
	for key in squares:
		var spots: Array = squares[key]
		var middle := Vector3(key.x + 0.5, 0, key.y + 0.5) * 25.0
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = mesh
		multi.instance_count = spots.size()
		for i in spots.size():
			var turn := Basis(Vector3.UP, decor.randf() * TAU)
			multi.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3.ONE * decor.randf_range(0.7, 1.3)), spots[i] - middle))
			multi.set_instance_color(i, look.blades[0].lerp(look.blades[1], decor.randf()).srgb_to_linear())
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = middle
		node.visibility_range_end = 95.0
		add_child(node)


func _details() -> void:
	_lawn_blades()
	var height := 0.9
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = Sculpt.tuft(height, 6, 0.22, 0.13, 4, 5)
	multi.instance_count = 3600
	for i in multi.instance_count:
		var pos := _at(-96, 96, -96, 96)
		if pos.length() < 18.0:
			pos = pos.normalized() * rng.randf_range(18, 30) if pos.length() > 0.1 else Vector3(20, 0, 0)
		# No grass tufts on the sand, water or flower bed.
		if absf(pos.x) < 30.0 and (absf(pos.z - 52.0) < 18.0 or absf(pos.z + 52.0) < 18.0):
			pos.x += 40.0 * signf(pos.x + 0.01)
		if absf(pos.x + 48.0) < 14.0 and absf(pos.z) < 26.0:
			pos.x += 22.0
		if _in_plot(pos):
			pos *= 0.5
		var tilt := Basis(Vector3(1, 0, 0), rng.randf_range(-0.4, 0.4))
		multi.set_instance_transform(i, Transform3D(tilt, pos + Vector3(0, 0.4, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = _blades(look.tuft, height)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# Landmarks: mushrooms, pebbles and a dropped bottle cap.
	for spot in [Vector3(-26, 0, -24), Vector3(28, 0, 34), Vector3(-30, 0, 38), Vector3(36, 0, -44), Vector3(-55, 0, -50), Vector3(55, 0, 52)]:
		for k in 3:
			var pos: Vector3 = spot + Vector3(k * 2.2 - 2.0, 0, rng.randf_range(-1.5, 1.5))
			var size := rng.randf_range(0.7, 1.4)
			S.dress(S.cylinder(self, 0.35 * size, 1.8 * size, Color(0.95, 0.9, 0.8), pos + Vector3(0, 0.9 * size, 0)), "plant")
			S.dress(S.ball(self, Vector3(2.4, 1.4, 2.4) * size, Color(0.88, 0.2, 0.15), pos + Vector3(0, 1.9 * size, 0)), "plastic")
			for d in 4:
				var a := d * TAU / 4.0 + k
				S.ball(self, Vector3.ONE * 0.35 * size, Color.WHITE, pos + Vector3(cos(a) * 0.7, 2.4, sin(a) * 0.7) * Vector3(size, size, size))
			_post(0.5 * size, 6.0, pos)
	for i in 90:
		var pos := _at(-95, 95, -95, 95)
		if pos.length() > 27.0 and open(pos):
			S.dress(S.ball(self, Vector3(1.4, 0.7, 1.1) * rng.randf_range(0.5, 1.4), Color(0.62, 0.6, 0.57), pos + Vector3(0, 0.1, 0)), "stone")
	S.dress(S.cylinder(self, 2.4, 0.7, Color(0.75, 0.78, 0.82), Vector3(32, 0.35, -28)), "metal")
	_hurdle(Vector3(4.1, 0.75, 4.1), Vector3(32, 0, -28))
	S.dress(S.cylinder(self, 1.9, 0.75, Color(0.85, 0.2, 0.25), Vector3(32, 0.38, -28)), "paint")


func _beyond_the_fence() -> void:
	# A house to the south-east and some trees, so the yard feels like a yard.
	var wall := Color(0.95, 0.9, 0.78)
	S.dress(S.box(self, Vector3(60, 44, 20), wall, Vector3(45, 22, 127)), "clay")
	var roof := S.dress(S.box(self, Vector3(66, 5, 30), _snowy(Color(0.62, 0.28, 0.22), 1.3), Vector3(45, 46, 125)), "clay")
	roof.rotation.x = -0.18
	for x in [28, 48, 66]:
		S.box(self, Vector3(9, 11, 0.5), Color(1.0, 0.62, 0.25), Vector3(x, 26, 116.8), 0.8)  # lamps on at dusk
		S.box(self, Vector3(9.6, 0.6, 0.7), Color.WHITE, Vector3(x, 26, 116.7))
	for spot in [Vector3(-122, 0, -50), Vector3(-76, 0, -124), Vector3(10, 0, -126), Vector3(70, 0, -122), Vector3(124, 0, -30), Vector3(122, 0, 40), Vector3(-122, 0, 20), Vector3(-120, 0, 80), Vector3(-50, 0, 124)]:
		S.dress(S.cylinder(self, 3.0, 24.0, Color(0.45, 0.3, 0.18), spot + Vector3(0, 12, 0)), "wood")
		for k in 5:
			var a := k * TAU / 5.0
			S.dress(S.ball(self, Vector3.ONE * 19.0, look.trees[int(absf(spot.x + spot.z)) % look.trees.size()].lightened(k * 0.025), spot + Vector3(cos(a) * 7, 27 + (k % 2) * 5, sin(a) * 7)), "canopy")
