extends RefCounted
## Builds natural shapes in code: tapered bodies swept along a curve, and bent
## blades for grass, petals and leaves. Several parts bake into one mesh, with
## their colors stored in it.

const S = preload("res://scripts/shapes.gd")

static var _made := {}  # finished meshes by name, so each shape is built once

## Optional recoloring for the next bodies: func(point, color) -> Color.
var paint := Callable()
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _vertex(point: Vector3, normal: Vector3, color: Color) -> int:
	_points.append(point)
	_normals.append(normal.normalized())
	_colors.append(color.srgb_to_linear())
	return _points.size() - 1


## Adds a triangle facing the way its corners' normals do.
func _triangle(a: int, b: int, c: int) -> void:
	var front := (_points[c] - _points[a]).cross(_points[b] - _points[a])
	if front.dot(_normals[a] + _normals[b] + _normals[c]) < 0.0:
		_indices.append_array([a, c, b])
	else:
		_indices.append_array([a, b, c])


## A body swept through `path`. Each size is its half width and half height
## there. `rings` pinches it into that many segments; `belly` colors the underside.
func body(path: Array, sizes: Array, color: Color, belly := Color(0, 0, 0, 0), rings := 0, sides := 14, upward := Vector3.UP, detail := 4) -> void:
	var steps := maxi((path.size() - 1) * detail, rings * 5)
	var start := _points.size()
	for i in steps + 1:
		var t := float(i) / steps
		var along := t * (path.size() - 1)
		var k := mini(int(along), path.size() - 2)
		var f := along - k
		var before: Vector3 = path[maxi(k - 1, 0)]
		var after: Vector3 = path[mini(k + 2, path.size() - 1)]
		var at: Vector3 = path[k].cubic_interpolate(path[k + 1], before, after, f)
		var ahead: Vector3 = path[k].cubic_interpolate(path[k + 1], before, after, minf(f + 0.05, 1.0))
		var behind: Vector3 = path[k].cubic_interpolate(path[k + 1], before, after, maxf(f - 0.05, 0.0))
		var forward := (ahead - behind).normalized()
		var side := forward.cross(upward)
		side = side.normalized() if side.length() > 0.05 else forward.cross(Vector3.FORWARD).normalized()
		var up := side.cross(forward)
		var size: Vector2 = sizes[k].lerp(sizes[k + 1], smoothstep(0.0, 1.0, f))
		var crease := 0.0
		if rings > 0:
			crease = pow(absf(cos(t * rings * PI)), 10.0)
			size *= 1.0 - crease * 0.13
		size = size.max(Vector2(0.004, 0.004))
		for j in sides + 1:
			var a := TAU * j / sides
			var tint := color.darkened(crease * 0.45)
			if belly.a > 0.0:
				tint = tint.lerp(belly, smoothstep(0.1, 0.8, -sin(a)))
			var spot := at + side * cos(a) * size.x + up * sin(a) * size.y
			if paint.is_valid():
				tint = paint.call(spot, tint)
			_vertex(spot, side * cos(a) / size.x + up * sin(a) / size.y, tint)
	for i in steps:
		for j in sides:
			var a := start + i * (sides + 1) + j
			_triangle(a, a + 1, a + sides + 1)
			_triangle(a + 1, a + sides + 2, a + sides + 1)


## A thin blade growing along +Y of `place` and bending toward +Z, in radians.
## `belly` is where along its length it is widest; `cup` folds it along the middle.
func blade(place: Transform3D, length: float, width: float, bend: float, belly: float, cup: float, base: Color, tip: Color, steps := 5) -> void:
	var start := _points.size()
	var at := Vector3.ZERO
	for i in steps + 1:
		var t := float(i) / steps
		var angle := bend * t
		var up := Vector3(0, cos(angle), sin(angle))
		var out := Vector3(0, -sin(angle), cos(angle))
		var half := width * 0.5 * (lerpf(0.35, 1.0, sin(t / belly * PI / 2.0)) if t < belly else cos((t - belly) / (1.0 - belly) * PI / 2.0))
		var tint := base.lerp(tip, t)
		for j in [-1.0, 0.0, 1.0]:
			var point: Vector3 = at + Vector3(half * j, 0, 0) + out * (absf(j) * half * cup)
			var normal: Vector3 = out - Vector3(j * cup, 0, 0)
			_vertex(place * point, place.basis * normal, tint.darkened(0.18) if j == 0.0 else tint)
		at += up * length / steps
	for i in steps:
		for j in 2:
			var a := start + i * 3 + j
			_triangle(a, a + 1, a + 3)
			_triangle(a + 1, a + 4, a + 3)


