extends RefCounted
## The house along the south fence. Nobody gets inside, but its balcony can be
## reached by the garden stairs or the ivy, and the awning from there.

const S = preload("res://scripts/shapes.gd")

const LEFT := 4.0
const RIGHT := 72.0
const MIDDLE := 38.0
const FACE := 100.1  # the front wall
const TALL := 52.0
# The balcony: 44 wide, 16 deep.
const DECK := Vector3(32, 18, 91.8)
const FRONT := 83.8
const WEST := 10.0
const EAST := 54.0

const WALL := Color(0.56, 0.7, 0.78)
const TRIM := Color(0.78, 0.77, 0.73)
const SHUTTER := Color(0.16, 0.3, 0.42)
const TILE := Color(0.5, 0.26, 0.22)
const BRICK := Color(0.66, 0.34, 0.27)
const BOARD := Color(0.68, 0.46, 0.29)
const LIT := Color(1.0, 0.74, 0.36)
const GLASS := Color(0.32, 0.5, 0.64)
const BLOOMS := {
	"spring": [Color(1.0, 0.55, 0.75), Color(1.0, 0.9, 0.4)], "summer": [Color(0.95, 0.2, 0.25), Color(1.0, 0.75, 0.15)],
	"autumn": [Color(0.95, 0.5, 0.1), Color(0.65, 0.15, 0.2)], "winter": [Color(0.95, 0.97, 1.0), Color(0.85, 0.12, 0.16)],
}

var yard: Node3D
var heights
var _dice := RandomNumberGenerator.new()  # its own, so the yard stays laid out as it was
var _bulbs := [[], [], [], []]  # one list of spots for each color
var _wires: Array[Transform3D] = []
var _hung := 0


func build(p_yard: Node3D, p_heights) -> void:
	yard = p_yard
	heights = p_heights
	_dice.seed = 4
	_walls()
	_roof()
	_openings()
	_balcony()
	_stairs()
	_furniture()
	_tree(Vector3(-13, 0, 85))
	_string_lights()


func _part(size: Vector3, color: Color, at: Vector3, finish := "paint") -> MeshInstance3D:
	return S.dress(S.box(yard, size, color, at), finish)


func _snow(size: Vector3, at: Vector3) -> void:
	if yard.look.snow > 0.0:
		_part(size, Color(0.95, 0.97, 1.0), at, "sand")


func _walls() -> void:
	var wide := RIGHT - LEFT
	# Keeps bugs, and the camera, clear of sills and lamps.
	S.solid_box(yard, Vector3(wide, 60, 2), Vector3(MIDDLE, 30, 99.9))
	_part(Vector3(wide, TALL, 24), WALL.darkened(0.25), Vector3(MIDDLE, TALL / 2.0, FACE + 12.2), "wood")
	# Overlapping boards, each leaning out a little at the bottom.
	var y := 4.6
	var row := 0
	while y < TALL:
		var board := _part(Vector3(wide, 2.15, 0.3), WALL.lightened(0.05 * (row % 3)), Vector3(MIDDLE, y, FACE), "wood")
		board.rotation.x = 0.09
		y += 2.0
		row += 1
	for x in [LEFT, RIGHT]:
		_part(Vector3(1.8, TALL, 1.2), TRIM, Vector3(x, TALL / 2.0, FACE))
	# Stones at the foot of it.
	_part(Vector3(wide + 1, 3.6, 1.0), Color(0.42, 0.41, 0.4), Vector3(MIDDLE, 1.8, FACE + 0.1), "stone")
	for i in 24:
		for k in 2:
			_part(Vector3(2.5, 1.5, 0.5), Color(0.62, 0.6, 0.57).darkened(_dice.randf_range(0.0, 0.25)), Vector3(LEFT + 1.0 + i * 2.85 + k * 1.3, 0.9 + k * 1.75, FACE - 0.4), "stone")
	_part(Vector3(wide + 1.5, 1.1, 1.0), TRIM, Vector3(MIDDLE, 36.4, FACE))
	# Gutter and drainpipe.
	_part(Vector3(wide + 7, 1.4, 1.2), TRIM, Vector3(MIDDLE, TALL - 0.4, FACE - 3.2))
	S.dress(S.rod(yard, Vector3(LEFT + 2.4, 1.0, FACE - 0.9), Vector3(LEFT + 2.4, TALL - 1.0, FACE - 0.9), 0.5, TRIM), "metal")
	for h in [10.0, 24.0, 40.0]:
		_part(Vector3(1.8, 0.5, 1.3), TRIM.darkened(0.15), Vector3(LEFT + 2.4, h, FACE - 0.7))


