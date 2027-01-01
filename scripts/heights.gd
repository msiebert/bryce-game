extends RefCounted
## The tall things in the yard and the ways up them. Ivy can be climbed by
## walking into it, steps are always low enough to jump, and planks are ramps.
## Each way up is also listed in `yard.routes`, which the tests walk.

const S = preload("res://scripts/shapes.gd")
const Sculpt = preload("res://scripts/sculpt.gd")

const BARK := Color(0.45, 0.31, 0.2)
const CUT := Color(0.82, 0.66, 0.44)
const LEAF := Color(0.3, 0.64, 0.22)
const WOOD := Color(0.72, 0.5, 0.3)
const NONE := Color(0, 0, 0, 0)

var yard: Node3D


func build(p_yard: Node3D) -> void:
	yard = p_yard
	_sunflower(Vector3(0, 0, -52))
	_anthill(Vector3(66, 0, 0))
	_castle(Vector3(-6, 0, 52))
	_driftwood(-48.0)
	_woodpile(Vector3(-74, 0, -74))
	_stump(Vector3(-50, 0, -88))
	_trellis(Vector3(58, 0, -86))
	_beanstalk(Vector3(80, 0, -76))
	_planters()
	_picnic(Vector3(72, 0, 70))
	_pots()
	for at in [Vector3(-58, 0, -56), Vector3(46, 0, -14), Vector3(14, 0, -30.5), Vector3(50, 0, 82), Vector3(-52, 0, 82), Vector3(84, 0, -58)]:
		_spring(at)


# --- pieces ------------------------------------------------------------------

## Thin things stop bugs but leave the camera alone.
func _layer(thick: float) -> int:
	return 1 if thick >= 1.0 else 8


## A flat box to stand on. `top` is the middle of its upper face.
func _deck(size: Vector3, top: Vector3, turn := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	S.solid(yard, shape, top - Vector3(0, size.y / 2.0, 0), _layer(size.y)).rotation.y = turn
	yard.add_height({"at": Vector2(top.x, top.z), "turn": turn, "half": Vector2(size.x, size.z) / 2.0, "from": top.y, "to": top.y, "bottom": top.y - size.y})


func _round(radius: float, thick: float, top: Vector3) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = thick
	S.solid(yard, shape, top - Vector3(0, thick / 2.0, 0), _layer(thick))
	yard.add_height({"at": Vector2(top.x, top.z), "turn": 0.0, "half": Vector2(radius, radius) * 0.86, "from": top.y, "to": top.y, "bottom": top.y - thick})


func _box(size: Vector3, top: Vector3, color: Color, finish: String) -> void:
	S.dress(S.box(yard, size, color, top - Vector3(0, size.y / 2.0, 0)), finish)
	_deck(size, top)


## A plank from a low end to a high one. Both are on its upper face.
func _ramp(low: Vector3, high: Vector3, width: float, color: Color, finish := "wood") -> void:
	var along := high - low
	var flat := Vector2(along.x, along.z)
	var turn := atan2(-flat.y, flat.x)
	var lean := atan2(along.y, flat.length())
	var size := Vector3(along.length() + 0.3, 0.4, width)
	var turned := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, lean)
	var middle := (low + high) / 2.0 - turned.y * size.y / 2.0
	var plank := S.dress(S.box(yard, size, color, middle), finish)
	plank.basis = turned
	var shape := BoxShape3D.new()
	shape.size = size
	S.solid(yard, shape, middle, 8).basis = turned
	yard.add_height({"at": Vector2(low.x + high.x, low.z + high.z) / 2.0, "turn": turn, "half": Vector2(flat.length() / 2.0, width / 2.0), "from": low.y, "to": high.y, "bottom": 0.0})


