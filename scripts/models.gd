extends RefCounted
## Every character is sculpted in code. Models face -Z and stand on y = 0.
## Moving parts are listed in metadata, and motion.gd animates them:
## "legs", "wings", "arms", "heads", "tails", and a few extras for bosses.

const S = preload("res://scripts/shapes.gd")
const Sculpt = preload("res://scripts/sculpt.gd")

const BLACK := Color(0.07, 0.06, 0.08)
const WHITE := Color(0.95, 0.94, 0.9)
const NONE := Color(0, 0, 0, 0)
const WING := Color(0.8, 0.9, 1.0, 0.4)


## Builds every shape once up front, so nothing hitches mid-match.
static func warm_up(data) -> void:
	for id in data.BUG_ORDER:
		bug(id).free()
	for id in data.MINIONS:
		minion(id, data.MINIONS[id].color, data.MINIONS[id].size).free()
	for id in data.BOSS_ORDER:
		boss(id).free()


static func _root() -> Node3D:
	var root := Node3D.new()
	for part in ["legs", "wings", "arms", "heads", "tails"]:
		root.set_meta(part, [])
	return root


static func _joint(root: Node3D, parent: Node3D, kind: String, pos: Vector3) -> Node3D:
	var node := S.pivot(parent, pos)
	root.get_meta(kind).append(node)
	return node


## Glossy insect eyes with a small dark glint of a pupil.
static func _eyes(parent: Node3D, pos: Vector3, spread: float, size: Vector3, color: Color, pupil := BLACK) -> void:
	for side in [-1.0, 1.0]:
		var eye := S.dress(S.ball(parent, size, color, pos + Vector3(side * spread, 0, 0)), "eye")
		eye.rotation = Vector3(0, side * -0.35, side * -0.25)
		S.dress(S.ball(parent, size * 0.34, pupil, pos + Vector3(side * (spread + size.x * 0.12), size.y * 0.04, -size.z * 0.4)), "eye")


static func _feelers(m, base: Vector3, color: Color, length: float, thick := 0.022) -> void:
	for side in [-1.0, 1.0]:
		var at := base + Vector3(side * 0.09, 0, 0)
		m.tube([at, at + Vector3(side * 0.12, 0.45, -0.18) * length, at + Vector3(side * 0.35, 0.62, -0.62) * length, at + Vector3(side * 0.5, 0.5, -1.0) * length], thick, thick * 0.35, color, 6)


## Jointed insect legs: thigh, knee, spiny shin and foot.
static func _legs(root: Node3D, parent: Node3D, key: String, count: int, y: float, spread: float, length: float, color: Color, thick := 0.08, lift := 0.28) -> void:
	var per_side := count / 2
	for side in [-1.0, 1.0]:
		for i in per_side:
			var t := float(i) / maxf(1.0, per_side - 1)
			var z := lerpf(-length, length, t)
			var leg := _joint(root, parent, "legs", Vector3(side * spread * 0.3, y, z * 0.45))
			Sculpt.part(leg, "%s_leg_%d_%d" % [key, side, i], "chitin", Vector3.ZERO, func(m) -> void:
				var knee := Vector3(side * spread * 0.5, lift, z * 0.4)
				var ankle := Vector3(side * spread * 0.98, 0.09 - y, z * 0.75)
				var toe := ankle + Vector3(side * 0.13, -0.06, signf(z + 0.001) * 0.07)
				m.body([Vector3(-side * spread * 0.2, -0.03, -z * 0.1), knee * 0.5 + Vector3(0, 0.05, 0), knee],
						[Vector2(thick, thick) * 0.9, Vector2(thick, thick) * 1.15, Vector2(thick, thick) * 0.65], color, NONE, 0, 9, Vector3.BACK, 3)
				m.body([knee, knee.lerp(ankle, 0.45) + Vector3(side * 0.05, 0.04, 0), ankle, toe],
						[Vector2(thick, thick) * 0.72, Vector2(thick, thick) * 0.55, Vector2(thick, thick) * 0.36, Vector2(thick, thick) * 0.14], color.lightened(0.07), NONE, 0, 8, Vector3.BACK, 3)
				for k in 4:
					var at := knee.lerp(ankle, 0.3 + k * 0.17) + Vector3(side * 0.03, 0.02, 0)
					m.tube([at, at + Vector3(side * 0.9, -0.5, 0.3 * signf(z + 0.001)) * thick], thick * 0.14, 0.001, color, 4))


## A clear, veined wing on its own hinge.
static func _wing(root: Node3D, parent: Node3D, key: String, base: Vector3, length: float, width: float, side: float, sweep: float, color := WING, vein := Color(0.25, 0.2, 0.18), slow := false) -> Node3D:
	var hinge := _joint(root, parent, "wings", base + Vector3(side * 0.08, 0, 0))
	hinge.set_meta("side", side)
	hinge.set_meta("slow", slow)
	var out := Vector3(side * cos(sweep), 0, sin(sweep))
	var frame := Transform3D(Basis(out.cross(Vector3.UP), out, Vector3.UP), Vector3.ZERO)
	Sculpt.part(hinge, "%s_wing_%d" % [key, side], "petal" if color.a >= 1.0 else "", Vector3.ZERO, func(m) -> void:
		m.blade(frame, length, width, 0.12, 0.64, 0.03, Color.WHITE, Color.WHITE, 9), color).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if color.a < 0.9 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Sculpt.part(hinge, "%s_vein_%d" % [key, side], "chitin", Vector3.ZERO, func(m) -> void:
		for k in 4:
			var reach: float = [0.97, 0.9, 0.82, 0.62][k]
			var x: float = [-0.36, -0.14, 0.12, 0.34][k] * width
			m.tube([frame * Vector3(x * 0.2, 0, 0.012), frame * Vector3(x, length * reach * 0.55, 0.05 * length), frame * Vector3(x * 0.55, length * reach, 0.1 * length)], 0.014, 0.004, vein, 4))
	return hinge


## Two hard wing covers meeting in a seam down the back.
static func _covers(m, center: Vector3, size: Vector3, color: Color, paint := Callable()) -> void:
	m.egg(center - Vector3(0, size.y * 0.1, 0), size * Vector3(0.93, 0.85, 0.99), color.darkened(0.65))
	m.paint = paint
	for side in [-1.0, 1.0]:
		m.egg(center + Vector3(side * size.x * 0.13, 0, 0), size * Vector3(0.74, 1.0, 1.0), color, NONE, 0, size.y * 0.06, 0.12, 24 if not paint.is_valid() else 56, 2 if not paint.is_valid() else 5)
	m.paint = Callable()