func _roof() -> void:
	var wide := RIGHT - LEFT + 8.0
	var ridge := Vector3(MIDDLE, TALL + 14.0, FACE + 12.2)
	var gable := PrismMesh.new()
	gable.size = Vector3(25, 14, RIGHT - LEFT)
	S.dress(S.add(yard, gable, WALL.darkened(0.1), Vector3(MIDDLE, TALL + 6.9, FACE + 12.2)), "wood").rotation.y = PI / 2.0
	var eave := Vector3(MIDDLE, TALL - 0.6, FACE - 3.4)
	var along := ridge - eave
	var lean := -atan2(along.y, along.z)
	# Rows of tiles up the front, and one plain slope behind.
	for i in 10:
		var at := eave.lerp(ridge, (i + 0.5) / 10.0)
		var tiles := _part(Vector3(wide, 0.9, along.length() / 10.0 + 0.7), yard._snowy(TILE.lightened(0.06 * (i % 2)), 1.3), at)
		S.dress(tiles, "clay").rotation.x = lean + 0.06
	var back := _part(Vector3(wide, 0.9, along.length()), yard._snowy(TILE, 1.3), ridge + Vector3(0, -along.y / 2.0, along.z / 2.0), "clay")
	back.rotation.x = -lean
	_part(Vector3(wide + 0.4, 1.0, 1.6), TILE.darkened(0.25), ridge + Vector3(0, 0.5, 0), "clay")
	for x in [20.0, 56.0]:
		# Little windows that stick out of the roof.
		var at := Vector3(x, TALL + 6.0, FACE + 3.5)
		_part(Vector3(8, 8, 9), WALL, at, "wood")
		_window(at + Vector3(0, 0.2, -4.6), Vector2(4.6, 5.2), true, false)
		for side in [-1.0, 1.0]:
			var slope := _part(Vector3(6.6, 0.7, 11), yard._snowy(TILE, 1.3), at + Vector3(side * 2.5, 5.5, -0.3), "clay")
			slope.rotation.z = -side * 0.65
		var peak := PrismMesh.new()
		peak.size = Vector3(8, 3.2, 9)
		S.dress(S.add(yard, peak, WALL, at + Vector3(0, 5.5, 0)), "wood")
	var stack := Vector3(62, TALL + 13, FACE + 12)
	_part(Vector3(6, 18, 5), BRICK, stack, "stone")
	for i in 7:
		_part(Vector3(6.1, 0.18, 5.1), BRICK.lightened(0.35), stack + Vector3(0, -7.0 + i * 2.4, 0), "stone")
	_part(Vector3(7.2, 1.4, 6.2), BRICK.darkened(0.2), stack + Vector3(0, 9.4, 0), "stone")
	for side in [-1.4, 1.4]:
		S.dress(S.cylinder(yard, 0.9, 2.4, Color(0.78, 0.42, 0.28), stack + Vector3(side, 11.2, 0)), "clay")


func _window(at: Vector3, size: Vector2, lit: bool, shutters := true, blooms := false) -> void:
	if lit:
		S.box(yard, Vector3(size.x, size.y, 0.2), LIT, at, 0.8)
	else:
		_part(Vector3(size.x, size.y, 0.2), GLASS, at, "eye")
		# The sky in the glass.
		_part(Vector3(0.9, size.y * 0.75, 0.05), GLASS.lightened(0.4), at + Vector3(-size.x * 0.2, 0, -0.13), "eye").rotation.z = -0.45
	for side in [-1.0, 1.0]:
		var drape := _part(Vector3(size.x * 0.2, size.y, 0.1), Color(0.98, 0.93, 0.84), at + Vector3(side * size.x * 0.4, 0, -0.16), "cloth")
		drape.rotation.z = side * 0.05
		_part(Vector3(0.7, size.y + 1.2, 0.7), TRIM, at + Vector3(side * (size.x + 0.6) / 2.0, 0, -0.2))
		_part(Vector3(size.x + 1.4, 0.7, 0.7), TRIM, at + Vector3(0, side * (size.y + 0.6) / 2.0, -0.2))
		if shutters:
			var spot := at + Vector3(side * (size.x / 2.0 + 2.2), 0, -0.25)
			_part(Vector3(2.6, size.y + 0.8, 0.4), SHUTTER, spot)
			for i in int(size.y / 1.1):
				_part(Vector3(1.9, 0.5, 0.25), SHUTTER.lightened(0.14), spot + Vector3(0, -size.y / 2.0 + 0.7 + i * 1.1, -0.2)).rotation.x = 0.5
	_part(Vector3(0.35, size.y, 0.35), TRIM, at + Vector3(0, 0, -0.25))
	_part(Vector3(size.x, 0.35, 0.35), TRIM, at + Vector3(0, size.y * 0.12, -0.25))
	_part(Vector3(size.x + 2.4, 0.6, 1.5), TRIM, at + Vector3(0, -size.y / 2.0 - 0.9, -0.6))
	_snow(Vector3(size.x + 2.3, 0.35, 1.4), at + Vector3(0, -size.y / 2.0 - 0.45, -0.7))
	if blooms:
		_bloom_box(at + Vector3(0, -size.y / 2.0 - 0.6, -1.3), size.x + 1.0)


