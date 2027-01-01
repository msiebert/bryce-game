extends RefCounted
## Charms change how a bug's moves work. Weapon parts are scattered round the
## yard: a bug with all three parts of one builds a legendary weapon.

const S = preload("res://scripts/shapes.gd")
const Fx = preload("res://scripts/fx.gd")
const Abilities = preload("res://scripts/abilities.gd")

const CHARMS := {
	"ember": {"name": "Ember Pepper", "desc": "Every 4th basic attack explodes", "color": Color(1.0, 0.4, 0.12)},
	"frost": {"name": "Frost Flake", "desc": "Your moves chill everything near you", "color": Color(0.45, 0.85, 1.0)},
	"echo": {"name": "Echo Shell", "desc": "Every 3rd move is ready again at once", "color": Color(0.95, 0.6, 0.85)},
	"lens": {"name": "Magnifying Lens", "desc": "Your moves reach 30% further", "color": Color(0.6, 0.75, 1.0)},
	"amber": {"name": "Amber Drop", "desc": "Your moves last 50% longer", "color": Color(1.0, 0.68, 0.15)},
	"seed": {"name": "Spring Seed", "desc": "Jump again in the air", "color": Color(0.5, 0.9, 0.3)},
	"thorn": {"name": "Thorn Coat", "desc": "Whatever hurts you gets hurt back", "color": Color(0.35, 0.7, 0.35)},
	"fang": {"name": "Mosquito Fang", "desc": "Heal a little from every hit", "color": Color(0.9, 0.2, 0.35)},
	"stone": {"name": "Lodestone", "desc": "Nearby pickups fly to you", "color": Color(0.65, 0.45, 0.95)},
	"fuzz": {"name": "Static Fuzz", "desc": "Your dodge shocks everything close", "color": Color(1.0, 0.92, 0.25)},
}

const WEAPONS := {
	"sunlance": {"name": "Sunlance", "desc": "A beam through everything in its path", "color": Color(1.0, 0.8, 0.2), "cd": 12.0, "dmg": 240.0, "reach": 26.0,
		"parts": ["Glass Tip", "Amber Shaft", "Brass Grip"]},
	"maul": {"name": "Thundermaul", "desc": "Calls down lightning and stuns", "color": Color(0.45, 0.75, 1.0), "cd": 14.0, "dmg": 220.0, "reach": 14.0, "radius": 6.0, "stun": 1.5,
		"parts": ["Battery Head", "Copper Coil", "Twig Handle"]},
}


## One part, as it looks on the ground and in the finished weapon. The weapon
## points along -Z with its middle at the origin.
static func part(parent: Node, weapon: String, which: int) -> Node3D:
	var g := S.pivot(parent)
	match [weapon, which]:
		["sunlance", 0]:
			S.dress(S.rod(g, Vector3(0, 0, -0.9), Vector3(0, 0, -2.3), 0.28, Color(1.0, 0.9, 0.45), 0.01), "ice")
			S.ball(g, Vector3.ONE * 0.5, Color(1.0, 0.85, 0.3), Vector3(0, 0, -0.95), 1.2)
			for i in 4:
				var a := i * PI / 2.0
				S.dress(S.rod(g, Vector3(cos(a) * 0.15, sin(a) * 0.15, -0.8), Vector3(cos(a) * 0.5, sin(a) * 0.5, -1.35), 0.09, Color(0.95, 0.65, 0.15), 0.01), "metal")
		["sunlance", 1]:
			S.dress(S.rod(g, Vector3(0, 0, -0.85), Vector3(0, 0, 0.9), 0.13, Color(1.0, 0.55, 0.1)), "ice")
			for i in 5:
				S.dress(S.rod(g, Vector3(0, 0, -0.7 + i * 0.35), Vector3(0, 0, -0.62 + i * 0.35), 0.18, Color(0.95, 0.75, 0.25)), "metal")
		["sunlance", 2]:
			S.dress(S.rod(g, Vector3(0, 0, 0.85), Vector3(0, 0, 1.6), 0.19, Color(0.75, 0.5, 0.15)), "metal")
			S.dress(S.ball(g, Vector3.ONE * 0.5, Color(0.95, 0.75, 0.25), Vector3(0, 0, 1.7)), "metal")
			for side in [-1.0, 1.0]:
				S.dress(S.rod(g, Vector3(0, 0, 0.9), Vector3(side * 0.7, 0, 0.55), 0.12, Color(0.95, 0.75, 0.25), 0.03), "metal")
		["maul", 0]:
			S.dress(S.rod(g, Vector3(-0.85, 0, -1.3), Vector3(0.75, 0, -1.3), 0.48, Color(0.2, 0.28, 0.4)), "metal")
			S.dress(S.rod(g, Vector3(0.45, 0, -1.3), Vector3(0.9, 0, -1.3), 0.49, Color(0.95, 0.6, 0.2)), "metal")
			S.dress(S.rod(g, Vector3(0.9, 0, -1.3), Vector3(1.08, 0, -1.3), 0.2, Color(0.9, 0.9, 0.95)), "metal")
			S.ball(g, Vector3(0.5, 0.3, 0.5), Color(0.4, 0.8, 1.0), Vector3(-0.15, 0.42, -1.3), 1.2)
		["maul", 1]:
			for i in 7:
				S.dress(S.rod(g, Vector3(0, 0, -0.75 + i * 0.14), Vector3(0, 0, -0.67 + i * 0.14), 0.27, Color(0.95, 0.5, 0.25)), "metal")
			S.dress(S.rod(g, Vector3(0, 0, -0.85), Vector3(0, 0, 0.25), 0.16, Color(0.6, 0.3, 0.15)), "metal")
		["maul", 2]:
			S.dress(S.rod(g, Vector3(0, 0, 0.1), Vector3(0, 0, 1.7), 0.15, Color(0.45, 0.3, 0.19)), "bark")
			S.dress(S.rod(g, Vector3(0, 0, 0.8), Vector3(0.35, 0.3, 0.5), 0.07, Color(0.5, 0.34, 0.2), 0.03), "bark")
			S.dress(S.ball(g, Vector3(0.45, 0.08, 0.25), Color(0.4, 0.75, 0.25), Vector3(0.5, 0.42, 0.42)), "plant")
	return g


