extends RefCounted
## What every ability does. `p` is the player using it.

const Data = preload("res://scripts/data.gd")
const Fx = preload("res://scripts/fx.gd")
const S = preload("res://scripts/shapes.gd")
const Zone = preload("res://scripts/zone.gd")


# --- targeting -------------------------------------------------------------

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


static func dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Best enemy within reach, preferring what the camera looks at.
## A point on the floor, at about the height this player stands on.
static func floor_spot(p, v: Vector3) -> Vector3:
	return Vector3(v.x, p.game.yard.ground(Vector3(v.x, p.position.y, v.z), 1.5), v.z)


## Close enough in height to be hit. Bosses are tall enough to always count.
static func level_with(from: float, e: Node3D, leeway := 4.5) -> bool:
	return e.is_boss or absf(e.position.y - from) < leeway


static func aim_enemy(p, reach: float) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	var look: Vector3 = p.camera_forward()
	for e in p.game.targets():
		var d: float = dist(e.position, p.position) - e.radius
		if d > reach or not level_with(p.position.y, e, 4.5 if reach < 6.0 else 14.0):
			continue
		var facing_it := look.dot(flat(e.position - p.position).normalized())
		var s: float = d * (2.0 - facing_it) - (6.0 if e.is_boss else 0.0)
		if s < best_score:
			best_score = s
			best = e
	return best


## Best ally within reach: looked-at first, then most hurt.
static func aim_ally(p, reach: float, include_downed := false) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	var look: Vector3 = p.camera_forward()
	for a in p.game.players:
		if a == p or (a.downed and not include_downed) or dist(a.position, p.position) > reach:
			continue
		var facing_it := look.dot(flat(a.position - p.position).normalized())
		var s: float = (1.0 - facing_it) * 1.5 + a.hp / a.max_hp
		if s < best_score:
			best_score = s
			best = a
	return best


static func aim_point(p, reach: float) -> Vector3:
	var e := aim_enemy(p, reach)
	if e:
		return Vector3(e.position.x, p.game.yard.ground(e.position), e.position.z)
	return floor_spot(p, p.position + p.camera_forward() * reach * 0.7)


static func enemies_within(p, center: Vector3, radius: float) -> Array:
	return p.game.targets().filter(func(e: Node3D) -> bool: return dist(e.position, center) <= radius + e.radius and level_with(center.y, e))


static func allies_within(p, center: Vector3, radius: float) -> Array:
	return p.game.players.filter(func(a: Node3D) -> bool: return not a.downed and dist(a.position, center) <= radius and absf(a.position.y - center.y) < 6.0)


static func hit_area(p, center: Vector3, radius: float, damage: float, combo := false) -> int:
	var list := enemies_within(p, center, radius)
	for e in list:
		e.take_hit(damage * p.power_scale(), p, combo)
	return list.size()


## Hits everything in a wedge in front of the player.
static func hit_front(p, reach: float, damage: float, combo := false, width := 0.35) -> int:
	var count := 0
	var dir: Vector3 = p.forward()
	for e in p.game.targets():
		var offset := flat(e.position - p.position)
		if not level_with(p.position.y, e):
			continue
		if offset.length() <= reach + e.radius and (offset.length() < e.radius + 0.8 or offset.normalized().dot(dir) > width):
			e.take_hit(damage * p.power_scale(), p, combo)
			count += 1
	if count > 0:
		p.game.sfx.play("hit")
	return count


static func zone(p, center: Vector3, radius: float, life: float, interval: float, color: Color) -> Zone:
	var z := Zone.new()
	z.radius = radius
	z.life = life
	z.interval = interval
	z.position = Vector3(center.x, p.game.yard.ground(center), center.z)
	p.get_parent().add_child(z)
	if color.a > 0.0:
		Fx.disc(z, Vector3.ZERO, radius, color)
		Fx.hoop(z, Vector3.ZERO, radius, Color(color, 0.9), 0.15)
	return z


# --- basic attack ----------------------------------------------------------

static func basic(p) -> void:
	var reach: float = p.info.reach
	var target := aim_enemy(p, reach + 0.5)
	if target:
		p.face(target.position)
	var world: Node = p.get_parent()
	if p.info.has("shot"):
		_boiling_shot(p, target)
		return
	if p.info.get("ranged", false):
		var from: Vector3 = p.position + Vector3(0, 1.2, 0)
		var to: Vector3 = target.position + Vector3(0, 0.8 if not target.is_boss else 3.0, 0) if target else from + p.forward() * reach
		var tint: Color = {"firefly": Color(1.0, 0.95, 0.3), "spider": Color(0.95, 0.95, 1.0)}.get(p.bug_id, Color(0.3, 0.9, 1.0))
		p.game.sfx.play("spit")
		var mark: WeakRef = weakref(target)  # it may die before the shot gets there
		Fx.lob(world, from, to, tint, 0.35, 0.18, func() -> void:
			var struck = mark.get_ref()
			if struck and struck.alive():
				struck.take_hit(16.0 * p.power_scale(), p)
				p.game.sfx.play("splat"), 0.3)
		return
	p.game.sfx.play("swing")
	Fx.swipe(world, p.position, p.facing, reach, p.info.get("tint", p.color.lightened(0.5)))
	hit_front(p, reach, 18.0)