## Ivy on a wall. `foot` is the middle of its lower edge; it faces `out`.
func _ivy(foot: Vector3, out: Vector3, width: float, height: float) -> void:
	var made := Sculpt.new()
	var rng: RandomNumberGenerator = yard.decor
	var side := out.cross(Vector3.UP)
	for i in int(width / 1.1) + 1:
		var x := lerpf(-width / 2.0, width / 2.0, (i + 0.5) / (int(width / 1.1) + 1))
		var vine := []
		for k in 5:
			vine.append(side * (x + rng.randf_range(-0.35, 0.35)) + Vector3.UP * height * k / 4.0 + out * 0.08)
		made.tube(vine, 0.09, 0.04, Color(0.34, 0.3, 0.14), 5)
	for i in int(width * height * 1.9):
		var at := side * rng.randf_range(-0.5, 0.5) * width + Vector3.UP * rng.randf_range(0.0, height + 0.2) + out * rng.randf_range(0.08, 0.25)
		var hang := Basis(side, -Vector3.UP, out) * Basis(Vector3.BACK, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.RIGHT, rng.randf_range(0.2, 0.7))
		var green := Color(0.16, 0.5, 0.16).lerp(Color(0.45, 0.78, 0.25), rng.randf())
		made.blade(Transform3D(hang.orthonormalized(), at), rng.randf_range(0.6, 0.95), rng.randf_range(0.28, 0.4), 0.5, 0.35, 0.2, green, green.lightened(0.2), 4)
	made.place(yard, "petal", foot)
	yard.climbs.append({"at": foot, "out": out, "half": width / 2.0 + 0.3, "top": foot.y + height})


func _leaf(top: Vector3, radius: float, toward: Vector3) -> void:
	var leaf := S.dress(S.ball(yard, Vector3(radius * 2.2, 0.35, radius * 1.9), LEAF.lightened(yard.decor.randf_range(0.0, 0.15)), top - Vector3(0, 0.17, 0)), "plant")
	leaf.rotation.y = atan2(-toward.z, toward.x)
	S.dress(S.rod(yard, top - Vector3(0, 0.25, 0) - toward * radius * 0.9, top - Vector3(0, 0.02, 0) + toward * radius * 0.9, 0.09, Color(0.62, 0.84, 0.4)), "plant")
	S.dress(S.rod(yard, top - toward * (radius + 1.6) - Vector3(0, 1.1, 0), top - toward * radius * 0.7 - Vector3(0, 0.2, 0), 0.16, LEAF.darkened(0.2)), "plant")
	_round(radius, 0.35, top)


## Leaves winding up a stem, each one a jump above the last. Returns the way up.
func _spiral(foot: Vector3, count: int, start: float) -> Array:
	var way := []
	for i in count:
		var angle := start + i * deg_to_rad(65.0)
		var out := Vector3(cos(angle), 0, sin(angle))
		var top := foot + out * 3.7 + Vector3(0, 2.0 + i * 2.0, 0)
		if i == 0:
			way.append(foot + out * 8.0)
		_leaf(top, 1.9, out)
		way.append(top)
	return way


## A springy mushroom: touch it and it throws you about 9 up.
func _spring(at: Vector3) -> void:
	S.dress(S.cylinder(yard, 0.7, 0.8, Color(0.96, 0.9, 0.78), at + Vector3(0, 0.4, 0)), "plant")
	var cap := S.dress(S.ball(yard, Vector3(4.0, 1.5, 4.0), Color(1.0, 0.55, 0.12), at + Vector3(0, 0.85, 0)), "plastic")
	for i in 7:
		var a := TAU * i / 6.0
		var out := 1.15 if i < 6 else 0.0
		S.dress(S.ball(cap, Vector3(0.17, 0.12, 0.17), Color(1.0, 0.96, 0.85), Vector3(cos(a) * out * 0.25, 0.41 if i < 6 else 0.49, sin(a) * out * 0.25)), "plastic")
	yard.springs.append({"at": at, "radius": 1.9, "cap": cap, "speed": 22.0})


# --- places --------------------------------------------------------------------

