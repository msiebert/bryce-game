extends Control
## The bottom of a player's screen: portrait, health and stats on the left, the
## ultimate in the middle, abilities and saved power-ups on the right. Drawn by
## hand so every box can share the same slant.

const Data = preload("res://scripts/data.gd")
const UI = preload("res://scripts/ui.gd")
const Icons = preload("res://scripts/icons.gd")
const Models = preload("res://scripts/models.gd")

const SLANT := 0.2  # how far boxes lean, matching the lettering
const DARK := Color(0.05, 0.07, 0.11, 0.72)
const READY := Color(0.93, 0.96, 1.0, 0.24)
const DIM := Color(1, 1, 1, 0.3)
const GOLD := Color(1.0, 0.8, 0.2)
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
	_make_portrait()


## A small picture of the player's own bug, taken once.
func _make_portrait() -> void:
	_face = SubViewport.new()
	_face.size = Vector2i(192, 192)
	_face.own_world_3d = true
	_face.transparent_bg = true
	_face.msaa_3d = Viewport.MSAA_4X
	_face.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_face)
	var bug := Models.bug(player.bug_id)
	bug.rotation.y = PI - 0.6
	_face.add_child(bug)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	sun.light_energy = 1.6
	_face.add_child(sun)
	var around := WorldEnvironment.new()
	around.environment = Environment.new()
	around.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	around.environment.ambient_light_color = Color(0.75, 0.82, 1.0)
	around.environment.ambient_light_energy = 0.8
	_face.add_child(around)
	var heads: Array = bug.get_meta("heads")
	var aim: Vector3 = bug.basis * heads[0].position if not heads.is_empty() else Vector3(0, 1, 0)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = aim + Vector3(0, 0.5, 3.6)
	_face.add_child(camera)
	camera.look_at_from_position(camera.position, aim + Vector3(0, 0.02, 0))
	camera.current = true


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
	_draw_health()
	_draw_stats()
	_draw_ultimate()
	_draw_abilities()
	_draw_powerups()
	_draw_friends()


# --- pieces ---

## A leaning box. `from` and `to` (0 to 1) fill only part of its height.
func _slab(at: Vector2, box: Vector2, color: Color, from := 0.0, to := 1.0) -> void:
	draw_colored_polygon(_corners(at, box, from, to), color)


func _corners(at: Vector2, box: Vector2, from := 0.0, to := 1.0) -> PackedVector2Array:
	var low := at.y + box.y * (1.0 - from)
	var high := at.y + box.y * (1.0 - to)
	var left := at.x + box.y * SLANT * from
	var left_up := at.x + box.y * SLANT * to
	return PackedVector2Array([Vector2(left_up, high), Vector2(left_up + box.x, high), Vector2(left + box.x, low), Vector2(left, low)])


func _edge(at: Vector2, box: Vector2, color: Color, width := 2.0) -> void:
	var line := _corners(at, box)
	line.append(line[0])
	draw_polyline(line, color, width, true)


func _write(text: String, at: Vector2, text_size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	draw_string_outline(UI.HUD_FONT, at, text, align, width, text_size, maxi(4, text_size / 5), Color(UI.INK, 0.85 * color.a))
	draw_string(UI.HUD_FONT, at, text, align, width, text_size, color)


func _wide(text: String, text_size: int) -> float:
	return UI.HUD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x


func _icon(id: String, middle: Vector2, across: float, color := Color.WHITE) -> void:
	var box := Rect2(middle - Vector2.ONE * across / 2.0, Vector2.ONE * across)
	draw_texture_rect(Icons.icon(id), box, false, color)


## The button to press, on a little white key.
func _key(text: String, middle: Vector2) -> void:
	var wide := maxf(22.0, _wide(text, 15) + 12.0)
	_slab(middle - Vector2(wide / 2.0 + 2.0, 9), Vector2(wide, 18), Color(0.95, 0.97, 1.0, 0.92))
	draw_string(UI.HUD_FONT, middle + Vector2(-wide / 2.0, 5.5), text, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, UI.INK)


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
			var whole: float = ability.cd * maxf(0.5, 1.0 - player.haste_bonus - 0.03 * (player.level - 1))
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


# --- top right: friends ---

func _draw_friends() -> void:
	var row := 0
	for p in game.players:
		if p == player:
			continue
		var at := Vector2(size.x - 148, 18 + row * 34)
		_write("P%d  %s" % [p.index + 1, p.info.name], at + Vector2(4, 12), 15, p.color.lightened(0.35))
		_slab(at + Vector2(0, 17), Vector2(128, 8), DARK)
		if p.downed:
			_write("DOWN", at + Vector2(130, 12), 15, Color(1.0, 0.4, 0.3), HORIZONTAL_ALIGNMENT_RIGHT, 50)
		elif p.hp > 0.0:
			_slab(at + Vector2(0, 17), Vector2(128.0 * clampf(p.hp / p.max_hp, 0.0, 1.0), 8), p.color)
		row += 1
