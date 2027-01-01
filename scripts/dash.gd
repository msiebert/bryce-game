extends "res://scripts/drawn.gd"
## The bottom of a player's screen: portrait, health and stats on the left, the
## ultimate in the middle, abilities and saved power-ups on the right. Drawn by
## hand so every box can share the same slant.

const Gear = preload("res://scripts/gear.gd")
const SEGMENT := 25.0  # health per block
const POP := 0.9  # seconds a picked-up stat stays lit

var player
var game: Node
var _trail := 0.0  # health shown in white behind a hit
var _ready_age := [9.0, 9.0, 9.0, 9.0]
var _was_ready := [true, true, true, false]
var _face: SubViewport


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_trail = player.hp
	_face = portrait(player.bug_id)
	add_child(_face)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_trail = player.hp if _trail < player.hp else move_toward(_trail, player.hp, delta * player.max_hp * 0.5)
	for i in 4:
		var now: bool = player.ult_charge >= 1.0 if i == 3 else player.cooldowns[i] <= 0.0
		_ready_age[i] = 0.0 if now and not _was_ready[i] else _ready_age[i] + delta
		_was_ready[i] = now
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(player):
		return
	if player.paws:
		_draw_sight()
	if player.heat > 0.0:
		_draw_heat()
	_draw_health()
	_draw_stats()
	_draw_ultimate()
	_draw_abilities()
	_draw_powerups()
	_draw_charms()
	_draw_weapon()
	_draw_area()
	_draw_goals()


## How hot the tail has got. Full means it has to cool right down.
func _draw_heat() -> void:
	var wide := 130.0
	var at := Vector2((size.x - wide) / 2.0, size.y * 0.66)
	_slab(at, Vector2(wide, 9), DARK)
	_slab(at, Vector2(wide * player.heat, 9), Color(1.0, 0.2, 0.1) if player.overheated else Color(1.0, 0.85, 0.35).lerp(Color(1.0, 0.35, 0.1), player.heat))


## First person only: a small crosshair, and a red arc towards whatever just hit.
func _draw_sight() -> void:
	var middle := size / 2.0
	draw_circle(middle, 4.5, Color(UI.INK, 0.7), true, -1.0, true)
	draw_circle(middle, 2.8, Color.WHITE, true, -1.0, true)
	if player.hurt_age < 0.9:
		var off: Vector3 = (player.hurt_from - player.position).rotated(Vector3.UP, -player.yaw)
		var a := atan2(off.z, off.x)
		draw_arc(middle, 120, a - 0.35, a + 0.35, 24, Color(1.0, 0.2, 0.12, 1.0 - player.hurt_age / 0.9), 12.0, true)
	_draw_danger(middle)
	_draw_threats(middle)