func _sunflower(at: Vector3) -> void:
	S.dress(S.cylinder(yard, 0.75, 12.4, Color(0.3, 0.56, 0.18), at + Vector3(0, 6.2, 0), 0.0, 0.5), "plant")
	yard._post(0.75, 12.0, at)
	var way := _spiral(at, 5, 0.4)
	var angle := 0.4 + 5 * deg_to_rad(65.0) + 0.35
	var out := Vector3(cos(angle), 0, sin(angle))
	var head := at + out * 5.0 + Vector3(0, 12.0, 0)
	S.dress(S.rod(yard, at + Vector3(0, 11.0, 0), head - Vector3(0, 0.5, 0), 0.45, Color(0.3, 0.56, 0.18)), "plant")
	S.dress(S.cylinder(yard, 2.7, 0.5, Color(0.36, 0.2, 0.08), head - Vector3(0, 0.25, 0)), "fuzz")
	for i in 32:
		var a := TAU * i / 16.0 + (0.2 if i >= 16 else 0.0)
		var ray := Vector3(cos(a), 0, sin(a))
		var petal := S.dress(S.ball(yard, Vector3(2.3, 0.16, 0.95), Color(1.0, 0.78, 0.1) if i < 16 else Color(1.0, 0.64, 0.05), head + ray * 3.4 - Vector3(0, 0.3 if i < 16 else 0.45, 0)), "petal")
		petal.rotation = Vector3(0, -a, 0.12)
	_round(3.1, 0.5, head)
	way.append(head)
	yard.routes["sunflower"] = way
	yard.high.append(head)


func _anthill(at: Vector3) -> void:
	var way := [at + Vector3(0, 0, 13)]
	var radii := [10.0, 7.4, 4.9, 2.7]
	for i in 4:
		var r: float = radii[i]
		var top := at + Vector3(0, 2.0 + i * 2.0, 0)
		S.dress(S.cylinder(yard, r + 0.5, 2.0, Color(0.62, 0.42, 0.24).lightened(i * 0.05), top - Vector3(0, 1.0, 0), 0.0, r - 0.1), "earth")
		_round(r, 2.0, top)
		way.append(top + Vector3(0, 0, r - 1.1 if i < 3 else 0.0))
		for k in 7 - i:
			var a := k * TAU / (7 - i) + i
			if absf(sin(a) - 1.0) > 0.25:  # keeps the front clear
				S.dress(S.ball(yard, Vector3(1.0, 0.7, 0.9), Color(0.55, 0.38, 0.22), top + Vector3(cos(a), 0, sin(a)) * (r - 0.7)), "stone")
	S.dress(S.cylinder(yard, 1.0, 0.06, Color(0.13, 0.08, 0.05), at + Vector3(0, 8.0, -1.0)), "soil")
	yard.routes["anthill"] = way
	yard.high.append(at + Vector3(0, 8, 0))


func _castle(at: Vector3) -> void:
	var sand := Color(0.93, 0.78, 0.48)
	_box(Vector3(15, 2.0, 13), at + Vector3(0, 2.0, 0), sand, "sand")
	_box(Vector3(9, 2.1, 8), at + Vector3(0, 4.1, -1), sand.lightened(0.05), "sand")
	_box(Vector3(4.6, 2.1, 4.4), at + Vector3(0, 6.2, -1.5), sand.lightened(0.1), "sand")
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var tower := at + Vector3(x * 7.3, 0, z * 6.3)
			S.dress(S.cylinder(yard, 1.7, 5.0, sand.darkened(0.04), tower + Vector3(0, 2.5, 0), 0.0, 1.4), "sand")
			S.dress(S.cylinder(yard, 1.9, 2.2, sand.darkened(0.12), tower + Vector3(0, 6.1, 0), 0.0, 0.05), "sand")
			yard._post(1.6, 6.5, tower)
	for i in 6:
		S.dress(S.box(yard, Vector3(1.0, 0.7, 0.8), sand, at + Vector3(-4.0 + i * 1.6, 4.4, -4.6)), "sand")
	S.dress(S.box(yard, Vector3(2.0, 1.5, 0.15), Color(0.35, 0.24, 0.14), at + Vector3(0, 0.75, 6.5)), "wood")
	S.dress(S.rod(yard, at + Vector3(1.8, 6.2, -3.2), at + Vector3(1.8, 10.0, -3.2), 0.1, Color(0.9, 0.9, 0.9)), "plastic")
	S.dress(S.box(yard, Vector3(2.2, 1.2, 0.08), Color(0.95, 0.25, 0.2), at + Vector3(2.9, 9.3, -3.2)), "cloth")
	yard.routes["castle"] = [at + Vector3(0, 0, 9.5), at + Vector3(0, 2.0, 4.8), at + Vector3(0, 4.1, 1.8), at + Vector3(0, 6.2, -1.0)]
	yard.high.append(at + Vector3(0, 6.2, -1.5))