static func bug(id: String) -> Node3D:
	var root := _root()
	match id:
		"mantis":
			Sculpt.mantis(root)
		"rhino":
			var shell := Color(0.36, 0.19, 0.11)
			var horn := Color(0.16, 0.09, 0.07)
			var tail := _joint(root, root, "tails", Vector3(0, 0.85, -0.2))
			Sculpt.part(tail, "rhino_back", "chitin", Vector3.ZERO, func(m) -> void:
				_covers(m, Vector3(0, 0.02, 0.55), Vector3(1.5, 1.15, 1.85), shell))
			Sculpt.part(root, "rhino_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.84, -0.5), Vector3(1.28, 1.0, 1.0), shell.darkened(0.2))
				m.tube([Vector3(0, 1.2, -0.55), Vector3(0, 1.55, -0.75), Vector3(0, 1.72, -1.05)], 0.13, 0.02, horn, 10)
				m.fuzz(Vector3(0, 0.62, -0.45), Vector3(1.2, 0.7, 1.0), Color(0.62, 0.38, 0.18), 70, 0.14))
			var head := _joint(root, root, "heads", Vector3(0, 0.76, -0.95))
			Sculpt.part(head, "rhino_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.1), Vector3(0.68, 0.52, 0.66), shell.darkened(0.4))
				m.body([Vector3(0, 0.08, -0.25), Vector3(0, 0.28, -0.62), Vector3(0, 0.72, -0.9), Vector3(0, 1.16, -0.82)],
						[Vector2(0.16, 0.17), Vector2(0.12, 0.13), Vector2(0.085, 0.095), Vector2(0.05, 0.05)], horn, NONE, 0, 12, Vector3.UP)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(0, 1.1, -0.84), Vector3(side * 0.14, 1.26, -0.8), Vector3(side * 0.27, 1.3, -0.7)], 0.055, 0.008, horn, 8)
					m.tube([Vector3(side * 0.26, -0.02, -0.32), Vector3(side * 0.44, 0.06, -0.5), Vector3(side * 0.56, 0.02, -0.58)], 0.028, 0.05, shell, 7))
			_eyes(head, Vector3(0, 0.06, -0.24), 0.28, Vector3(0.17, 0.18, 0.19), Color(0.12, 0.08, 0.06), Color(0.75, 0.6, 0.4))
			_legs(root, root, "rhino", 6, 0.62, 1.0, 0.95, Color(0.17, 0.1, 0.08), 0.12)
		"goliath":
			var indigo := Color(0.16, 0.17, 0.38)
			var tail := _joint(root, root, "tails", Vector3(0, 0.85, -0.2))
			Sculpt.part(tail, "goliath_back", "chitin", Vector3.ZERO, func(m) -> void:
				_covers(m, Vector3(0, 0.02, 0.55), Vector3(1.68, 1.15, 1.85), indigo, func(at: Vector3, tint: Color) -> Color:
					# Ragged white bands that follow the shell.
					var band := absf(fmod(absf(at.x) * 3.1 + sin(at.z * 7.0) * 0.12 + 0.25, 1.0) - 0.5)
					return WHITE if band < 0.13 and at.y > 0.05 and at.z < 1.25 else tint))
			Sculpt.part(root, "goliath_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return BLACK if absf(fmod(absf(at.x) * 3.4 + 0.5, 1.0) - 0.5) < 0.2 and at.y > 0.8 else tint
				m.egg(Vector3(0, 0.88, -0.5), Vector3(1.36, 1.02, 1.0), WHITE, indigo, 0, 0.0, 0.0, 48, 4))
			var head := _joint(root, root, "heads", Vector3(0, 0.76, -0.98))
			Sculpt.part(head, "goliath_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.1), Vector3(0.66, 0.5, 0.7), WHITE.darkened(0.1), BLACK)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.1, 0.04, -0.34), Vector3(side * 0.2, 0.16, -0.58), Vector3(side * 0.34, 0.26, -0.68)], 0.09, 0.02, BLACK.lightened(0.1), 9)
					m.tube([Vector3(side * 0.26, -0.04, -0.3), Vector3(side * 0.45, 0.02, -0.48), Vector3(side * 0.56, 0.0, -0.54)], 0.025, 0.05, BLACK, 7))
			_eyes(head, Vector3(0, 0.05, -0.22), 0.28, Vector3(0.17, 0.18, 0.19), Color(0.1, 0.07, 0.08), Color(0.7, 0.65, 0.75))
			_legs(root, root, "goliath", 6, 0.62, 1.08, 0.95, Color(0.1, 0.1, 0.16), 0.125)
		"rolypoly":
			var plate := Color(0.42, 0.46, 0.54)
			Sculpt.part(root, "roly_front", "chitin", Vector3.ZERO, func(m) -> void:
				for i in 4:
					var h: float = [0.84, 1.0, 1.1, 1.14][i]
					_plate(m, Vector3(0, 0.12, -0.72 + i * 0.27), h, plate.lightened(0.05 * (i % 2))))
			var tail := _joint(root, root, "tails", Vector3(0, 0.4, 0.3))
			Sculpt.part(tail, "roly_back", "chitin", Vector3.ZERO, func(m) -> void:
				for i in 4:
					var h: float = [1.1, 1.0, 0.82, 0.55][i]
					_plate(m, Vector3(0, -0.28, 0.08 + i * 0.25), h, plate.lightened(0.05 * (i % 2)))
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.12, -0.12, 0.95), Vector3(side * 0.2, -0.16, 1.12)], 0.06, 0.02, plate.darkened(0.3)))
			var head := _joint(root, root, "heads", Vector3(0, 0.55, -0.86))
			Sculpt.part(head, "roly_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.08), Vector3(0.74, 0.56, 0.5), plate.darkened(0.25))
				for side in [-1.0, 1.0]:
					# Elbowed antennae, as real woodlice have.
					m.tube([Vector3(side * 0.2, 0.08, -0.25), Vector3(side * 0.42, 0.24, -0.5), Vector3(side * 0.5, 0.2, -0.78), Vector3(side * 0.44, 0.06, -0.98)], 0.045, 0.012, plate.darkened(0.45), 7))
			_eyes(head, Vector3(0, 0.1, -0.22), 0.25, Vector3(0.16, 0.16, 0.15), Color(0.09, 0.08, 0.1), Color(0.6, 0.65, 0.75))
			_legs(root, root, "roly", 10, 0.3, 0.72, 0.85, plate.darkened(0.4), 0.055, 0.1)
		"stag":
			var maroon := Color(0.36, 0.08, 0.08)
			var tail := _joint(root, root, "tails", Vector3(0, 0.75, -0.15))
			Sculpt.part(tail, "stag_back", "chitin", Vector3.ZERO, func(m) -> void:
				_covers(m, Vector3(0, 0, 0.52), Vector3(1.1, 0.8, 1.6), maroon))
			Sculpt.part(root, "stag_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.76, -0.45), Vector3(1.04, 0.7, 0.72), maroon.darkened(0.3)))
			var head := _joint(root, root, "heads", Vector3(0, 0.76, -0.78))
			Sculpt.part(head, "stag_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.rock(Vector3(0.94, 0.5, 0.56), Color(0.15, 0.07, 0.07), _dice(4), 0.08, Vector3(0, 0, -0.12))
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.4, 0.05, -0.2), Vector3(side * 0.68, 0.2, -0.36), Vector3(side * 0.84, 0.14, -0.62)], 0.028, 0.05, BLACK, 7))
			_eyes(head, Vector3(0, 0.1, -0.2), 0.42, Vector3(0.15, 0.17, 0.18), Color(0.1, 0.06, 0.05), Color(0.8, 0.5, 0.3))
			root.set_meta("jaws", true)
			for side in [-1.0, 1.0]:
				var jaw := _joint(root, head, "arms", Vector3(side * 0.22, -0.02, -0.34))
				Sculpt.part(jaw, "stag_jaw_%d" % side, "chitin", Vector3.ZERO, func(m) -> void:
					var tan := Color(0.55, 0.19, 0.08)
					m.body([Vector3(0, 0, 0.06), Vector3(side * 0.28, 0.06, -0.26), Vector3(side * 0.42, 0.12, -0.66), Vector3(side * 0.26, 0.16, -1.02), Vector3(side * 0.04, 0.17, -1.16)],
							[Vector2(0.12, 0.11), Vector2(0.1, 0.1), Vector2(0.085, 0.08), Vector2(0.055, 0.05), Vector2(0.01, 0.01)], tan, NONE, 0, 12)
					m.tube([Vector3(side * 0.38, 0.1, -0.52), Vector3(side * 0.18, 0.1, -0.62), Vector3(side * 0.08, 0.1, -0.66)], 0.065, 0.008, tan, 8)
					m.tube([Vector3(side * 0.36, 0.15, -0.86), Vector3(side * 0.22, 0.15, -0.88)], 0.045, 0.006, tan, 7))
			_legs(root, root, "stag", 6, 0.55, 0.95, 0.85, Color(0.12, 0.06, 0.06), 0.09)
		"bombardier":
			# Rusty orange in front, steely blue wing covers cut off short, and a
			# tail that arches over its back to aim.
			var rust := Color(0.88, 0.36, 0.08)
			var steel := Color(0.07, 0.2, 0.36)
			var tail := _joint(root, root, "tails", Vector3(0, 0.72, -0.05))
			Sculpt.part(tail, "bombardier_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return tint.darkened(0.35 * pow(absf(sin(at.x * 17.0)), 6.0))
				m.body([Vector3(0, 0, -0.35), Vector3(0, 0.04, -0.1), Vector3(0, 0.05, 0.35), Vector3(0, 0.02, 0.8), Vector3(0, 0.0, 0.9)],
						[Vector2(0.2, 0.15), Vector2(0.44, 0.3), Vector2(0.56, 0.37), Vector2(0.5, 0.32), Vector2(0.3, 0.2)], steel, rust, 0, 30)
				m.paint = Callable())
			var gun := S.pivot(root, Vector3(0, 0.8, 0.72))
			root.set_meta("gun", [gun])
			Sculpt.part(gun, "bombardier_gun", "chitin", Vector3.ZERO, func(m) -> void:
				m.body([Vector3(0, -0.1, -0.15), Vector3(0, 0.05, 0.3), Vector3(0, 0.5, 0.42), Vector3(0, 0.86, 0.1), Vector3(0, 0.92, -0.4), Vector3(0, 0.9, -0.62)],
						[Vector2(0.34, 0.24), Vector2(0.35, 0.28), Vector2(0.29, 0.25), Vector2(0.23, 0.21), Vector2(0.15, 0.14), Vector2(0.11, 0.11)], rust.darkened(0.12), Color(0.98, 0.72, 0.4), 7, 18, Vector3.RIGHT)
				m.body([Vector3(0, 0.9, -0.55), Vector3(0, 0.9, -0.74), Vector3(0, 0.9, -0.95), Vector3(0, 0.9, -0.97)],
						[Vector2(0.1, 0.1), Vector2(0.13, 0.13), Vector2(0.17, 0.17), Vector2(0.11, 0.11)], Color(0.2, 0.1, 0.08), NONE, 0, 16))
			S.ball(gun, Vector3(0.2, 0.2, 0.06), Color(1.0, 0.7, 0.3), Vector3(0, 0.9, -0.97), 1.8)
			Sculpt.part(root, "bombardier_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.74, -0.5), Vector3(0.66, 0.52, 0.6), rust))
			var head := _joint(root, root, "heads", Vector3(0, 0.76, -0.78))
			Sculpt.part(head, "bombardier_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.14), Vector3(0.5, 0.42, 0.52), rust.lightened(0.06))
				_feelers(m, Vector3(0, 0.1, -0.25), rust.darkened(0.25), 0.8, 0.032)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.13, -0.06, -0.34), Vector3(side * 0.17, -0.08, -0.5), Vector3(side * 0.03, -0.08, -0.6)], 0.045, 0.01, BLACK, 7))
			_eyes(head, Vector3(0, 0.07, -0.2), 0.2, Vector3(0.17, 0.2, 0.18), Color(0.08, 0.07, 0.1), Color(0.75, 0.8, 0.95))
			_legs(root, root, "bombardier", 6, 0.55, 0.95, 0.85, rust.darkened(0.08), 0.07)
		"ladybug":
			var red := Color(0.82, 0.07, 0.05)
			var tail := _joint(root, root, "tails", Vector3(0, 0.62, -0.25))
			Sculpt.part(tail, "lady_back", "chitin", Vector3.ZERO, func(m) -> void:
				var spots := [Vector2(0.4, 0.1), Vector2(0.52, 0.55), Vector2(0.22, 0.82), Vector2(0.0, -0.08), Vector2(0.3, 0.45)]
				_covers(m, Vector3(0, 0.14, 0.45), Vector3(1.42, 1.1, 1.5), red, func(at: Vector3, tint: Color) -> Color:
					for spot in spots:
						if Vector2(absf(at.x), at.z).distance_to(spot) < 0.14 and at.y > 0.1:
							return BLACK
					return tint))
			Sculpt.part(root, "lady_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return WHITE if absf(at.x) > 0.27 and at.y > 0.72 and at.z < -0.55 else tint
				m.egg(Vector3(0, 0.7, -0.52), Vector3(0.98, 0.72, 0.6), BLACK, NONE, 0, 0.0, 0.0, 44, 4))
			var head := _joint(root, root, "heads", Vector3(0, 0.66, -0.78))
			Sculpt.part(head, "lady_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.05), Vector3(0.56, 0.46, 0.42), BLACK.lightened(0.05))
				_feelers(m, Vector3(0, 0.14, -0.15), BLACK, 0.5, 0.028))
			_eyes(head, Vector3(0, 0.06, -0.16), 0.2, Vector3(0.16, 0.18, 0.15), Color(0.85, 0.86, 0.8))
			_legs(root, root, "lady", 6, 0.42, 0.85, 0.7, BLACK, 0.07, 0.16)
		"honeybee":
			var honey := Color(0.93, 0.62, 0.1)
			var tail := _joint(root, root, "tails", Vector3(0, 1.0, 0.15))
			Sculpt.part(tail, "bee_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return BLACK if fmod(at.z * 3.4 + 0.2, 1.0) > 0.52 else tint
				m.egg(Vector3(0, 0, 0.42), Vector3(0.96, 0.88, 1.15), honey, NONE, 5, 0.16, 0.25, 20, 6)
				m.paint = Callable()
				m.tube([Vector3(0, -0.15, 0.94), Vector3(0, -0.2, 1.12)], 0.035, 0.002, BLACK)
				m.fuzz(Vector3(0, 0, 0.2), Vector3(0.9, 0.82, 0.7), honey.lightened(0.25), 130, 0.07, 0.018))
			Sculpt.part(root, "bee_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 1.05, -0.12), Vector3(0.84, 0.8, 0.78), honey.darkened(0.4))
				m.fuzz(Vector3(0, 1.05, -0.12), Vector3(0.84, 0.8, 0.78), Color(0.95, 0.75, 0.38), 420, 0.1, 0.02))
			var head := _joint(root, root, "heads", Vector3(0, 1.08, -0.52))
			Sculpt.part(head, "bee_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.08), Vector3(0.62, 0.6, 0.42), Color(0.2, 0.13, 0.08))
				m.fuzz(Vector3(0, 0.08, -0.05), Vector3(0.6, 0.5, 0.4), honey.lightened(0.2), 110, 0.06, 0.016)
				m.tube([Vector3(0, -0.2, -0.2), Vector3(0, -0.36, -0.28)], 0.05, 0.015, Color(0.4, 0.2, 0.08))
				_feelers(m, Vector3(0, 0.18, -0.2), BLACK, 0.45, 0.026))
			_eyes(head, Vector3(0, 0.04, -0.14), 0.25, Vector3(0.19, 0.33, 0.24), Color(0.1, 0.07, 0.07), Color(0.6, 0.5, 0.4))
			for side in [-1.0, 1.0]:
				_wing(root, root, "bee_a", Vector3(0, 1.42, -0.12), 1.3, 0.55, side, 0.35)
				_wing(root, root, "bee_b", Vector3(0, 1.38, 0.1), 0.85, 0.42, side, 0.75)
			_legs(root, root, "bee", 6, 0.72, 0.72, 0.6, Color(0.14, 0.09, 0.07), 0.06, 0.1)
		"luna":
			var mint := Color(0.62, 0.88, 0.66)
			var cream := Color(0.95, 0.93, 0.84)
			var tail := _joint(root, root, "tails", Vector3(0, 1.0, 0.0))
			Sculpt.part(tail, "luna_back", "fuzz", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, 0.35), Vector3(0.5, 0.5, 1.05), cream, NONE, 5, 0.1, 0.3)
				m.fuzz(Vector3(0, 0, 0.3), Vector3(0.5, 0.5, 0.9), WHITE, 220, 0.08, 0.022))
			Sculpt.part(root, "luna_chest", "fuzz", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 1.08, -0.2), Vector3(0.66, 0.66, 0.66), WHITE)
				m.fuzz(Vector3(0, 1.08, -0.2), Vector3(0.66, 0.66, 0.66), WHITE, 420, 0.1, 0.026))
			var head := _joint(root, root, "heads", Vector3(0, 1.16, -0.52))
			Sculpt.part(head, "luna_head", "fuzz", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.05), Vector3(0.44, 0.42, 0.36), cream)
				for side in [-1.0, 1.0]:
					# Feathery antennae.
					var bow := [Vector3(side * 0.08, 0.16, -0.12), Vector3(side * 0.3, 0.42, -0.3), Vector3(side * 0.62, 0.52, -0.45)]
					m.tube(bow, 0.022, 0.006, Color(0.8, 0.62, 0.3), 5)
					for k in 9:
						var t := (k + 1) / 10.0
						var at: Vector3 = bow[0].lerp(bow[1], minf(1.0, t * 2.0)).lerp(bow[1].lerp(bow[2], maxf(0.0, t * 2.0 - 1.0)), 1.0 if t > 0.5 else 0.0)
						for way in [-1.0, 1.0]:
							m.tube([at, at + Vector3(side * 0.05, way * 0.13 * sin(t * PI), way * -0.07)], 0.01, 0.002, Color(0.88, 0.74, 0.42), 4))
			_eyes(head, Vector3(0, 0.03, -0.12), 0.18, Vector3(0.14, 0.17, 0.14), Color(0.07, 0.07, 0.12), Color(0.6, 0.7, 0.9))
			for side in [-1.0, 1.0]:
				for pair in 2:
					var key := "luna_%d" % pair
					var hinge := _wing(root, root, key, Vector3(0, 1.24 - pair * 0.08, -0.25 + pair * 0.45), 1.75 - pair * 0.45, 1.15 - pair * 0.15, side, -0.1 + pair * 0.65, mint.darkened(pair * 0.06), Color(0.5, 0.35, 0.45), true)
					Sculpt.part(hinge, "%s_mark_%d" % [key, side], "petal", Vector3.ZERO, func(m) -> void:
						var at := Vector3(side * 1.0, 0.1, 0.02) if pair == 0 else Vector3(side * 0.55, 0.07, 0.45)
						m.body([at, at + Vector3(0, 0.02, 0)], [Vector2(0.15, 0.13), Vector2(0.12, 0.1)], Color(0.9, 0.6, 0.25), NONE, 0, 12, Vector3.BACK)
						m.body([at + Vector3(0, 0.02, 0), at + Vector3(0, 0.035, 0)], [Vector2(0.07, 0.06), Vector2(0.05, 0.04)], Color(0.25, 0.12, 0.2), NONE, 0, 10, Vector3.BACK)
						if pair == 1:
							# The long twisting tail of a luna moth.
							m.blade(Transform3D(Basis(Vector3(0, 0, -side), Vector3(side * 0.35, 0, 0.94), Vector3.UP).orthonormalized(), Vector3(side * 0.55, 0.06, 0.55)), 1.5, 0.36, -0.35, 0.75, 0.2, mint.darkened(0.06), mint.lightened(0.2), 9))
			_legs(root, root, "luna", 6, 0.72, 0.6, 0.5, Color(0.5, 0.34, 0.4), 0.045, 0.08)
		"firefly":
			var shell := Color(0.16, 0.12, 0.13)
			var tail := _joint(root, root, "tails", Vector3(0, 1.1, 0.1))
			Sculpt.part(tail, "fly_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.0, 0.25), Vector3(0.52, 0.42, 0.9), shell.lightened(0.05), NONE, 4)
				for side in [-1.0, 1.0]:
					# Wing covers held open, edged in gold.
					m.blade(Transform3D(Basis(Vector3.UP, side * 0.35) * Basis(Vector3.RIGHT, 1.35), Vector3(side * 0.14, 0.24, -0.15)), 1.05, 0.36, 0.1, 0.5, -0.4, shell, Color(0.75, 0.5, 0.15), 7))
			Sculpt.part(tail, "fly_lamp", "", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.06, 0.66), Vector3(0.52, 0.48, 0.62), Color.WHITE, NONE, 3, 0.08, 0.2), Color(1.0, 0.93, 0.35), 2.2)
			Sculpt.part(root, "fly_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return BLACK if absf(at.x) < 0.11 and at.y > 1.2 else tint
				m.egg(Vector3(0, 1.18, -0.3), Vector3(0.68, 0.46, 0.56), Color(0.85, 0.3, 0.1), NONE, 0, 0.0, 0.0, 36, 4))
			var head := _joint(root, root, "heads", Vector3(0, 1.16, -0.56))
			Sculpt.part(head, "fly_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.06), Vector3(0.42, 0.36, 0.34), shell)
				_feelers(m, Vector3(0, 0.1, -0.14), shell, 0.75, 0.026))
			_eyes(head, Vector3(0, 0.03, -0.12), 0.18, Vector3(0.18, 0.21, 0.19), Color(0.3, 0.12, 0.08), Color(0.95, 0.7, 0.4))
			for side in [-1.0, 1.0]:
				_wing(root, root, "fly", Vector3(0, 1.36, -0.05), 1.15, 0.5, side, 0.45)
			_legs(root, root, "fly", 6, 0.85, 0.58, 0.5, shell, 0.045, 0.06)
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.9, 0.4)
			light.light_energy = 1.4
			light.omni_range = 5.0
			light.position = Vector3(0, 1.0, 0.8)
			root.add_child(light)
		"spider":
			var plum := Color(0.24, 0.13, 0.3)
			var tail := _joint(root, root, "tails", Vector3(0, 0.85, -0.05))
			Sculpt.part(tail, "spider_back", "fuzz", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					# A pink hourglass down the back, with pale chevrons.
					if at.y > 0.28 and absf(at.x) < 0.05 + absf(at.z - 0.62) * 0.42 and absf(at.z - 0.62) < 0.3:
						return Color(0.9, 0.22, 0.45)
					return tint.lightened(0.22) if at.y > 0.0 and fmod(at.z * 4.0 + absf(at.x) * 3.0, 1.0) < 0.22 else tint
				m.egg(Vector3(0, 0.12, 0.62), Vector3(1.14, 1.0, 1.3), plum, NONE, 0, -0.05, 0.1, 48, 5)
				m.paint = Callable()
				m.fuzz(Vector3(0, 0.12, 0.62), Vector3(1.14, 1.0, 1.3), plum.lightened(0.25), 300, 0.08)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.06, 0.0, 1.2), Vector3(side * 0.08, 0.0, 1.36)], 0.045, 0.015, plum.darkened(0.3)))
			Sculpt.part(root, "spider_chest", "fuzz", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.78, -0.4), Vector3(0.78, 0.56, 0.92), plum.lightened(0.1))
				m.fuzz(Vector3(0, 0.78, -0.4), Vector3(0.78, 0.56, 0.92), plum.lightened(0.3), 190, 0.06))
			var head := _joint(root, root, "heads", Vector3(0, 0.8, -0.72))
			Sculpt.part(head, "spider_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, -0.05), Vector3(0.52, 0.44, 0.38), plum)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.11, -0.08, -0.2), Vector3(side * 0.13, -0.22, -0.3), Vector3(side * 0.1, -0.34, -0.27)], 0.085, 0.045, plum.lightened(0.12), 9)
					m.tube([Vector3(side * 0.1, -0.33, -0.27), Vector3(side * 0.06, -0.47, -0.22)], 0.035, 0.003, Color(0.9, 0.85, 0.75), 7)
					m.tube([Vector3(side * 0.2, -0.1, -0.15), Vector3(side * 0.32, 0.02, -0.42), Vector3(side * 0.24, -0.16, -0.6)], 0.05, 0.03, plum, 7))
			for eye in [[0.1, 0.05, 0.17], [0.23, 0.08, 0.11], [0.1, 0.19, 0.08], [0.2, 0.2, 0.07]]:
				for side in [-1.0, 1.0]:
					var at := Vector3(side * eye[0], eye[1], -0.2 + eye[1] * 0.5 - absf(eye[0]) * -0.25)
					S.dress(S.ball(head, Vector3.ONE * eye[2], Color(0.06, 0.05, 0.08), at), "eye")
					S.dress(S.ball(head, Vector3.ONE * eye[2] * 0.3, Color(0.85, 0.75, 0.95), at + Vector3(0.02, eye[2] * 0.2, -eye[2] * 0.4)), "eye")
			_legs(root, root, "spider", 8, 0.78, 1.25, 1.0, plum.darkened(0.2), 0.075, 0.55)
		"dragonfly":
			var blue := Color(0.06, 0.5, 0.68)
			var dark := Color(0.05, 0.16, 0.26)
			var tail := _joint(root, root, "tails", Vector3(0, 1.22, 0.15))
			Sculpt.part(tail, "dragon_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return dark if fmod(at.z * 3.6 + 0.1, 1.0) < 0.26 else tint
				m.body([Vector3(0, 0, -0.1), Vector3(0, 0.02, 0.25), Vector3(0, 0.02, 1.0), Vector3(0, 0.0, 1.65), Vector3(0, -0.03, 1.95)],
						[Vector2(0.15, 0.15), Vector2(0.17, 0.17), Vector2(0.1, 0.1), Vector2(0.12, 0.1), Vector2(0.03, 0.03)], blue, NONE, 8, 14)
				m.paint = Callable()
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.04, 0, 1.88), Vector3(side * 0.08, 0, 2.08)], 0.025, 0.006, dark))
			Sculpt.part(root, "dragon_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return dark if absf(fmod(at.z * 3.0 + at.y * 2.0, 1.0)) < 0.25 else tint
				m.egg(Vector3(0, 1.25, -0.12), Vector3(0.56, 0.62, 0.82), blue, NONE, 0, 0.0, 0.0, 32, 5))
			var head := _joint(root, root, "heads", Vector3(0, 1.3, -0.56))
			Sculpt.part(head, "dragon_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.04, -0.08), Vector3(0.44, 0.38, 0.32), blue.darkened(0.2), Color(0.5, 0.6, 0.35))
				_feelers(m, Vector3(0, 0.1, -0.2), dark, 0.2, 0.014))
			_eyes(head, Vector3(0, 0.06, -0.06), 0.18, Vector3(0.33, 0.37, 0.36), Color(0.05, 0.36, 0.3), Color(0.5, 0.9, 0.75))
			for side in [-1.0, 1.0]:
				_wing(root, root, "dragon_a", Vector3(0, 1.52, -0.25), 1.95, 0.42, side, -0.08)
				_wing(root, root, "dragon_b", Vector3(0, 1.48, 0.1), 1.75, 0.48, side, 0.22)
			_legs(root, root, "dragon", 6, 0.98, 0.52, 0.4, dark, 0.04, 0.02)
	return root