## A box of whatever is in season. `top` is the middle of its rim.
func _bloom_box(top: Vector3, wide: float, deep := 1.8) -> void:
	_part(Vector3(wide, 1.3, deep), BOARD.darkened(0.15), top - Vector3(0, 0.65, 0), "wood")
	var colors: Array = BLOOMS[yard.season]
	for i in int(wide / 0.9):
		var at := top + Vector3(-wide / 2.0 + 0.5 + i * 0.9, 0.15, _dice.randf_range(-0.3, 0.3))
		S.dress(S.ball(yard, Vector3(1.1, 0.8, 1.0), Color(0.24, 0.52, 0.2), at), "plant")
		S.dress(S.ball(yard, Vector3.ONE * _dice.randf_range(0.5, 0.75), colors[i % 2], at + Vector3(0, 0.5, -0.15)), "petal")


func _openings() -> void:
	# Under the balcony, and beside it.
	_window(Vector3(18, 9.5, FACE - 0.3), Vector2(8, 8), true)
	_window(Vector3(46, 9.5, FACE - 0.3), Vector2(8, 8), false)
	_window(Vector3(17, 26.5, FACE - 0.3), Vector2(6, 9), false, true, true)
	_window(Vector3(63, 28.0, FACE - 0.3), Vector2(8, 9), true, true, true)
	for x in [15.0, 30.0, 46.0, 62.0]:
		_window(Vector3(x, 44.0, FACE - 0.3), Vector2(7, 8), x in [30.0, 62.0], true, x in [15.0, 46.0])
	# The back door. It stays shut.
	var door := Vector3(32, 0, FACE - 0.4)
	_part(Vector3(9.4, 15, 0.8), TRIM, door + Vector3(0, 7.5, 0))
	_part(Vector3(7.6, 13.6, 0.9), Color(0.72, 0.2, 0.18), door + Vector3(0, 7.0, -0.15))
	for x in [-1.7, 1.7]:
		_part(Vector3(2.5, 4.6, 0.3), Color(0.6, 0.15, 0.14), door + Vector3(x, 4.0, -0.6))
		S.box(yard, Vector3(2.5, 4.4, 0.3), LIT, door + Vector3(x, 10.4, -0.6), 0.8)
	S.dress(S.ball(yard, Vector3.ONE * 0.9, Color(0.95, 0.75, 0.3), door + Vector3(3.0, 6.6, -0.9)), "metal")
	_part(Vector3(8, 1.1, 4.2), Color(0.62, 0.6, 0.57), Vector3(32, 0.55, FACE - 2.4), "stone")
	yard._hurdle(Vector3(8, 1.1, 4.2), Vector3(32, 0, FACE - 2.4))
	_part(Vector3(5.4, 0.12, 2.6), Color(0.5, 0.36, 0.2), Vector3(32, 1.16, FACE - 2.6), "fur")
	# The glass doors on to the balcony, curtains drawn.
	var glass := Vector3(32, 18, FACE - 0.4)
	_part(Vector3(13.6, 11.4, 0.7), TRIM, glass + Vector3(0, 5.7, 0))
	for x in [-3.1, 3.1]:
		S.box(yard, Vector3(5.5, 10.2, 0.3), LIT, glass + Vector3(x, 5.5, -0.35), 0.8)
		for i in 5:
			_part(Vector3(0.95, 9.8, 0.2), Color(0.97, 0.88, 0.74).darkened(0.08 * (i % 2)), glass + Vector3(x - 2.1 + i * 1.05, 5.5, -0.55), "cloth")
		_part(Vector3(5.5, 0.4, 0.5), TRIM, glass + Vector3(x, 3.2, -0.7))
		S.dress(S.rod(yard, glass + Vector3(signf(x) * 0.7, 4.6, -0.9), glass + Vector3(signf(x) * 0.7, 6.6, -0.9), 0.18, Color(0.95, 0.75, 0.3)), "metal")
	for x in [22.6, 41.4]:
		_lamp(Vector3(x, 25.5, FACE - 1.0))
	for x in [25.5, 38.5]:
		_lamp(Vector3(x, 11.0, FACE - 1.0))


