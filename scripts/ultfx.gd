extends RefCounted
## One show-piece animation per ultimate, themed on the bug that casts it.
## These are looks only: damage and healing stay in abilities.gd.

const Fx = preload("res://scripts/fx.gd")
const S = preload("res://scripts/shapes.gd")
const Models = preload("res://scripts/models.gd")
const Abilities = preload("res://scripts/abilities.gd")

const GOLD := Color(1.0, 0.8, 0.2)


## A short-lived scene that calls `update(age)` every step and then removes itself.
class Anim extends Node3D:
	var life := 1.0
	var age := 0.0
	var follow: Node3D
	var update := Callable()

	func _physics_process(delta: float) -> void:
		age += delta
		if follow:
			if not is_instance_valid(follow) or follow.downed:
				queue_free()
				return
			position = Vector3(follow.position.x, Fx.floor_at(follow.position), follow.position.z)
		if update.is_valid():
			update.call(age)
		if age >= life:
			queue_free()


## How long each ultimate lasts. Charge doesn't build during this time.
static func duration(ability: Dictionary) -> float:
	match ability.kind:
		"stampede":
			return 1.2
		"titan":
			return 1.2
		"flurry":
			return 1.4
		"lucky", "nova":
			return 1.5
	return ability.get("dur", 1.5)


static func play(p, ability: Dictionary) -> void:
	var world: Node = p.get_parent()
	_intro(world, p, ability.name)
	match ability.kind:
		"stampede":
			_stampede(world, p)
		"stance":
			_stance(world, p, ability.dur)
		"ball":
			_fortress(world, p, ability.dur)
		"titan":
			_titan(world, p, Abilities.aim_point(p, ability.reach), ability.radius)
		"flurry":
			_cuts(world, p)
		"warbuzz":
			_war_buzz(world, p, ability.dur)
		"lucky":
			_lucky(world, p, ability.radius)
		"swarm":
			_hive(world, p, ability.dur)
		"veil":
			_moonlight(world, p, ability.radius, ability.dur)
		"nova":
			_nova(world, p, ability.radius)
		"web":
			_web(world, Abilities.aim_ground(p, ability.reach), ability.radius, ability.dur)
		"whirl":
			_tornado(world, Abilities.aim_point(p, ability.reach), ability.radius, ability.dur)


# --- building blocks ---------------------------------------------------------

static func _anim(world: Node, at: Vector3, life: float, follow: Node3D = null) -> Anim:
	var node := Anim.new()
	node.life = life
	node.follow = follow
	node.position = Vector3(at.x, Fx.floor_at(at), at.z)
	world.add_child(node)
	return node