static func _dice(pick: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = pick
	return rng


## One overlapping armour plate of a woodlouse.
static func _plate(m, at: Vector3, high: float, color: Color) -> void:
	var mid := at + Vector3(0, high * 0.42, 0)
	var rings := [[-0.17, 0.5], [-0.15, 0.6], [0.0, 0.66], [0.13, 0.72], [0.17, 0.71], [0.18, 0.55]]
	var path := []
	var sizes := []
	for ring in rings:
		path.append(mid + Vector3(0, 0, ring[0]))
		sizes.append(Vector2(high * ring[1], high * ring[1] * 0.78))
	m.paint = func(spot: Vector3, tint: Color) -> Color:
		return tint.darkened(0.55) if spot.z < at.z - 0.1 else tint.lightened(0.2) if spot.z > at.z + 0.1 else tint
	m.body(path, sizes, color, color.darkened(0.5), 0, 24, Vector3.UP, 2)
	m.paint = Callable()


## Hornets and wasps: pinched waist, banded tail and a real sting.
static func _stinger(root: Node3D, parent: Node3D, key: String, gold: Color, dark: float) -> void:
	var tail := _joint(root, parent, "tails", Vector3(0, 1.05, 0.14))
	Sculpt.part(tail, key + "_back", "chitin", Vector3.ZERO, func(m) -> void:
		m.tube([Vector3(0, 0, -0.1), Vector3(0, 0.02, 0.12)], 0.08, 0.07, BLACK)
		m.paint = func(at: Vector3, tint: Color) -> Color:
			return BLACK if fmod(at.z * 3.3 + 0.55 + cos(at.x * 9.0) * 0.08, 1.0) < 0.45 else tint
		m.egg(Vector3(0, -0.02, 0.66), Vector3(0.78, 0.72, 1.25), gold, NONE, 5, 0.25, 0.4, 24, 6)
		m.paint = Callable()
		m.tube([Vector3(0, -0.24, 1.2), Vector3(0, -0.33, 1.42), Vector3(0, -0.46, 1.6)], 0.07, 0.002, BLACK, 8))
	Sculpt.part(parent, key + "_chest", "chitin", Vector3.ZERO, func(m) -> void:
		m.egg(Vector3(0, 1.14, -0.18), Vector3(0.66, 0.66, 0.74), Color(0.26, 0.11, 0.06))
		m.fuzz(Vector3(0, 1.14, -0.18), Vector3(0.66, 0.66, 0.74), Color(0.5, 0.28, 0.12), 80, 0.09))
	var head := _joint(root, parent, "heads", Vector3(0, 1.16, -0.58))
	Sculpt.part(head, key + "_head", "chitin", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 0.27, 0), Vector3(0, 0.15, -0.06), Vector3(0, -0.08, -0.1), Vector3(0, -0.27, -0.12)],
				[Vector2(0.1, 0.06), Vector2(0.3, 0.19), Vector2(0.22, 0.17), Vector2(0.08, 0.07)], gold, NONE, 0, 16, Vector3.BACK)
		for side in [-1.0, 1.0]:
			m.tube([Vector3(side * 0.12, -0.2, -0.18), Vector3(side * 0.16, -0.32, -0.27), Vector3(side * 0.02, -0.38, -0.32)], 0.05, 0.006, Color(0.2, 0.08, 0.04), 8)
		_feelers(m, Vector3(0, 0.18, -0.16), Color(0.2, 0.09, 0.05), 0.6, 0.03))
	_eyes(head, Vector3(0, 0.08, -0.1), 0.25, Vector3(0.16, 0.34, 0.24), Color(0.25, 0.05, 0.04), Color(0.9, 0.45, 0.25))
	for side in [-1.0, 1.0]:
		_wing(root, parent, key + "_a", Vector3(0, 1.45, -0.15), 1.5, 0.46, side, 0.4, Color(0.95, 0.75, 0.45, 0.42))
		_wing(root, parent, key + "_b", Vector3(0, 1.42, 0.05), 1.0, 0.36, side, 0.75, Color(0.95, 0.75, 0.45, 0.42))
	_legs(root, parent, key, 6, 0.8, 0.75, 0.6, Color(0.24, 0.11, 0.05) * dark, 0.055, 0.1)


# --- small enemies -------------------------------------------------------------