func _lamp(at: Vector3) -> void:
	_part(Vector3(0.8, 1.6, 1.0), Color(0.13, 0.13, 0.15), at + Vector3(0, 0, 0.4), "metal")
	S.ball(yard, Vector3(1.0, 1.5, 1.0), Color(1.0, 0.82, 0.5), at - Vector3(0, 0.2, 0.5), 1.4)
	S.dress(S.cylinder(yard, 1.0, 0.5, Color(0.13, 0.13, 0.15), at + Vector3(0, 0.75, -0.5), 0.0, 0.3), "metal")


## A rail low enough to jump over, which the camera looks through.
func _rail(from: Vector3, to: Vector3) -> void:
	var span := to - from
	var long := span.length()
	var middle := (from + to) / 2.0
	var turn := atan2(-span.z, span.x)
	var shape := BoxShape3D.new()
	shape.size = Vector3(long, 1.7, 0.5)
	S.solid(yard, shape, middle + Vector3(0, 0.85, 0), 8).rotation.y = turn
	yard.add_height({"at": Vector2(middle.x, middle.z), "turn": turn, "half": Vector2(long, 0.5) / 2.0, "from": from.y + 1.7, "to": from.y + 1.7, "bottom": from.y})
	_part(Vector3(long, 0.3, 0.7), TRIM, middle + Vector3(0, 1.7, 0)).rotation.y = turn
	_part(Vector3(long, 0.25, 0.4), TRIM, middle + Vector3(0, 0.3, 0)).rotation.y = turn
	var count := int(long / 1.3)
	for i in count + 1:
		var at := from.lerp(to, float(i) / count)
		var thick := 0.65 if i % 6 == 0 or i == count else 0.28
		_part(Vector3(thick, 2.2 if thick > 0.5 else 1.5, thick), TRIM, at + Vector3(0, 1.1 if thick > 0.5 else 0.95, 0))
	_snow(Vector3(long, 0.2, 0.75) if absf(span.x) > absf(span.z) else Vector3(0.75, 0.2, long), middle + Vector3(0, 1.93, 0))


func _balcony() -> void:
	heights._deck(Vector3(EAST - WEST, 1.0, 16), DECK)
	for i in 10:
		_part(Vector3(EAST - WEST, 0.5, 1.54), yard._snowy(BOARD.darkened(0.07 * (i % 3)), 0.4), Vector3(DECK.x, 17.75, FRONT + 0.8 + i * 1.6), "wood")
	_part(Vector3(EAST - WEST + 0.6, 1.5, 0.6), TRIM, Vector3(DECK.x, 17.2, FRONT - 0.1))
	for x in [WEST, EAST]:
		_part(Vector3(0.6, 1.5, 16), TRIM, Vector3(x, 17.2, DECK.z))
	for i in 7:
		_part(Vector3(0.7, 1.0, 15.6), BOARD.darkened(0.3), Vector3(WEST + 3.0 + i * 6.3, 17.0, DECK.z), "wood")
	for x in [24.0, 40.0, 53.0]:
		_part(Vector3(1.5, 17, 1.5), TRIM, Vector3(x, 8.5, FRONT + 1.2))
		_part(Vector3(2.3, 1.2, 2.3), TRIM.darkened(0.08), Vector3(x, 0.6, FRONT + 1.2))
		for side in [-1.0, 1.0]:
			if x + side * 3.0 < EAST:
				S.dress(S.rod(yard, Vector3(x, 13.4, FRONT + 1.2), Vector3(x + side * 3.2, 16.8, FRONT + 1.2), 0.4, TRIM), "paint")
		yard._post(0.95, 16.5, Vector3(x, 0, FRONT + 1.2))
	# Flagstones in its shade.
	_part(Vector3(44, 0.1, 15), Color(0.52, 0.5, 0.47), Vector3(DECK.x, 0.05, DECK.z), "stone")
	for i in 11:
		for k in 4:
			_part(Vector3(3.6, 0.1, 3.3), Color(0.72, 0.68, 0.62).darkened(_dice.randf_range(0.0, 0.16)), Vector3(WEST + 2.0 + i * 4.0, 0.08, FRONT + 2.6 + k * 3.7), "stone")
	# Ivy up a lattice at the west end.
	var lattice := Vector3(15, 18, FRONT + 0.5)
	heights._deck(Vector3(9, 18, 1.0), lattice)
	for i in 6:
		_part(Vector3(0.4, 17, 0.4), BOARD, Vector3(11.0 + i * 1.6, 8.5, FRONT + 0.25), "wood")
	for i in 9:
		_part(Vector3(8.6, 0.4, 0.4), BOARD.darkened(0.1), Vector3(15, 1.0 + i * 1.95, FRONT + 0.4), "wood")
	_part(Vector3(8.8, 17, 0.3), BOARD.darkened(0.4), Vector3(15, 8.5, FRONT + 0.8), "wood")
	heights._ivy(Vector3(15, 0, FRONT - 0.05), Vector3.FORWARD, 7.0, 18.0)
	_rail(Vector3(19.8, 18, FRONT + 0.3), Vector3(EAST - 0.3, 18, FRONT + 0.3))
	_rail(Vector3(WEST + 0.3, 18, FRONT + 0.3), Vector3(WEST + 0.3, 18, FACE - 0.5))
	_rail(Vector3(EAST - 0.3, 18, FRONT + 0.3), Vector3(EAST - 0.3, 18, 92.4))
	yard.routes["balcony ivy"] = [Vector3(15, 0, 78), Vector3(15, 0, 82.6), Vector3(15, 18, 86.5)]
	for spot in [Vector3(14, 18, 88), Vector3(28, 18, 87.5), Vector3(43, 18, 90)]:
		yard.high.append(spot)
	yard.ledge_pots = [Vector3(13.5, 18, 96.5), Vector3(38, 18, 86.8), Vector3(48, 18, 87.0), Vector3(24, 18, 96.0)]