## A washed-up branch over both halves of the pond.
func _driftwood(x: float) -> void:
	var pale := Color(0.72, 0.62, 0.5)
	_ramp(Vector3(x, 0, -41), Vector3(x, 6.4, -24), 3.6, pale)
	_ramp(Vector3(x, 0, 41), Vector3(x, 6.4, 24), 3.6, pale)
	_deck(Vector3(4.0, 0.45, 48), Vector3(x, 6.4, 0))
	for i in 16:
		S.dress(S.box(yard, Vector3(4.2, 0.4, 2.8), pale.darkened(yard.decor.randf_range(0.0, 0.2)), Vector3(x, 6.2, -22.5 + i * 3.0)), "wood")
	for side in [-1.0, 1.0]:
		S.dress(S.rod(yard, Vector3(x + side * 1.7, 5.75, -24), Vector3(x + side * 1.7, 5.75, 24), 0.28, BARK), "bark")
		for z in [-23.5, 23.5]:
			S.dress(S.rod(yard, Vector3(x + side * 1.8, 0, z), Vector3(x + side * 1.7, 7.6, z), 0.3, BARK), "bark")
	yard.routes["driftwood"] = [Vector3(x, 0, -44), Vector3(x, 6.4, -23), Vector3(x, 6.4, 0)]
	yard.high.append(Vector3(x, 6.4, 0))


func _log(from: Vector3, to: Vector3, radius: float) -> void:
	var made := Sculpt.new()
	var middle := (from + to) / 2.0
	var bark: Color = BARK.darkened(yard.decor.randf_range(0.0, 0.2))
	made.body([from - middle, to - middle], [Vector2(radius, radius), Vector2(radius, radius) * 0.96], bark, NONE, 0, 14)
	for end in [from, to]:
		var out: Vector3 = (end - middle).normalized()
		made.body([end - middle, end - middle + out * 0.03], [Vector2(radius, radius) * 0.97, Vector2(0.01, 0.01)], CUT, NONE, 0, 14)
		made.body([end - middle + out * 0.02, end - middle + out * 0.06], [Vector2(radius, radius) * 0.5, Vector2(0.01, 0.01)], CUT.darkened(0.25), NONE, 0, 14)
	made.place(yard, "bark", middle)


func _woodpile(at: Vector3) -> void:
	# Three layers of logs, each one shorter and narrower.
	var layers := [[24.0, 4, 3.7], [16.0, 3, 7.2], [12.0, 2, 10.7]]
	var depths := [16.0, 11.5, 7.0]
	for i in 3:
		var length: float = layers[i][0]
		var count: int = layers[i][1]
		var top: float = layers[i][2]
		for k in count:
			var z := (k - (count - 1) / 2.0) * 3.9
			_log(at + Vector3(-length / 2.0, top - 1.95, z), at + Vector3(length / 2.0, top - 1.95, z), 1.98)
		_deck(Vector3(length, 3.7 if i == 0 else 3.5, depths[i]), at + Vector3(0, top, 0))
	_ramp(at + Vector3(25, 0, 0), at + Vector3(11.8, 3.72, 0), 4.0, WOOD)
	_ivy(at + Vector3(-3, 3.7, 5.75), Vector3.BACK, 5.0, 3.5)
	_ivy(at + Vector3(3, 7.2, 3.5), Vector3.BACK, 4.0, 3.5)
	yard.routes["woodpile"] = [at + Vector3(27, 0, 0), at + Vector3(10.5, 3.7, 0), at + Vector3(10, 3.7, 6.9), at + Vector3(-3, 3.7, 6.9), at + Vector3(-3, 7.2, 4.6), at + Vector3(3, 7.2, 4.6), at + Vector3(3, 10.7, 2.0)]
	yard.high.append(at + Vector3(0, 10.7, 0))