static func minion(id: String, color: Color, size: float) -> Node3D:
	var root := _root()
	var body := S.pivot(root)
	body.scale = Vector3.ONE * (size / 0.55)
	var dark := color.darkened(0.5)
	var eye := Vector3(0.13, 0.15, 0.13)
	if id == "pod":
		Sculpt.part(body, "pod", "petal", Vector3.ZERO, func(m) -> void:
			m.paint = func(at: Vector3, tint: Color) -> Color:
				return tint.darkened(0.28 * pow(absf(sin(atan2(at.z, at.x) * 4.0)), 6.0))
			m.body([Vector3(0, 0.0, 0), Vector3(0, 0.14, 0), Vector3(0, 0.52, 0), Vector3(0, 0.9, 0), Vector3(0, 1.06, 0)],
					[Vector2(0.1, 0.1), Vector2(0.33, 0.33), Vector2(0.43, 0.43), Vector2(0.26, 0.26), Vector2(0.06, 0.06)], color, NONE, 0, 32, Vector3.BACK)
			m.paint = Callable()
			for i in 7:
				m.blade(Transform3D(Basis(Vector3.UP, TAU * i / 7.0) * Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.95, 0)), 0.55, 0.2, 0.9, 0.4, 0.3, Color(0.2, 0.42, 0.12), Color(0.45, 0.68, 0.24), 5))
		S.ball(body, Vector3(0.14, 0.46, 0.12), Color(1.0, 0.85, 0.4), Vector3(0, 0.56, -0.36), 0.6)
		return root
	if id in CRITTERS:
		_critter(root, body, id, color)
		return root
	if id == "chick":
		_chick(root, body, color)
		return root
	if id == "wasp":
		body.scale *= 0.72
		_stinger(root, body, "wasp", color, 0.8)
		return root
	var head_at := Vector3(0, 0.52, -0.36)
	var head := _joint(root, body, "heads", head_at)
	var tail := _joint(root, body, "tails", Vector3(0, 0.5, -0.05))
	var eye_color := Color(0.09, 0.07, 0.07)
	var glint := color.lightened(0.5)
	match id:
		"aphid":
			Sculpt.part(tail, id + "_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.06, 0.2), Vector3(0.82, 0.78, 1.0), color, color.lightened(0.35), 5, 0.0, -0.15)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.2, 0.28, 0.45), Vector3(side * 0.3, 0.52, 0.72)], 0.045, 0.03, dark))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.44, 0.4, 0.38), color.darkened(0.12))
				_feelers(m, Vector3(0, 0.1, -0.1), dark, 0.75, 0.02))
		"grub":
			Sculpt.part(tail, id + "_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.body([Vector3(0, -0.02, -0.25), Vector3(0, 0.12, 0.05), Vector3(0, 0.14, 0.4), Vector3(0, -0.05, 0.75), Vector3(0, -0.16, 0.85)],
						[Vector2(0.18, 0.16), Vector2(0.32, 0.29), Vector2(0.35, 0.31), Vector2(0.24, 0.2), Vector2(0.05, 0.05)], color, color.lightened(0.25), 7, 16))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.04, 0), Vector3(0.42, 0.38, 0.34), Color(0.5, 0.24, 0.1))
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.1, -0.12, -0.13), Vector3(side * 0.1, -0.2, -0.24), Vector3(side * 0.01, -0.22, -0.28)], 0.045, 0.005, Color(0.18, 0.08, 0.04)))
		"tick":
			Sculpt.part(tail, id + "_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return color.lightened(0.45) if at.y > 0.0 and at.z < 0.05 else tint
				m.egg(Vector3(0, -0.05, 0.18), Vector3(0.92, 0.5, 1.05), color, dark, 0, 0.0, -0.2, 32, 4))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.08, 0.02), Vector3(0.3, 0.24, 0.3), dark)
				m.tube([Vector3(0, -0.1, -0.1), Vector3(0, -0.15, -0.3)], 0.06, 0.02, dark.darkened(0.3)))
		"icemite", "snowflea":
			Sculpt.part(tail, id + "_back", "ice", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, 0.16), Vector3(0.78, 0.62, 0.86), color, color.lightened(0.3))
				for i in 9:
					# Three-sided crystals growing out of the back.
					var a := i * 2.4
					var at := Vector3(cos(a) * 0.05 * i * 0.6, 0.24, 0.14 + sin(a) * 0.05 * i * 0.6)
					var out := Vector3(cos(a) * 0.07 * i, 0.6 - i * 0.035, sin(a) * 0.07 * i) * (1.0 if id == "icemite" else 0.7)
					m.tube([at, at + out], 0.1, 0.004, Color(0.85, 0.94, 1.0), 4))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.4, 0.36, 0.34), dark)
				_feelers(m, Vector3(0, 0.1, -0.1), dark, 0.4, 0.02))
		"golden":
			Sculpt.part(tail, id + "_back", "", Vector3.ZERO, func(m) -> void:
				for side in [-1.0, 1.0]:
					m.egg(Vector3(side * 0.18, 0.04, 0.2), Vector3(0.5, 0.64, 1.0), Color.WHITE, NONE, 0, 0.0, 0.1, 18), color, 0.45)
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.46, 0.38, 0.38), dark)
				_feelers(m, Vector3(0, 0.1, -0.1), dark, 0.5))
		"weevil":
			Sculpt.part(tail, id + "_back", "chitin", Vector3.ZERO, func(m) -> void:
				_covers(m, Vector3(0, 0.04, 0.24), Vector3(0.82, 0.76, 0.98), color, func(at: Vector3, tint: Color) -> Color:
					return tint.darkened(0.45) if sin(at.x * 30.0) * sin(at.z * 22.0) > 0.45 else tint))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0, 0.02), Vector3(0.42, 0.4, 0.4), dark)
				m.tube([Vector3(0, -0.02, -0.12), Vector3(0, -0.02, -0.34), Vector3(0, -0.24, -0.58)], 0.085, 0.05, dark, 10)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.05, -0.04, -0.34), Vector3(side * 0.28, 0.1, -0.42), Vector3(side * 0.36, 0.0, -0.6)], 0.02, 0.035, dark.darkened(0.3), 6))
		"flea":
			Sculpt.part(tail, id + "_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.12, 0.18), Vector3(0.46, 0.84, 0.86), color, NONE, 6)
				m.fuzz(Vector3(0, 0.12, 0.2), Vector3(0.46, 0.84, 0.86), dark, 40, 0.12))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.06, 0.02), Vector3(0.34, 0.42, 0.36), dark.lightened(0.15)))
		"leafcutter", "angryant":
			tail.position = Vector3(0, 0.55, 0.1)
			Sculpt.part(tail, id + "_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.02, 0.4), Vector3(0.52, 0.48, 0.68), color, NONE, 4, 0.08, 0.1)
				m.egg(Vector3(0, 0.02, 0.04), Vector3(0.14, 0.22, 0.14), dark))
			Sculpt.part(body, id + "_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.54, -0.08), Vector3(0.28, 0.3, 0.52), color.darkened(0.2), NONE, 2))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.04, -0.04), Vector3(0.5, 0.42, 0.44), color.darkened(0.1), NONE, 0, 0.0, -0.25)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.14, -0.06, -0.2), Vector3(side * 0.2, -0.08, -0.38), Vector3(side * 0.03, -0.08, -0.48)], 0.055, 0.008, dark, 8)
				_feelers(m, Vector3(0, 0.16, -0.12), dark, 0.6, 0.02))
			if id == "leafcutter":
				Sculpt.part(head, "leafcutter_leaf", "petal", Vector3.ZERO, func(m) -> void:
					m.blade(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.0, -0.25)), 1.35, 0.9, 0.5, 0.45, 0.25, Color(0.55, 0.3, 0.06), Color(0.95, 0.6, 0.15), 7))
		"crawler":
			Sculpt.part(tail, id + "_back", "petal", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.06, 0.16), Vector3(0.62, 0.46, 0.95), color, NONE, 4)
				for i in 16:
					var a := i * 2.4
					m.blade(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.55 + (i % 3) * 0.2), Vector3(sin(a) * 0.14, 0.1, 0.15 + cos(a) * 0.25)), 0.62, 0.17, 0.5, 0.35, 0.35, color.darkened(0.3), color.lightened(0.25), 4))
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.06, 0), Vector3(0.36, 0.32, 0.32), dark))
	_eyes(head, Vector3(0, 0.05, -0.1), 0.15, eye, eye_color, glint)
	_legs(root, body, id, 6, 0.36, 0.62, 0.48, dark, 0.045, 0.14)
	return root


# --- the bugs of each area ----------------------------------------------------

const CRITTERS := ["bumble", "worker", "soldier", "hopper", "antlion", "strider", "boatman", "termite", "jaws", "hornworm", "stinkbug", "fly", "roach", "earwig", "jumper"]


