extends RefCounted
## Every character is built from code. Models face -Z and stand on y = 0.
## Moving parts are listed in metadata: "legs", "wings", "arms".

const S = preload("res://scripts/shapes.gd")

const BLACK := Color(0.08, 0.07, 0.09)
const WHITE := Color(0.97, 0.97, 0.95)
const WING := Color(0.85, 0.93, 1.0, 0.55)


static func _root() -> Node3D:
	var root := Node3D.new()
	root.set_meta("legs", [])
	root.set_meta("wings", [])
	root.set_meta("arms", [])
	return root


static func _eyes(parent: Node3D, pos: Vector3, spread: float, size: float, iris := BLACK) -> void:
	for side in [-1.0, 1.0]:
		var at := pos + Vector3(side * spread, 0, 0)
		S.ball(parent, Vector3.ONE * size, WHITE, at)
		S.ball(parent, Vector3.ONE * size * 0.55, iris, at + Vector3(side * size * 0.06, 0, -size * 0.36))
		S.ball(parent, Vector3.ONE * size * 0.18, WHITE, at + Vector3(size * 0.08, size * 0.12, -size * 0.58), 0.6)


static func _antennae(parent: Node3D, base: Vector3, color: Color, length := 0.6) -> void:
	for side in [-1.0, 1.0]:
		var a := base + Vector3(side * 0.15, 0, 0)
		var b := a + Vector3(side * 0.25, length * 0.75, -length * 0.5)
		S.rod(parent, a, b, 0.035, color)
		S.ball(parent, Vector3.ONE * 0.13, color, b)


static func _legs(root: Node3D, count: int, y: float, spread: float, length: float, color: Color, thick := 0.08) -> void:
	var per_side := count / 2
	for side in [-1.0, 1.0]:
		for i in per_side:
			var z := lerpf(-length, length, float(i) / maxf(1.0, per_side - 1))
			var leg := S.pivot(root, Vector3(side * spread * 0.55, y, z * 0.75))
			var knee := Vector3(side * spread * 0.55, 0.22, z * 0.25)
			# Hip joint, so legs never float beside a narrow body.
			S.rod(root, Vector3(0, y, z * 0.5), leg.position, thick, color)
			S.rod(leg, Vector3.ZERO, knee, thick, color)
			S.rod(leg, knee, Vector3(side * spread * 0.85, -y + 0.04, z * 0.45), thick * 0.8, color)
			root.get_meta("legs").append(leg)


static func _wing(root: Node3D, base: Vector3, size: Vector3, side: float, color: Color) -> void:
	var joint := S.pivot(root, base + Vector3(side * 0.1, 0, 0))
	joint.set_meta("side", side)
	S.ball(joint, size, color, Vector3(side * size.x * 0.5, 0, size.z * 0.15))
	root.get_meta("wings").append(joint)