## Where a bombardier's tail points from, clear of its own eyes.
static func _muzzle(p) -> Vector3:
	if p.paws:
		return p.position + Vector3(0, 1.45, 0) + p.forward() * 1.5 + p.forward().cross(Vector3.UP) * 0.35
	return p.position + Vector3(0, 1.55, 0) + p.forward() * 1.1


## One of a quick stream of boiling drops.
static func _boiling_shot(p, target: Node3D) -> void:
	var world: Node = p.get_parent()
	var from := _muzzle(p)
	var wide := Vector3(randf_range(-0.35, 0.35), randf_range(-0.25, 0.25), randf_range(-0.35, 0.35))
	var to: Vector3 = target.position + Vector3(0, 3.0 if target.is_boss else 0.7, 0) if target else from + p.forward() * p.info.reach
	var hot: bool = p.boil_time > 0.0
	var mark: WeakRef = weakref(target)
	p.game.sfx.play("pop", randf_range(0.92, 1.1) * (1.15 if hot else 1.0))
	if not p.paws:
		Fx.burst(world, from, Color(1.0, 0.92, 0.8, 0.8), 1, 0.5)
	Fx.lob(world, from, to + wide, Color(1.0, 0.55, 0.15) if hot else Color(1.0, 0.75, 0.4), 0.34 if hot else 0.27, clampf(from.distance_to(to) / 50.0, 0.05, 0.2), func() -> void:
		var struck = mark.get_ref()
		if struck and struck.alive():
			struck.take_hit(p.info.shot * p.power_scale(), p)
		if hot:
			Fx.ring(world, to, 1.9, Color(1.0, 0.6, 0.2, 0.7), 0.2)
			for e in enemies_within(p, to, 1.9):
				if e != struck:
					e.take_hit(p.info.shot * 0.6 * p.power_scale(), p), 0.1)


## Drops out of the air and cuts all round wherever it lands.
static func _dive(p) -> void:
	p.fall = -30.0
	p.invulnerable = maxf(p.invulnerable, 0.5)
	var z := zone(p, p.position, 0.1, 1.5, 0.03, Color.TRANSPARENT)
	z.on_tick = func(area: Node) -> void:
		if not p.grounded or p.downed:
			return
		area.on_tick = Callable()
		area.queue_free()
		Fx.ring(p.get_parent(), p.position, 5.0, Color(0.7, 1.0, 0.4), 0.5)
		Fx.burst(p.get_parent(), p.position + Vector3(0, 0.4, 0), Color(0.6, 0.5, 0.3), 14, 3.5)
		for e in enemies_within(p, p.position, 5.0):
			e.stun(0.8)
			e.take_hit(65.0 * p.power_scale(), p, true)
		p.game.sfx.play("slam", 1.2)


## A blade of wind that cuts through everything in a line.
static func _flying_scythe(p) -> void:
	var world: Node = p.get_parent()
	var from: Vector3 = p.position
	var way: Vector3 = p.forward()
	var yaw: float = p.facing
	var cut := {}
	for i in 6:
		var z := zone(p, from, 0.1, 0.06 * i + 0.01, 99.0, Color.TRANSPARENT)
		z.on_end = func(_z: Node) -> void:
			var at := floor_spot(p, from + way * (1.0 + i * 2.4))
			Fx.swipe(world, at, yaw, 3.0, Color(0.6, 1.0, 0.6))
			for e in enemies_within(p, at, 1.9):
				if not cut.has(e.get_instance_id()):
					cut[e.get_instance_id()] = true
					e.take_hit(60.0 * p.power_scale(), p, true)


static func _scald(p, ability: Dictionary, combo: String) -> void:
	var world: Node = p.get_parent()
	var target := aim_enemy(p, ability.reach)
	if target:
		p.face(target.position)
	var from := _muzzle(p)
	var reach: float = ability.reach * (1.5 if combo == "super" else 1.0)
	for i in 16:
		var way: Vector3 = p.forward().rotated(Vector3.UP, randf_range(-0.5, 0.5))
		Fx.lob(world, from, from + way * reach * randf_range(0.7, 1.0) + Vector3(0, randf_range(-1.2, 0.6), 0), Color(1.0, randf_range(0.5, 0.9), 0.3), randf_range(0.25, 0.5), 0.2, func() -> void: pass, 0.2)
	for e in p.game.targets():
		var offset := flat(e.position - p.position)
		if offset.length() <= reach + e.radius and level_with(p.position.y, e) and (offset.length() < e.radius + 1.0 or offset.normalized().dot(p.forward()) > 0.72):
			e.push(offset.normalized() * 18.0)
			e.take_hit(ability.dmg * (2.0 if combo == "super" else 1.0) * p.power_scale(), p, combo != "")
	if combo == "puddle":
		var z := zone(p, p.position + p.forward() * 4.0, 2.8, 4.0, 0.5, Color(1.0, 0.5, 0.15, 0.4))
		z.on_tick = func(area: Node) -> void: hit_area(p, area.position, area.radius, 7.0)
	if p.grounded:
		p.push(-p.forward() * 7.0)
	p.game.sfx.play("scald")