static func _critter(root: Node3D, body: Node3D, id: String, color: Color) -> void:
	var dark := color.darkened(0.55)
	var glint := color.lightened(0.5)
	var eye_dark := Color(0.09, 0.07, 0.07)
	var tail := _joint(root, body, "tails", Vector3(0, 0.5, -0.05))
	var head := _joint(root, body, "heads", Vector3(0, 0.52, -0.36))
	match id:
		"bumble":
			# A round bumblebee in a striped fur coat, dusted with pollen.
			tail.position.y = 0.85
			head.position = Vector3(0, 0.88, -0.48)
			Sculpt.part(tail, "bumble_back", "fuzz", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return BLACK if fmod(at.z * 2.6 + 0.9, 1.0) < 0.42 else tint
				m.egg(Vector3(0, 0, 0.26), Vector3(0.95, 0.9, 1.15), color, NONE, 0, 0.0, 0.1, 32, 5)
				m.paint = Callable()
				for i in 4:
					# Bands of fur: gold, black, gold, black.
					var wide := 0.95 - 0.12 * absf(i - 1.2)
					m.fuzz(Vector3(0, 0, -0.14 + i * 0.25), Vector3(wide, wide * 0.95, 0.26), color.lightened(0.15) if i % 2 == 0 else BLACK.lightened(0.05), 62, 0.12)
				m.fuzz(Vector3(0, 0, 0.62), Vector3(0.6, 0.6, 0.4), Color(0.98, 0.96, 0.9), 50, 0.14))
			Sculpt.part(head, "bumble_head", "fuzz", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.46, 0.44, 0.38), BLACK.lightened(0.06))
				m.fuzz(Vector3(0, 0.08, -0.02), Vector3(0.4, 0.36, 0.34), color, 40, 0.09)
				_feelers(m, Vector3(0, 0.16, -0.12), BLACK, 0.4, 0.024))
			_eyes(head, Vector3(0, 0.03, -0.1), 0.17, Vector3(0.14, 0.24, 0.16), eye_dark, Color(1, 1, 1))
			for side in [-1.0, 1.0]:
				_wing(root, body, "bumble_a", Vector3(side * 0.12, 1.22, 0.0), 0.95, 0.42, side, 0.35)
				_wing(root, body, "bumble_b", Vector3(side * 0.12, 1.2, 0.18), 0.62, 0.32, side, 0.75)
				S.ball(body, Vector3(0.18, 0.24, 0.2), Color(1.0, 0.8, 0.15), Vector3(side * 0.3, 0.56, 0.18), 0.2)
			_legs(root, body, id, 6, 0.62, 0.55, 0.45, BLACK.lightened(0.08), 0.055, 0.05)
		"worker", "soldier", "termite", "jaws":
			# Ants have a pinched waist; termites are pale and thick all the way.
			var ant := id in ["worker", "soldier"]
			var big := id in ["soldier", "jaws"]
			Sculpt.part(tail, id + "_back", "chitin", Vector3.ZERO, func(m) -> void:
				if ant:
					m.egg(Vector3(0, 0.1, 0.48), Vector3(0.56, 0.52, 0.72), color, NONE, 4, 0.06, 0.12)
					m.egg(Vector3(0, 0.03, 0.1), Vector3(0.14, 0.24, 0.13), dark)
					m.tube([Vector3(0, 0.06, 0.82), Vector3(0, 0.02, 0.98)], 0.04, 0.002, dark, 6)
				else:
					m.egg(Vector3(0, 0.0, 0.34), Vector3(0.66, 0.54, 1.1), color.lightened(0.18), color.lightened(0.4), 7, 0.08, 0.15))
			Sculpt.part(body, id + "_chest", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.54, -0.1), Vector3(0.32, 0.34, 0.5) if ant else Vector3(0.44, 0.4, 0.44), color.darkened(0.12), NONE, 2))
			var wide := 0.72 if big else 0.48
			Sculpt.part(head, id + "_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.06, -0.06), Vector3(wide, 0.44 if not big else 0.54, 0.46 if not big else 0.66), color if ant else Color(0.72, 0.36, 0.12), NONE, 0, 0.0, -0.25)
				var reach := 0.62 if id == "jaws" else (0.42 if big else 0.28)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * wide * 0.3, -0.05, -0.24), Vector3(side * wide * 0.52, -0.06, -0.24 - reach * 0.55), Vector3(side * 0.03, -0.06, -0.24 - reach)], 0.075 if big else 0.05, 0.008, dark.darkened(0.3), 8)
					if big:
						m.tube([Vector3(side * wide * 0.46, -0.06, -0.24 - reach * 0.5), Vector3(side * wide * 0.2, -0.06, -0.26 - reach * 0.55)], 0.035, 0.002, dark.darkened(0.3), 5)
				_feelers(m, Vector3(0, 0.2, -0.16), dark, 0.55, 0.022))
			_eyes(head, Vector3(0, 0.15, -0.2), wide * 0.41, Vector3(0.14, 0.17, 0.13) * (1.3 if big else 1.0), eye_dark, glint)
			_legs(root, body, id, 6, 0.42, 0.68 if ant else 0.56, 0.52, dark, 0.045, 0.2)
		"hopper":
			# Sand hopper: a curled, shell-backed shrimp that jumps.
			Sculpt.part(tail, "hopper_back", "chitin", Vector3.ZERO, func(m) -> void:
				for i in 6:
					var t := i / 5.0
					m.egg(Vector3(0, 0.16 * sin(t * PI) - t * 0.22, -0.16 + t * 0.78), Vector3(0.5 - t * 0.2, 0.62 - t * 0.3, 0.32), color.darkened(0.12 * (i % 2)))
				m.tube([Vector3(0, -0.2, 0.62), Vector3(0, -0.32, 0.8), Vector3(0, -0.38, 0.72)], 0.06, 0.01, dark, 6))
			Sculpt.part(head, "hopper_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.0, 0.0), Vector3(0.4, 0.44, 0.36), color.lightened(0.1))
				_feelers(m, Vector3(0, 0.08, -0.14), Color(0.9, 0.45, 0.3), 0.95, 0.02))
			_eyes(head, Vector3(0, 0.08, -0.1), 0.16, Vector3(0.13, 0.13, 0.13), eye_dark, glint)
			_legs(root, body, id, 8, 0.34, 0.5, 0.5, color.darkened(0.3), 0.04, 0.16)
		"antlion":
			# A bristly sand ambusher with sickle jaws.
			Sculpt.part(tail, "antlion_back", "fuzz", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return tint.darkened(0.35) if sin(at.x * 16.0) * sin(at.z * 13.0) > 0.3 else tint
				m.egg(Vector3(0, -0.02, 0.28), Vector3(0.98, 0.66, 1.15), color, color.lightened(0.2), 7, 0.0, 0.2, 32, 4)
				m.paint = Callable()
				m.fuzz(Vector3(0, 0, 0.28), Vector3(1.0, 0.66, 1.15), dark, 80, 0.16))
			Sculpt.part(head, "antlion_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.06, -0.02), Vector3(0.5, 0.3, 0.5), color.darkened(0.25))
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.16, -0.06, -0.2), Vector3(side * 0.42, 0.0, -0.5), Vector3(side * 0.34, 0.04, -0.85), Vector3(side * 0.06, 0.04, -1.0)], 0.07, 0.006, Color(0.36, 0.16, 0.08), 8)
					for k in 3:
						var at := Vector3(side * (0.4 - k * 0.02), 0.0, -0.48 - k * 0.14)
						m.tube([at, at + Vector3(-side * 0.14, 0, -0.03)], 0.028, 0.002, Color(0.36, 0.16, 0.08), 5))
			_eyes(head, Vector3(0, 0.05, -0.12), 0.18, Vector3(0.11, 0.11, 0.11), eye_dark, Color(1.0, 0.5, 0.2))
			_legs(root, body, id, 6, 0.32, 0.68, 0.5, dark, 0.055, 0.14)
		"strider":
			# Water strider: a slim hull on four very long oars.
			tail.position.y = 0.72
			head.position = Vector3(0, 0.74, -0.46)
			Sculpt.part(tail, "strider_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.body([Vector3(0, 0, -0.45), Vector3(0, 0.03, -0.25), Vector3(0, 0.04, 0.25), Vector3(0, 0.0, 0.7), Vector3(0, 0, 0.85)],
						[Vector2(0.06, 0.06), Vector2(0.18, 0.13), Vector2(0.2, 0.14), Vector2(0.1, 0.08), Vector2(0.01, 0.01)], color, Color(0.82, 0.9, 0.95), 5, 14))
			Sculpt.part(head, "strider_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.28, 0.24, 0.3), dark)
				m.tube([Vector3(0, -0.06, -0.12), Vector3(0, -0.2, -0.26)], 0.035, 0.008, dark, 6)
				_feelers(m, Vector3(0, 0.05, -0.1), dark, 0.5, 0.02))
			_eyes(head, Vector3(0, 0.05, -0.05), 0.15, Vector3(0.13, 0.13, 0.13), Color(0.5, 0.1, 0.1), glint)
			_legs(root, body, id, 4, 0.68, 1.35, 1.0, dark, 0.04, 0.42)
			_legs(root, body, id + "_arm", 2, 0.66, 0.4, 0.55, dark, 0.04, 0.0)
		"boatman":
			# Water boatman: a glossy hull and two paddles.
			Sculpt.part(tail, "boatman_back", "chitin", Vector3.ZERO, func(m) -> void:
				_covers(m, Vector3(0, 0.02, 0.22), Vector3(0.82, 0.58, 1.25), color, func(at: Vector3, tint: Color) -> Color:
					return tint.lightened(0.4) if sin(at.z * 26.0 + absf(at.x) * 9.0) > 0.55 else tint))
			Sculpt.part(head, "boatman_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.0, 0.04), Vector3(0.66, 0.4, 0.34), color.lightened(0.25)))
			_eyes(head, Vector3(0, 0.04, -0.02), 0.26, Vector3(0.2, 0.24, 0.18), Color(0.55, 0.08, 0.06), glint)
			_legs(root, body, id, 4, 0.34, 0.5, 0.42, dark, 0.05, 0.1)
			for side in [-1.0, 1.0]:
				var oar := _joint(root, body, "legs", Vector3(side * 0.3, 0.38, 0.1))
				Sculpt.part(oar, "boatman_oar_%d" % side, "chitin", Vector3.ZERO, func(m) -> void:
					m.tube([Vector3.ZERO, Vector3(side * 0.55, 0.16, -0.05), Vector3(side * 1.05, -0.12, 0.3)], 0.065, 0.05, dark, 8)
					m.body([Vector3(side * 0.95, -0.08, 0.22), Vector3(side * 1.2, -0.18, 0.42), Vector3(side * 1.38, -0.24, 0.6)], [Vector2(0.05, 0.03), Vector2(0.14, 0.03), Vector2(0.02, 0.01)], color.lightened(0.3), NONE, 0, 10))
		"hornworm":
			# Tomato hornworm: a fat green caterpillar with a horn on its tail.
			tail.position = Vector3(0, 0.44, -0.1)
			head.position = Vector3(0, 0.56, -0.62)
			for i in 6:
				# Each bump sits on its own hinge, so it ripples as it crawls.
				var at := Vector3(0, -0.02 + 0.07 * sin(i * 1.3), -0.3 + i * 0.3)
				var wide := 0.66 - 0.05 * absf(i - 2.0)
				Sculpt.part(tail, "hornworm_%d" % i, "chitin", at, func(m) -> void:
					m.paint = func(spot: Vector3, tint: Color) -> Color:
						return Color(0.95, 0.98, 0.8) if absf(absf(spot.x) - wide * 0.38 + spot.y * 0.5 - spot.z * 0.5) < 0.05 and spot.y > -0.12 else tint
					m.egg(Vector3.ZERO, Vector3(wide, wide * 0.98, 0.5), color.darkened(0.08 * (i % 2)), color.lightened(0.3), 0, 0.0, 0.0, 28, 4)
					m.paint = Callable()
					for side in [-1.0, 1.0]:
						m.egg(Vector3(side * wide * 0.47, -0.04, 0.05), Vector3(0.06, 0.1, 0.1), Color(0.85, 0.2, 0.15))
						m.egg(Vector3(side * wide * 0.28, -wide * 0.48, 0), Vector3(0.17, 0.2, 0.18), color.darkened(0.25))
					if i == 5:
						m.tube([Vector3(0, 0.16, 0.12), Vector3(0, 0.48, 0.28), Vector3(0, 0.62, 0.5)], 0.09, 0.008, Color(0.85, 0.2, 0.15), 8))
			Sculpt.part(head, "hornworm_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.5, 0.52, 0.42), color.lightened(0.12), color.lightened(0.4))
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.1, -0.16, -0.16), Vector3(side * 0.02, -0.22, -0.24)], 0.05, 0.01, dark, 6))
			_eyes(head, Vector3(0, 0.06, -0.13), 0.15, Vector3(0.15, 0.19, 0.13), eye_dark, Color(1, 1, 1))
		"stinkbug":
			# A walking shield with a cloud brewing underneath.
			Sculpt.part(tail, "stinkbug_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.body([Vector3(0, 0.02, -0.32), Vector3(0, 0.06, -0.12), Vector3(0, 0.1, 0.12), Vector3(0, 0.04, 0.55), Vector3(0, -0.02, 0.82)],
						[Vector2(0.28, 0.12), Vector2(0.66, 0.22), Vector2(0.56, 0.26), Vector2(0.34, 0.17), Vector2(0.06, 0.05)], color, color.lightened(0.35), 0, 22)
				m.body([Vector3(0, 0.27, -0.06), Vector3(0, 0.34, 0.14), Vector3(0, 0.2, 0.55)], [Vector2(0.34, 0.05), Vector2(0.24, 0.06), Vector2(0.03, 0.02)], color.darkened(0.3), NONE, 0, 14)
				for side in [-1.0, 1.0]:
					for k in 4:
						m.egg(Vector3(side * (0.56 - k * 0.09), 0.05, 0.05 + k * 0.17), Vector3(0.1, 0.1, 0.1), Color(1.0, 0.62, 0.15)))
			Sculpt.part(head, "stinkbug_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.0, 0.0), Vector3(0.36, 0.26, 0.4), color.darkened(0.15))
				_feelers(m, Vector3(0, 0.06, -0.14), dark, 0.6, 0.022))
			_eyes(head, Vector3(0, 0.06, -0.02), 0.17, Vector3(0.11, 0.12, 0.11), Color(0.6, 0.12, 0.08), glint)
			_legs(root, body, id, 6, 0.4, 0.72, 0.56, dark, 0.045, 0.1)
		"fly":
			# Housefly: mostly eyes.
			tail.position.y = 0.72
			head.position = Vector3(0, 0.78, -0.42)
			Sculpt.part(tail, "fly_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.04, 0.36), Vector3(0.56, 0.5, 0.74), color.lightened(0.12), Color(0.85, 0.8, 0.65), 4)
				m.egg(Vector3(0, 0.05, -0.08), Vector3(0.58, 0.56, 0.58), color)
				m.fuzz(Vector3(0, 0.05, 0.1), Vector3(0.58, 0.54, 0.9), BLACK, 46, 0.15))
			Sculpt.part(head, "fly_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.42, 0.42, 0.28), Color(0.75, 0.72, 0.66))
				m.tube([Vector3(0, -0.14, -0.1), Vector3(0, -0.34, -0.16), Vector3(0, -0.38, -0.18)], 0.05, 0.085, dark, 8))
			_eyes(head, Vector3(0, 0.05, -0.04), 0.19, Vector3(0.28, 0.38, 0.28), Color(0.72, 0.1, 0.08), Color(1.0, 0.55, 0.4))
			for side in [-1.0, 1.0]:
				_wing(root, body, "fly", Vector3(side * 0.14, 0.98, 0.02), 1.0, 0.44, side, 0.75)
			_legs(root, body, id, 6, 0.55, 0.55, 0.5, BLACK.lightened(0.05), 0.045, 0.05)
		"roach":
			# Long feelers, flat glossy back, spiny legs.
			Sculpt.part(tail, "roach_back", "chitin", Vector3.ZERO, func(m) -> void:
				_covers(m, Vector3(0, -0.06, 0.34), Vector3(0.86, 0.42, 1.5), color)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.12, -0.08, 1.02), Vector3(side * 0.24, -0.04, 1.28)], 0.04, 0.006, dark, 6)
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return dark if Vector2(absf(at.x) - 0.14, at.z + 0.28).length() < 0.11 else tint
				m.egg(Vector3(0, 0.0, -0.28), Vector3(0.78, 0.34, 0.5), color.lightened(0.35), NONE, 0, 0.0, 0.0, 32, 4)
				m.paint = Callable())
			head.position = Vector3(0, 0.42, -0.56)
			Sculpt.part(head, "roach_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3.ZERO, Vector3(0.34, 0.32, 0.24), dark)
				_feelers(m, Vector3(0, 0.06, -0.06), color, 1.25, 0.022))
			_eyes(head, Vector3(0, 0.04, -0.05), 0.13, Vector3(0.11, 0.15, 0.1), eye_dark, glint)
			_legs(root, body, id, 6, 0.36, 0.78, 0.66, color.darkened(0.25), 0.055, 0.14)
		"earwig":
			# Long and low, with pincers at the back.
			Sculpt.part(tail, "earwig_back", "chitin", Vector3.ZERO, func(m) -> void:
				m.body([Vector3(0, -0.06, -0.2), Vector3(0, -0.02, 0.05), Vector3(0, 0.0, 0.6), Vector3(0, 0.05, 1.0), Vector3(0, 0.08, 1.1)],
						[Vector2(0.2, 0.15), Vector2(0.27, 0.19), Vector2(0.3, 0.2), Vector2(0.22, 0.15), Vector2(0.06, 0.05)], color, NONE, 8, 16)
				m.egg(Vector3(0, 0.1, 0.06), Vector3(0.5, 0.2, 0.44), color.lightened(0.35))
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.1, 0.08, 1.05), Vector3(side * 0.34, 0.14, 1.32), Vector3(side * 0.26, 0.22, 1.62), Vector3(side * 0.03, 0.26, 1.74)], 0.075, 0.01, Color(0.75, 0.35, 0.12), 8))
			Sculpt.part(head, "earwig_head", "chitin", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, -0.06, 0.02), Vector3(0.38, 0.3, 0.38), color.darkened(0.2))
				_feelers(m, Vector3(0, 0.02, -0.12), color, 0.8, 0.022))
			_eyes(head, Vector3(0, 0.0, -0.06), 0.16, Vector3(0.11, 0.12, 0.11), eye_dark, glint)
			_legs(root, body, id, 6, 0.38, 0.6, 0.5, color.lightened(0.15), 0.045, 0.12)
		"jumper":
			# Jumping spider: huge front eyes, stout furry legs.
			head.position = Vector3(0, 0.52, -0.3)
			Sculpt.part(tail, "jumper_back", "fuzz", Vector3.ZERO, func(m) -> void:
				m.paint = func(at: Vector3, tint: Color) -> Color:
					return Color(0.95, 0.9, 0.8) if absf(at.x) < 0.1 and fmod(at.z * 4.0 + 1.0, 1.0) < 0.5 and at.y > 0.0 else tint
				m.egg(Vector3(0, 0.0, 0.44), Vector3(0.72, 0.62, 0.84), color, NONE, 0, 0.0, 0.15, 28, 4)
				m.paint = Callable()
				m.fuzz(Vector3(0, 0, 0.44), Vector3(0.72, 0.62, 0.84), color.lightened(0.2), 80, 0.1))
			Sculpt.part(head, "jumper_head", "fuzz", Vector3.ZERO, func(m) -> void:
				m.egg(Vector3(0, 0.02, 0.08), Vector3(0.68, 0.56, 0.62), color.darkened(0.2))
				m.fuzz(Vector3(0, 0.08, 0.1), Vector3(0.66, 0.5, 0.58), color.lightened(0.25), 50, 0.09)
				for side in [-1.0, 1.0]:
					m.tube([Vector3(side * 0.1, -0.16, -0.18), Vector3(side * 0.11, -0.34, -0.24)], 0.08, 0.03, Color(0.2, 0.75, 0.6), 8))
			_eyes(head, Vector3(0, 0.06, -0.2), 0.13, Vector3(0.24, 0.25, 0.16), BLACK, Color(0.6, 1.0, 0.9))
			_eyes(head, Vector3(0, 0.12, -0.1), 0.29, Vector3(0.12, 0.12, 0.12), BLACK, Color(0.6, 1.0, 0.9))
			_legs(root, body, id, 8, 0.38, 0.66, 0.68, color.darkened(0.3), 0.075, 0.2)