## Standing where a big attack is about to land: the edges glow red.
func _draw_danger(middle: Vector2) -> void:
	var at: Vector3 = player.position
	if player.downed or not get_tree().get_nodes_in_group("warnings").any(func(w: Node) -> bool: return w.get_meta("covers").call(at)):
		return
	var beat := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 55.0)
	var deep := size.y * 0.16
	var red := Color(1.0, 0.1, 0.05, 0.6 * beat)
	var none := Color(red, 0.0)
	var corner := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var inner := [Vector2(deep, deep), Vector2(size.x - deep, deep), size - Vector2(deep, deep), Vector2(deep, size.y - deep)]
	for i in 4:
		var k := (i + 1) % 4
		draw_polygon([corner[i], corner[k], inner[k], inner[i]], [red, red, none, none])
	_write("MOVE!", middle + Vector2(0, size.y * 0.2), 44, Color(1.0, 0.85, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 300)


## Arrows to the enemies that can't be seen from here: red for one about to hit,
## orange for one that is merely close.
func _draw_threats(middle: Vector2) -> void:
	var foes: Array = player.game.enemies.duplicate()
	if player.game.boss:
		foes.append(player.game.boss)
	var ring := minf(size.x, size.y) * 0.3
	for e in foes:
		if not is_instance_valid(e) or not e.alive() or e.info.get("static", false) or e.info.get("flees", false):
			continue
		var biting: bool = e.prey == player
		var away: float = e.position.distance_to(player.position) - e.radius
		if not biting and away > (30.0 if e.is_boss else 6.0) or e.info.get("calm", false) and e.roused <= 0.0 and not biting:
			continue
		var spot: Vector3 = e.position + Vector3(0, minf(1.5, e.radius), 0)
		if not player.camera.is_position_behind(spot):
			var seen: Vector2 = player.camera.unproject_position(spot) * size / player.camera.get_viewport().get_visible_rect().size
			if Rect2(Vector2.ZERO, size).grow(-20).has_point(seen):
				continue
		var off: Vector3 = (e.position - player.position).rotated(Vector3.UP, -player.yaw)
		var way := Vector2(off.x, off.z).normalized()
		var side := way.orthogonal()
		var big := 2.0 if biting or e.is_boss else 1.3
		if biting:
			big += 0.25 * sin(Time.get_ticks_msec() / 45.0)
		var tip := middle + way * (ring + 26.0 * big)
		var base := middle + way * ring
		var arrow := PackedVector2Array([tip, base + side * 20.0 * big, base + way * 7.0 * big, base - side * 20.0 * big])
		draw_colored_polygon(arrow, Color(1.0, 0.12, 0.08) if biting else Color(1.0, 0.6, 0.15, 0.85))
		arrow.append(tip)
		draw_polyline(arrow, Color(UI.INK, 0.9), 3.0, true)


# --- left: who you are and how you're doing ---

func _draw_health() -> void:
	var middle := Vector2(56, size.y - 58)
	draw_circle(middle, 41, DARK, true, -1.0, true)
	draw_texture_rect(_face.get_texture(), Rect2(middle - Vector2(38, 38), Vector2(76, 76)), false)
	draw_arc(middle, 41, 0, TAU, 48, player.color, 4.0, true)
	var level := Vector2(middle.x + 27, middle.y + 30)
	draw_circle(level, 14, player.color.darkened(0.45), true, -1.0, true)
	draw_arc(level, 14, 0, TAU, 28, player.color, 2.0, true)
	_write(str(player.level), level + Vector2(0, 6.5), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 28)

	var left := 108.0
	var wide := 222.0
	var low: bool = player.hp < player.max_hp * 0.3
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
	var number := str(int(ceil(player.hp)))
	_write(number, Vector2(left + 6, size.y - 56), 36, Color(1.0, 0.4, 0.3).lerp(Color.WHITE, beat) if low else Color.WHITE)
	_write("/ %d" % int(player.max_hp), Vector2(left + 12 + _wide(number, 36), size.y - 56), 19, UI.SOFT)
	_write(player.info.name.to_upper(), Vector2(left + wide + 4, size.y - 57), 16, player.color.lightened(0.35), HORIZONTAL_ALIGNMENT_RIGHT, 130)

	var blocks := clampi(ceili(player.max_hp / SEGMENT), 1, 24)
	var each: float = player.max_hp / blocks
	var step := wide / blocks
	var color := Color(1.0, 0.35, 0.25) if low else Color(0.95, 0.98, 1.0)
	if player.shield_time > 0.0:
		color = Color(0.45, 0.8, 1.0)
	for i in blocks:
		var at := Vector2(left + i * step, size.y - 50)
		var box := Vector2(step - 3.0, 20)
		_slab(at, box, DARK)
		var hurt := clampf((_trail - i * each) / each, 0.0, 1.0)
		var full := clampf((player.hp - i * each) / each, 0.0, 1.0)
		if hurt > full:
			_slab(at, Vector2(box.x * hurt, box.y), Color(1.0, 0.3, 0.2, 0.9))
		if full > 0.0:
			_slab(at, Vector2(box.x * full, box.y), color)
	_slab(Vector2(left - 2, size.y - 25), Vector2(wide - 3, 6), DARK)
	var gained: float = 1.0 if player.level >= player.MAX_LEVEL else clampf(float(player.xp) / player.xp_needed(), 0.0, 1.0)
	if gained > 0.0:
		_slab(Vector2(left - 2, size.y - 25), Vector2((wide - 3) * gained, 6), Color(0.55, 0.78, 1.0))


## The four stats grown by pickups, each with its total and how near it is to full.
func _draw_stats() -> void:
	var values := {"cap": player.power_bonus, "dew": player.haste_bonus, "heart": player.health_bonus, "wing": player.speed_bonus}
	var box := Vector2(74, 36)
	var i := 0
	for kind in Icons.STATS:
		var stat: Dictionary = Icons.STATS[kind]
		var value: float = values[kind]
		var since: float = player.age - player.picked.get(kind, -100.0)
		var pop := clampf(1.0 - since / POP, 0.0, 1.0)
		var at := Vector2(14 + i * (box.x + 6), size.y - 150 - sin(pop * PI) * 5.0)
		var tint: Color = stat.color
		_slab(at, box, DARK.lerp(Color(tint, 0.85), pop))
		_slab(Vector2(at.x, at.y + box.y - 5), Vector2(box.x, 5), Color(0, 0, 0, 0.45))
		if value > 0.0:
			_slab(Vector2(at.x, at.y + box.y - 5), Vector2(box.x * clampf(value / stat.max, 0.0, 1.0), 5), tint)
		var bright := Color.WHITE if pop > 0.0 else tint if value > 0.0 else DIM
		_icon("stat_" + kind, at + Vector2(20, 16), 23.0 + 10.0 * sin(pop * PI), bright)
		var full: bool = value >= stat.max - 0.001
		_write("MAX" if full else "+%s%%" % String.num(value * 100.0, 1).trim_suffix(".0"), at + Vector2(36, 23), 17, Color.WHITE if value > 0.0 else DIM)
		if pop > 0.0:
			_write(stat.name.to_upper(), Vector2(at.x + box.x / 2.0 + 4, at.y - 6 - (1.0 - pop) * 10.0), 16, Color(tint.lightened(0.25), minf(1.0, pop * 2.5)), HORIZONTAL_ALIGNMENT_CENTER, 90)
		i += 1


# --- middle: the ultimate ---

func _draw_ultimate() -> void:
	var middle := Vector2(size.x / 2.0 + 20, size.y - 62)
	var charge: float = player.ult_charge
	var kind: String = player.ability_list[3].kind
	var full := charge >= 1.0
	draw_circle(middle, 38, DARK, true, -1.0, true)
	if full:
		var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
		draw_circle(middle, 44 + glow * 5.0, Color(GOLD, 0.16 + 0.12 * glow), true, -1.0, true)
		draw_circle(middle, 36, Color(GOLD.darkened(0.25), 0.9), true, -1.0, true)
		draw_arc(middle, 39, 0, TAU, 64, GOLD.lightened(0.3 * glow), 6.0, true)
		_icon(kind, middle, 42 + glow * 3.0)
		var age: float = _ready_age[3]
		if age < 0.6:
			draw_arc(middle, 42 + age * 90.0, 0, TAU, 64, Color(GOLD, 1.0 - age / 0.6), 6.0, true)
	else:
		draw_arc(middle, 39, 0, TAU, 64, Color(1, 1, 1, 0.16), 6.0, true)
		if charge > 0.005:
			draw_arc(middle, 39, -PI / 2.0, -PI / 2.0 + TAU * charge, 64, Color(0.95, 0.98, 1.0), 6.0, true)
		_icon(kind, middle, 44, Color(1, 1, 1, 0.13))
		_write("%d%%" % int(charge * 100.0), middle + Vector2(0, 9), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 90)
	_key(player.pad.label("ult"), middle + Vector2(0, 47))


# --- right: abilities and power-ups ---

func _draw_abilities() -> void:
	var box := Vector2(66, 52)
	for i in 3:
		var at := Vector2(size.x - 22 - box.x - box.y * SLANT - (2 - i) * (box.x + 8), size.y - 88)
		var middle := at + Vector2(box.x + box.y * SLANT, box.y) / 2.0
		var ability: Dictionary = player.ability_list[i]
		var wait: float = player.cooldowns[i]
		if wait > 0.0:
			_slab(at, box, DARK)
			var whole: float = ability.cd * player.cooldown_scale()
			_slab(at, box, Color(1.0, 0.62, 0.15, 0.3), 0.0, clampf(1.0 - wait / whole, 0.0, 1.0))
			_edge(at, box, Color(1, 1, 1, 0.2), 1.5)
			_icon(ability.kind, middle, 36, Color(1, 1, 1, 0.16))
			_write(str(ceili(wait)), middle + Vector2(0, 11), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, box.x)
		else:
			var flash := clampf(1.0 - _ready_age[i] / 0.4, 0.0, 1.0)
			_slab(at, box, DARK)
			_slab(at, box, READY.lerp(Color(1, 1, 1, 0.9), flash))
			_edge(at, box, Color(1, 1, 1, 0.85), 2.0)
			_icon(ability.kind, middle, 36 + flash * 8.0)
		_write(ability.name, Vector2(middle.x + 4, at.y - 6), 14, Color.WHITE if wait <= 0.0 else UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, box.x + 16)
		_key(player.pad.label(["a1", "a2", "shared"][i]), Vector2(middle.x - 3, size.y - 23))


## Saved power-ups. The bright one on the left is used next.
func _draw_powerups() -> void:
	var box := Vector2(38, 34)
	var left := size.x - 22 - 3 * (box.x + 6) - box.y * SLANT
	var top := size.y - 150
	var pop := clampf(1.0 - (player.age - player.picked.get("powerup", -100.0)) / POP, 0.0, 1.0)
	for i in 3:
		var at := Vector2(left + i * (box.x + 6), top)
		_slab(at, box, Color(DARK, 0.5))
		if i >= player.powerups.size():
			_edge(at, box, Color(1, 1, 1, 0.14), 1.5)
			continue
		var kind: String = player.powerups[i]
		var tint: Color = Data.POWERUPS[kind].color
		var newest: float = pop if i == player.powerups.size() - 1 else 0.0
		_slab(at, box, Color(tint, 0.8 if i == 0 else 0.4).lerp(Color.WHITE, newest * 0.6))
		_edge(at, box, Color.WHITE if i == 0 else Color(1, 1, 1, 0.35), 2.0)
		_icon(kind, at + Vector2(box.x + box.y * SLANT, box.y) / 2.0, 25.0 + 8.0 * sin(newest * PI))
	if not player.powerups.is_empty():
		_key(player.pad.label("power"), Vector2(left - 16, top + box.y / 2.0))
		_write(Data.POWERUPS[player.powerups[0]].name, Vector2(left + 8, top - 7), 15)


# --- what has been found in the yard ---

## Charms in the order they were found, above the stats.
func _draw_charms() -> void:
	var pop := clampf(1.0 - (player.age - player.picked.get("charm", -100.0)) / POP, 0.0, 1.0)
	for i in player.charms.size():
		var kind: String = player.charms[i]
		var newest: float = pop if i == player.charms.size() - 1 else 0.0
		var across := 32.0 + 12.0 * sin(newest * PI)
		var middle := Vector2(34 + i * 35, size.y - 178)
		draw_texture_rect(Icons.badge(kind, Gear.CHARMS[kind].color), Rect2(middle - Vector2.ONE * across / 2.0, Vector2.ONE * across), false)


## The parts found so far, or the finished weapon and its wait.
func _draw_weapon() -> void:
	var right := size.x - 22.0
	var pop := clampf(1.0 - (player.age - player.picked.get("part", -100.0)) / POP, 0.0, 1.0)
	if player.weapon != "":
		var info: Dictionary = Gear.WEAPONS[player.weapon]
		var box := Vector2(112, 40)
		var at := Vector2(right - box.x - box.y * SLANT, size.y - 220)
		var ready: bool = player.weapon_wait <= 0.0
		_slab(at, box, DARK)
		_slab(at, box, Color(info.color, 0.55 if ready else 0.3), 0.0, 1.0 - player.weapon_wait / info.cd)
		_edge(at, box, info.color.lightened(0.4) if ready else Color(1, 1, 1, 0.3), 2.5)
		_icon(player.weapon, at + Vector2(30, 20), 32 + 8.0 * sin(pop * PI), Color.WHITE if ready else DIM)
		if ready:
			_key(player.pad.label("weapon"), at + Vector2(box.x - 22, 20))
		else:
			_write(str(ceili(player.weapon_wait)), at + Vector2(box.x - 22, 30), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 50)
		_write(info.name, Vector2(at.x + 14, at.y - 6), 15)
		return
	var row := 0
	for weapon in Gear.WEAPONS:
		var have: Array = player.parts.get(weapon, [])
		if have.is_empty():
			continue
		var info: Dictionary = Gear.WEAPONS[weapon]
		var at := Vector2(right - 118, size.y - 206 - row * 30)
		_slab(at, Vector2(106, 26), DARK)
		_icon(weapon, at + Vector2(22, 13), 21, info.color)
		for i in 3:
			_slab(at + Vector2(38 + i * 20, 7), Vector2(15, 12), info.color if have.has(i) else Color(1, 1, 1, 0.16))
		row += 1


## Arrows to the camp, and to wherever an event wants everyone, in the top corner.
func _draw_goals() -> void:
	var y := 14.0
	for goal in game.goals():
		var off := Vector2(goal.at.x - player.position.x, goal.at.z - player.position.z)
		if off.length() < 10.0:
			continue
		var wide := maxf(150.0, _wide(goal.name, 17) + 92.0)
		var at := Vector2(size.x - 22 - wide, y)
		_slab(at, Vector2(wide, 30), DARK)
		_slab(at, Vector2(5, 30), goal.color)
		var middle := at + Vector2(27, 15)
		var way := off.rotated(player.yaw).normalized()
		var side := way.orthogonal()
		draw_colored_polygon(PackedVector2Array([middle + way * 11.0, middle - way * 8.0 + side * 8.0, middle - way * 4.0, middle - way * 8.0 - side * 8.0]), goal.color.lightened(0.2))
		_write(goal.name, at + Vector2(46, 21), 17, Color.WHITE)
		_write(str(int(off.length())), at + Vector2(wide - 8, 21), 17, UI.SOFT, HORIZONTAL_ALIGNMENT_RIGHT, 50)
		y += 36.0


## Names a part of the yard as the bug walks into it.
func _draw_area() -> void:
	var age: float = player.area_age
	if player.area == "" or age > 2.6:
		return
	var seen := clampf(age / 0.25, 0.0, 1.0) * clampf((2.6 - age) / 0.6, 0.0, 1.0)
	var at := Vector2(size.x / 2.0 - (1.0 - clampf(age / 0.25, 0.0, 1.0)) * 40.0, 116)
	# Below whatever the board is showing in the middle.
	if player.game.events.kind != "":
		at.y += 20.0
	if is_instance_valid(player.game.camps.guardian) and player.game.camps.guardian.here > 0:
		at.y += 42.0
	var wide := _wide(player.area.to_upper(), 26) + 36.0
	_slab(at - Vector2(wide / 2.0 + 6, 24), Vector2(wide, 34), Color(DARK, DARK.a * seen))
	_write(player.area.to_upper(), at, 26, Color(1, 1, 1, seen), HORIZONTAL_ALIGNMENT_CENTER, wide)