func _stairs() -> void:
	var low := Vector3(88, 0, 95.6)
	var top := Vector3(EAST - 0.3, 18, 95.6)
	# It ends just above the boards, so nobody trips on the edge.
	heights._ramp(low, Vector3(EAST - 0.6, 18.35, 95.6), 5.0, BOARD.darkened(0.25))
	var along := top - low
	for i in 30:
		var at := low + along * ((i + 0.5) / 30.0)
		_part(Vector3(1.35, 0.75, 5.2), yard._snowy(BOARD.lightened(0.06 * (i % 2)), 0.4), at - Vector3(0, 0.1, 0), "wood")
	for side in [-2.7, 2.7]:
		var lift := Vector3(0, 2.2, side)
		S.dress(S.rod(yard, low + lift, top + lift, 0.25, TRIM), "paint")
		S.dress(S.rod(yard, low + Vector3(0, -0.5, side), top + Vector3(0, -0.5, side), 0.45, TRIM), "paint")
		for i in 9:
			var foot := low + along * (i / 8.0) + Vector3(0, 0, side)
			_part(Vector3(0.5, 2.6, 0.5), TRIM, foot + Vector3(0, 1.1, 0))
			if i in [3, 5, 7]:
				_part(Vector3(1.0, foot.y, 1.0), TRIM.darkened(0.06), Vector3(foot.x, foot.y / 2.0, foot.z))
	yard.routes["balcony stairs"] = [low + Vector3(4, 0, 0), low + along * 0.5, Vector3(50, 18, 95.6)]