static func bug(id: String) -> Node3D:
	var root := _root()
	match id:
		"rhino":
			var shell := Color(0.38, 0.22, 0.14)
			S.ball(root, Vector3(1.5, 1.15, 1.75), shell, Vector3(0, 0.85, 0.3))
			S.box(root, Vector3(0.05, 0.05, 1.4), BLACK, Vector3(0, 1.43, 0.35))
			S.ball(root, Vector3(1.15, 0.85, 0.8), shell.darkened(0.15), Vector3(0, 0.8, -0.55))
			S.ball(root, Vector3(0.75, 0.6, 0.6), shell.darkened(0.35), Vector3(0, 0.75, -1.0))
			S.rod(root, Vector3(0, 0.85, -1.2), Vector3(0, 1.35, -1.75), 0.19, Color(0.9, 0.82, 0.62), 0.1)
			S.rod(root, Vector3(0, 1.35, -1.75), Vector3(0, 1.95, -1.65), 0.1, Color(0.9, 0.82, 0.62), 0.02)
			S.rod(root, Vector3(0, 1.15, -0.65), Vector3(0, 1.6, -0.9), 0.11, Color(0.9, 0.82, 0.62), 0.02)
			_eyes(root, Vector3(0, 0.92, -1.22), 0.27, 0.22)
			_legs(root, 6, 0.55, 0.9, 0.9, BLACK, 0.11)
		"goliath":
			var body := Color(0.2, 0.24, 0.5)
			S.ball(root, Vector3(1.65, 1.15, 1.7), body, Vector3(0, 0.88, 0.3))
			for x in [-0.42, -0.14, 0.14, 0.42]:
				S.ball(root, Vector3(0.1, 0.09, 1.3), WHITE, Vector3(x, 1.43 - absf(x) * 0.22, 0.28))
			S.ball(root, Vector3(1.3, 0.95, 0.75), WHITE, Vector3(0, 0.9, -0.55))
			for x in [-0.28, 0.0, 0.28]:
				S.ball(root, Vector3(0.13, 0.12, 0.7), BLACK, Vector3(x, 1.34 - absf(x) * 0.2, -0.55))
			S.ball(root, Vector3(0.7, 0.6, 0.55), body.darkened(0.3), Vector3(0, 0.75, -1.05))
			for side in [-1.0, 1.0]:
				S.rod(root, Vector3(side * 0.18, 0.75, -1.25), Vector3(side * 0.32, 0.95, -1.55), 0.09, WHITE, 0.04)
			_eyes(root, Vector3(0, 0.9, -1.28), 0.24, 0.22)
			_legs(root, 6, 0.55, 1.0, 0.9, BLACK, 0.12)
		"rolypoly":
			var plate := Color(0.47, 0.52, 0.62)
			var curve := [0.75, 0.98, 1.1, 1.1, 0.98, 0.75]
			for i in curve.size():
				var h: float = curve[i]
				S.ball(root, Vector3(h * 1.4, h, 0.52), plate.lightened(0.08 * (i % 2)), Vector3(0, 0.35 + h * 0.4, -0.75 + i * 0.32))
			S.ball(root, Vector3(0.72, 0.58, 0.5), plate.darkened(0.2), Vector3(0, 0.6, -1.08))
			_eyes(root, Vector3(0, 0.76, -1.26), 0.2, 0.24)
			_antennae(root, Vector3(0, 0.85, -1.15), plate.darkened(0.35), 0.5)
			_legs(root, 10, 0.32, 0.75, 0.9, plate.darkened(0.4), 0.06)
		"stag":
			var body := Color(0.42, 0.1, 0.12)
			S.ball(root, Vector3(1.1, 0.8, 1.45), body, Vector3(0, 0.75, 0.35))
			S.box(root, Vector3(0.04, 0.04, 1.1), BLACK, Vector3(0, 1.14, 0.4))
			S.ball(root, Vector3(0.9, 0.65, 0.6), body.darkened(0.2), Vector3(0, 0.75, -0.5))
			S.ball(root, Vector3(0.75, 0.52, 0.55), BLACK.lightened(0.1), Vector3(0, 0.75, -0.92))
			for side in [-1.0, 1.0]:
				var jaw := S.pivot(root, Vector3(side * 0.22, 0.75, -1.1))
				var tan := Color(0.75, 0.32, 0.15)
				S.rod(jaw, Vector3.ZERO, Vector3(side * 0.38, 0.1, -0.5), 0.11, tan, 0.08)
				S.rod(jaw, Vector3(side * 0.38, 0.1, -0.5), Vector3(side * 0.05, 0.15, -0.95), 0.08, tan, 0.02)
				S.rod(jaw, Vector3(side * 0.3, 0.1, -0.52), Vector3(0, 0.1, -0.6), 0.05, tan, 0.01)
				root.get_meta("arms").append(jaw)
			_eyes(root, Vector3(0, 0.95, -1.08), 0.25, 0.22)
			_legs(root, 6, 0.5, 0.85, 0.8, BLACK, 0.09)
		"mantis":
			var green := Color(0.36, 0.78, 0.25)
			S.ball(root, Vector3(0.6, 0.48, 1.35), green, Vector3(0, 0.75, 0.55))
			S.ball(root, Vector3(0.35, 0.08, 1.1), green.lightened(0.25), Vector3(0, 0.98, 0.65))
			S.rod(root, Vector3(0, 0.75, -0.05), Vector3(0, 1.55, -0.4), 0.18, green.darkened(0.08), 0.14)
			var head := S.pivot(root, Vector3(0, 1.72, -0.48))
			S.ball(head, Vector3(0.62, 0.38, 0.38), green, Vector3.ZERO)
			S.ball(head, Vector3(0.22, 0.2, 0.25), green.darkened(0.2), Vector3(0, -0.18, -0.1))
			_eyes(head, Vector3(0, 0.06, -0.1), 0.27, 0.25, Color(0.5, 0.1, 0.1))
			_antennae(head, Vector3(0, 0.18, 0), green.darkened(0.3), 0.65)
			for side in [-1.0, 1.0]:
				var arm := S.pivot(root, Vector3(side * 0.22, 1.35, -0.32))
				var elbow := Vector3(side * 0.28, -0.3, -0.38)
				S.rod(arm, Vector3.ZERO, elbow, 0.09, green)
				var wrist := elbow + Vector3(0, 0.55, -0.22)
				S.rod(arm, elbow, wrist, 0.1, green.lightened(0.1), 0.07)
				S.rod(arm, wrist, wrist + Vector3(-side * 0.06, -0.48, -0.36), 0.075, Color(0.9, 0.95, 0.7), 0.01)
				root.get_meta("arms").append(arm)
			_legs(root, 4, 0.65, 0.75, 0.7, green.darkened(0.2), 0.06)
		"hornet":
			var gold := Color(1.0, 0.68, 0.08)
			S.ball(root, Vector3(0.7, 0.65, 0.7), Color(0.35, 0.16, 0.08), Vector3(0, 1.15, -0.15))
			var widths := [0.6, 0.78, 0.72, 0.5]
			for i in widths.size():
				var w: float = widths[i]
				S.ball(root, Vector3(w, w * 0.92, 0.36), gold if i % 2 == 0 else BLACK, Vector3(0, 1.02 - i * 0.04, 0.35 + i * 0.25))
			S.rod(root, Vector3(0, 0.88, 1.15), Vector3(0, 0.75, 1.6), 0.12, BLACK, 0.01)
			S.ball(root, Vector3(0.6, 0.55, 0.45), gold, Vector3(0, 1.2, -0.62))
			_eyes(root, Vector3(0, 1.27, -0.82), 0.18, 0.24, Color(0.4, 0.05, 0.05))
			for side in [-1.0, 1.0]:
				S.rod(root, Vector3(side * 0.1, 1.45, -0.65), Vector3(side * 0.45, 1.62, -1.05), 0.03, BLACK)
				S.rod(root, Vector3(side * 0.12, 1.04, -0.82), Vector3(side * 0.04, 0.9, -0.98), 0.06, BLACK, 0.01)
				_wing(root, Vector3(0, 1.48, 0.0), Vector3(1.15, 0.04, 0.5), side, WING)
			_legs(root, 6, 0.72, 0.65, 0.5, BLACK, 0.055)
		"ladybug":
			var red := Color(0.92, 0.12, 0.1)
			S.ball(root, Vector3(1.4, 1.05, 1.45), red, Vector3(0, 0.75, 0.2))
			S.box(root, Vector3(0.05, 0.06, 1.15), BLACK, Vector3(0, 1.27, 0.22))
			for spot in [Vector3(0.4, 1.17, -0.1), Vector3(0.44, 1.12, 0.52), Vector3(0.18, 1.2, 0.75), Vector3(0.62, 0.95, 0.2)]:
				for side in [-1.0, 1.0]:
					S.ball(root, Vector3(0.27, 0.13, 0.27), BLACK, Vector3(spot.x * side, spot.y, spot.z))
			S.ball(root, Vector3(0.82, 0.66, 0.6), BLACK, Vector3(0, 0.7, -0.6))
			for side in [-1.0, 1.0]:
				S.ball(root, Vector3(0.24, 0.18, 0.1), WHITE, Vector3(side * 0.27, 0.9, -0.82))
			_eyes(root, Vector3(0, 0.77, -0.9), 0.17, 0.24)
			_antennae(root, Vector3(0, 0.98, -0.65), BLACK, 0.5)
			_legs(root, 6, 0.38, 0.75, 0.6, BLACK, 0.07)
		"honeybee":
			var honey := Color(1.0, 0.8, 0.15)
			S.ball(root, Vector3(0.9, 0.85, 0.75), honey.darkened(0.25), Vector3(0, 1.05, -0.1))
			var widths := [0.82, 0.96, 0.86, 0.55]
			for i in widths.size():
				var w: float = widths[i]
				S.ball(root, Vector3(w, w * 0.92, 0.36), honey if i % 2 == 0 else BLACK, Vector3(0, 0.98, 0.35 + i * 0.22))
			S.rod(root, Vector3(0, 0.95, 1.05), Vector3(0, 0.9, 1.3), 0.06, BLACK, 0.01)
			S.ball(root, Vector3(0.72, 0.65, 0.55), honey, Vector3(0, 1.1, -0.6))
			_eyes(root, Vector3(0, 1.18, -0.85), 0.2, 0.27)
			_antennae(root, Vector3(0, 1.38, -0.65), BLACK, 0.45)
			for side in [-1.0, 1.0]:
				_wing(root, Vector3(0, 1.45, 0.0), Vector3(0.95, 0.04, 0.55), side, WING)
			_legs(root, 6, 0.6, 0.6, 0.5, BLACK, 0.06)
		"luna":
			var mint := Color(0.7, 0.98, 0.75)
			S.ball(root, Vector3(0.6, 0.6, 1.15), WHITE, Vector3(0, 1.0, 0.25))
			S.ball(root, Vector3(0.62, 0.6, 0.55), WHITE, Vector3(0, 1.15, -0.45))
			_eyes(root, Vector3(0, 1.2, -0.68), 0.17, 0.23, Color(0.15, 0.2, 0.4))
			for side in [-1.0, 1.0]:
				S.rod(root, Vector3(side * 0.12, 1.38, -0.5), Vector3(side * 0.55, 1.9, -0.75), 0.05, Color(0.9, 0.8, 0.45), 0.09)
				_wing(root, Vector3(0, 1.2, -0.15), Vector3(1.5, 0.05, 1.05), side, Color(mint, 0.92))
				_wing(root, Vector3(0, 1.1, 0.55), Vector3(0.9, 0.05, 0.9), side, Color(mint.darkened(0.08), 0.92))
				var joint: Node3D = root.get_meta("wings")[-1]
				S.ball(joint, Vector3(0.22, 0.04, 0.85), mint, Vector3(side * 0.55, 0, 0.7))
				var front: Node3D = root.get_meta("wings")[-2]
				S.ball(front, Vector3(0.28, 0.07, 0.28), Color(0.95, 0.75, 0.35), Vector3(side * 0.85, 0.01, 0.1), 0.4)
			_legs(root, 6, 0.65, 0.55, 0.45, Color(0.6, 0.45, 0.5), 0.05)
		"firefly":
			var shell := Color(0.22, 0.17, 0.2)
			S.ball(root, Vector3(0.62, 0.52, 0.85), shell, Vector3(0, 1.15, 0.05))
			S.ball(root, Vector3(0.58, 0.52, 0.65), Color(1.0, 0.95, 0.35), Vector3(0, 1.02, 0.7), 2.2)
			S.ball(root, Vector3(0.62, 0.4, 0.4), Color(0.95, 0.4, 0.15), Vector3(0, 1.25, -0.42))
			S.ball(root, Vector3(0.48, 0.44, 0.4), shell, Vector3(0, 1.22, -0.68))
			_eyes(root, Vector3(0, 1.28, -0.85), 0.16, 0.22)
			_antennae(root, Vector3(0, 1.4, -0.72), shell, 0.55)
			for side in [-1.0, 1.0]:
				_wing(root, Vector3(0, 1.42, 0.05), Vector3(0.95, 0.04, 0.45), side, WING)
			_legs(root, 6, 0.8, 0.45, 0.4, shell, 0.045)
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.9, 0.4)
			light.light_energy = 1.4
			light.omni_range = 5.0
			light.position = Vector3(0, 1.0, 0.8)
			root.add_child(light)
		"spider":
			var body := Color(0.28, 0.16, 0.38)
			S.ball(root, Vector3(1.05, 0.9, 1.1), body, Vector3(0, 0.95, 0.5))
			S.ball(root, Vector3(0.34, 0.14, 0.5), Color(0.95, 0.3, 0.55), Vector3(0, 1.39, 0.55), 0.3)
			S.ball(root, Vector3(0.75, 0.58, 0.7), body.lightened(0.12), Vector3(0, 0.8, -0.35))
			_eyes(root, Vector3(0, 0.95, -0.65), 0.15, 0.25)
			for side in [-1.0, 1.0]:
				S.ball(root, Vector3.ONE * 0.12, BLACK, Vector3(side * 0.3, 1.02, -0.55))
				S.rod(root, Vector3(side * 0.12, 0.68, -0.65), Vector3(side * 0.08, 0.45, -0.78), 0.07, WHITE, 0.01)
			_legs(root, 8, 0.75, 0.95, 0.75, body.darkened(0.25), 0.065)
		"dragonfly":
			var blue := Color(0.1, 0.68, 0.85)
			S.ball(root, Vector3(0.55, 0.52, 0.75), blue, Vector3(0, 1.25, -0.1))
			for i in 7:
				var w := 0.3 - i * 0.018
				S.ball(root, Vector3(w, w, 0.34), blue if i % 2 == 0 else Color(0.08, 0.3, 0.5), Vector3(0, 1.22, 0.38 + i * 0.25))
			S.ball(root, Vector3(0.6, 0.45, 0.4), blue.darkened(0.15), Vector3(0, 1.3, -0.6))
			_eyes(root, Vector3(0, 1.4, -0.74), 0.24, 0.34, Color(0.05, 0.3, 0.25))
			for side in [-1.0, 1.0]:
				_wing(root, Vector3(0, 1.52, -0.22), Vector3(1.5, 0.03, 0.36), side, WING)
				_wing(root, Vector3(0, 1.48, 0.2), Vector3(1.3, 0.03, 0.34), side, WING)
			_legs(root, 6, 0.9, 0.45, 0.35, Color(0.06, 0.2, 0.3), 0.04)
	return root