## A part lying in the yard: turning in a column of light, so it can be found.
static func part_pickup(node: Node3D, weapon: String, which: int) -> void:
	var color: Color = WEAPONS[weapon].color
	var spin := S.pivot(node, Vector3(0, 0.5, 0))
	var made := part(spin, weapon, which)
	var middles := {"sunlance": [1.5, 0.0, -1.25], "maul": [1.3, 0.3, -0.9]}
	made.position.z = middles[weapon][which]
	made.scale = Vector3.ONE * 1.1
	made.position *= 1.1
	spin.rotation.x = 0.5
	var turn := spin.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_loops()
	turn.tween_property(spin, "rotation:y", TAU, 2.4).from(0.0)
	beam(node, color)


## A tall column of light.
static func beam(node: Node3D, color: Color) -> void:
	for wide in [0.5, 0.2]:
		var light := S.cylinder(node, wide, 26.0, Color.WHITE, Vector3(0, 12.0, 0))
		light.material_override = Fx._flat(Color(color, 0.22 if wide > 0.3 else 0.4))
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The finished weapon, floating over its owner's back.
static func wear(p) -> Node3D:
	var held := S.pivot(p)
	for i in 3:
		part(held, p.weapon, i)
	held.scale = Vector3.ONE * 0.8
	return held


# --- what charms do -----------------------------------------------------------

## Lens and amber reshape the moves themselves.
static func reshape(p) -> void:
	var list := []
	for ability in p.plain_abilities:
		var changed: Dictionary = ability.duplicate()
		if p.charms.has("lens"):
			for what in ["radius", "reach", "dash", "width"]:
				if changed.has(what):
					changed[what] *= 1.3
		if p.charms.has("amber") and changed.has("dur"):
			changed.dur *= 1.5
		list.append(changed)
	p.ability_list = list


static func on_basic(p) -> void:
	if not p.charms.has("ember"):
		return
	p.charm_count.basic = p.charm_count.get("basic", 0) + 1
	if p.charm_count.basic % 4 != 0:
		return
	var reach: float = p.info.reach + 0.5
	var target := Abilities.aim_enemy(p, reach)
	var at: Vector3 = target.position if target else p.position + p.forward() * minf(reach, 3.0)
	var world: Node = p.get_parent()
	Fx.burst(world, at + Vector3(0, 0.8, 0), CHARMS.ember.color, 16, 3.0)
	Fx.ring(world, at, 3.2, CHARMS.ember.color, 0.35)
	p.game.sfx.play("blast")
	Abilities.hit_area(p, at, 3.2, 34.0)


static func on_ability(p, slot: int) -> void:
	var world: Node = p.get_parent()
	if p.charms.has("frost"):
		Fx.ring(world, p.position, 5.0, CHARMS.frost.color, 0.5)
		Fx.burst(world, p.position + Vector3(0, 0.6, 0), CHARMS.frost.color, 12, 3.5)
		p.game.sfx.play("ice_fall")
		for e in Abilities.enemies_within(p, p.position, 5.0):
			e.slow(2.5)
			e.take_hit(14.0 * p.power_scale(), p)
	if p.charms.has("echo") and slot < 3:
		p.charm_count.moves = p.charm_count.get("moves", 0) + 1
		if p.charm_count.moves % 3 == 0:
			p.cooldowns[slot] = 0.4
			Fx.text(world, p.position, "ECHO!", CHARMS.echo.color, 72)