func _furniture() -> void:
	# A daybed, a table under a parasol, and plants in pots.
	heights._box(Vector3(8, 1.2, 3.6), Vector3(21, 19.2, 92.5), BOARD.darkened(0.1), "wood")
	_part(Vector3(7.7, 0.6, 3.3), Color(0.98, 0.94, 0.84), Vector3(21, 19.4, 92.5), "cloth")
	for i in 4:
		_part(Vector3(0.8, 0.62, 3.34), Color(0.25, 0.55, 0.75), Vector3(18.3 + i * 1.9, 19.41, 92.5), "cloth")
	S.dress(S.ball(yard, Vector3(1.6, 1.0, 2.8), Color(1.0, 0.72, 0.25), Vector3(18.2, 20.0, 92.5)), "cloth")
	var table := Vector3(33, 18, 90.5)
	S.dress(S.cylinder(yard, 2.4, 0.3, TRIM, table + Vector3(0, 1.75, 0)), "paint")
	S.dress(S.cylinder(yard, 0.4, 1.7, TRIM.darkened(0.15), table + Vector3(0, 0.85, 0)), "paint")
	heights._round(2.4, 1.9, table + Vector3(0, 1.9, 0))
	S.dress(S.rod(yard, table, table + Vector3(0, 8.6, 0), 0.16, TRIM), "paint")
	for i in 8:
		var a := i * TAU / 8.0
		var b := a + TAU / 8.0
		var cloth := SurfaceTool.new()
		cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
		for point in [Vector3(0, 8.8, 0), Vector3(cos(a) * 4.6, 7.0, sin(a) * 4.6), Vector3(cos(b) * 4.6, 7.0, sin(b) * 4.6),
				Vector3(0, 8.7, 0), Vector3(cos(b) * 4.6, 6.9, sin(b) * 4.6), Vector3(cos(a) * 4.6, 6.9, sin(a) * 4.6)]:
			cloth.add_vertex(point)
		cloth.generate_normals()
		S.dress(S.add(yard, cloth.commit(), [Color(0.95, 0.3, 0.25), Color(1.0, 0.96, 0.88)][i % 2], table), "cloth")
	S.dress(S.cylinder(yard, 0.4, 1.2, Color(1.0, 0.62, 0.15), table + Vector3(1.2, 2.5, 0.5), 0.0, 0.5), "plastic")
	for at in [Vector3(12.4, 18, 92.5), Vector3(26.0, 18, 98.0)]:
		S.dress(S.cylinder(yard, 1.0, 1.9, Color(0.82, 0.44, 0.27), at + Vector3(0, 0.95, 0), 0.0, 1.35), "clay")
		heights._round(1.3, 1.9, at + Vector3(0, 1.9, 0))
		for k in 3:
			S.dress(S.ball(yard, Vector3.ONE * (2.9 - k * 0.7), yard._snowy(Color(0.2, 0.48, 0.22).lightened(k * 0.06), 0.6), at + Vector3(0, 2.9 + k * 1.7, 0)), "plant")
	# Up to the awning: two boxes, a planter, and two shelves on the wall.
	var crate := BOARD.lightened(0.1)
	var way := [Vector3(47, 18, 92.5)]
	for step in [[Vector3(51, 20, 88.0), 2.0], [Vector3(49.5, 22, 91.8), 4.0], [Vector3(49.8, 24, 97.6), 0.0], [Vector3(45.8, 26, 97.6), 0.0], [Vector3(41.8, 28, 97.6), 0.0]]:
		var top: Vector3 = step[0]
		if step[1] > 0.0:
			heights._box(Vector3(3.8, step[1], 3.8), top, crate, "wood")
			for y in [0.25, step[1] - 0.25]:
				_part(Vector3(4.0, 0.4, 4.0), crate.darkened(0.25), Vector3(top.x, 18 + y, top.z), "wood")
		else:
			heights._box(Vector3(3.0, 0.5, 4.4), top, crate, "wood")
			S.dress(S.rod(yard, top + Vector3(0, -0.4, -1.2), Vector3(top.x, top.y - 2.2, FACE - 0.4), 0.2, Color(0.13, 0.13, 0.15)), "metal")
		way.append(top)
	var awning := Vector3(31.8, 30, 97.2)
	heights._deck(Vector3(15.6, 0.5, 5.6), awning)
	for i in 12:
		var tint := Color(0.95, 0.3, 0.25) if i % 2 == 0 else Color(1.0, 0.96, 0.88)
		_part(Vector3(1.3, 0.5, 5.6), tint, awning + Vector3(-7.15 + i * 1.3, -0.25, 0), "cloth")
		S.dress(S.ball(yard, Vector3(1.3, 1.5, 0.3), tint, awning + Vector3(-7.15 + i * 1.3, -0.6, -2.8)), "cloth")
	for x in [-7.0, 7.0]:
		S.dress(S.rod(yard, awning + Vector3(x, -0.4, -2.4), Vector3(awning.x + x, 26.5, FACE - 0.4), 0.2, TRIM), "metal")
	way.append(awning + Vector3(5.5, 0, 0))
	yard.routes["awning"] = way
	yard.high.append(awning + Vector3(-3, 0, 0))


# --- lights -----------------------------------------------------------------

func _bulb(at: Vector3) -> void:
	_bulbs[_hung % 4].append(at)
	_hung += 1


## A wire from one place to another with bulbs on it, sagging by `sag`.
func _string(from: Vector3, to: Vector3, sag := 0.0, gap := 1.5) -> void:
	var count := maxi(2, int(from.distance_to(to) / gap))
	var last := from
	for i in count + 1:
		var t := float(i) / count
		var at := from.lerp(to, t) - Vector3(0, sin(t * PI) * sag, 0)
		_bulb(at - Vector3(0, 0.3, 0))
		if i > 0:
			_wire(last, at)
		last = at


func _wire(from: Vector3, to: Vector3) -> void:
	var up := to - from
	var side := up.cross(Vector3.RIGHT if absf(up.normalized().x) < 0.9 else Vector3.UP).normalized()
	_wires.append(Transform3D(Basis(side, up, side.cross(up).normalized()), (from + to) / 2.0))