static func minion(id: String, color: Color, size: float) -> Node3D:
	var root := _root()
	var body := S.pivot(root)
	body.scale = Vector3.ONE * (size / 0.55)
	var dark := color.darkened(0.45)
	if id == "pod":
		S.ball(body, Vector3(0.8, 1.05, 0.8), color, Vector3(0, 0.55, 0))
		for i in 6:
			var a := TAU * i / 6.0
			S.rod(body, Vector3(cos(a) * 0.15, 0.95, sin(a) * 0.15), Vector3(cos(a) * 0.4, 1.2, sin(a) * 0.4), 0.09, Color(0.35, 0.65, 0.2), 0.01)
		S.ball(body, Vector3(0.2, 0.5, 0.1), Color(1.0, 0.9, 0.5), Vector3(0, 0.6, -0.38), 0.8)
		return root
	match id:
		"aphid":
			S.ball(body, Vector3(0.8, 0.75, 0.95), color, Vector3(0, 0.55, 0.15))
			S.ball(body, Vector3(0.48, 0.44, 0.44), color.darkened(0.12), Vector3(0, 0.55, -0.4))
			for side in [-1.0, 1.0]:
				S.rod(body, Vector3(side * 0.18, 0.75, 0.5), Vector3(side * 0.3, 1.05, 0.75), 0.04, dark)
		"grub", "tick":
			for i in 3:
				var w := 0.7 - absf(i - 1) * 0.12
				S.ball(body, Vector3(w, w * 0.85, 0.45), color if i != 1 else color.darkened(0.08), Vector3(0, 0.45, -0.1 + i * 0.28))
			S.ball(body, Vector3(0.42, 0.38, 0.36), dark.lightened(0.15), Vector3(0, 0.42, -0.45))
		"wasp":
			for i in 3:
				S.ball(body, Vector3(0.5 - i * 0.07, 0.46 - i * 0.07, 0.3), color if i != 1 else Color(0.1, 0.08, 0.08), Vector3(0, 0.9, 0.1 + i * 0.24))
			S.ball(body, Vector3(0.45, 0.42, 0.45), Color(0.15, 0.1, 0.08), Vector3(0, 0.95, -0.25))
			S.rod(body, Vector3(0, 0.86, 0.68), Vector3(0, 0.75, 1.0), 0.07, Color(0.1, 0.08, 0.08), 0.01)
			for side in [-1.0, 1.0]:
				_wing(root, Vector3(0, 1.22, -0.1), Vector3(0.8, 0.03, 0.34), side, WING)
		"icemite", "snowflea":
			S.ball(body, Vector3(0.75, 0.62, 0.8), color, Vector3(0, 0.5, 0.1))
			for i in 5:
				var a := TAU * i / 5.0
				S.rod(body, Vector3(0, 0.6, 0.1), Vector3(cos(a) * 0.4, 1.0, 0.1 + sin(a) * 0.4), 0.09, WHITE, 0.01)
			S.ball(body, Vector3(0.42, 0.38, 0.38), dark, Vector3(0, 0.45, -0.38))
		"golden":
			S.ball(body, Vector3(0.85, 0.65, 0.95), color, Vector3(0, 0.55, 0.15), 0.9)
			S.box(body, Vector3(0.04, 0.04, 0.6), dark, Vector3(0, 0.86, 0.15))
			S.ball(body, Vector3(0.45, 0.4, 0.4), dark, Vector3(0, 0.5, -0.4))
		"weevil":
			S.ball(body, Vector3(0.8, 0.72, 0.85), color, Vector3(0, 0.55, 0.2))
			S.ball(body, Vector3(0.62, 0.3, 0.62), color.darkened(0.35), Vector3(0, 0.88, 0.2))
			S.ball(body, Vector3(0.45, 0.42, 0.42), dark, Vector3(0, 0.5, -0.32))
			S.rod(body, Vector3(0, 0.48, -0.45), Vector3(0, 0.28, -0.9), 0.07, dark)
		"flea":
			S.ball(body, Vector3(0.45, 0.8, 0.75), color, Vector3(0, 0.62, 0.15))
			S.ball(body, Vector3(0.35, 0.38, 0.35), dark.lightened(0.1), Vector3(0, 0.72, -0.28))
		"leafcutter", "angryant":
			S.ball(body, Vector3(0.48, 0.44, 0.58), color, Vector3(0, 0.55, 0.42))
			S.ball(body, Vector3(0.26, 0.26, 0.34), dark, Vector3(0, 0.52, 0.02))
			S.ball(body, Vector3(0.48, 0.42, 0.44), color.darkened(0.15), Vector3(0, 0.56, -0.32))
			if id == "leafcutter":
				var leaf := S.ball(body, Vector3(0.08, 0.85, 0.7), Color(0.9, 0.55, 0.1), Vector3(0, 1.1, 0.15))
				leaf.rotation.x = -0.4
		"crawler":
			S.ball(body, Vector3(0.6, 0.45, 0.9), color, Vector3(0, 0.42, 0.1))
			for i in 8:
				var at := Vector3(sin(i * 2.4) * 0.25, 0.55, -0.2 + i * 0.09)
				S.rod(body, at, at + Vector3(sin(i * 5.1) * 0.3, 0.45, 0.25), 0.05, color.lightened(0.2), 0.01)
	_eyes(body, Vector3(0, 0.95 if id == "wasp" else (0.75 if id == "flea" else 0.6), -0.52), 0.13, 0.2)
	if id != "wasp":
		_legs(root, 6, 0.28 * size / 0.55, 0.55 * size / 0.55, 0.4 * size / 0.55, dark, 0.045)
	return root