static func on_dodge(p) -> void:
	if not p.charms.has("fuzz"):
		return
	var world: Node = p.get_parent()
	Fx.ring(world, p.position, 3.6, CHARMS.fuzz.color, 0.3)
	for i in 5:
		var a := TAU * i / 5.0 + randf()
		bolt(world, p.position + Vector3(0, 0.9, 0), p.position + Vector3(cos(a) * 3.4, 0.3, sin(a) * 3.4), CHARMS.fuzz.color, 0.05)
	p.game.sfx.play("zap")
	for e in Abilities.enemies_within(p, p.position, 3.6):
		e.stun(0.5)
		e.take_hit(26.0 * p.power_scale(), p)


static func on_hurt(p, attacker) -> void:
	if p.charms.has("thorn") and is_instance_valid(attacker) and attacker.has_method("take_hit") and attacker.alive():
		Fx.burst(p.get_parent(), p.position + Vector3(0, 0.9, 0), CHARMS.thorn.color, 8, 2.0)
		attacker.take_hit(24.0 * p.power_scale(), p)


# --- legendary weapons --------------------------------------------------------

## A jagged streak of light that fades at once.
static func bolt(world: Node, from: Vector3, to: Vector3, color: Color, thick := 0.16, seconds := 0.25) -> void:
	var holder := S.pivot(world)
	var steps := maxi(3, int(from.distance_to(to) / 1.6))
	var last := from
	for i in range(1, steps + 1):
		var next := from.lerp(to, float(i) / steps)
		if i < steps:
			next += Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * thick * 4.0
		S.rod(holder, last, next, thick, color).material_override = Fx._flat(color.lightened(0.5))
		last = next
	var tween := holder.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(seconds)
	tween.tween_callback(holder.queue_free)


static func fire(p) -> void:
	var weapon: Dictionary = WEAPONS[p.weapon]
	var world: Node = p.get_parent()
	var target := Abilities.aim_enemy(p, weapon.reach)
	p.weapon_wait = weapon.cd
	p.fov_kick = 1.0
	p.motion.cast()
	p.pad.rumble(1.0, 0.35)
	if p.weapon == "sunlance":
		var from: Vector3 = p.position + Vector3(0, 1.4, 0)
		var way: Vector3 = p.camera_forward()
		if target:
			way = (target.position + Vector3(0, 2.5 if target.is_boss else 0.7, 0) - from).normalized()
		p.face(p.position + way)
		var to: Vector3 = from + way * weapon.reach
		p.game.sfx.play("beam")
		for thick in [0.9, 0.45]:
			var ray := S.rod(world, from + way * 1.5, to, thick, weapon.color)
			ray.material_override = Fx._flat(Color(weapon.color, 0.5) if thick > 0.5 else Color(1.0, 1.0, 0.85, 0.95))
			var tween := ray.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			tween.tween_interval(0.12)
			tween.tween_property(ray, "scale", Vector3(0.02, 1, 0.02), 0.35)
			tween.tween_callback(ray.queue_free)
		Fx.burst(world, from + way * 2.0, weapon.color, 14, 2.5)
		for e in p.game.targets():
			var at: Vector3 = e.position + Vector3(0, 2.5 if e.is_boss else 0.7, 0)
			var near := Geometry3D.get_closest_point_to_segment(at, from, to)
			if near.distance_to(at) < 1.5 + e.radius:
				e.take_hit(weapon.dmg * p.power_scale(), p, true)
		return
	var spot := Abilities.aim_point(p, weapon.reach)
	p.face(spot)
	Fx.ring(world, spot, weapon.radius, weapon.color, 0.35)
	var strike: Node3D = Abilities.zone(p, spot, 0.1, 0.35, 99.0, Color.TRANSPARENT)
	strike.on_end = func(_z: Node) -> void:
		for i in 3:
			bolt(world, spot + Vector3(randf_range(-2, 2), 24, randf_range(-2, 2)), spot, weapon.color, 0.3, 0.3)
		Fx.ring(world, spot, weapon.radius, Color(1, 1, 1), 0.5)
		Fx.burst(world, spot + Vector3(0, 0.6, 0), weapon.color, 24, 5.0)
		p.game.sfx.play("thunder")
		for e in Abilities.enemies_within(p, spot, weapon.radius):
			e.stun(weapon.stun)
			e.take_hit(weapon.dmg * p.power_scale(), p, true)