func _string_lights() -> void:
	var out := FACE - 4.1
	# Under the eaves, and down both corners.
	for i in 6:
		_string(Vector3(LEFT - 3.0 + i * 12.4, TALL - 0.9, out), Vector3(LEFT - 3.0 + (i + 1) * 12.4, TALL - 0.9, out), 1.5)
	for x in [LEFT, RIGHT]:
		_string(Vector3(x, TALL - 3.0, FACE - 0.9), Vector3(x, 4.0, FACE - 0.9), 0.0, 1.9)
	# Round the little roof windows.
	for x in [20.0, 56.0]:
		var peak := Vector3(x, TALL + 14.6, FACE - 2.4)
		for side in [-1.0, 1.0]:
			_string(peak, Vector3(x + side * 4.9, TALL + 9.7, FACE - 2.4), 0.0, 1.2)
	# Swags along the balcony, and down the stairs.
	for i in 5:
		_string(Vector3(20.0 + i * 6.7, 17.5, FRONT - 0.6), Vector3(26.7 + i * 6.7, 17.5, FRONT - 0.6), 1.0, 1.1)
	_string(Vector3(53.7, 19.9, 92.6), Vector3(88, 1.9, 92.6), 0.0, 2.0)
	# Overhead, from the wall to two poles at the front of the balcony.
	for x in [WEST + 0.3, EAST - 0.3]:
		S.dress(S.rod(yard, Vector3(x, 18, FRONT + 0.3), Vector3(x, 28, FRONT + 0.3), 0.3, TRIM), "paint")
		S.dress(S.ball(yard, Vector3.ONE * 0.9, Color(0.95, 0.75, 0.3), Vector3(x, 28.2, FRONT + 0.3)), "metal")
		_string(Vector3(x, 27.8, FRONT + 0.3), Vector3(MIDDLE - 6.0, 33.4, FACE - 0.8), 2.2, 1.7)
	# And from the house over to the tree.
	_string(Vector3(WEST + 0.3, 27.8, FRONT + 0.3), Vector3(-11.5, 17.0, 84.0), 2.0, 1.7)
	var bulb := SphereMesh.new()
	bulb.radius = 0.34
	bulb.height = 0.85
	bulb.radial_segments = 10
	bulb.rings = 6
	var warm := Color(1.0, 0.78, 0.38)
	var tints := [warm, BLOOMS[yard.season][0], warm, BLOOMS[yard.season][1]]
	if yard.season == "winter":
		tints = [Color(1.0, 0.2, 0.15), Color(0.25, 0.9, 0.3), Color(0.25, 0.55, 1.0), Color(1.0, 0.8, 0.15)]
	for i in 4:
		_copies(bulb, _bulbs[i].map(func(at: Vector3) -> Transform3D: return Transform3D(Basis(), at)), S.material(tints[i], 1.3))
	var wire := CylinderMesh.new()
	wire.top_radius = 0.07
	wire.bottom_radius = 0.07
	wire.height = 1.0
	wire.radial_segments = 5
	wire.rings = 0
	_copies(wire, _wires, S.material(Color(0.1, 0.16, 0.14), 0.0))


func _copies(mesh: Mesh, places: Array, paint: Material) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yard.add_child(node)


# --- the tree ---------------------------------------------------------------