## Bosses are big. Each has two nodes in metadata "weak" that glow.
static func boss(id: String) -> Node3D:
	var root := _root()
	var weak := []
	match id:
		"winter":
			var ice := Color(0.6, 0.82, 1.0)
			S.cylinder(root, 2.6, 4.2, Color(0.8, 0.9, 1.0, 0.8), Vector3(0, 2.6, 0), 0.15, 1.1)
			S.ball(root, Vector3(3.0, 2.6, 2.4), ice, Vector3(0, 5.2, 0))
			S.ball(root, Vector3(2.0, 2.0, 1.9), Color(0.9, 0.96, 1.0), Vector3(0, 7.2, -0.1))
			for side in [-1.0, 1.0]:
				S.ball(root, Vector3(0.38, 0.22, 0.2), Color(0.2, 0.8, 1.0), Vector3(side * 0.42, 7.35, -1.0), 3.0)
				var arm := S.pivot(root, Vector3(side * 1.5, 5.6, 0))
				S.rod(arm, Vector3.ZERO, Vector3(side * 1.7, -0.8, -0.6), 0.42, ice, 0.3)
				S.rod(arm, Vector3(side * 1.7, -0.8, -0.6), Vector3(side * 2.2, -0.2, -1.8), 0.3, ice, 0.02)
				root.get_meta("arms").append(arm)
			var crown := S.pivot(root, Vector3(0, 8.2, 0))
			for i in 7:
				var a := TAU * i / 7.0
				S.rod(crown, Vector3(cos(a) * 0.75, 0, sin(a) * 0.75), Vector3(cos(a) * 1.15, 1.3, sin(a) * 1.15), 0.25, Color(0.5, 0.9, 1.0), 0.01)
			var heart := S.ball(root, Vector3(0.9, 1.2, 0.5), Color(0.2, 0.6, 1.0), Vector3(0, 5.1, -1.2), 2.0)
			for i in 10:
				var a := TAU * i / 10.0
				var shard := S.box(root, Vector3(0.22, 1.0, 0.22), WHITE, Vector3(cos(a) * 3.6, 3.0 + sin(a * 3.0), sin(a) * 3.6), 0.5)
				shard.rotation = Vector3(0.4, a, 0.5)
			weak = [crown, heart]
		"autumn":
			var cloak := Color(0.28, 0.12, 0.1)
			S.cylinder(root, 2.3, 5.0, cloak, Vector3(0, 3.2, 0), 0.0, 0.7)
			S.ball(root, Vector3(2.4, 2.5, 2.2), cloak.darkened(0.2), Vector3(0, 6.3, 0.15))
			var mask := S.pivot(root, Vector3(0, 6.2, -0.95))
			S.ball(mask, Vector3(1.4, 1.6, 0.6), Color(0.75, 0.52, 0.25), Vector3.ZERO)
			S.ball(mask, Vector3(1.55, 0.7, 0.9), Color(0.42, 0.26, 0.12), Vector3(0, 0.78, 0.1))
			for side in [-1.0, 1.0]:
				S.ball(mask, Vector3(0.3, 0.2, 0.12), Color(1.0, 0.65, 0.05), Vector3(side * 0.3, 0.1, -0.3), 4.0)
				S.rod(root, Vector3(side * 0.7, 7.1, 0.2), Vector3(side * 2.2, 8.9, 0.4), 0.17, Color(0.25, 0.16, 0.08), 0.04)
				S.rod(root, Vector3(side * 1.5, 8.05, 0.3), Vector3(side * 1.4, 9.2, 0.1), 0.09, Color(0.25, 0.16, 0.08), 0.02)
				var arm := S.pivot(root, Vector3(side * 1.1, 4.9, 0))
				S.rod(arm, Vector3.ZERO, Vector3(side * 2.1, -0.9, -1.0), 0.28, cloak, 0.16)
				for f in 3:
					S.rod(arm, Vector3(side * 2.1, -0.9, -1.0), Vector3(side * (2.2 + f * 0.3), -1.9, -1.5 + f * 0.2), 0.09, Color(0.2, 0.12, 0.06), 0.01)
				root.get_meta("arms").append(arm)
			var lantern := S.ball(root, Vector3(0.9, 0.9, 0.6), Color(1.0, 0.45, 0.05), Vector3(0, 4.2, -1.35), 2.5)
			var leaves := [Color(0.9, 0.4, 0.08), Color(0.8, 0.15, 0.08), Color(0.95, 0.72, 0.12)]
			for i in 44:
				var a := i * 2.4
				var h := 0.4 + (i % 11) * 0.55
				var r := 3.0 - h * 0.27 + (i % 3) * 0.35
				var leaf := S.ball(root, Vector3(0.75, 0.08, 0.5), leaves[i % 3], Vector3(cos(a) * r, h, sin(a) * r))
				leaf.rotation = Vector3(sin(i) * 0.7, a, cos(i) * 0.7)
			weak = [mask, lantern]
		"dog":
			var fur := Color(0.72, 0.48, 0.25)
			var cream := Color(0.95, 0.86, 0.68)
			S.ball(root, Vector3(4.4, 3.6, 6.4), fur, Vector3(0, 3.8, 1.0))
			S.ball(root, Vector3(3.2, 2.6, 3.0), cream, Vector3(0, 3.2, -1.1))
			S.ball(root, Vector3(3.5, 3.2, 3.2), fur, Vector3(0, 6.1, -2.9))
			S.ball(root, Vector3(1.9, 1.4, 2.0), cream, Vector3(0, 5.4, -4.3))
			S.ball(root, Vector3(0.75, 0.55, 0.55), BLACK, Vector3(0, 5.9, -5.25))
			S.ball(root, Vector3(0.8, 0.22, 1.0), Color(0.95, 0.4, 0.45), Vector3(0, 4.7, -4.75))
			_eyes(root, Vector3(0, 6.85, -4.25), 0.7, 0.65)
			for side in [-1.0, 1.0]:
				var ear := S.ball(root, Vector3(0.7, 2.4, 1.4), fur.darkened(0.35), Vector3(side * 1.9, 6.4, -2.6))
				ear.rotation.z = side * 0.35
				S.rod(root, Vector3(side * 0.95, 7.15, -4.35), Vector3(side * 0.35, 7.4, -4.4), 0.12, fur.darkened(0.6))
			var paws := S.pivot(root)
			for side in [-1.0, 1.0]:
				for z in [-1.4, 3.2]:
					S.rod(root, Vector3(side * 1.5, 3.4, z), Vector3(side * 1.8, 0.6, z), 0.75, fur, 0.55)
					var paw := S.ball(paws if z < 0 else root, Vector3(1.5, 0.9, 1.9), cream, Vector3(side * 1.8, 0.45, z - 0.3))
					for t in 3:
						S.ball(paw.get_parent(), Vector3(0.4, 0.35, 0.4), cream.darkened(0.1), paw.position + Vector3((t - 1) * 0.45, -0.15, -0.85))
			var collar := S.pivot(root, Vector3(0, 4.9, -2.4))
			var band := S.cylinder(collar, 1.75, 0.55, Color(0.85, 0.1, 0.15), Vector3.ZERO)
			band.rotation.x = 0.55
			S.ball(collar, Vector3(0.9, 0.9, 0.35), Color(1.0, 0.82, 0.15), Vector3(0, -0.8, -1.65), 0.8)
			S.rod(root, Vector3(0, 4.8, 3.9), Vector3(0, 7.2, 5.4), 0.5, fur, 0.15)
			weak = [paws, collar]
		"mower":
			var red := Color(0.85, 0.12, 0.08)
			var metal := Color(0.55, 0.58, 0.62)
			S.box(root, Vector3(5.6, 1.4, 6.4), red, Vector3(0, 1.8, 0))
			S.box(root, Vector3(5.9, 0.5, 6.7), metal.darkened(0.3), Vector3(0, 1.05, 0))
			var engine := S.pivot(root, Vector3(0, 3.5, 0.3))
			S.box(engine, Vector3(3.0, 1.9, 2.8), metal.darkened(0.45), Vector3.ZERO)
			for i in 4:
				S.box(engine, Vector3(3.3, 0.16, 3.1), metal, Vector3(0, -0.55 + i * 0.36, 0))
			S.cylinder(engine, 1.2, 0.6, red.darkened(0.2), Vector3(0, 1.2, 0))
			var cap := S.cylinder(root, 0.55, 0.6, Color(1.0, 0.8, 0.1), Vector3(1.9, 3.0, 1.9), 0.8)
			for side in [-1.0, 1.0]:
				for z in [-2.4, 2.4]:
					var tyre := S.cylinder(root, 1.25, 0.8, BLACK, Vector3(side * 3.25, 1.25, z))
					tyre.rotation.z = PI / 2
					var hub := S.cylinder(root, 0.5, 0.85, metal, Vector3(side * 3.3, 1.25, z))
					hub.rotation.z = PI / 2
				S.rod(root, Vector3(side * 2.0, 2.4, 3.0), Vector3(side * 2.0, 8.0, 6.6), 0.22, metal)
				S.ball(root, Vector3(1.1, 0.5, 0.3), Color(1.0, 0.95, 0.6), Vector3(side * 1.6, 2.1, -3.25), 2.5)
				var brow := S.box(root, Vector3(1.4, 0.28, 0.25), BLACK, Vector3(side * 1.6, 2.55, -3.3))
				brow.rotation.z = side * 0.35
			S.rod(root, Vector3(-2.2, 8.0, 6.6), Vector3(2.2, 8.0, 6.6), 0.3, BLACK)
			for i in 9:
				S.rod(root, Vector3(-2.4 + i * 0.6, 1.4, -3.2), Vector3(-2.4 + i * 0.6, 0.35, -3.6), 0.22, WHITE, 0.01)
			weak = [engine, cap]
	root.set_meta("weak", weak)
	return root