func _stump(at: Vector3) -> void:
	_log(at + Vector3(0, -0.2, 0), at + Vector3(0, 5.95, 0), 4.6)
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		S.dress(S.rod(yard, at + Vector3(cos(a) * 3.6, 1.6, sin(a) * 3.6), at + Vector3(cos(a) * 7.0, -0.2, sin(a) * 7.0), 0.9, BARK, 0.4), "bark")
	_round(4.5, 6.0, at + Vector3(0, 6.0, 0))
	var way := [at + Vector3(10, 0, 0)]
	for i in 2:
		var angle := i * 0.72
		var top := at + Vector3(cos(angle) * 6.0, 2.0 + i * 2.0, sin(angle) * 6.0)
		S.dress(S.ball(yard, Vector3(4.2, 0.9, 4.0), Color(0.93, 0.62, 0.3), top - Vector3(0, 0.42, 0)), "plant")
		_round(1.8, 0.5, top)
		way.append(top)
	way.append(at + Vector3(0, 6.0, 0))
	yard.routes["stump"] = way
	yard.high.append(at + Vector3(0, 6, 0))


func _trellis(at: Vector3) -> void:
	for i in 8:
		S.dress(S.box(yard, Vector3(0.35, 11.0, 0.3), WOOD, at + Vector3(-7.0 + i * 2.0, 5.5, 0)), "wood")
	for i in 6:
		S.dress(S.box(yard, Vector3(14.4, 0.35, 0.3), WOOD.darkened(0.1), at + Vector3(0, 1.0 + i * 1.9, 0.2)), "wood")
	_deck(Vector3(14.4, 11.0, 0.5), at + Vector3(0, 11.0, 0))
	_box(Vector3(14.4, 0.4, 4.4), at + Vector3(0, 11.0, -2.0), WOOD, "wood")
	for side in [-1.0, 1.0]:
		S.dress(S.box(yard, Vector3(0.6, 10.6, 0.6), WOOD.darkened(0.15), at + Vector3(side * 6.8, 5.3, -3.7)), "wood")
		yard._post(0.45, 10.6, at + Vector3(side * 6.8, 0, -3.7))
	_ivy(at + Vector3(0, 0, 0.35), Vector3.BACK, 10.0, 11.0)
	yard.routes["trellis"] = [at + Vector3(0, 0, 6), at + Vector3(0, 0, 1.6), at + Vector3(0, 11.0, -1.8)]
	yard.high.append(at + Vector3(0, 11, -2))


func _beanstalk(at: Vector3) -> void:
	S.dress(S.cylinder(yard, 0.8, 16.0, Color(0.32, 0.58, 0.2), at + Vector3(0, 8, 0), 0.0, 0.35), "plant")
	yard._post(0.8, 15.5, at)
	var way := _spiral(at, 7, 2.4)
	for i in 9:
		var a := i * 1.9
		S.dress(S.rod(yard, at + Vector3(cos(a), 0.9 * i + 2.0, sin(a)) * Vector3(1.1, 1, 1.1), at + Vector3(cos(a) * 1.3, 0.9 * i, sin(a) * 1.3), 0.3, Color(0.42, 0.74, 0.25), 0.1), "plant")
	yard.routes["beanstalk"] = way
	yard.high.append(way[-1])


func _planters() -> void:
	for z in [-56.0, -65.0]:
		var at := Vector3(58, 0, z)
		S.dress(S.box(yard, Vector3(16, 1.5, 5), WOOD.darkened(0.1), at + Vector3(0, 0.75, 0)), "wood")
		S.dress(S.box(yard, Vector3(15.2, 0.1, 4.2), Color(0.33, 0.21, 0.13), at + Vector3(0, 1.52, 0)), "earth")
		yard._hurdle(Vector3(16, 1.5, 5), at)
		for i in 5:
			var spot: Vector3 = at + Vector3(-6.0 + i * 3.0, 1.5, yard.decor.randf_range(-0.8, 0.8))
			for k in 7:
				var a := k * TAU / 7.0
				var leaf := S.dress(S.ball(yard, Vector3(1.0, 1.3, 0.22), Color(0.45, 0.76, 0.3).darkened(0.1 * (k % 2)), spot + Vector3(cos(a) * 0.5, 0.45, sin(a) * 0.5)), "plant")
				leaf.rotation = Vector3(0.0, PI / 2.0 - a, 0.0)
				leaf.rotate_object_local(Vector3.RIGHT, 0.5)


