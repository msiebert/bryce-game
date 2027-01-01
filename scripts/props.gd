extends RefCounted
## Things in the yard that break open. Each area has a small kind and one big,
## tough kind. Models are about 1 wide at size 1.

const S = preload("res://scripts/shapes.gd")
const Sculpt = preload("res://scripts/sculpt.gd")
const Icons = preload("res://scripts/icons.gd")


static func build(root: Node3D, info: Dictionary) -> void:
	var g := S.pivot(root)
	g.scale = Vector3.ONE * info.size * 1.6
	var c: Color = info.color
	match info.shape:
		"puff":  # a round puffball, or a shell of sand
			S.dress(S.ball(g, Vector3(1.0, 0.95, 1.0), c, Vector3(0, 0.46, 0)), "fuzz")
			for i in 6:
				var a := i * 2.4
				S.dress(S.ball(g, Vector3.ONE * 0.16, c.darkened(0.2), Vector3(cos(a) * 0.36, 0.62 + 0.05 * i, sin(a) * 0.36)), "fuzz")
			S.dress(S.ball(g, Vector3(0.22, 0.1, 0.22), c.darkened(0.5), Vector3(0, 0.92, 0)), "fuzz")
		"sand":
			S.dress(S.cylinder(g, 0.55, 0.8, c, Vector3(0, 0.4, 0), 0.0, 0.42), "sand")
			for i in 4:
				S.dress(S.box(g, Vector3(0.2, 0.2, 0.2), c, Vector3(cos(i * PI / 2) * 0.32, 0.88, sin(i * PI / 2) * 0.32)), "sand")
		"fort":
			S.dress(S.cylinder(g, 0.55, 1.1, c, Vector3(0, 0.55, 0), 0.0, 0.45), "sand")
			S.dress(S.cylinder(g, 0.55, 0.25, c.lightened(0.1), Vector3(0, 1.2, 0)), "sand")
			for i in 6:
				var a := i * TAU / 6.0
				S.dress(S.box(g, Vector3(0.2, 0.22, 0.2), c.lightened(0.1), Vector3(cos(a) * 0.43, 1.42, sin(a) * 0.43)), "sand")
				S.dress(S.ball(g, Vector3(0.24, 0.24, 0.1), Color(1.0, 0.75, 0.7), Vector3(cos(a) * 0.5, 0.55, sin(a) * 0.5)), "paint").rotation.y = -a + PI / 2
		"snail":
			S.dress(S.ball(g, Vector3(0.95, 0.95, 0.6), c, Vector3(0, 0.5, 0)), "paint")
			S.dress(S.ball(g, Vector3(0.66, 0.66, 0.72), c.lightened(0.25), Vector3(0.06, 0.52, 0)), "paint")
			S.dress(S.ball(g, Vector3(0.36, 0.36, 0.82), c.darkened(0.25), Vector3(0.1, 0.54, 0)), "paint")
			S.dress(S.ball(g, Vector3(0.5, 0.3, 0.45), c.lightened(0.4), Vector3(-0.35, 0.14, 0)), "paint")
		"clam":
			for side in [-1.0, 1.0]:
				var half := S.pivot(g, Vector3(0, 0.42, 0.3))
				half.rotation.x = side * 0.28
				for i in 7:
					var a := (i - 3) * 0.3
					var rib := S.dress(S.ball(half, Vector3(0.28, 0.26, 1.1), c.lightened(0.12 * (i % 2)), Vector3(sin(a) * 0.45, side * 0.13, -cos(a) * 0.45)), "paint")
					rib.rotation.y = -a
			S.dress(S.ball(g, Vector3.ONE * 0.3, Color(1, 0.97, 0.92), Vector3(0, 0.42, -0.45)), "ice")
		"log":
			S.dress(S.rod(g, Vector3(-0.8, 0.42, 0), Vector3(0.8, 0.42, 0), 0.42, c), "bark")
			for side in [-1.0, 1.0]:
				S.dress(S.rod(g, Vector3(side * 0.8, 0.42, 0), Vector3(side * 0.83, 0.42, 0), 0.38, c.lightened(0.45)), "wood")
				S.dress(S.rod(g, Vector3(side * 0.82, 0.42, 0), Vector3(side * 0.85, 0.42, 0), 0.22, Color(0.12, 0.08, 0.05)), "soil")
			for i in 4:
				S.dress(S.ball(g, Vector3(0.34, 0.14, 0.3), Color(0.98, 0.7, 0.35), Vector3(-0.5 + i * 0.33, 0.8 - 0.12 * (i % 2), 0.2 - 0.3 * (i % 2))), "plant")
		"shroom":
			S.dress(S.cylinder(g, 0.2, 0.55, Color(0.95, 0.9, 0.8), Vector3(0, 0.28, 0), 0.0, 0.15), "plant")
			S.dress(S.ball(g, Vector3(0.95, 0.6, 0.95), c, Vector3(0, 0.62, 0)), "fuzz")
			for i in 5:
				var a := i * TAU / 5.0
				S.dress(S.ball(g, Vector3.ONE * 0.14, c.lightened(0.5), Vector3(cos(a) * 0.32, 0.8, sin(a) * 0.32)), "fuzz")
		"tomato":
			for i in 5:
				var a := i * TAU / 5.0
				S.dress(S.ball(g, Vector3(0.72, 0.82, 0.72), c, Vector3(cos(a) * 0.16, 0.44, sin(a) * 0.16)), "paint")
				S.dress(S.ball(g, Vector3(0.5, 0.06, 0.16), Color(0.25, 0.6, 0.2), Vector3(cos(a) * 0.2, 0.85, sin(a) * 0.2)), "plant").rotation.y = -a
			S.dress(S.rod(g, Vector3(0, 0.82, 0), Vector3(0.08, 1.08, 0), 0.05, Color(0.3, 0.5, 0.15)), "plant")
		"pumpkin":
			for i in 9:
				var a := i * TAU / 9.0
				S.dress(S.ball(g, Vector3(0.62, 0.85, 0.62), c.darkened(0.07 * (i % 2)), Vector3(cos(a) * 0.38, 0.45, sin(a) * 0.38)), "paint")
			S.dress(S.rod(g, Vector3(0, 0.8, 0), Vector3(0.16, 1.2, 0.05), 0.12, Color(0.35, 0.45, 0.15), 0.08), "bark")
			S.dress(S.ball(g, Vector3(0.8, 0.06, 0.6), Color(0.3, 0.62, 0.22), Vector3(-0.35, 0.95, 0.2)), "plant").rotation.z = 0.3
		"cube":
			S.dress(S.box(g, Vector3.ONE * 0.85, c, Vector3(0, 0.43, 0)), "ice").rotation.y = 0.4
			S.dress(S.box(g, Vector3.ONE * 0.4, c, Vector3(0.45, 0.2, -0.35)), "ice").rotation.y = 1.0
		"jar":
			S.dress(S.cylinder(g, 0.55, 1.0, Color(c, 1.0), Vector3(0, 0.5, 0), 0.0, 0.52), "paint")
			S.dress(S.cylinder(g, 0.56, 0.36, Color(0.98, 0.95, 0.88), Vector3(0, 0.5, 0)), "paint")
			S.dress(S.cylinder(g, 0.56, 0.2, Color(0.9, 0.25, 0.2), Vector3(0, 1.08, 0)), "metal")
			S.dress(S.ball(g, Vector3(0.2, 0.2, 0.2), Color(0.9, 0.25, 0.2), Vector3(0, 1.24, 0)), "metal")
			S.dress(S.ball(g, Vector3(0.34, 0.3, 0.1), Color(0.75, 0.48, 0.24), Vector3(0, 0.5, -0.55)), "fuzz")
		"pot":
			S.dress(S.cylinder(g, 0.34, 0.75, c, Vector3(0, 0.38, 0), 0.0, 0.5), "clay")
			S.dress(S.cylinder(g, 0.56, 0.2, c.lightened(0.1), Vector3(0, 0.78, 0)), "clay")
			S.dress(S.cylinder(g, 0.46, 0.04, Color(0.3, 0.2, 0.13), Vector3(0, 0.88, 0)), "soil")
		"urn":
			S.dress(S.cylinder(g, 0.32, 0.3, c, Vector3(0, 0.15, 0), 0.0, 0.22), "clay")
			S.dress(S.ball(g, Vector3(1.1, 0.95, 1.1), c, Vector3(0, 0.66, 0)), "clay")
			S.dress(S.cylinder(g, 0.3, 0.35, c, Vector3(0, 1.2, 0), 0.0, 0.42), "clay")
			for i in 10:
				var a := i * TAU / 10.0
				S.dress(S.ball(g, Vector3.ONE * 0.16, Color(0.98, 0.9, 0.6), Vector3(cos(a) * 0.54, 0.68, sin(a) * 0.54)), "paint")
		"bulb":
			for i in 8:
				var a := i * TAU / 8.0
				var petal := S.dress(S.ball(g, Vector3(0.5, 1.15, 0.22), c.lightened(0.12 * (i % 2)), Vector3(cos(a) * 0.3, 0.62, sin(a) * 0.3)), "petal")
				petal.rotation.y = PI / 2 - a
			for i in 5:
				var a := i * TAU / 5.0 + 0.3
				S.dress(S.ball(g, Vector3(0.9, 0.08, 0.34), Color(0.3, 0.62, 0.22), Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55)), "plant").rotation.y = -a
		"nest":
			for i in 5:
				S.dress(S.cylinder(g, 0.62 - i * 0.1, 0.26, c.darkened(0.06 * (i % 2)), Vector3(0, 0.13 + i * 0.25, 0), 0.0, 0.54 - i * 0.1), "earth")
			for i in 5:
				var a := i * 1.7
				S.dress(S.ball(g, Vector3.ONE * 0.16, Color(0.1, 0.06, 0.04), Vector3(cos(a) * (0.55 - i * 0.09), 0.25 + i * 0.2, sin(a) * (0.55 - i * 0.09))), "soil")
	if info.has("stat"):
		# The badge says which stat breaks it faster.
		var stat: Dictionary = Icons.STATS[info.stat]
		var badge := Sprite3D.new()
		badge.texture = Icons.badge("stat_" + info.stat, stat.color)
		badge.pixel_size = 1.5 / badge.texture.get_width()
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		badge.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		badge.position.y = info.size * 2.5 + 0.9
		root.add_child(badge)