# --- abilities -------------------------------------------------------------

static func cast(p, ability: Dictionary, combo: String) -> bool:
	var world: Node = p.get_parent()
	var sfx: Node = p.game.sfx
	var chest: Vector3 = p.position + Vector3(0, 1.2, 0)
	match ability.kind:
		"charge", "stampede", "roll", "trail":
			var reach: float = ability.dash
			var dir: Vector3 = p.camera_forward()
			var target := aim_enemy(p, reach)
			if target and p.camera_forward().dot(flat(target.position - p.position).normalized()) > 0.6:
				dir = flat(target.position - p.position).normalized()
			p.dash({"dir": dir, "distance": reach, "speed": 26.0, "kind": ability.kind,
					"dmg": ability.get("dmg", 0.0), "combo": combo, "timer": 0.0})
			if ability.kind != "trail":
				p.invulnerable = maxf(p.invulnerable, reach / 26.0 if ability.kind != "stampede" else reach / 26.0 + 0.5)
			if ability.kind == "stampede" and p.game.boss:
				p.game.boss.taunt(p, 5.0)
			sfx.play({"roll": "dodge_heavy", "trail": "glow"}.get(ability.kind, "dash"))
		"guard":
			_guard(p, ability, combo)
		"bulwark":
			_bulwark(p, ability, combo)
		"slam":
			Fx.ring(world, p.position, ability.radius, Color(1.0, 0.75, 0.3))
			Fx.burst(world, p.position + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.25), 14, ability.radius * 0.7)
			for e in enemies_within(p, p.position, ability.radius):
				e.stun(ability.stun)
				e.take_hit(ability.dmg * p.power_scale(), p)
			sfx.play("slam")
		"stance":
			p.stance_time = ability.dur
			sfx.play("guard", 0.8)
			Fx.ring(world, p.position, ability.radius, Color(0.5, 0.75, 1.0), 0.8)
			var z := zone(p, p.position, 2.6, ability.dur, 0.5, Color(0.4, 0.7, 1.0, 0.25))
			z.follow = p
			z.on_tick = func(_z: Node) -> void:
				if p.game.boss:
					p.game.boss.taunt(p, 1.0)
		"ball":
			p.ball_time = ability.dur
			p.set_meta("ball_hits", {})
			sfx.play("roll")
		"grab":
			var target := aim_enemy(p, ability.reach)
			if not target:
				return false
			p.face(target.position)
			var stun_for: float = ability.stun * (2.0 if combo == "longgrab" else 1.0)
			target.stun(stun_for)
			if not target.is_boss:
				target.position = floor_spot(p, p.position + p.forward() * 1.8)
			p.held_enemy = target
			p.grab_time = stun_for
			target.take_hit(ability.dmg * p.power_scale(), p, combo != "")
			sfx.play("grab")
		"fling":
			_fling(p, ability, combo)
		"titan":
			var to := aim_point(p, ability.reach)
			p.face(to)
			Fx.ring(world, to, ability.radius, Color(1.0, 0.7, 0.2), 0.7)
			Fx.lob(world, chest + Vector3(0, 2, 0), to, Color(0.55, 0.52, 0.5), 3.0, 0.7, func() -> void:
				hit_area(p, to, ability.radius, ability.dmg, true)
				Fx.burst(world, to + Vector3(0, 0.5, 0), Color(0.55, 0.52, 0.5), 20, 4.0)
				sfx.play("boulder"), 6.0)
			if combo == "avalanche":
				# Two more, one each side, a moment later.
				var side: Vector3 = p.forward().cross(Vector3.UP) * (ability.radius + 1.0)
				for i in 2:
					var spot := floor_spot(p, to + side * (1.0 if i == 0 else -1.0))
					Fx.lob(world, chest + Vector3(0, 2, 0), spot, Color(0.6, 0.5, 0.42), 2.2, 0.95 + i * 0.2, func() -> void:
						hit_area(p, spot, ability.radius, ability.dmg * 0.5, true)
						Fx.burst(world, spot + Vector3(0, 0.5, 0), Color(0.6, 0.5, 0.42), 14, 4.0)
						sfx.play("boulder", 1.2), 7.0)
		"slash":
			var target := aim_enemy(p, 14.0 if combo == "wave" else ability.reach + 1.0)
			if target:
				p.face(target.position)
			if combo == "dive":
				_dive(p)
			elif combo == "wave":
				_flying_scythe(p)
			elif combo == "spin":
				Fx.ring(world, p.position, 4.5, Color(0.7, 1.0, 0.4))
				hit_area(p, p.position, 4.5, 55.0, true)
			elif combo == "flurry":
				p.dash({"dir": p.forward(), "distance": 5.0, "speed": 26.0, "kind": "roll", "dmg": 70.0, "combo": combo, "timer": 0.0})
			for i in 3:
				var z := zone(p, p.position, 0.1, 0.13 * i + 0.01, 99.0, Color.TRANSPARENT)
				z.on_end = func(_z: Node) -> void:
					if not p.downed:
						Fx.swipe(world, p.position, p.facing + (i - 1) * 0.5, ability.reach, Color(0.75, 1.0, 0.45))
						sfx.play("slash", 0.95 + i * 0.08)
						hit_front(p, ability.reach, ability.dmg)
		"counter":
			p.counter_time = ability.dur
			Fx.ring(world, p.position, 2.0, Color(0.8, 1.0, 0.5), ability.dur)
			sfx.play("ready_blade")
		"flurry":
			var target := aim_enemy(p, ability.reach)
			if not target:
				return false
			p.flurry_target = target
			p.flurry = 12
			p.flurry_finale = combo == "finale"
			p.flurry_timer = 0.0
			p.invulnerable = maxf(p.invulnerable, 1.2)
		"scald":
			_scald(p, ability, combo)
		"jet":
			# Goes where the player is heading, and leaves the steam behind.
			var way: Vector3 = Vector3(p.pad.move.x, 0, p.pad.move.y).rotated(Vector3.UP, p.yaw)
			way = way.normalized() if way.length() > 0.2 else p.camera_forward()
			p.dash({"dir": way, "distance": ability.dash, "speed": 26.0, "kind": "jet", "dmg": 0.0, "combo": "", "timer": 0.0})
			p.invulnerable = maxf(p.invulnerable, ability.dash / 26.0)
			var z := zone(p, p.position, 3.0, 3.0, 0.4, Color(1.0, 0.6, 0.3, 0.3))
			for i in 9:
				var a := randf() * TAU
				S.ball(z, Vector3.ONE * randf_range(0.8, 1.5), Color(1.0, 0.95, 0.9, 0.35), Vector3(cos(a) * 1.7, randf_range(0.4, 1.6), sin(a) * 1.7))
			z.on_tick = func(area: Node) -> void: hit_area(p, area.position, area.radius, ability.dmg)
			sfx.play("steam", 1.5)
		"boil":
			p.boil_time = ability.dur + (2.5 if combo == "boilover" else 0.0)
			if combo == "boilover":
				Fx.ring(world, p.position, 7.0, Color(1.0, 0.55, 0.15), 0.6)
				Fx.burst(world, chest, Color(1.0, 0.8, 0.6, 0.8), 26, 5.0)
				for e in enemies_within(p, p.position, 7.0):
					e.push(flat(e.position - p.position).normalized() * 16.0)
					e.take_hit(60.0 * p.power_scale(), p, true)
			p.heat = 0.0
			p.overheated = false
			sfx.play("steam")
		"healshot":
			var ally := aim_ally(p, ability.reach)
			if not ally:
				ally = p
			if ally == p and p.hp >= p.max_hp:
				return false
			var amount: float = ability.heal * p.help_scale()
			Fx.lob(world, chest, ally.position + Vector3(0, 1, 0), Color(0.5, 0.95, 1.0), 0.6, 0.45, func() -> void:
				if is_instance_valid(ally):
					ally.heal(amount, p)
					if combo == "rescue":
						ally.shield_time = maxf(ally.shield_time, 2.0)
						if p != ally:
							p.heal(amount * 0.6, p)
						Fx.ring(world, ally.position, 2.5, Color(1.0, 0.5, 0.45))
					elif combo == "dew":
						var pool := zone(p, ally.position, 3.5, 5.0, 0.6, Color(0.5, 0.95, 1.0, 0.4))
						pool.on_tick = _heal_tick(p, 7.0)
					elif combo == "pulse":
						for a in allies_within(p, ally.position, 5.0):
							a.heal(amount * 0.4, p)
						Fx.ring(world, ally.position, 5.0, Color(0.4, 1.0, 0.6))
					sfx.play("heal"), 2.5)
		"cone":
			var target := aim_enemy(p, ability.reach)
			if target:
				p.face(target.position)
			var around := combo == "burst"  # sprays every way at once, and sticks
			if around:
				Fx.ring(world, p.position, ability.reach, Color(0.95, 0.25, 0.2))
			for i in (28 if around else 12):
				var a := randf_range(-PI, PI) if around else randf_range(-0.5, 0.5)
				Fx.lob(world, chest, p.position + p.forward().rotated(Vector3.UP, a) * ability.reach, Color(0.85, 0.15, 0.12), 0.25, 0.22, func() -> void: pass, 0.3)
			for e in p.game.targets():
				var offset := flat(e.position - p.position)
				if offset.length() <= ability.reach + e.radius and (around or offset.normalized().dot(p.forward()) > 0.7):
					e.slow(3.0)
					if around:
						e.stun(1.2)
					e.take_hit(ability.dmg * (1.5 if around else 1.0) * p.power_scale(), p, around)
			sfx.play("spray")
		"lucky":
			_lucky(p, ability)
			if combo == "luckyday":
				for a in allies_within(p, p.position, ability.radius):
					a.shield_time = maxf(a.shield_time, 3.0)
					Fx.text(world, a.position, "LUCKY!", Color(1.0, 0.45, 0.4), 80)
		"honey":
			var to := aim_ground(p, ability.reach)
			var z := zone(p, to, ability.radius, ability.dur, 0.6, Color(1.0, 0.72, 0.1, 0.45))
			z.on_tick = _heal_tick(p, ability.heal)
			if combo == "trap":
				# Sweet for friends, a sticky and stinging mess for everyone else.
				var soothe := _heal_tick(p, ability.heal)
				z.on_tick = func(area: Node) -> void:
					soothe.call(area)
					for e in enemies_within(p, area.position, area.radius):
						e.slow(1.0)
						e.take_hit(9.0 * p.power_scale(), p, true)
			elif combo == "pulse":
				for a in allies_within(p, to, ability.radius + 2.0):
					a.heal(25.0 * p.help_scale(), p)
			sfx.play("honey")
		"jab":
			var target := aim_enemy(p, ability.reach)
			if target:
				p.face(target.position)
			Fx.swipe(world, p.position, p.facing, ability.reach, Color(1.0, 0.85, 0.2))
			sfx.play("sting")
			hit_front(p, ability.reach, ability.dmg, false, 0.6)
		"swarm":
			var z := zone(p, p.position, ability.radius, ability.dur, 0.6, Color(1.0, 0.8, 0.1, 0.12))
			z.follow = p
			sfx.play("swarm")
			for i in 18:
				var bee := S.ball(z, Vector3(0.35, 0.3, 0.45), Color(1.0, 0.75, 0.05), Vector3.ZERO, 0.8)
				var r: float = randf_range(2.0, ability.radius * 0.8)
				var phase := i * TAU / 18.0
				var t := bee.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_loops()
				t.tween_method(func(a: float) -> void:
					bee.position = Vector3(cos(a + phase) * r, 1.5 + sin(a * 3.0 + phase), sin(a + phase) * r), 0.0, TAU, 1.8)
			var heal_tick := _heal_tick(p, ability.heal)
			z.on_tick = func(area: Node) -> void:
				heal_tick.call(area)
				hit_area(p, area.position, area.radius, ability.dmg)
		"cloud":
			var to: Vector3 = p.position if combo == "storm" else aim_ground(p, ability.reach)
			var z := zone(p, to, ability.radius, ability.dur + (2.0 if combo == "storm" else 0.0), 0.6, Color(0.7, 1.0, 0.85, 0.3))
			if combo == "storm":
				z.follow = p  # goes along with the moth
			for i in 14:
				var a := randf() * TAU
				var r: float = sqrt(randf()) * ability.radius
				S.ball(z, Vector3.ONE * randf_range(0.4, 0.9), Color(0.85, 1.0, 0.9, 0.45), Vector3(cos(a) * r, randf_range(0.5, 2.0), sin(a) * r), 0.5)
			z.on_tick = _heal_tick(p, ability.heal)
			if combo == "pulse":
				for a in allies_within(p, to, ability.radius + 2.0):
					a.heal(25.0 * p.help_scale(), p)
			sfx.play("dust")
		"gust":
			var target := aim_enemy(p, ability.reach)
			if target:
				p.face(target.position)
			for i in 10:
				Fx.burst(world, p.position + p.forward() * (1.0 + i * 0.7) + Vector3(0, 1, 0), Color(0.9, 1.0, 0.95), 2, 1.4)
			for e in p.game.targets():
				var offset := flat(e.position - p.position)
				if offset.length() <= ability.reach + e.radius and offset.normalized().dot(p.forward()) > 0.6:
					e.push(offset.normalized() * 24.0)
					e.take_hit(ability.dmg * p.power_scale(), p)
			sfx.play("gust")
		"veil":
			var z := zone(p, p.position, ability.radius, ability.dur, 0.6, Color(0.6, 0.8, 1.0, 0.18))
			var dome := S.ball(z, Vector3(ability.radius * 2, ability.radius * 1.2, ability.radius * 2), Color(0.7, 0.85, 1.0, 0.16), Vector3.ZERO, 0.4)
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			z.add_to_group("veils")
			z.on_tick = _heal_tick(p, ability.heal)
			sfx.play("moon")
		"mark":
			var target := aim_enemy(p, ability.reach)
			if not target:
				return false
			p.face(target.position)
			target.mark(ability.dur, 1.5)
			Fx.text(world, target.position + Vector3(0, 1.0, 0), "MARKED! +50%", Color(1.0, 0.9, 0.15), 80)
			Fx.lob(world, chest, target.position + Vector3(0, 1.5, 0), Color(1.0, 0.95, 0.2), 0.5, 0.25, func() -> void: pass, 0.2)
			sfx.play("glow")
			p.say(15.0)
		"nova":
			sfx.play("flash")
			Fx.ring(world, p.position, ability.radius, Color(1.0, 0.98, 0.6), 0.6)
			Fx.burst(world, chest, Color(1.0, 0.98, 0.6), 30, ability.radius * 0.6)
			for e in enemies_within(p, p.position, ability.radius):
				e.stun(ability.stun)
				e.take_hit(ability.dmg * p.power_scale(), p)
			for a in p.game.players:
				a.damage_buff_time = ability.dur
		"silk":
			var ally := aim_ally(p, ability.reach, true)
			if not ally:
				return false
			var to: Vector3 = floor_spot(p, p.position + p.forward() * 1.8)
			_thread(world, chest, ally.position + Vector3(0, 1, 0))
			ally.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(ally, "position", to, 0.25)
			ally.invulnerable = maxf(ally.invulnerable, 0.8)
			p.score.assists += 1
			sfx.play("silk")
		"sticky":
			var target := aim_enemy(p, ability.reach)
			if not target:
				return false
			p.face(target.position)
			sfx.play("spit", 0.85)
			Fx.lob(world, chest, target.position + Vector3(0, 1, 0), Color(0.95, 0.95, 1.0), 0.7, 0.25, func() -> void:
				if is_instance_valid(target) and target.alive():
					target.slow(4.0)
					sfx.play("splat", 0.85)
					target.take_hit(ability.dmg * p.power_scale(), p), 0.4)
		"web":
			var to := aim_ground(p, ability.reach)
			var z := zone(p, to, ability.radius, ability.dur, 0.3, Color(1, 1, 1, 0.22))
			sfx.play("web")
			for i in 8:
				var a := TAU * i / 8.0
				S.rod(z, Vector3(0, 0.2, 0), Vector3(cos(a), 0, sin(a)) * ability.radius + Vector3(0, 0.2, 0), 0.06, Color.WHITE)
			for r in [0.35, 0.65]:
				Fx.hoop(z, Vector3.ZERO, ability.radius * r, Color(1, 1, 1, 0.9), 0.1)
			z.on_tick = func(area: Node) -> void:
				for e in enemies_within(p, area.position, area.radius):
					e.slow(0.6)
					if e.is_boss:
						e.root(0.5)
					else:
						e.stun(0.5)
		"eagle":
			var boss = p.game.boss
			if boss and dist(boss.position, p.position) <= ability.reach:
				boss.reveal(ability.dur)
				boss.mark(ability.dur)
			else:
				var list := enemies_within(p, p.position, ability.reach)
				if list.is_empty():
					return false
				for e in list:
					e.mark(ability.dur)
			Fx.ring(world, p.position, 10.0, Color(0.3, 0.9, 1.0), 0.7)
			sfx.play("focus")
			p.say(15.0)
		"airlift":
			var ally := aim_ally(p, ability.reach, true)
			if not ally:
				return false
			var away: Vector3 = p.camera_forward()
			if p.game.boss:
				away = flat(p.position - p.game.boss.position).normalized()
			var to: Vector3 = flat(p.position) + away * ability.carry
			to = Vector3(clampf(to.x, -23, 23) if p.game.boss else to.x, 0, clampf(to.z, -23, 23) if p.game.boss else to.z)
			if not p.game.boss:
				to = floor_spot(p, p.game.yard.push_out(Vector3(clampf(to.x, -96, 96), p.position.y, clampf(to.z, -96, 96)), 1.5, false))
			for who in [p, ally]:
				who.invulnerable = maxf(who.invulnerable, 0.9)
				var start: Vector3 = who.position
				var end: Vector3 = to + (Vector3(1.4, 0, 0) if who == ally else Vector3.ZERO)
				who.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_method(func(t: float) -> void:
					who.position = start.lerp(end, t) + Vector3(0, sin(t * PI) * 4.0, 0), 0.0, 1.0, 0.7)
			p.score.assists += 1
			sfx.play("lift")
		"whirl":
			var to := aim_point(p, ability.reach)
			var z := zone(p, to, ability.radius, ability.dur, 0.25, Color(0.6, 0.95, 1.0, 0.2))
			for i in 4:
				var h := Fx.hoop(z, Vector3.ZERO, 1.2 + i * 0.8, Color(0.8, 1.0, 1.0, 0.7), 0.15)
				h.position.y = 0.4 + i * 0.9
			z.on_tick = func(area: Node) -> void:
				for e in enemies_within(p, area.position, area.radius):
					e.push((area.position - flat(e.position)) * 4.0)
					e.slow(0.5)
					e.take_hit(ability.dmg * 0.25 * p.power_scale(), p)
			sfx.play("tornado")
		"pebble":
			var to := aim_point(p, ability.reach)
			p.face(to)
			Fx.lob(world, chest, to + Vector3(0, 0.6, 0), Color(0.6, 0.58, 0.55), 0.8, 0.35, func() -> void:
				hit_area(p, to, 1.5, ability.dmg)
				sfx.play("pebble"), 1.5)
		"wind":
			if p.hp >= p.max_hp:
				return false
			p.heal(ability.heal * (1.0 + 0.1 * (p.level - 1)), p)
			Fx.ring(world, p.position, 2.0, Color(0.5, 1.0, 0.6))
			sfx.play("heal")
		"legs":
			p.speed_time = ability.dur
			Fx.burst(world, p.position + Vector3(0, 0.3, 0), Color.WHITE, 10)
			sfx.play("legs")
		_:
			return false
	return true