## A chunky stone: between a ball and a block, knocked about a little.
func rock(size: Vector3, color: Color, rng: RandomNumberGenerator, rough := 0.3, center := Vector3.ZERO) -> void:
	var lumps := FastNoiseLite.new()
	lumps.seed = rng.randi()
	lumps.frequency = 0.9
	var start := _points.size()
	var around := 20
	var down := 12
	for i in down + 1:
		for j in around + 1:
			var a := TAU * (j % around) / around
			var b := PI * i / down
			var dir := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
			var square := pow(pow(absf(dir.x), 5.0) + pow(absf(dir.y), 5.0) + pow(absf(dir.z), 5.0), -0.2)
			var point := dir * square * (1.0 + lumps.get_noise_3dv(dir) * rough) * 0.5 * size + center
			_vertex(point, dir / size, color)
	for i in down:
		for j in around:
			var a := start + i * (around + 1) + j
			_triangle(a, a + 1, a + around + 1)
			_triangle(a + 1, a + around + 2, a + around + 1)
	# Flat-ish facets read as stone; recompute the normals from the real shape.
	for i in range(start, _points.size()):
		_normals[i] = Vector3.ZERO
	for i in range(0, _indices.size(), 3):
		var a := _indices[i]
		if a < start:
			continue
		var n := (_points[_indices[i + 2]] - _points[a]).cross(_points[_indices[i + 1]] - _points[a])
		for k in 3:
			_normals[_indices[i + k]] += n
	for i in range(start, _points.size()):
		_normals[i] = _normals[i].normalized() if _normals[i].length() > 0.0 else Vector3.UP


## An egg shape lying along Z. `size` is its full width, height and length;
## `droop` lowers the back end and `narrow` thins it.
func egg(center: Vector3, size: Vector3, color: Color, belly := Color(0, 0, 0, 0), rings := 0, droop := 0.0, narrow := 0.0, sides := 16, detail := 2) -> void:
	var path := []
	var sizes := []
	for i in 9:
		var u := -cos(PI * i / 8.0)
		var round := sqrt(maxf(0.0, 1.0 - u * u)) * (1.0 - narrow * (u * 0.5 + 0.5))
		path.append(center + Vector3(0, -droop * pow(u * 0.5 + 0.5, 2.0), u * size.z * 0.5))
		sizes.append(Vector2(size.x, size.y) * 0.5 * round)
	body(path, sizes, color, belly, rings, sides, Vector3.UP, detail)


## Fur over an egg of this size: short locks combed back, lit like the skin.
func fuzz(center: Vector3, size: Vector3, color: Color, count: int, length: float, thick := 0.016) -> void:
	var locks := count * 4
	for i in locks:
		var y := 1.0 - 2.0 * (i + 0.5) / locks
		var r := sqrt(1.0 - y * y)
		var dir := Vector3(cos(i * 2.39996) * r, y, sin(i * 2.39996) * r)
		var at := center + dir * size * 0.48
		var out := (dir / size).normalized()
		var comb := Vector3(sin(i * 1.7) * 0.25, -0.45, 1.0)
		comb = (comb - out * comb.dot(out)).normalized()
		var side := out.cross(comb) * thick * 2.2
		var tint := color.darkened(0.28 * (i % 4) / 3.0)
		_triangle(_vertex(at - side, out, tint.darkened(0.25)), _vertex(at + side, out, tint.darkened(0.25)),
				_vertex(at + (comb + out * (0.22 + 0.1 * (i % 3))).normalized() * length * (0.8 + 0.15 * (i % 4)), out, tint.lightened(0.08)))


## A tapered tube through points, from one thickness to another.
func tube(path: Array, from: float, to: float, color: Color, sides := 7) -> void:
	var sizes := []
	for i in path.size():
		sizes.append(Vector2.ONE * lerpf(from, to, float(i) / (path.size() - 1)))
	var way: Vector3 = (path[-1] - path[0]).normalized()
	body(path, sizes, color, Color(0, 0, 0, 0), 0, sides, Vector3.UP if absf(way.y) < 0.8 else Vector3.BACK, 3)


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