func _picnic(at: Vector3) -> void:
	var plank := Color(0.78, 0.45, 0.26)
	_deck(Vector3(28, 1.0, 14), at + Vector3(0, 12, 0))
	for i in 5:
		S.dress(S.box(yard, Vector3(28, 1.0, 2.65), plank.darkened(0.06 * (i % 2)), at + Vector3(0, 11.5, -5.6 + i * 2.8)), "wood")
	for side in [-1.0, 1.0]:
		_box(Vector3(28, 0.8, 4), at + Vector3(0, 6, side * 10.4), plank, "wood")
		for x in [-11.0, 11.0]:
			var leg := at + Vector3(x, 0, side * 5.0)
			S.dress(S.box(yard, Vector3(1.6, 11.0, 1.6), plank.darkened(0.2), leg + Vector3(0, 5.5, 0)), "wood")
			yard._post(1.0, 11.0, leg)
			var short := at + Vector3(x, 0, side * 10.4)
			S.dress(S.box(yard, Vector3(1.2, 5.2, 1.2), plank.darkened(0.2), short + Vector3(0, 2.6, 0)), "wood")
			yard._post(0.8, 5.2, short)
		# A checked cloth hangs over each long edge, with ivy growing up it.
		for cx in 10:
			for cy in 6:
				S.dress(S.box(yard, Vector3(1.2, 1.2, 0.16), Color(0.92, 0.2, 0.2) if (cx + cy) % 2 == 0 else Color(0.98, 0.95, 0.9), at + Vector3(-5.4 + cx * 1.2, 11.5 - cy * 1.2, side * 7.1)), "cloth")
		var drape := BoxShape3D.new()
		drape.size = Vector3(12, 7.0, 0.3)
		S.solid(yard, drape, at + Vector3(0, 8.5, side * 7.05))
		_ivy(at + Vector3(0, 5.6, side * 7.2), Vector3(0, 0, side), 7.0, 6.4)
	# The ruler somebody left leaning on the bench.
	var low := at + Vector3(-31, 0, -10.4)
	_ramp(low, at + Vector3(-13.9, 6.02, -10.4), 3.6, Color(0.98, 0.84, 0.3), "plastic")
	# Lunch.
	S.dress(S.cylinder(yard, 3.6, 0.3, Color(0.95, 0.96, 1.0), at + Vector3(-7, 12.15, 1.5), 0.0, 4.0), "paint")
	S.dress(S.cylinder(yard, 2.3, 1.9, Color(0.5, 0.28, 0.16), at + Vector3(-7, 13.2, 1.5)), "fuzz")
	S.dress(S.cylinder(yard, 2.4, 0.4, Color(1.0, 0.72, 0.82), at + Vector3(-7, 14.0, 1.5)), "petal")
	_round(2.3, 2.2, at + Vector3(-7, 14.2, 1.5))
	S.dress(S.ball(yard, Vector3.ONE * 1.1, Color(0.9, 0.1, 0.15), at + Vector3(-7, 14.6, 1.5)), "paint")
	S.dress(S.cylinder(yard, 1.5, 4.0, Color(0.3, 0.7, 0.95), at + Vector3(9, 14, 3), 0.0, 1.9), "plastic")
	yard._post(1.9, 16.0, at + Vector3(9, 0, 3))
	yard.routes["picnic"] = [low - Vector3(2, 0, 0), at + Vector3(-12.5, 6, -10.4), at + Vector3(0, 6, -10.4), at + Vector3(0, 12, -5.0)]
	yard.high.append(at + Vector3(0, 12, 0))
	yard.high.append(at + Vector3(5, 12, -3))