## A big old tree beside the house, with boughs to climb. In winter it is a fir
## dressed for Christmas.
func _tree(at: Vector3) -> void:
	var bark := Color(0.4, 0.27, 0.18)
	S.dress(S.cylinder(yard, 2.5, 19.0, bark, at + Vector3(0, 9.5, 0), 0.0, 1.5), "bark")
	yard._post(2.0, 19.0, at)
	for i in 7:
		var a := i * TAU / 7.0
		S.dress(S.rod(yard, at + Vector3(cos(a) * 1.6, 1.3, sin(a) * 1.6), at + Vector3(cos(a) * 4.2, -0.15, sin(a) * 4.2), 0.75, bark, 0.2), "bark")
	# Sawn boughs wind up the trunk, each a jump above the last.
	var way := []
	for i in 6:
		var angle := -2.2 + i * deg_to_rad(62.0)
		var out := Vector3(cos(angle), 0, sin(angle))
		var top := at + out * 4.6 + Vector3(0, 2.0 + i * 2.0, 0)
		if i == 0:
			way.append(at + out * 9.0)
		S.dress(S.rod(yard, at + out * 1.4 + Vector3(0, top.y - 1.7, 0), top - Vector3(0, 0.4, 0), 0.5, bark, 0.3), "bark")
		S.dress(S.cylinder(yard, 2.1, 0.45, yard._snowy(bark.lightened(0.28), 0.6), top - Vector3(0, 0.22, 0)), "wood")
		heights._round(2.1, 0.45, top)
		way.append(top)
	yard.routes["house tree"] = way
	yard.high.append(way[-1])
	if yard.season == "winter":
		_fir(at)
		return
	var greens := {"spring": [Color(0.42, 0.7, 0.3), Color(0.52, 0.78, 0.36)], "summer": [Color(0.24, 0.52, 0.2), Color(0.32, 0.6, 0.24)], "autumn": [Color(0.94, 0.48, 0.12), Color(0.98, 0.68, 0.16)]}
	var leaves: Array = greens[yard.season]
	var fruit: Color = {"spring": Color(1.0, 0.82, 0.9), "summer": Color(0.9, 0.15, 0.14), "autumn": Color(0.75, 0.16, 0.12)}[yard.season]
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		S.dress(S.rod(yard, at + Vector3(0, 16.0, 0), at + Vector3(cos(a) * 7.0, 23.0, sin(a) * 7.0), 0.9, bark, 0.35), "bark")
	for i in 17:
		var a := i * 2.4
		var r := sqrt(i) * 2.3
		var puff := at + Vector3(cos(a) * r, 29.5 - r * 0.55 + (i % 3) * 0.9, sin(a) * r)
		S.dress(S.ball(yard, Vector3(9.0, 7.0, 9.0), leaves[i % 2], puff), "canopy")
		for k in 2:
			var b := a + (k - 0.5) * 1.1
			S.dress(S.ball(yard, Vector3.ONE * 0.95, fruit, puff + Vector3(cos(b) * 4.0, -1.5 - k * 0.5, sin(b) * 4.0)), "paint")
	# Lights round the bottom of the leaves and up the trunk.
	for i in 40:
		var a := i * TAU / 40.0
		_bulb(at + Vector3(cos(a) * 11.2, 21.6 + sin(a * 5.0) * 0.9, sin(a) * 11.2))
	_wind(at, 2.0, 18.0, 2.55, 1.75, 4.0, 60)
	# A tire swing.
	var hang := at + Vector3(-7.5, 0, -4.5)
	for side in [-0.5, 0.5]:
		S.dress(S.rod(yard, hang + Vector3(side, 5.4, 0), hang + Vector3(side * 0.6, 23.0, 0), 0.12, Color(0.8, 0.66, 0.42)), "cloth")
	for i in 14:
		var a := i * TAU / 14.0
		var b := (i + 1) * TAU / 14.0
		S.dress(S.rod(yard, hang + Vector3(cos(a) * 1.6, 3.9 + sin(a) * 1.6, 0), hang + Vector3(cos(b) * 1.6, 3.9 + sin(b) * 1.6, 0), 0.62, Color(0.14, 0.14, 0.16)), "plastic")


## Bulbs in a spiral round something, from `low` to `high`.
func _wind(at: Vector3, low: float, high: float, wide: float, narrow: float, turns: float, count: int) -> void:
	for i in count:
		var t := float(i) / count
		var a := t * turns * TAU
		_bulb(at + Vector3(cos(a) * lerpf(wide, narrow, t), lerpf(low, high, t), sin(a) * lerpf(wide, narrow, t)))


func _fir(at: Vector3) -> void:
	var green := Color(0.13, 0.36, 0.22)
	for i in 5:
		var wide := 10.5 - i * 1.9
		var foot := 15.5 + i * 4.6
		S.dress(S.cylinder(yard, wide, 7.6, green.lightened(i * 0.03), at + Vector3(0, foot + 3.8, 0), 0.0, 0.5), "canopy")
		for k in 14:
			var a := k * TAU / 14.0 + i * 0.2
			# Snow on the tips of the branches.
			S.dress(S.ball(yard, Vector3(wide * 0.42, 1.1, wide * 0.42), Color(0.95, 0.97, 1.0), at + Vector3(cos(a) * wide * 0.92, foot + 0.35, sin(a) * wide * 0.92)), "sand")
		_wind(at, foot + 1.0, foot + 5.0, wide * 0.93, wide * 0.5, 1.6, 34 - i * 4)
		for k in 7:
			var a := k * TAU / 7.0 + i * 0.5
			S.dress(S.ball(yard, Vector3.ONE * 1.4, [Color(0.9, 0.15, 0.18), Color(1.0, 0.78, 0.25), Color(0.3, 0.55, 0.95)][(k + i) % 3], at + Vector3(cos(a) * wide * 0.8, foot + 1.9, sin(a) * wide * 0.8)), "metal")
	var tip := at + Vector3(0, 43.0, 0)
	for i in 5:
		var a := PI / 2.0 + i * TAU / 5.0
		S.rod(yard, tip, tip + Vector3(cos(a) * 2.4, sin(a) * 2.4, 0), 0.85, Color(1.0, 0.85, 0.3), 0.04)
	_wind(at, 2.0, 15.0, 2.55, 1.85, 3.0, 40)