## A see-through, self-lit mesh with its own material so it can fade alone.
static func _shape(parent: Node, mesh: Mesh, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Fx._flat(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = pos
	parent.add_child(node)
	return node


static func _orb(parent: Node, size: Vector3, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var node := _shape(parent, mesh, color, pos)
	node.scale = size
	return node


static func _spike(parent: Node, radius: float, length: float, color: Color, pos := Vector3.ZERO, sides := 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = 0.0
	mesh.height = length
	mesh.radial_segments = sides
	return _shape(parent, mesh, color, pos)


static func _torus(parent: Node, radius: float, thickness: float, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(0.05, radius - thickness)
	mesh.outer_radius = radius
	return _shape(parent, mesh, color, pos)


static func _bar(parent: Node, size: Vector3, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _shape(parent, mesh, color, pos)


## A solid crescent: the space between a circle's edge and a shallower curve.
static func _crescent(radius: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var t := i / 24.0
		var a := lerpf(0.95, TAU - 0.95, t) - 0.45  # opens up and to the right
		var edge := Vector3(cos(a), sin(a), 0) * radius
		tool.add_vertex(edge)
		tool.add_vertex(edge * (1.0 - 0.55 * sin(t * PI)))
	return tool.commit()


## Points a spike's tip along `direction`.
static func _aim(node: Node3D, direction: Vector3) -> void:
	var up := direction.normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	node.basis = Basis(side, up, side.cross(up))


static func _fade(node: MeshInstance3D, alpha: float) -> void:
	node.material_override.albedo_color.a = clampf(alpha, 0.0, 1.0)


## 0 to 1 as it appears, back to 0 as it leaves.
static func _swell(anim: Anim, grow := 0.25, shrink := 0.35) -> float:
	return clampf(minf(anim.age / grow, (anim.life - anim.age) / shrink), 0.001, 1.0)


## Shared opening: a pillar of light, a shockwave and the move's name.
static func _intro(world: Node, p, title: String) -> void:
	var anim := _anim(world, p.position, 0.55)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.4
	mesh.bottom_radius = 1.4
	mesh.height = 14.0
	mesh.cap_top = false
	mesh.cap_bottom = false
	var pillar := _shape(anim, mesh, Color(p.color, 0.45), Vector3(0, 7, 0))
	anim.update = func(age: float) -> void:
		var t := age / anim.life
		pillar.scale = Vector3(1.0 - t, 1.0, 1.0 - t)
		_fade(pillar, 0.45 * (1.0 - t))
	Fx.ring(world, p.position, 5.0, Color(p.color, 1.0), 0.5)
	# The name rides along with the caster, so a dash can't leave it in the camera.
	var banner := _anim(world, p.position, 0.9, p)
	var label := Label3D.new()
	label.text = title.to_upper() + "!"
	label.font_size = 88
	label.font = preload("res://fonts/title.tres")
	label.outline_size = 18
	label.pixel_size = 0.012
	label.modulate = Fx.lit(GOLD)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	banner.add_child(label)
	banner.update = func(age: float) -> void:
		label.position.y = 4.0 + age
		label.modulate.a = clampf((banner.life - age) * 3.0, 0.0, 1.0)
		label.outline_modulate.a = label.modulate.a


# --- the twelve ---------------------------------------------------------------

## Rhino Beetle: a giant golden horn leads the charge and the ground cracks behind.
static func _stampede(world: Node, p) -> void:
	var anim := _anim(world, p.position, 1.1, p)
	var head := S.pivot(anim)
	var horn := _spike(head, 0.8, 4.5, Color(1.0, 0.85, 0.3, 0.75))
	_aim(horn, Vector3(0, 0.45, -1))
	horn.position = Vector3(0, 2.4, -3.0)
	var streaks := []
	for i in 8:
		var x := (i - 3.5) * 0.65
		streaks.append(_bar(head, Vector3(0.12, 0.12, 3.5), Color(1.0, 0.95, 0.7, 0.8), Vector3(x, 0.6 + (i % 3) * 0.7, 2.5)))
	var trail := [0.0]
	anim.update = func(age: float) -> void:
		head.rotation.y = p.facing
		head.scale = Vector3.ONE * _swell(anim, 0.12, 0.3)
		for i in streaks.size():
			streaks[i].position.z = 2.0 + fmod(age * 14.0 + i * 0.6, 3.0)
		if age > trail[0] and age < 0.9:
			trail[0] = age + 0.06
			Fx.burst(world, anim.position + Vector3(0, 0.3, 0), Color(0.62, 0.45, 0.25), 5, 2.2)
			var crack := _anim(world, anim.position, 1.4)
			var line := _bar(crack, Vector3(0.35, 0.05, 2.0), Color(0.2, 0.12, 0.05, 0.8), Vector3(randf_range(-0.8, 0.8), 0.15, 0))
			line.rotation.y = p.facing + randf_range(-0.7, 0.7)
			crack.update = func(a: float) -> void: _fade(line, 0.8 * (1.0 - a / crack.life))


## Goliath Beetle: amber crystals erupt into a fortress and its shell glows.
static func _stance(world: Node, p, seconds: float) -> void:
	var anim := _anim(world, p.position, seconds, p)
	var crown := S.pivot(anim)
	var shards := []
	for i in 10:
		var a := TAU * i / 10.0
		var shard := _spike(crown, 0.45, 2.6 if i % 2 == 0 else 1.7, Color(1.0, 0.72, 0.15, 0.85), Vector3(cos(a) * 2.5, -1.5, sin(a) * 2.5), 5)
		_aim(shard, Vector3(cos(a) * 0.3, 1, sin(a) * 0.3))
		shards.append(shard)
	var dome := _orb(anim, Vector3(4.6, 3.6, 4.6), Color(1.0, 0.8, 0.25, 0.16), Vector3(0, 1.0, 0))
	var wave := _torus(anim, 1.0, 0.04, Color(1.0, 0.75, 0.2, 0.8), Vector3(0, 0.2, 0))
	anim.update = func(age: float) -> void:
		var s := _swell(anim)
		crown.rotation.y = age * 0.5
		for i in shards.size():
			var rise := clampf((age - i * 0.04) * 5.0, 0.0, 1.0)
			shards[i].position.y = lerpf(-1.5, 1.0, rise) * s
		dome.scale = Vector3(4.6, 3.6, 4.6) * s * (1.0 + sin(age * 6.0) * 0.04)
		var pulse := fmod(age, 1.0)
		wave.scale = Vector3(1, 1, 1) * lerpf(1.0, 15.0, pulse)
		wave.scale.y = 1.0
		_fade(wave, 0.7 * (1.0 - pulse) * s)


## Roly-Poly: steel bands spin around the ball, throwing sparks.
static func _fortress(world: Node, p, seconds: float) -> void:
	var anim := _anim(world, p.position, seconds, p)
	var cage := S.pivot(anim, Vector3(0, 1.5, 0))
	var bands := []
	for i in 3:
		bands.append(_torus(cage, 2.4, 0.22, [Color(0.75, 0.85, 1.0, 0.85), Color(1.0, 0.8, 0.25, 0.85), Color(0.5, 0.65, 0.9, 0.85)][i]))
	var spark := [0.0]
	anim.update = func(age: float) -> void:
		cage.scale = Vector3.ONE * _swell(anim)
		bands[0].rotation = Vector3(age * 9.0, 0, 0.3)
		bands[1].rotation = Vector3(PI / 2, age * 6.0, age * 3.0)
		bands[2].rotation = Vector3(0.3, 0, age * 8.0)
		if age > spark[0]:
			spark[0] = age + 0.12
			Fx.burst(world, anim.position + Vector3(0, 0.2, 0), Color(1.0, 0.75, 0.25), 4, 2.5)
			Fx.ring(world, anim.position, 3.0, Color(0.85, 0.8, 0.65, 0.6), 0.35)


## Stag Beetle: giant pincers heave a boulder, which craters where it lands.
static func _titan(world: Node, p, to: Vector3, radius: float) -> void:
	var anim := _anim(world, p.position, 1.0, p)
	var jaws := S.pivot(anim, Vector3(0, 3.0, 0))
	var sides := []
	for side in [-1.0, 1.0]:
		var jaw := S.pivot(jaws)
		for i in 7:
			var a := i / 6.0 * 2.2 - 0.3
			_orb(jaw, Vector3.ONE * (0.75 - i * 0.07), Color(0.75, 0.2, 0.1, 0.9), Vector3(side * sin(a) * 2.2, 0, -cos(a) * 2.2 + 0.8))
		sides.append(jaw)
	anim.update = func(age: float) -> void:
		jaws.rotation.y = p.facing
		jaws.scale = Vector3.ONE * _swell(anim, 0.1, 0.3)
		var snap := clampf(1.0 - age / 0.25, 0.0, 1.0)
		sides[0].rotation.y = snap * 0.9
		sides[1].rotation.y = -snap * 0.9
		jaws.rotation.x = clampf((age - 0.25) * 4.0, 0.0, 1.0) * -0.7

	# The landing, timed to the boulder in abilities.gd.
	var crash := _anim(world, to, 2.2)
	var target := _torus(crash, radius, 0.3, Color(1.0, 0.75, 0.2, 0.9), Vector3(0, 0.2, 0))
	var crater := _orb(crash, Vector3(radius * 1.8, 0.1, radius * 1.8), Color(0.22, 0.14, 0.08, 0.0), Vector3(0, 0.12, 0))
	var rocks := []
	for i in 14:
		var a := TAU * i / 14.0
		var rock := _orb(crash, Vector3.ONE * randf_range(0.5, 1.1), Color(0.55, 0.5, 0.45, 0.0))
		rocks.append({"node": rock, "dir": Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 7.0), "up": randf_range(5.0, 11.0)})
	var hit := [false]
	crash.update = func(age: float) -> void:
		var t := age - 0.7
		target.visible = t < 0.0
		if t < 0.0:
			target.scale = Vector3(1, 1, 1) * lerpf(1.6, 1.0, age / 0.7)
			return
		if not hit[0]:
			hit[0] = true
			Fx.ring(world, to, radius * 2.0, Color(1.0, 0.65, 0.2), 0.6)
			Fx.ring(world, to, radius * 1.3, Color(1.0, 0.95, 0.8), 0.4)
		_fade(crater, 0.75 * (1.0 - t / 1.5))
		for rock in rocks:
			rock.node.position = rock.dir * t + Vector3(0, maxf(0.2, rock.up * t - 12.0 * t * t), 0)
			_fade(rock.node, 1.0 - (t - 0.9) * 2.0)


## Praying Mantis: ghostly copies strike from all sides with great scythe arcs.
static func _cuts(world: Node, p) -> void:
	var victim = p.flurry_target
	var at: Vector3 = victim.position if is_instance_valid(victim) else p.position + p.forward() * 3.0
	var anim := _anim(world, at, 1.7)
	var ghost_paint := Fx._flat(Color(0.55, 1.0, 0.35, 0.6))
	var ghosts := []
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		var ghost := Models.bug("mantis")
		for mesh in ghost.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = ghost_paint
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.position = Vector3(cos(a) * 3.2, 0, sin(a) * 3.2)
		ghost.rotation.y = atan2(cos(a), sin(a))
		ghost.visible = false
		ghost.scale = Vector3.ONE * 1.25
		anim.add_child(ghost)
		ghosts.append(ghost)
	var count := [0]
	var finished := [false]
	anim.update = func(age: float) -> void:
		if is_instance_valid(victim) and age < 1.15:
			anim.position = Vector3(victim.position.x, Fx.floor_at(victim.position), victim.position.z)
		for i in ghosts.size():
			ghosts[i].visible = age > i * 0.1 and age < 1.2
		ghost_paint.albedo_color.a = 0.6 + sin(age * 40.0) * 0.15
		if age < 1.15 and age > count[0] * 0.11:
			count[0] += 1
			_scythe(world, anim.position, count[0] * 2.4, randf_range(-0.9, 0.9), 2.8, 0.2)
		elif age >= 1.15 and not finished[0]:
			finished[0] = true
			for tilt in [-0.75, 0.75]:
				_scythe(world, anim.position, p.facing, tilt, 5.0, 0.55)
			Fx.ring(world, anim.position, 5.0, Color(0.75, 1.0, 0.4), 0.5)


## One crescent blade sweeping through the air.
static func _scythe(world: Node, at: Vector3, yaw: float, tilt: float, reach: float, seconds: float) -> void:
	var anim := _anim(world, at, seconds)
	var holder := S.pivot(anim, Vector3(0, 1.4, 0))
	holder.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
	var swing := S.pivot(holder)
	var blades := []
	for i in 11:
		var a := lerpf(-1.2, 1.2, i / 10.0)
		var blade := _bar(swing, Vector3(reach * 0.3, 0.1, 0.1 + cos(a * 1.25) * reach * 0.14), Color(0.85, 1.0, 0.55, 0.95),
				Vector3(sin(a) * reach, 0, -cos(a) * reach))
		blade.rotation.y = -a
		blades.append(blade)
	anim.update = func(age: float) -> void:
		var t := age / seconds
		swing.rotation.y = lerpf(0.9, -0.9, t)
		for blade in blades:
			_fade(blade, 0.95 * (1.0 - t * t))


## Hornet: huge blurred wings, a red war aura and a ring of stingers.
static func _war_buzz(world: Node, p, seconds: float) -> void:
	var anim := _anim(world, p.position, seconds, p)
	var back := S.pivot(anim)
	var wings := []
	for side in [-1.0, 1.0]:
		var hinge := S.pivot(back, Vector3(side * 0.4, 1.8, 0.4))
		_orb(hinge, Vector3(3.4, 0.08, 1.3), Color(1.0, 0.65, 0.35, 0.4), Vector3(side * 1.7, 0, 0))
		wings.append(hinge)
	var swarm := S.pivot(anim, Vector3(0, 1.1, 0))
	for i in 6:
		var a := TAU * i / 6.0
		var stinger := _spike(swarm, 0.22, 1.5, Color(1.0, 0.75, 0.1, 0.95), Vector3(cos(a) * 2.2, 0, sin(a) * 2.2))
		_aim(stinger, Vector3(cos(a), 0, sin(a)))
	var aura := _torus(anim, 2.0, 0.3, Color(1.0, 0.2, 0.05, 0.8), Vector3(0, 0.2, 0))
	var spark := [0.0]
	anim.update = func(age: float) -> void:
		var s := _swell(anim)
		back.rotation.y = p.facing
		back.scale = Vector3.ONE * s
		wings[0].rotation.z = sin(age * 55.0) * 0.6
		wings[1].rotation.z = -sin(age * 55.0) * 0.6
		swarm.rotation.y = age * 7.0
		swarm.scale = Vector3.ONE * s
		aura.scale = Vector3(s, 1, s) * (1.0 + sin(age * 12.0) * 0.12)
		if age > spark[0]:
			spark[0] = age + 0.18
			Fx.burst(world, anim.position + Vector3(0, 0.4, 0), Color(1.0, 0.25, 0.05), 3, 1.6)


## Ladybug: a giant spotted shell opens overhead and lucky clovers float up.
static func _lucky(world: Node, p, radius: float) -> void:
	var anim := _anim(world, p.position, 2.2, p)
	var shell := S.pivot(anim, Vector3(0, 4.2, 0))
	var halves := []
	for side in [-1.0, 1.0]:
		var hinge := S.pivot(shell)
		_orb(hinge, Vector3(2.6, 1.0, 3.8), Color(0.95, 0.1, 0.08, 0.75), Vector3(side * 1.3, 0, 0))
		for spot in [Vector3(1.0, 0.5, -0.9), Vector3(1.8, 0.4, 0.3), Vector3(0.8, 0.5, 1.1)]:
			_orb(hinge, Vector3(0.65, 0.15, 0.65), Color(0.05, 0.05, 0.05, 0.9), Vector3(side * spot.x, spot.y, spot.z))
		halves.append(hinge)
	var clovers := []
	for i in 22:
		var a := randf() * TAU
		var r := sqrt(randf()) * radius * 0.8
		var clover := S.pivot(anim, Vector3(cos(a) * r, 0, sin(a) * r))
		for leaf in 4:
			var b := TAU * leaf / 4.0
			_orb(clover, Vector3(0.45, 0.12, 0.45), Color(0.3, 0.95, 0.3, 0.95), Vector3(cos(b) * 0.27, 0, sin(b) * 0.27))
		clovers.append({"node": clover, "delay": randf() * 0.6, "speed": randf_range(2.0, 4.0)})
	Fx.ring(world, p.position, radius, Color(1.0, 0.25, 0.2), 0.9)
	Fx.ring(world, p.position, radius * 0.7, Color(0.4, 1.0, 0.4), 0.7)
	for ally in p.game.players:
		if Abilities.dist(ally.position, p.position) <= radius:
			Fx.text(world, ally.position, "♥", Color(1.0, 0.4, 0.55), 140)
	anim.update = func(age: float) -> void:
		var open := clampf(age / 0.5, 0.0, 1.0)
		shell.scale = Vector3.ONE * _swell(anim, 0.2, 0.5)
		shell.rotation.y = p.facing
		halves[0].rotation.z = open * 0.8
		halves[1].rotation.z = -open * 0.8
		for clover in clovers:
			var t := maxf(0.0, age - clover.delay)
			clover.node.visible = t > 0.0
			clover.node.position.y = 0.3 + t * clover.speed
			clover.node.rotation.y = t * 4.0
			clover.node.scale = Vector3.ONE * clampf(1.6 - t, 0.001, 1.0)


## Honeybee: golden honeycomb spreads underfoot, crowned by a turning hive.
static func _hive(world: Node, p, seconds: float) -> void:
	var anim := _anim(world, p.position, seconds, p)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.9
	mesh.bottom_radius = 0.9
	mesh.height = 0.08
	mesh.radial_segments = 6
	var cells := []
	for q in range(-3, 4):
		for r in range(-3, 4):
			if abs(q + r) > 3:
				continue
			var at := Vector3(1.65 * (q + r * 0.5), 0.15, 1.43 * r)
			var cell := _shape(anim, mesh, Color(1.0, 0.72, 0.08, 0.5), at)
			cells.append({"node": cell, "far": at.length()})
	var crown := S.pivot(anim, Vector3(0, 3.6, 0))
	for i in 6:
		var a := TAU * i / 6.0
		var bit := _shape(crown, mesh, Color(1.0, 0.82, 0.15, 0.9), Vector3(cos(a) * 1.2, 0, sin(a) * 1.2))
		bit.scale = Vector3(0.5, 3.0, 0.5)
	Fx.burst(world, p.position + Vector3(0, 1.5, 0), Color(1.0, 0.75, 0.1), 26, 5.0)
	anim.update = func(age: float) -> void:
		var s := _swell(anim)
		crown.rotation.y = age * 2.0
		crown.scale = Vector3.ONE * s
		for cell in cells:
			var grown := clampf(age * 9.0 - cell.far, 0.001, 1.0) * s
			cell.node.scale = Vector3(grown, 1, grown)
			_fade(cell.node, 0.28 + 0.24 * maxf(0.0, sin(age * 5.0 - cell.far * 1.3)))


## Luna Moth: a crescent moon rises, great pale wings unfold and stardust falls.
static func _moonlight(world: Node, p, radius: float, seconds: float) -> void:
	var anim := _anim(world, p.position, seconds)
	var moon := S.pivot(anim)
	_shape(moon, _crescent(2.2), Color(1.0, 0.98, 0.72, 0.97))
	var wings := S.pivot(anim, Vector3(0, 2.2, 0))
	var hinges := []
	for side in [-1.0, 1.0]:
		var hinge := S.pivot(wings)
		_orb(hinge, Vector3(4.2, 2.6, 0.1), Color(0.65, 1.0, 0.8, 0.45), Vector3(side * 2.2, 0.9, 0))
		_orb(hinge, Vector3(2.6, 2.8, 0.1), Color(0.65, 1.0, 0.8, 0.35), Vector3(side * 1.5, -1.0, 0))
		hinges.append(hinge)
	var rim := _torus(anim, radius, 0.18, Color(0.75, 0.9, 1.0, 0.8), Vector3(0, 0.2, 0))
	var stars := []
	for i in 40:
		var a := randf() * TAU
		var r := sqrt(randf()) * radius * 0.95
		var star := _orb(anim, Vector3.ONE * randf_range(0.12, 0.28), Color(1.0, 1.0, 0.85, 0.95), Vector3(cos(a) * r, 0, sin(a) * r))
		stars.append({"node": star, "offset": randf() * 6.0, "speed": randf_range(1.0, 2.2)})
	var facing: float = p.facing
	anim.update = func(age: float) -> void:
		var s := _swell(anim, 0.6, 0.6)
		moon.position.y = lerpf(1.0, 5.6, clampf(age / 1.2, 0.0, 1.0))
		moon.rotation.y = facing
		moon.scale = Vector3.ONE * s
		wings.rotation.y = facing
		wings.visible = age < 1.8
		wings.scale = Vector3.ONE * clampf(age * 3.0, 0.001, 1.0) * clampf((1.8 - age) * 2.5, 0.001, 1.0)
		hinges[0].rotation.y = sin(age * 6.0) * 0.4
		hinges[1].rotation.y = -sin(age * 6.0) * 0.4
		_fade(rim, 0.8 * s)
		for star in stars:
			star.node.position.y = 6.0 - fmod(age * star.speed + star.offset, 6.0)
			_fade(star.node, s)


## Firefly: its lantern bursts like a tiny sun.
static func _nova(world: Node, p, radius: float) -> void:
	var anim := _anim(world, p.position, 1.4, p)
	var core := _orb(anim, Vector3.ONE, Color(1.0, 1.0, 0.8, 0.95), Vector3(0, 1.6, 0))
	var shell := _orb(anim, Vector3.ONE, Color(1.0, 0.92, 0.35, 0.3), Vector3(0, 1.0, 0))
	var sun := S.pivot(anim, Vector3(0, 1.2, 0))
	var rays := []
	for i in 14:
		var arm := S.pivot(sun)
		arm.rotation.y = TAU * i / 14.0
		rays.append(_bar(arm, Vector3(0.3, 0.1, radius * (1.0 if i % 2 == 0 else 0.65)), Color(1.0, 0.95, 0.45, 0.85),
				Vector3(0, 0, -radius * (0.5 if i % 2 == 0 else 0.33))))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.92, 0.5)
	light.omni_range = radius * 1.8
	light.position.y = 3.0
	anim.add_child(light)
	Fx.burst(world, p.position + Vector3(0, 1.5, 0), Color(1.0, 0.98, 0.5), 35, radius * 0.8)
	anim.update = func(age: float) -> void:
		var t := age / anim.life
		var out := 1.0 - pow(1.0 - minf(1.0, age / 0.45), 3.0)
		core.scale = Vector3.ONE * (3.0 * (1.0 - t) + 0.01)
		shell.scale = Vector3(2.0, 1.1, 2.0) * radius * maxf(0.05, out)
		_fade(shell, 0.35 * (1.0 - t * 1.4))
		sun.rotation.y = age * 1.5
		sun.scale = Vector3.ONE * maxf(0.05, out)
		for ray in rays:
			_fade(ray, 0.85 * (1.0 - t))
		light.light_energy = 6.0 * (1.0 - t)


## Spider: silk lines drop from the sky and a great web spins itself outward.
static func _web(world: Node, to: Vector3, radius: float, seconds: float) -> void:
	var anim := _anim(world, to, seconds)
	var silk := Color(0.97, 0.98, 1.0, 0.9)
	var strands := []
	for i in 8:
		var a := TAU * i / 8.0
		var foot := Vector3(cos(a) * radius, 0.2, sin(a) * radius)
		var drop := _bar(anim, Vector3(0.09, 1.0, 0.09), silk)
		strands.append({"node": drop, "foot": foot, "top": Vector3(0, 11.0, 0)})
	var web := S.pivot(anim, Vector3(0, 0.35, 0))
	for i in 16:
		var arm := S.pivot(web)
		arm.rotation.y = TAU * i / 16.0
		_bar(arm, Vector3(0.1, 0.06, radius), silk, Vector3(0, 0, -radius / 2))
	for k in range(1, 6):
		var r := radius * k / 5.0
		for i in 16:
			var a := TAU * i / 16.0
			var chord := _bar(web, Vector3(2.0 * r * sin(PI / 16.0), 0.06, 0.09), silk,
					Vector3(sin(a + PI / 16.0), 0, -cos(a + PI / 16.0)) * -1.0 * r * cos(PI / 16.0))
			chord.rotation.y = -(a + PI / 16.0)
	var beads := []
	for i in 24:
		var a := randf() * TAU
		var r := sqrt(randf()) * radius
		beads.append(_orb(web, Vector3.ONE * 0.28, Color(0.75, 0.9, 1.0, 0.95), Vector3(cos(a) * r, 0.1, sin(a) * r)))
	anim.update = func(age: float) -> void:
		var s := _swell(anim, 0.01, 0.5)
		var fall := clampf(age / 0.35, 0.0, 1.0)
		for strand in strands:
			var end: Vector3 = strand.top.lerp(strand.foot, fall)
			var node: MeshInstance3D = strand.node
			_aim(node, end - strand.top)
			node.position = (strand.top + end) / 2.0
			node.scale.y = maxf(0.01, end.distance_to(strand.top))
			_fade(node, 0.9 * s * clampf(2.0 - age, 0.25, 1.0))
		var grow := clampf((age - 0.25) * 3.0, 0.001, 1.0)
		web.scale = Vector3(grow, 1, grow) * s
		web.scale.y = 1.0
		for i in beads.size():
			beads[i].scale = Vector3.ONE * (0.2 + 0.18 * maxf(0.0, sin(age * 4.0 + i)))


## Dragonfly: a tornado of wind bands and torn leaves.
static func _tornado(world: Node, to: Vector3, radius: float, seconds: float) -> void:
	var anim := _anim(world, to, seconds)
	var bands := []
	for i in 10:
		var r := 0.8 + i * (radius - 1.5) / 10.0
		bands.append(_torus(anim, r, 0.28, Color(0.75, 0.97, 1.0, 0.6 - i * 0.035), Vector3(0, 0.3 + i * 0.75, 0)))
	var leaves := []
	for i in 30:
		var leaf := _orb(anim, Vector3(0.7, 0.08, 0.32), [Color(0.4, 0.8, 0.25, 0.95), Color(0.9, 0.7, 0.2, 0.95), Color(0.2, 0.75, 1.0, 0.95)][i % 3])
		leaves.append({"node": leaf, "angle": randf() * TAU, "height": randf() * 7.0, "speed": randf_range(5.0, 9.0)})
	anim.update = func(age: float) -> void:
		var s := _swell(anim, 0.4, 0.4)
		for i in bands.size():
			var band: MeshInstance3D = bands[i]
			band.position.x = sin(age * 7.0 + i * 0.7) * i * 0.09
			band.position.z = cos(age * 7.0 + i * 0.7) * i * 0.09
			band.rotation = Vector3(sin(age * 9.0 + i) * 0.14, age * 8.0, cos(age * 9.0 + i) * 0.14)
			band.scale = Vector3(s, s, s)
		for leaf in leaves:
			var h := fmod(leaf.height + age * 3.0, 7.5)
			var r := (0.8 + h * 0.7) * s
			var a: float = leaf.angle + age * leaf.speed
			leaf.node.position = Vector3(cos(a) * r, 0.4 + h, sin(a) * r)
			leaf.node.rotation = Vector3(a, -a, a * 0.5)