## Like aim_point, but friendly areas land on hurt allies when possible.
static func aim_ground(p, reach: float) -> Vector3:
	var ally := aim_ally(p, reach)
	if p.role == "healer":
		if ally and ally.hp < ally.max_hp:
			return floor_spot(p, ally.position)
		return floor_spot(p, p.position + (Vector3.ZERO if p.hp < p.max_hp else p.camera_forward() * 4.0))
	return aim_point(p, reach)


static func _heal_tick(p, amount: float) -> Callable:
	return func(area: Node) -> void:
		for a in allies_within(p, area.position, area.radius):
			a.heal(amount * p.help_scale(), p)


static func _thread(world: Node, from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 0.1:
		return
	var line := S.rod(world, from, to, 0.08, Color.WHITE)
	line.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_interval(0.3).finished.connect(line.queue_free)


static func _guard(p, ability: Dictionary, combo: String) -> void:
	var z := zone(p, p.position, ability.radius + 0.6, ability.dur, 0.2, Color(0.45, 0.7, 1.0, 0.25))
	z.follow = p
	z.set_meta("owner", p)
	z.set_meta("front", ability.front)
	z.add_to_group("guards")
	if ability.front:
		var shield := S.box(z, Vector3(3.6, 2.4, 0.25), Color(0.55, 0.8, 1.0, 0.45), Vector3.ZERO, 0.5)
		z.on_tick = func(_z: Node) -> void:
			shield.position = p.forward() * 1.9 + Vector3(0, 1.3, 0)
			shield.rotation.y = p.facing
		z.on_tick.call(z)
	else:
		S.ball(z, Vector3(5.2, 3.6, 5.2), Color(0.55, 0.8, 1.0, 0.22), Vector3(0, 0.8, 0), 0.4)
	if combo == "bash":
		Fx.ring(p.get_parent(), p.position, 4.0, Color(0.6, 0.85, 1.0))
		for e in enemies_within(p, p.position, 4.0):
			e.stun(1.0)
			e.take_hit(40.0 * p.power_scale(), p, true)
	p.game.sfx.play("guard")


static func _bulwark(p, ability: Dictionary, combo: String) -> void:
	var at: Vector3 = p.position + p.camera_forward() * 2.2
	var z := zone(p, at, ability.width, ability.dur, 9.0, Color.TRANSPARENT)
	var wall := S.box(z, Vector3(ability.width, 3.0, 0.4), Color(0.45, 0.65, 1.0, 0.6), Vector3(0, 1.5, 0), 0.5)
	var angle: float = p.yaw
	wall.rotation.y = angle
	z.set_meta("owner", p)
	z.set_meta("normal", p.camera_forward())
	z.add_to_group("walls")
	if combo == "bash":
		for e in enemies_within(p, at, 4.0):
			e.push(p.camera_forward() * 20.0)
			e.take_hit(40.0 * p.power_scale(), p, true)
	p.game.sfx.play("wall")


static func _fling(p, ability: Dictionary, combo: String) -> void:
	var world: Node = p.get_parent()
	var held = p.held_enemy  # untyped: it may be gone already
	var holding: bool = is_instance_valid(held) and held.alive() and not held.is_boss
	var best: Node3D = null
	for e in p.game.targets():
		if e != held and dist(e.position, p.position) <= ability.reach + e.radius:
			if not best or dist(e.position, p.position) < dist(best.position, p.position):
				best = e
	var to: Vector3 = floor_spot(p, best.position if best else p.position + p.camera_forward() * ability.reach)
	p.face(to)
	var radius := 4.5 if combo == "explode" else 2.0
	var damage: float = ability.dmg * (1.6 if combo == "explode" else 1.0)
	var land := func() -> void:
		hit_area(p, to, radius, damage, combo != "")
		Fx.burst(world, to + Vector3(0, 0.5, 0), Color(1.0, 0.55, 0.1) if combo == "explode" else Color(0.6, 0.55, 0.5), 18 if combo == "explode" else 8, radius)
		p.game.sfx.play("slam", 1.15)
	if holding:
		held.stun(0.6)
		var start: Vector3 = held.position
		var tween: Tween = held.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_method(func(t: float) -> void:
			held.position = start.lerp(to, t) + Vector3(0, sin(t * PI) * 2.5, 0), 0.0, 1.0, 0.35)
		tween.tween_callback(func() -> void:
			held.position.y = to.y
			land.call())
	else:
		Fx.lob(world, p.position + Vector3(0, 1.5, 0), to, Color(0.6, 0.55, 0.5), 0.8, 0.35, land)
	p.held_enemy = null
	p.grab_time = 0.0


static func _lucky(p, ability: Dictionary) -> void:
	var total: float = ability.heal * p.help_scale()
	var hurt: float = 1.0 - p.hp / p.max_hp
	# Below half health the Ladybug keeps more of the healing; it shifts smoothly.
	var self_share := clampf((hurt - 0.25) * 2.0, 0.0, 1.0)
	p.heal(total * self_share * 1.2, p)
	for a in p.game.players:
		if a == p or dist(a.position, p.position) > ability.radius:
			continue
		if a.downed:
			a.revive(0.5)
			p.score.revives += 1
			p.say()
		else:
			a.heal(total * (1.0 - self_share * 0.6), p)
	Fx.ring(p.get_parent(), p.position, ability.radius, Color(1.0, 0.35, 0.3), 0.8)
	Fx.burst(p.get_parent(), p.position + Vector3(0, 1.5, 0), Color(1.0, 0.35, 0.3), 24, 5.0)
	p.game.sfx.play("heal", 0.85)


# --- things that run over time --------------------------------------------

static func counter(p, attacker: Node) -> void:
	p.counter_time = 0.0
	p.invulnerable = 0.6
	p.chain.append({"what": "countered", "time": 3.0})
	Fx.text(p.get_parent(), p.position, "COUNTER!", Color(0.7, 1.0, 0.4), 90)
	if is_instance_valid(attacker):
		p.face(attacker.position)
		if dist(attacker.position, p.position) <= p.ability_list[1].reach + attacker.radius + 3.0:
			attacker.take_hit(p.ability_list[1].dmg * p.power_scale(), p, true)
	Fx.swipe(p.get_parent(), p.position, p.facing, 3.5, Color(1.0, 1.0, 0.6))
	p.game.sfx.play("counter")


static func flurry_hit(p) -> void:
	# Untyped: the target may have died and been removed since the last slash.
	var target = p.flurry_target
	if not is_instance_valid(target) or not target.alive():
		target = aim_enemy(p, p.ability_list[3].reach)
		p.flurry_target = target
		if not target:
			p.flurry = 0
			return
	p.flurry -= 1
	p.flurry_timer = 0.09
	p.face(target.position)
	Fx.swipe(p.get_parent(), p.position, p.facing + randf_range(-0.6, 0.6), 3.5, Color(0.8, 1.0, 0.5))
	p.game.sfx.play("slash", randf_range(0.95, 1.25))
	target.take_hit(p.ability_list[3].dmg * p.power_scale(), p, p.flurry == 0)
	if p.flurry == 0 and p.flurry_finale:
		Fx.ring(p.get_parent(), p.position, 6.0, Color(0.7, 1.0, 0.4), 0.6)
		Fx.burst(p.get_parent(), p.position + Vector3(0, 1.2, 0), Color(0.8, 1.0, 0.5), 24, 5.0)
		for i in 4:
			Fx.swipe(p.get_parent(), p.position, p.facing + i * PI / 2.0, 5.0, Color(0.8, 1.0, 0.5))
		hit_area(p, p.position, 6.0, 80.0, true)
		p.game.sfx.play("hit_heavy")


static func dash_step(p, delta: float) -> void:
	var d: Dictionary = p.dash_data
	var world: Node = p.get_parent()
	d.timer -= delta
	if d.timer <= 0.0:
		d.timer = 0.04
		Fx.burst(world, p.position + Vector3(0, 0.5, 0), Color(1.0, 0.9, 0.3) if d.kind == "trail" else Color(0.85, 0.8, 0.65), 2, 0.5)
		if d.kind == "trail":
			var z := zone(p, p.position, 1.8, 4.0, 0.4, Color(1.0, 0.9, 0.3, 0.3))
			z.on_tick = func(area: Node) -> void:
				for a in allies_within(p, area.position, area.radius):
					a.trail_speed_time = 1.0
			d.timer = 0.07
	if d.dmg <= 0.0:
		return
	for e in p.game.targets():
		if e in d.hit or dist(e.position, p.position) > e.radius + 1.4:
			continue
		d.hit.append(e)
		e.take_hit(d.dmg * p.power_scale(), p, d.combo != "")
		p.game.sfx.play("hit_heavy")
		if d.kind == "charge" and not e.is_boss:
			e.push(d.dir * 28.0)
		elif d.kind in ["roll", "stampede"]:
			e.push(flat(e.position - p.position).normalized() * 16.0)
		if (e.is_boss and d.kind in ["charge", "roll"]):
			p.dash_data = {}
			return


static func dash_end(p) -> void:
	p.dash_data = {}


static func ball_step(p, delta: float) -> void:
	var hits: Dictionary = p.get_meta("ball_hits")
	for e in p.game.targets():
		hits[e] = hits.get(e, 0.0) - delta
		if hits[e] <= 0.0 and dist(e.position, p.position) <= e.radius + 2.0:
			hits[e] = 0.8
			e.push(flat(e.position - p.position).normalized() * 18.0)
			e.take_hit(p.ability_list[3].dmg * p.power_scale(), p)