# --- bosses ----------------------------------------------------------------------

## Bosses are big. Each has two parts in metadata "weak" that break off.
static func boss(id: String) -> Node3D:
	var root := _root()
	var weak := []
	match id:
		"winter":
			weak = _winter(root)
		"autumn":
			weak = _autumn(root)
		"dog":
			weak = _dog(root)
		"mower":
			weak = _mower(root)
		"chicken":
			weak = _chicken(root)
	root.set_meta("weak", weak)
	return root


## Long arms ending in claws, for the two spirits.
static func _spirit_arm(root: Node3D, key: String, finish: String, side: float, at: Vector3, color: Color, claw: Color, thick: float) -> void:
	var arm := _joint(root, root, "arms", at)
	Sculpt.part(arm, "%s_arm_%d" % [key, side], finish, Vector3.ZERO, func(m) -> void:
		var elbow := Vector3(side * 1.5, -0.9, -0.2)
		var hand := Vector3(side * 2.1, -0.9, -1.6)
		m.body([Vector3(-side * 0.3, 0.1, 0), Vector3(side * 0.7, -0.25, 0), elbow, hand.lerp(elbow, 0.4), hand],
				[Vector2(thick, thick) * 1.3, Vector2(thick, thick) * 1.1, Vector2(thick, thick) * 0.8, Vector2(thick, thick) * 0.85, Vector2(thick, thick) * 0.55], color, NONE, 0, 12)
		for f in 4:
			var base := hand + Vector3(side * (f - 1.5) * 0.2, 0.02, -0.1)
			m.tube([base, base + Vector3(side * (f - 1.5) * 0.12, 0.12, -0.45), base + Vector3(side * (f - 1.5) * 0.14, -0.2, -0.95)], thick * 0.36, 0.01, claw, 7))


static func _winter(root: Node3D) -> Array:
	var ice := Color(0.55, 0.76, 0.95)
	var frost := Color(0.88, 0.95, 1.0)
	Sculpt.part(root, "winter_gown", "ice", Vector3.ZERO, func(m) -> void:
		m.paint = func(at: Vector3, tint: Color) -> Color:
			return tint.lerp(frost, clampf((1.9 - at.y) * 0.6, 0.0, 1.0)).darkened(0.25 * pow(absf(sin(atan2(at.z, at.x) * 7.0)), 4.0))
		m.body([Vector3(0, 0.3, 0), Vector3(0, 0.7, 0), Vector3(0, 2.4, 0), Vector3(0, 4.2, 0), Vector3(0, 5.2, 0), Vector3(0, 6.1, 0), Vector3(0, 6.6, 0)],
				[Vector2(2.3, 2.3), Vector2(2.6, 2.5), Vector2(1.7, 1.6), Vector2(0.85, 0.75), Vector2(1.25, 0.95), Vector2(0.95, 0.7), Vector2(0.3, 0.3)], ice, NONE, 0, 56, Vector3.BACK)
		m.paint = Callable()
		for i in 22:
			# Icicles hanging from the hem, and a jagged collar.
			var a := TAU * i / 22.0
			var rim := Vector3(cos(a) * 2.45, 0.75, sin(a) * 2.35)
			m.tube([rim, rim + Vector3(cos(a) * 0.15, -0.5 - (i * 7 % 5) * 0.09, sin(a) * 0.15)], 0.17, 0.01, frost, 5)
			if i % 2 == 0 and sin(a) > -0.6:
				var neck := Vector3(cos(a) * 0.85, 6.1, sin(a) * 0.65)
				m.tube([neck, neck + Vector3(cos(a) * 0.9, 1.0 + (i % 3) * 0.25, sin(a) * 0.7)], 0.17, 0.01, frost, 5))
	var head := _joint(root, root, "heads", Vector3(0, 6.6, -0.05))
	Sculpt.part(head, "winter_head", "ice", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, -0.15, 0), Vector3(0, 0.15, -0.12), Vector3(0, 0.75, -0.05), Vector3(0, 1.3, 0.05), Vector3(0, 1.55, 0.1)],
				[Vector2(0.3, 0.3), Vector2(0.45, 0.5), Vector2(0.72, 0.75), Vector2(0.55, 0.6), Vector2(0.1, 0.1)], frost, NONE, 0, 20, Vector3.BACK)
		m.tube([Vector3(0, 0.75, -0.75), Vector3(0, 0.5, -0.95), Vector3(0, 0.45, -0.85)], 0.09, 0.04, frost, 7)
		for i in 15:
			# Hair of long icicles sweeping back.
			var x := (i - 7) / 7.0
			var top := Vector3(x * 0.6, 1.25 - absf(x) * 0.5, 0.25)
			m.tube([top, top + Vector3(x * 0.5, -0.2, 0.7), top + Vector3(x * 0.9, -1.7 - (i % 3) * 0.3, 1.0)], 0.2, 0.01, ice.lightened(0.25), 5))
	for side in [-1.0, 1.0]:
		var eye := S.ball(head, Vector3(0.34, 0.13, 0.16), Color(0.2, 0.8, 1.0), Vector3(side * 0.32, 0.8, -0.68), 3.0)
		eye.rotation.z = side * 0.4
		_spirit_arm(root, "winter", "ice", side, Vector3(side * 1.0, 5.7, -0.05), ice, frost, 0.3)
	var crown := S.pivot(head, Vector3(0, 1.25, 0))
	Sculpt.part(crown, "winter_crown", "ice", Vector3.ZERO, func(m) -> void:
		for i in 9:
			var a := TAU * i / 9.0
			var at := Vector3(cos(a) * 0.62, 0, sin(a) * 0.62)
			m.tube([at, at + Vector3(cos(a) * 0.45, 1.0 + (i % 3) * 0.35, sin(a) * 0.45)], 0.19, 0.01, Color(0.45, 0.8, 1.0), 5))
	var heart := S.ball(root, Vector3(0.75, 1.0, 0.5), Color(0.2, 0.6, 1.0), Vector3(0, 5.2, -0.95), 2.0)
	var ring := S.pivot(root, Vector3(0, 3.2, 0))
	root.set_meta("orbit", [ring])
	Sculpt.part(ring, "winter_shards", "ice", Vector3.ZERO, func(m) -> void:
		for i in 11:
			var a := TAU * i / 11.0
			var at := Vector3(cos(a) * 3.6, sin(a * 3.0) * 0.9, sin(a) * 3.6)
			var long := Vector3(0.25 * cos(i), 0.55 + (i % 3) * 0.2, 0.25 * sin(i))
			m.body([at - long, at, at + long], [Vector2(0.01, 0.01), Vector2(0.24, 0.2), Vector2(0.01, 0.01)], frost, NONE, 0, 6, Vector3.BACK, 2))
	return [crown, heart]


static func _autumn(root: Node3D) -> Array:
	var cloak := Color(0.24, 0.11, 0.07)
	var bark := Color(0.22, 0.14, 0.08)
	var leaves := [Color(0.82, 0.33, 0.06), Color(0.68, 0.12, 0.06), Color(0.88, 0.6, 0.1), Color(0.5, 0.2, 0.07)]
	Sculpt.part(root, "autumn_cloak", "bark", Vector3.ZERO, func(m) -> void:
		m.paint = func(at: Vector3, tint: Color) -> Color:
			return tint.darkened(0.4 * pow(absf(sin(atan2(at.z, at.x) * 5.0 + at.y * 0.6)), 3.0))
		m.body([Vector3(0, 0.5, 0), Vector3(0, 1.0, 0), Vector3(0, 3.2, 0), Vector3(0, 5.0, 0), Vector3(0, 5.7, 0)],
				[Vector2(1.9, 1.9), Vector2(2.1, 2.0), Vector2(1.5, 1.3), Vector2(1.15, 0.85), Vector2(0.5, 0.5)], cloak, NONE, 0, 40, Vector3.BACK))
	Sculpt.part(root, "autumn_leaves", "petal", Vector3.ZERO, func(m) -> void:
		# Shingled rows of fallen leaves make up the cloak.
		for row in 9:
			var y := 0.9 + row * 0.53
			var r := lerpf(2.1, 1.0, row / 8.0)
			for i in 20 - row:
				var a := TAU * (i + (row % 2) * 0.5) / (20 - row)
				var turn := Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, 2.55 - ((i * 5 + row) % 4) * 0.13)
				m.blade(Transform3D(turn, Vector3(cos(a) * r, y + 0.3, sin(a) * r * 0.92)), 1.15, 0.7, -0.5, 0.5, 0.25, leaves[(i * 3 + row) % 4].darkened(0.35), leaves[(i * 3 + row) % 4], 4))
	var head := _joint(root, root, "heads", Vector3(0, 5.7, 0))
	Sculpt.part(head, "autumn_hood", "bark", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, -0.5, 0.1), Vector3(0, 0.1, 0.15), Vector3(0, 0.9, 0.15), Vector3(0, 1.6, 0.35), Vector3(0, 1.9, 0.7)],
				[Vector2(0.9, 0.75), Vector2(1.05, 0.95), Vector2(0.95, 0.95), Vector2(0.5, 0.55), Vector2(0.05, 0.05)], cloak.darkened(0.25), NONE, 0, 22, Vector3.BACK)
		for side in [-1.0, 1.0]:
			# Branching antlers.
			var main := [Vector3(side * 0.5, 1.2, 0.2), Vector3(side * 1.1, 2.0, 0.3), Vector3(side * 1.5, 2.9, 0.1), Vector3(side * 2.2, 3.7, 0.3)]
			m.tube(main, 0.17, 0.03, bark, 9)
			m.tube([main[1], Vector3(side * 1.9, 2.2, 0.0), Vector3(side * 2.4, 2.7, -0.2)], 0.1, 0.02, bark, 7)
			m.tube([main[2], Vector3(side * 1.3, 3.5, -0.1), Vector3(side * 1.1, 4.0, -0.2)], 0.09, 0.02, bark, 7)
			m.tube([main[1], Vector3(side * 0.8, 2.6, 0.1), Vector3(side * 0.7, 3.1, 0.0)], 0.08, 0.015, bark, 7))
	var mask := S.pivot(head, Vector3(0, 0.55, -0.78))
	Sculpt.part(mask, "autumn_mask", "bark", Vector3.ZERO, func(m) -> void:
		# An acorn face: smooth nut below, scaly cap above.
		m.body([Vector3(0, -0.95, -0.05), Vector3(0, -0.6, 0), Vector3(0, 0.1, 0), Vector3(0, 0.5, 0)],
				[Vector2(0.03, 0.03), Vector2(0.42, 0.24), Vector2(0.68, 0.34), Vector2(0.6, 0.3)], Color(0.66, 0.42, 0.18), NONE, 0, 20, Vector3.BACK)
		m.body([Vector3(0, 0.3, 0), Vector3(0, 0.42, 0), Vector3(0, 0.75, 0.02), Vector3(0, 0.95, 0.05), Vector3(0, 1.2, 0.05)],
				[Vector2(0.72, 0.4), Vector2(0.78, 0.45), Vector2(0.55, 0.36), Vector2(0.1, 0.1), Vector2(0.06, 0.06)], Color(0.34, 0.2, 0.09), NONE, 5, 20, Vector3.BACK)
		for i in 5:
			m.tube([Vector3((i - 2) * 0.13, -0.38, -0.27), Vector3((i - 2) * 0.13, -0.5, -0.3)], 0.06, 0.01, BLACK, 5))
	for side in [-1.0, 1.0]:
		var eye := S.ball(mask, Vector3(0.3, 0.2, 0.14), Color(1.0, 0.55, 0.05), Vector3(side * 0.27, 0.02, -0.31), 4.0)
		eye.rotation.z = side * 0.45
		_spirit_arm(root, "autumn", "bark", side, Vector3(side * 0.95, 4.9, 0), bark, bark.lightened(0.1), 0.22)
	var lantern := S.pivot(root, Vector3(0, 3.9, -1.5))
	S.ball(lantern, Vector3(0.7, 0.75, 0.6), Color(1.0, 0.45, 0.05), Vector3.ZERO, 2.5)
	Sculpt.part(lantern, "autumn_lantern", "bark", Vector3.ZERO, func(m) -> void:
		for i in 6:
			var a := TAU * i / 6.0
			m.tube([Vector3(0, 0.5, 0), Vector3(cos(a) * 0.43, 0.1, sin(a) * 0.38), Vector3(cos(a) * 0.38, -0.25, sin(a) * 0.33), Vector3(0, -0.48, 0)], 0.045, 0.045, bark, 6))
	var ring := S.pivot(root, Vector3(0, 2.2, 0))
	root.set_meta("orbit", [ring])
	Sculpt.part(ring, "autumn_ring", "petal", Vector3.ZERO, func(m) -> void:
		for i in 26:
			var a := i * 2.4
			var r := 2.9 + (i % 4) * 0.3
			var turn := Basis.from_euler(Vector3(i * 1.3, a, i * 0.7))
			m.blade(Transform3D(turn, Vector3(cos(a) * r, sin(i * 1.7) * 1.9, sin(a) * r)), 0.8, 0.5, 0.6, 0.5, 0.3, leaves[i % 4].darkened(0.2), leaves[i % 4], 4))
	return [mask, lantern]