func place(parent: Node, finish: String, pos := Vector3.ZERO) -> MeshInstance3D:
	return S.dress(S.add(parent, mesh(), Color.WHITE, pos), finish)


## Adds a part to a model. `build` fills in the shape the first time only.
static func part(parent: Node, name: String, finish: String, pos: Vector3, build: Callable, tint := Color.WHITE, glow := 0.0) -> MeshInstance3D:
	if not _made.has(name):
		var made := new()
		build.call(made)
		_made[name] = made.mesh()
	var node := S.add(parent, _made[name], tint, pos, glow)
	return S.dress(node, finish) if finish != "" else node


# --- plants ------------------------------------------------------------------

## A tuft of bent blades. Its middle is at the origin, as the yard expects.
static func tuft(height: float, blades: int, spread: float, width: float, steps: int, pick: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = pick
	var made := new()
	for i in blades:
		var turn := Basis(Vector3.UP, TAU * i / blades + rng.randf_range(-0.5, 0.5))
		var lean := turn * Basis(Vector3.RIGHT, rng.randf_range(0.02, 0.3))
		var root := turn * Vector3(0, 0, rng.randf_range(0.0, spread)) - Vector3(0, height / 2.0, 0)
		var shade := rng.randf_range(0.75, 1.0)
		made.blade(Transform3D(lean, root), height * rng.randf_range(0.6, 1.1), width, rng.randf_range(0.4, 1.2), 0.3, 0.45,
				Color(shade, shade, shade), Color(shade, shade * 0.98, shade * 0.72), steps)
	return made.mesh()


## Petals in two cupped layers around a seeded middle.
static func flower_head(petal: Color) -> ArrayMesh:
	var made := new()
	for layer in 2:
		var count := 9 if layer == 0 else 7
		for i in count:
			var turn := Basis(Vector3.UP, TAU * (i + layer * 0.5) / count)
			# Lay the blade down, then let its tip droop (outer) or lift (inner).
			var tilt := turn * Basis(Vector3.RIGHT, 1.25 - layer * 0.45 + (i % 3) * 0.07)
			made.blade(Transform3D(tilt, turn * Vector3(0, 0.05 + layer * 0.08, 0.3)), 1.5 - layer * 0.35, 0.95 - layer * 0.2,
					0.75 - layer * 0.35, 0.62, 0.28, petal.darkened(0.45), petal.lightened(0.12 * layer), 6)
	made.body([Vector3(0, -0.15, 0), Vector3(0, 0.12, 0), Vector3(0, 0.36, 0), Vector3(0, 0.44, 0)],
			[Vector2(0.3, 0.3), Vector2(0.56, 0.56), Vector2(0.4, 0.4), Vector2(0.02, 0.02)], Color(0.62, 0.34, 0.06), Color(0, 0, 0, 0), 0, 14, Vector3.FORWARD)
	# Seeds in a sunflower spiral.
	for i in 42:
		var r := 0.5 * sqrt(i / 42.0)
		var at := Vector3(cos(i * 2.4) * r, 0.43 - r * r * 0.85, sin(i * 2.4) * r)
		made.body([at, at + Vector3(at.x * 0.15, 0.09, at.z * 0.15)], [Vector2(0.045, 0.045), Vector2(0.025, 0.025)],
				Color(0.98, 0.72, 0.14).darkened(0.35 * (i % 3) / 2.0), Color(0, 0, 0, 0), 0, 5, Vector3.FORWARD)
	return made.mesh()


static func stem(height: float, sway: float) -> ArrayMesh:
	var green := Color(0.24, 0.46, 0.14)
	var made := new()
	made.body([Vector3(0, -0.1, 0), Vector3(sway, height * 0.35, 0), Vector3(-sway, height * 0.7, sway), Vector3(0, height, 0)],
			[Vector2(0.24, 0.24), Vector2(0.17, 0.17), Vector2(0.14, 0.14), Vector2(0.2, 0.2)], green, Color(0, 0, 0, 0), 0, 10, Vector3.FORWARD)
	for i in 3:
		var turn := Basis(Vector3.UP, i * 2.2 + sway * 9.0)
		made.blade(Transform3D(turn * Basis(Vector3.RIGHT, 0.75), Vector3(0, height * (0.14 + i * 0.17), 0)), 2.5 - i * 0.4, 0.95 - i * 0.12, 1.0, 0.45, 0.35,
				green, Color(0.36, 0.62, 0.2), 7)
	return made.mesh()


# --- bugs --------------------------------------------------------------------

## The praying mantis. Faces -Z on y = 0, like every model in models.gd.
static func mantis(root: Node3D) -> void:
	var green := Color(0.34, 0.66, 0.2)
	var deep := Color(0.17, 0.4, 0.13)
	var pale := Color(0.74, 0.84, 0.46)
	var none := Color(0, 0, 0, 0)

	var trunk := new()
	# Plump segmented belly, then the long neck that carries the arms.
	var rear := new()
	rear.body([Vector3(0, 0.72, -0.1), Vector3(0, 0.74, 0.3), Vector3(0, 0.72, 0.8), Vector3(0, 0.66, 1.2), Vector3(0, 0.62, 1.48)],
			[Vector2(0.14, 0.14), Vector2(0.27, 0.22), Vector2(0.32, 0.25), Vector2(0.2, 0.17), Vector2(0.03, 0.03)], green, pale, 7, 18)
	trunk.body([Vector3(0, 0.72, 0.1), Vector3(0, 0.9, -0.12), Vector3(0, 1.25, -0.3), Vector3(0, 1.48, -0.38), Vector3(0, 1.62, -0.44)],
			[Vector2(0.17, 0.16), Vector2(0.13, 0.13), Vector2(0.12, 0.11), Vector2(0.19, 0.12), Vector2(0.07, 0.07)], green, pale, 0, 14)
	for side in [-1.0, 1.0]:
		# Two small tail feelers.
		rear.body([Vector3(side * 0.05, 0.64, 1.4), Vector3(side * 0.14, 0.72, 1.62)], [Vector2(0.025, 0.025), Vector2(0.006, 0.006)], deep, none, 0, 6)
	trunk.place(root, "chitin")
	var tail := S.pivot(root, Vector3(0, 0.72, 0.05))
	rear.place(tail, "chitin", -tail.position)
	root.set_meta("tails", [tail])
	var covers := new()
	for side in [-1.0, 1.0]:
		# Leaf-like wing covers folded along the back.
		var lie := Basis(Vector3.BACK, -side * 0.5) * Basis(Vector3.RIGHT, 1.52)
		covers.blade(Transform3D(lie, Vector3(side * 0.13, 0.95, -0.02)), 1.6, 0.42, 0.14, 0.5, -0.3, deep.lightened(0.08), green.lightened(0.12), 8)
	covers.place(tail, "petal", -tail.position)

	var head := S.pivot(root, Vector3(0, 1.72, -0.48))
	root.set_meta("heads", [head])
	var skull := new()
	# A triangle: broad across the eyes, narrow at the jaws.
	skull.body([Vector3(0, 0.17, 0.03), Vector3(0, 0.1, 0.0), Vector3(0, -0.03, -0.05), Vector3(0, -0.17, -0.11), Vector3(0, -0.25, -0.13)],
			[Vector2(0.09, 0.03), Vector2(0.27, 0.13), Vector2(0.19, 0.13), Vector2(0.08, 0.08), Vector2(0.03, 0.03)], green, none, 0, 16, Vector3.BACK)
	for side in [-1.0, 1.0]:
		skull.body([Vector3(side * 0.05, -0.2, -0.13), Vector3(side * 0.07, -0.28, -0.17), Vector3(side * 0.01, -0.32, -0.19)],
				[Vector2(0.03, 0.03), Vector2(0.025, 0.025), Vector2(0.004, 0.004)], Color(0.42, 0.24, 0.1), none, 0, 6, Vector3.BACK)
		skull.body([Vector3(side * 0.07, 0.13, -0.08), Vector3(side * 0.16, 0.45, -0.28), Vector3(side * 0.34, 0.66, -0.55), Vector3(side * 0.5, 0.66, -0.85)],
				[Vector2(0.022, 0.022), Vector2(0.015, 0.015), Vector2(0.01, 0.01), Vector2(0.004, 0.004)], deep, none, 0, 6, Vector3.RIGHT)
	skull.place(head, "chitin")
	for side in [-1.0, 1.0]:
		var eye := S.dress(S.ball(head, Vector3(0.18, 0.3, 0.22), Color(0.5, 0.66, 0.24), Vector3(side * 0.235, 0.07, -0.05)), "eye")
		eye.rotation.z = side * -0.4
		S.dress(S.ball(head, Vector3(0.045, 0.06, 0.04), Color(0.07, 0.05, 0.04), Vector3(side * 0.265, 0.08, -0.145)), "eye")

	for side in [-1.0, 1.0]:
		var arm := S.pivot(root, Vector3(side * 0.2, 1.35, -0.32))
		var elbow := Vector3(side * 0.24, -0.34, -0.3)
		var wrist := elbow + Vector3(0, 0.62, -0.3)
		var claw := wrist + Vector3(-side * 0.05, -0.52, -0.3)
		var limb := new()
		limb.body([Vector3(-side * 0.06, 0.02, 0.02), elbow * 0.5 + Vector3(side * 0.03, 0, 0), elbow], [Vector2(0.06, 0.06), Vector2(0.075, 0.075), Vector2(0.05, 0.05)], green, none, 0, 10, Vector3.RIGHT)
		# The big grabbing thigh, then the hooked blade folded against it.
		limb.body([elbow, elbow.lerp(wrist, 0.35), elbow.lerp(wrist, 0.75), wrist], [Vector2(0.05, 0.05), Vector2(0.07, 0.125), Vector2(0.055, 0.09), Vector2(0.045, 0.045)], green, pale, 0, 12, Vector3.BACK)
		limb.body([wrist, wrist.lerp(claw, 0.5) + Vector3(0, 0.02, -0.07), claw, claw + Vector3(0, -0.06, 0.1)],
				[Vector2(0.045, 0.05), Vector2(0.035, 0.055), Vector2(0.02, 0.025), Vector2(0.003, 0.003)], green.lightened(0.1), none, 0, 10, Vector3.BACK)
		for i in 6:
			var t := 0.2 + i * 0.13
			var on_thigh := elbow.lerp(wrist, t) + Vector3(0, -0.02, -0.09)
			limb.body([on_thigh, on_thigh + Vector3(0, -0.03, -0.1)], [Vector2(0.018, 0.018), Vector2(0.002, 0.002)], Color(0.9, 0.84, 0.6), none, 0, 5)
			var on_blade := wrist.lerp(claw, t) + Vector3(0, 0, 0.02)
			limb.body([on_blade, on_blade + Vector3(0, -0.04, 0.08)], [Vector2(0.014, 0.014), Vector2(0.002, 0.002)], Color(0.9, 0.84, 0.6), none, 0, 5)
		limb.place(arm, "chitin")
		root.get_meta("arms").append(arm)

	for side in [-1.0, 1.0]:
		for way in [-1.0, 1.0]:
			var leg := S.pivot(root, Vector3(side * 0.3, 0.7, 0.1 + way * 0.25))
			var knee := Vector3(side * 0.42, 0.3, way * 0.3)
			var ankle := Vector3(side * 0.72, -0.62, way * 0.52)
			var toe := ankle + Vector3(side * 0.1, -0.05, way * 0.1)
			var limb := new()
			limb.body([Vector3(-side * 0.16, 0.0, 0), knee * 0.45 + Vector3(0, 0.05, 0), knee], [Vector2(0.06, 0.06), Vector2(0.055, 0.055), Vector2(0.032, 0.032)], green, none, 0, 8, Vector3.BACK)
			limb.body([knee, knee + Vector3(side * 0.03, -0.03, 0)], [Vector2(0.045, 0.045), Vector2(0.04, 0.04)], deep, none, 0, 8, Vector3.BACK)
			limb.body([knee, knee.lerp(ankle, 0.5) + Vector3(side * 0.05, 0.03, 0), ankle, toe],
					[Vector2(0.034, 0.034), Vector2(0.026, 0.026), Vector2(0.02, 0.02), Vector2(0.01, 0.01)], deep.lightened(0.1), none, 0, 8, Vector3.BACK)
			for i in 4:
				var at := knee.lerp(ankle, 0.3 + i * 0.16) + Vector3(side * 0.04, 0.02, 0)
				limb.body([at, at + Vector3(side * 0.07, -0.03, way * 0.03)], [Vector2(0.01, 0.01), Vector2(0.002, 0.002)], deep, none, 0, 4)
			limb.place(leg, "chitin")
			root.get_meta("legs").append(leg)