## Flowerpots turned over like a flight of stairs, up to a watering can.
func _pots() -> void:
	var clay := Color(0.82, 0.44, 0.27)
	var way := [Vector3(-53, 0, 58)]
	var stairs := [[Vector3(-58, 2.0, 61), 2.2], [Vector3(-62.6, 4.0, 62.6), 2.3], [Vector3(-66.2, 6.0, 66.2), 2.5], [Vector3(-67.2, 8.0, 71.4), 2.8]]
	for i in 4:
		var top: Vector3 = stairs[i][0]
		var r: float = stairs[i][1]
		S.dress(S.cylinder(yard, r + 0.5, top.y, clay.darkened(0.08 * (i % 2)), Vector3(top.x, top.y / 2.0, top.z), 0.0, r), "clay")
		S.dress(S.cylinder(yard, r + 0.75, 0.8, clay.lightened(0.08), Vector3(top.x, 0.4, top.z)), "clay")
		_round(r, top.y, top)
		way.append(top)
	var tin := Color(0.45, 0.68, 0.72)
	var can := Vector3(-79, 0, 76)
	S.dress(S.cylinder(yard, 5.0, 7.8, tin, can + Vector3(0, 3.9, 0), 0.0, 4.5), "metal")
	S.dress(S.cylinder(yard, 4.7, 0.4, tin.lightened(0.15), can + Vector3(0, 7.8, 0)), "metal")
	S.dress(S.rod(yard, can + Vector3(0, 2.0, -4), can + Vector3(2, 8.6, -12), 0.9, tin, 0.6), "metal")
	S.dress(S.cylinder(yard, 0.7, 1.0, tin.lightened(0.1), can + Vector3(2.1, 8.9, -12.4), 0.0, 1.5), "metal").rotation.x = -0.9
	for i in 7:
		var a := i * PI / 6.0
		var b := a + PI / 6.0
		if i < 6:
			S.dress(S.rod(yard, can + Vector3(-cos(a) * 3.8, 8.0 + sin(a) * 3.6, 0), can + Vector3(-cos(b) * 3.8, 8.0 + sin(b) * 3.6, 0), 0.4, tin.darkened(0.15)), "metal")
	_round(4.6, 8.0, can + Vector3(0, 8.0, 0))
	# A plant label makes the bridge between them.
	var from := Vector3(-67.2, 8.05, 71.4)
	var to := Vector3(-77, 8.05, 75.2)
	var span := to - from
	_deck(Vector3(span.length(), 0.3, 2.2), (from + to) / 2.0, atan2(-span.z, span.x))
	S.dress(S.box(yard, Vector3(span.length(), 0.3, 2.2), Color(0.95, 0.94, 0.86), (from + to) / 2.0 - Vector3(0, 0.15, 0)), "plastic").rotation.y = atan2(-span.z, span.x)
	way.append(can + Vector3(1.5, 8.0, -1.0))
	yard.routes["pots"] = way
	yard.high.append(can + Vector3(0, 8, 1.5))
	_gnome(Vector3(-86, 0, 56))


func _gnome(at: Vector3) -> void:
	var g := S.pivot(yard, at)
	g.rotation.y = PI * 0.8
	S.dress(S.cylinder(g, 2.8, 4.6, Color(0.2, 0.42, 0.8), Vector3(0, 2.6, 0), 0.0, 1.9), "paint")
	S.dress(S.cylinder(g, 2.75, 0.6, Color(0.3, 0.17, 0.1), Vector3(0, 2.4, 0), 0.0, 2.6), "paint")
	S.dress(S.box(g, Vector3(0.9, 0.8, 0.3), Color(1.0, 0.8, 0.2), Vector3(0, 2.4, -2.6)), "paint")
	S.dress(S.ball(g, Vector3(3.6, 3.2, 3.4), Color(0.98, 0.76, 0.62), Vector3(0, 6.0, 0)), "paint")
	S.dress(S.ball(g, Vector3(3.4, 4.4, 2.0), Color(0.97, 0.96, 0.94), Vector3(0, 4.4, -1.1)), "fuzz")
	S.dress(S.ball(g, Vector3.ONE * 0.9, Color(0.98, 0.6, 0.5), Vector3(0, 6.1, -1.9)), "paint")
	for side in [-1.0, 1.0]:
		S.dress(S.ball(g, Vector3.ONE * 0.5, Color(0.08, 0.07, 0.1), Vector3(side * 0.75, 6.6, -1.45)), "eye")
		S.dress(S.ball(g, Vector3(1.7, 1.2, 2.4), Color(0.25, 0.15, 0.1), Vector3(side * 1.2, 0.5, -1.2)), "paint")
		S.dress(S.ball(g, Vector3(1.4, 3.2, 1.6), Color(0.2, 0.42, 0.8), Vector3(side * 2.4, 3.4, -0.3)), "paint")
	S.dress(S.cylinder(g, 2.1, 5.4, Color(0.9, 0.16, 0.14), Vector3(0, 9.4, 0), 0.0, 0.1), "paint")
	yard._post(2.9, 12.0, at)