static func _dog(root: Node3D) -> Array:
	var fur := Color(0.6, 0.37, 0.17)
	var cream := Color(0.9, 0.8, 0.62)
	Sculpt.part(root, "dog_body", "fur", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 4.2, -2.3), Vector3(0, 4.0, -1.5), Vector3(0, 3.9, 0.0), Vector3(0, 4.05, 1.8), Vector3(0, 4.1, 3.2), Vector3(0, 4.1, 3.9)],
				[Vector2(1.1, 1.3), Vector2(1.75, 1.85), Vector2(1.6, 1.6), Vector2(1.45, 1.35), Vector2(1.45, 1.4), Vector2(0.5, 0.6)], fur, cream, 0, 24)
		m.fuzz(Vector3(0, 3.9, 0.6), Vector3(3.3, 3.3, 6.2), fur.lightened(0.08), 420, 0.5, 0.07)
		m.fuzz(Vector3(0, 3.5, -1.9), Vector3(2.4, 2.6, 1.8), cream, 130, 0.5, 0.07))
	var head := _joint(root, root, "heads", Vector3(0, 5.2, -2.3))
	Sculpt.part(head, "dog_head", "fur", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, -0.7, 0.5), Vector3(0, 0.3, -0.1), Vector3(0, 1.1, -0.6)], [Vector2(1.2, 1.25), Vector2(1.15, 1.15), Vector2(0.9, 0.9)], fur, cream, 0, 20, Vector3.BACK)
		m.paint = func(at: Vector3, tint: Color) -> Color:
			return cream if absf(at.x) < 0.24 + maxf(0.0, -at.z - 1.6) * 0.5 or at.y < 0.5 and at.z < -1.3 else tint
		m.egg(Vector3(0, 1.05, -0.75), Vector3(2.9, 2.5, 2.7), fur, NONE, 0, 0.0, 0.0, 48, 5)
		m.body([Vector3(0, 0.85, -1.4), Vector3(0, 0.7, -2.1), Vector3(0, 0.62, -2.9), Vector3(0, 0.6, -3.1)], [Vector2(0.95, 0.75), Vector2(0.78, 0.58), Vector2(0.62, 0.46), Vector2(0.2, 0.2)], fur, cream, 0, 20)
		m.paint = Callable()
		m.fuzz(Vector3(0, 1.05, -0.6), Vector3(2.9, 2.5, 2.6), fur.lightened(0.08), 170, 0.34, 0.055)
		for side in [-1.0, 1.0]:
			m.body([Vector3(side * 1.0, 1.95, -0.6), Vector3(side * 1.5, 1.9, -0.6), Vector3(side * 1.8, 1.0, -0.75), Vector3(side * 1.7, 0.0, -0.9), Vector3(side * 1.65, -0.3, -0.95)],
					[Vector2(0.3, 0.3), Vector2(0.62, 0.22), Vector2(0.72, 0.2), Vector2(0.5, 0.16), Vector2(0.05, 0.05)], fur.darkened(0.45), NONE, 0, 14, Vector3.RIGHT)
			m.tube([Vector3(side * 0.95, 1.95, -1.65), Vector3(side * 0.62, 2.02, -1.85), Vector3(side * 0.3, 1.85, -1.95)], 0.12, 0.06, fur.darkened(0.55), 8))
	S.dress(S.ball(head, Vector3(0.62, 0.44, 0.42), Color(0.07, 0.05, 0.05), Vector3(0, 0.92, -3.02)), "eye")
	_eyes(head, Vector3(0, 1.5, -1.72), 0.58, Vector3(0.44, 0.46, 0.36), Color(0.28, 0.14, 0.05))
	var jaw := S.pivot(head, Vector3(0, 0.35, -1.5))
	root.set_meta("jaw", [jaw])
	Sculpt.part(jaw, "dog_jaw", "chitin", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 0, 0.2), Vector3(0, -0.05, -0.5), Vector3(0, 0, -1.2), Vector3(0, 0.05, -1.3)], [Vector2(0.65, 0.3), Vector2(0.55, 0.24), Vector2(0.38, 0.18), Vector2(0.1, 0.08)], cream.darkened(0.1), NONE, 0, 16)
		m.body([Vector3(0, 0.2, 0), Vector3(0, 0.24, -0.8), Vector3(0, 0.12, -1.35), Vector3(0, -0.2, -1.5)], [Vector2(0.34, 0.07), Vector2(0.34, 0.08), Vector2(0.28, 0.07), Vector2(0.12, 0.05)], Color(0.85, 0.32, 0.38), NONE, 0, 12)
		for side in [-1.0, 1.0]:
			m.tube([Vector3(side * 0.34, 0.12, -1.0), Vector3(side * 0.34, 0.42, -1.02)], 0.08, 0.01, WHITE, 7))
	var paws := S.pivot(root)
	var carried := []
	for side in [-1.0, 1.0]:
		for z in [-1.5, 3.0]:
			var front: bool = z < 0.0
			var leg := _joint(root, root, "legs", Vector3(side * 1.1, 3.6, z))
			var foot := Vector3(side * 0.25, -3.15, -0.25)
			Sculpt.part(leg, "dog_leg_%d_%d" % [side, int(front)], "fur", Vector3.ZERO, func(m) -> void:
				var bend := -0.1 if front else 0.55
				m.body([Vector3(0, 0.5, 0), Vector3(side * 0.15, -0.6, -0.1 if front else -0.35), Vector3(side * 0.22, -1.8, bend), Vector3(side * 0.25, -2.7, bend * 0.6), foot + Vector3(0, 0.15, 0.1)],
						[Vector2(0.75, 0.95), Vector2(0.72, 0.85), Vector2(0.45, 0.48), Vector2(0.36, 0.38), Vector2(0.42, 0.45)], fur, NONE, 0, 16, Vector3.BACK)
				m.fuzz(Vector3(side * 0.12, -0.7, 0), Vector3(1.4, 2.4, 1.6), fur.lightened(0.08), 70, 0.35, 0.055))
			var paw := Sculpt.part(paws if front else leg, "dog_paw", "fur", Vector3.ZERO if front else foot, func(m) -> void:
				m.rock(Vector3(1.25, 0.75, 1.5), cream, _dice(2), 0.1, Vector3(0, -0.02, -0.25))
				for t in 4:
					var x := (t - 1.5) * 0.3
					m.egg(Vector3(x, -0.1, -1.0 + absf(x) * 0.25), Vector3(0.36, 0.5, 0.6), cream.lightened(0.05))
					m.tube([Vector3(x, -0.15, -1.22 + absf(x) * 0.25), Vector3(x, -0.3, -1.45 + absf(x) * 0.25)], 0.07, 0.015, BLACK, 6))
			if front:
				carried.append([paw, leg, foot])
	root.set_meta("paws", carried)
	var collar := S.pivot(root, Vector3(0, 4.85, -2.15))
	var band := Sculpt.part(collar, "dog_collar", "cloth", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, -0.26, 0), Vector3(0, -0.24, 0), Vector3(0, 0.24, 0), Vector3(0, 0.26, 0)], [Vector2(1.2, 1.2), Vector2(1.45, 1.5), Vector2(1.45, 1.5), Vector2(1.2, 1.2)], Color(0.7, 0.07, 0.09), NONE, 0, 26, Vector3.BACK))
	band.rotation.x = 0.55
	S.ball(collar, Vector3(0.9, 0.9, 0.2), Color(1.0, 0.75, 0.15), Vector3(0, -1.25, -1.45), 0.8)
	var tail := _joint(root, root, "tails", Vector3(0, 4.7, 3.6))
	Sculpt.part(tail, "dog_tail", "fur", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, -0.2, -0.3), Vector3(0, 0.6, 0.7), Vector3(0, 1.8, 1.2), Vector3(0, 2.8, 0.9), Vector3(0, 3.1, 0.6)], [Vector2(0.4, 0.4), Vector2(0.42, 0.42), Vector2(0.45, 0.45), Vector2(0.28, 0.28), Vector2(0.03, 0.03)], fur, NONE, 0, 12)
		m.fuzz(Vector3(0, 1.5, 0.95), Vector3(0.9, 3.0, 1.1), cream, 80, 0.45, 0.06))
	return [paws, collar]


static func _chicken(root: Node3D) -> Array:
	var white := Color(1.0, 0.9, 0.7)
	var tan := Color(0.8, 0.5, 0.22)
	var red := Color(0.85, 0.07, 0.07)
	var horn := Color(0.98, 0.64, 0.12)
	Sculpt.part(root, "chicken_body", "fur", Vector3.ZERO, func(m) -> void:
		# A deep round breast, rising to the neck in front and the tail behind.
		m.body([Vector3(0, 4.3, -2.3), Vector3(0, 4.2, -1.7), Vector3(0, 4.1, -0.5), Vector3(0, 4.4, 1.0), Vector3(0, 5.1, 2.3), Vector3(0, 5.6, 2.9)],
				[Vector2(0.5, 0.6), Vector2(1.5, 1.5), Vector2(2.05, 1.95), Vector2(1.75, 1.6), Vector2(0.95, 0.9), Vector2(0.3, 0.3)], white, white.darkened(0.08), 0, 26)
		m.fuzz(Vector3(0, 4.0, -0.5), Vector3(4.0, 3.9, 4.2), white, 420, 0.5, 0.09)
		m.fuzz(Vector3(0, 5.0, 1.7), Vector3(2.3, 2.1, 2.4), white.lerp(tan, 0.3), 120, 0.5, 0.08))
	var neck := _joint(root, root, "heads", Vector3(0, 5.2, -1.6))
	Sculpt.part(neck, "chicken_neck", "fur", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, -0.9, 0.3), Vector3(0, 0.2, -0.1), Vector3(0, 1.5, -0.4), Vector3(0, 2.5, -0.55), Vector3(0, 3.1, -0.55)],
				[Vector2(1.4, 1.4), Vector2(1.15, 1.15), Vector2(0.72, 0.75), Vector2(0.72, 0.8), Vector2(0.25, 0.3)], white, NONE, 0, 22, Vector3.BACK)
		for ring in 4:
			# A cape of long hackle feathers.
			for i in 15:
				var a := TAU * (i + ring * 0.5) / 15.0
				var r := 0.66 + ring * 0.13
				var turn := Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, 2.78)
				m.blade(Transform3D(turn, Vector3(cos(a) * r, 1.9 - ring * 0.5, sin(a) * r - 0.4 + ring * 0.08)), 1.15, 0.42, -0.25, 0.4, 0.2, tan.darkened(0.1), tan.lerp(horn, 0.5), 4))
	Sculpt.part(neck, "chicken_beak", "chitin", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 2.5, -1.1), Vector3(0, 2.5, -1.5), Vector3(0, 2.35, -2.0), Vector3(0, 2.12, -2.3)],
				[Vector2(0.44, 0.34), Vector2(0.36, 0.28), Vector2(0.2, 0.17), Vector2(0.02, 0.02)], horn, NONE, 0, 14)
		for side in [-1.0, 1.0]:
			m.tube([Vector3(side * 0.12, 2.62, -1.62), Vector3(side * 0.13, 2.58, -1.75)], 0.045, 0.02, horn.darkened(0.6), 6)
			# Angry brows, so there's no mistaking the mood.
			m.tube([Vector3(side * 0.22, 2.9, -1.25), Vector3(side * 0.62, 3.14, -0.95)], 0.13, 0.08, white.darkened(0.35), 8))
	Sculpt.part(neck, "chicken_wattle", "petal", Vector3.ZERO, func(m) -> void:
		for side in [-1.0, 1.0]:
			m.egg(Vector3(side * 0.2, 1.75, -1.25), Vector3(0.34, 0.95, 0.32), red)
			m.egg(Vector3(side * 0.66, 2.55, -0.75), Vector3(0.2, 0.75, 0.7), red))
	_eyes(neck, Vector3(0, 2.72, -0.98), 0.55, Vector3(0.36, 0.44, 0.4), Color(1.0, 0.62, 0.08))
	var beak := S.pivot(neck, Vector3(0, 2.28, -1.1))
	root.set_meta("jaw", [beak])
	Sculpt.part(beak, "chicken_jaw", "chitin", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 0, 0), Vector3(0, -0.02, -0.4), Vector3(0, -0.06, -0.85)], [Vector2(0.34, 0.16), Vector2(0.24, 0.12), Vector2(0.02, 0.02)], horn.darkened(0.18), NONE, 0, 12))
	var comb := S.pivot(neck, Vector3(0, 2.95, -0.6))
	Sculpt.part(comb, "chicken_comb", "petal", Vector3.ZERO, func(m) -> void:
		for i in 5:
			var z := -0.65 + i * 0.33
			var high: float = [0.7, 1.0, 1.15, 0.95, 0.65][i]
			m.body([Vector3(0, -0.15, z), Vector3(0, high * 0.5, z + 0.02), Vector3(0, high, z + 0.12)], [Vector2(0.15, 0.27), Vector2(0.13, 0.22), Vector2(0.04, 0.05)], red, NONE, 0, 12, Vector3.BACK))
	for side in [-1.0, 1.0]:
		var wing := _joint(root, root, "arms", Vector3(side * 1.75, 5.1, -0.7))
		Sculpt.part(wing, "chicken_wing_%d" % side, "fur", Vector3.ZERO, func(m) -> void:
			m.egg(Vector3(side * 0.2, -0.75, 0.75), Vector3(0.6, 2.0, 2.6), white.darkened(0.06))
			for row in 3:
				for i in 7:
					var t := i / 6.0
					var turn := Basis(Vector3.RIGHT, lerpf(1.45, 2.5, t) - row * 0.08) * Basis(Vector3.UP, PI / 2.0)
					var at := Vector3(side * (0.32 + row * 0.07), -0.25 - t * 1.05 + row * 0.16, 1.3 - t * 1.1 - row * 0.65)
					m.blade(Transform3D(turn, at), 1.9 - row * 0.45 - t * 0.35, 0.62, side * 0.12, 0.6, 0.12, white.darkened(0.12), white.lerp(tan, 0.75 - row * 0.3), 4))
		var leg := _joint(root, root, "legs", Vector3(side * 0.95, 3.1, 0.1))
		Sculpt.part(leg, "chicken_leg_%d" % side, "fur", Vector3.ZERO, func(m) -> void:
			m.body([Vector3(0, 0.7, 0), Vector3(side * 0.05, -0.1, 0.05), Vector3(side * 0.08, -1.0, 0.25), Vector3(side * 0.08, -1.25, 0.3)],
					[Vector2(0.85, 1.05), Vector2(0.78, 0.9), Vector2(0.36, 0.38), Vector2(0.2, 0.2)], white, NONE, 0, 16, Vector3.BACK)
			m.fuzz(Vector3(side * 0.05, -0.3, 0.1), Vector3(1.5, 1.7, 1.7), white, 60, 0.4, 0.07))
		Sculpt.part(leg, "chicken_foot_%d" % side, "chitin", Vector3.ZERO, func(m) -> void:
			var heel := Vector3(side * 0.1, -2.9, 0.0)
			m.tube([Vector3(side * 0.08, -1.1, 0.3), Vector3(side * 0.09, -2.0, 0.15), heel], 0.22, 0.2, horn, 10)
			for toe in [-0.55, 0.0, 0.55]:
				var tip: Vector3 = heel + Vector3(sin(toe) * 1.35, -0.08, -cos(toe) * 1.35)
				m.tube([heel, heel.lerp(tip, 0.55) + Vector3(0, 0.12, 0), tip], 0.2, 0.12, horn, 8)
				m.tube([tip, tip + Vector3(sin(toe) * 0.3, -0.08, -cos(toe) * 0.35)], 0.11, 0.01, BLACK, 7)
			m.tube([heel, heel + Vector3(0, 0.0, 0.75)], 0.17, 0.03, horn, 8))
	var tail := _joint(root, root, "tails", Vector3(0, 5.5, 2.5))
	Sculpt.part(tail, "chicken_tail", "petal", Vector3.ZERO, func(m) -> void:
		for row in 2:
			for i in 9:
				var spread := (i - 4) / 4.0
				var turn := Basis(Vector3.BACK, -spread * 0.95) * Basis(Vector3.RIGHT, 0.5 + row * 0.35 + absf(spread) * 0.2)
				m.blade(Transform3D(turn, Vector3(spread * 0.35, -0.2, row * 0.15)), 3.1 - row * 0.6 - absf(spread) * 0.6, 0.75, 0.75, 0.65, 0.2, tan.darkened(0.25), [tan, horn.darkened(0.15)][(i + row) % 2], 6))
	return [comb, tail]


static func _chick(root: Node3D, body: Node3D, color: Color) -> void:
	var horn := Color(1.0, 0.55, 0.1)
	var tail := _joint(root, body, "tails", Vector3(0, 0.5, 0.05))
	Sculpt.part(tail, "chick_body", "fur", Vector3.ZERO, func(m) -> void:
		m.egg(Vector3.ZERO, Vector3(0.72, 0.64, 0.84), color, color.lightened(0.25))
		m.fuzz(Vector3.ZERO, Vector3(0.72, 0.64, 0.84), color.lightened(0.1), 90, 0.1, 0.022))
	var head := _joint(root, body, "heads", Vector3(0, 0.86, -0.22))
	Sculpt.part(head, "chick_head", "fur", Vector3.ZERO, func(m) -> void:
		m.egg(Vector3(0, 0.05, 0), Vector3(0.52, 0.5, 0.5), color)
		m.fuzz(Vector3(0, 0.05, 0), Vector3(0.52, 0.5, 0.5), color.lightened(0.15), 50, 0.08, 0.02)
		for i in 3:
			m.tube([Vector3(0, 0.27, 0), Vector3((i - 1) * 0.07, 0.42, 0.05)], 0.03, 0.006, color.darkened(0.1), 5))
	Sculpt.part(head, "chick_beak", "chitin", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 0.02, -0.2), Vector3(0, 0.0, -0.3), Vector3(0, -0.02, -0.42)], [Vector2(0.1, 0.08), Vector2(0.07, 0.06), Vector2(0.005, 0.005)], horn, NONE, 0, 10))
	_eyes(head, Vector3(0, 0.1, -0.17), 0.15, Vector3(0.11, 0.13, 0.1), BLACK, Color(0.9, 0.9, 1.0))
	for side in [-1.0, 1.0]:
		var wing := _joint(root, body, "arms", Vector3(side * 0.34, 0.6, -0.02))
		Sculpt.part(wing, "chick_wing_%d" % side, "fur", Vector3.ZERO, func(m) -> void:
			m.egg(Vector3(side * 0.03, -0.08, 0.14), Vector3(0.1, 0.28, 0.42), color.darkened(0.12)))
		var leg := _joint(root, body, "legs", Vector3(side * 0.16, 0.28, 0.02))
		Sculpt.part(leg, "chick_leg_%d" % side, "chitin", Vector3.ZERO, func(m) -> void:
			m.tube([Vector3.ZERO, Vector3(0, -0.26, 0)], 0.035, 0.03, horn, 6)
			for toe in [-0.5, 0.0, 0.5]:
				m.tube([Vector3(0, -0.25, 0), Vector3(sin(toe) * 0.16, -0.26, -cos(toe) * 0.16)], 0.03, 0.01, horn, 5))


static func _mower(root: Node3D) -> Array:
	var red := Color(0.72, 0.07, 0.05)
	var metal := Color(0.5, 0.52, 0.55)
	var dice := _dice(9)
	Sculpt.part(root, "mower_deck", "paint", Vector3.ZERO, func(m) -> void:
		m.rock(Vector3(5.8, 1.7, 6.6), red, dice, 0.0, Vector3(0, 1.85, 0))
		m.rock(Vector3(4.2, 0.9, 4.4), red.darkened(0.15), dice, 0.0, Vector3(0, 2.75, 0.3))
		m.rock(Vector3(1.7, 0.9, 1.6), red.darkened(0.3), dice, 0.05, Vector3(3.1, 1.9, 0.4)))
	Sculpt.part(root, "mower_frame", "metal", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 0.75, 0), Vector3(0, 0.8, 0), Vector3(0, 1.2, 0), Vector3(0, 1.25, 0)], [Vector2(2.6, 2.8), Vector2(3.0, 3.35), Vector2(3.0, 3.35), Vector2(2.6, 2.8)], metal.darkened(0.45), NONE, 0, 32, Vector3.BACK)
		for side in [-1.0, 1.0]:
			m.tube([Vector3(side * 2.0, 2.3, 2.9), Vector3(side * 2.05, 4.6, 4.2), Vector3(side * 2.0, 7.4, 6.0), Vector3(side * 1.9, 8.0, 6.6)], 0.2, 0.2, metal, 10)
		m.tube([Vector3(-2.0, 5.6, 4.85), Vector3(2.0, 5.6, 4.85)], 0.14, 0.14, metal, 9)
		# Exhaust pipe.
		m.tube([Vector3(-1.2, 3.4, 1.0), Vector3(-1.9, 3.7, 1.1), Vector3(-2.1, 4.8, 1.2)], 0.24, 0.28, metal.darkened(0.5), 12)
		for i in 11:
			# Teeth, uneven and a bit chipped.
			var x := -2.3 + i * 0.46
			var at := Vector3(x, 1.35, -3.1 + absf(x) * 0.08)
			m.tube([at, at + Vector3(0.0, -0.5, -0.28), at + Vector3(0.04, -1.0 + (i * 5 % 3) * 0.14, -0.2)], 0.2, 0.015, Color(0.86, 0.84, 0.78), 7))
	Sculpt.part(root, "mower_grip", "rubber", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(-2.3, 8.0, 6.6), Vector3(0, 8.0, 6.6), Vector3(2.3, 8.0, 6.6)], [Vector2(0.27, 0.27), Vector2(0.3, 0.3), Vector2(0.27, 0.27)], BLACK, NONE, 12, 12))
	var blade := S.pivot(root, Vector3(0, 0.55, 0))
	root.set_meta("spin", [blade])
	Sculpt.part(blade, "mower_blade", "metal", Vector3.ZERO, func(m) -> void:
		for i in 3:
			m.blade(Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, 1.57), Vector3.ZERO), 2.7, 0.8, 0.06, 0.6, 0.25, metal, metal.lightened(0.3), 4))
	var engine := S.pivot(root, Vector3(0, 3.9, 0.3))
	Sculpt.part(engine, "mower_engine", "metal", Vector3.ZERO, func(m) -> void:
		m.rock(Vector3(2.7, 2.2, 2.5), metal.darkened(0.55), dice, 0.03)
		for i in 6:
			m.rock(Vector3(3.2, 0.13, 3.0), metal, dice, 0.0, Vector3(0, -0.75 + i * 0.28, 0)))
	Sculpt.part(engine, "mower_cap", "paint", Vector3.ZERO, func(m) -> void:
		m.body([Vector3(0, 0.95, 0), Vector3(0, 1.0, 0), Vector3(0, 1.4, 0), Vector3(0, 1.6, 0), Vector3(0, 1.62, 0)], [Vector2(1.2, 1.2), Vector2(1.3, 1.3), Vector2(1.2, 1.2), Vector2(0.7, 0.7), Vector2(0.02, 0.02)], red.darkened(0.1), NONE, 0, 28, Vector3.BACK))
	var cap := S.pivot(root, Vector3(1.75, 3.35, 2.0))
	S.cylinder(cap, 0.5, 0.45, Color(1.0, 0.72, 0.1), Vector3.ZERO, 0.8)
	var wheels := []
	for side in [-1.0, 1.0]:
		for z in [-2.4, 2.4]:
			var wheel := S.pivot(root, Vector3(side * 3.2, 1.25, z))
			wheels.append(wheel)
			Sculpt.part(wheel, "mower_tyre", "rubber", Vector3.ZERO, func(m) -> void:
				m.body([Vector3(-0.45, 0, 0), Vector3(-0.4, 0, 0), Vector3(0, 0, 0), Vector3(0.4, 0, 0), Vector3(0.45, 0, 0)], [Vector2(0.7, 0.7), Vector2(1.1, 1.1), Vector2(1.2, 1.2), Vector2(1.1, 1.1), Vector2(0.7, 0.7)], BLACK, NONE, 0, 28)
				for i in 18:
					var a := TAU * i / 18.0
					m.rock(Vector3(0.8, 0.2, 0.2), BLACK.lightened(0.05), dice, 0.0, Vector3(0, cos(a) * 1.19, sin(a) * 1.19)))
			Sculpt.part(wheel, "mower_hub", "metal", Vector3.ZERO, func(m) -> void:
				m.body([Vector3(-0.52, 0, 0), Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.52, 0, 0)], [Vector2(0.3, 0.3), Vector2(0.62, 0.62), Vector2(0.62, 0.62), Vector2(0.3, 0.3)], metal, NONE, 0, 20)
				for way in [-1.0, 1.0]:
					for i in 5:
						var a := TAU * i / 5.0
						m.rock(Vector3(0.12, 0.16, 0.16), metal.darkened(0.5), dice, 0.0, Vector3(way * 0.54, cos(a) * 0.38, sin(a) * 0.38)))
		var eye := S.ball(root, Vector3(1.25, 0.6, 0.4), Color(1.0, 0.9, 0.5), Vector3(side * 1.55, 2.2, -3.15), 2.5)
		eye.rotation.z = side * 0.28
		Sculpt.part(root, "mower_brow_%d" % side, "paint", Vector3.ZERO, func(m) -> void:
			m.body([Vector3(side * 0.7, 2.25, -3.3), Vector3(side * 1.5, 2.62, -3.42), Vector3(side * 2.4, 2.85, -3.1)], [Vector2(0.12, 0.14), Vector2(0.28, 0.2), Vector2(0.1, 0.1)], red.darkened(0.55), NONE, 0, 10))
	root.set_meta("wheels", wheels)
	return [engine, cap]
