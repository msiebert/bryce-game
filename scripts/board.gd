extends "res://scripts/drawn.gd"
## Everything that is the same for every player, drawn once over the whole
## screen: the clock, the wave, the boss's health and announcements.

const BOSS_BAR := 520.0

var game: Node
var _said := ""
var _age := 0.0
var _trail := 0.0  # boss health shown in white behind a hit


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_age += delta
	if game.banner_text != _said:
		_said = game.banner_text
		_age = 0.0
	if _fighting():
		_trail = move_toward(maxf(_trail, game.boss.hp), game.boss.hp, delta * game.boss.max_hp * 0.15)
	queue_redraw()


func _fighting() -> bool:
	return game.boss != null and is_instance_valid(game.boss) and game.boss.alive()


func _draw() -> void:
	var middle := size.x / 2.0
	if _fighting():
		_draw_boss(middle)
	else:
		var status: String = game.status_text()
		var clock: String = game.timer_text()
		var wide := maxf(_wide(clock, 32), _wide(status, 17)) + 44.0
		if clock != "":
			_slab(Vector2(middle - wide / 2.0 - 5, 6), Vector2(wide, 60 if status != "" else 42), DARK)
			_write(clock, Vector2(middle, 37), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, wide)
			_write(status, Vector2(middle, 58), 17, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, wide)
		_draw_event(middle)
		_draw_camp(middle)
	_draw_boons()
	if _said != "":
		_draw_announcement(middle)


## The event going on and its seconds left, under the clock.
func _draw_event(middle: float) -> void:
	if game.events.kind == "":
		return
	var words := "%s  %d" % [Data.EVENTS[game.events.kind].name.to_upper(), ceili(game.events.left)]
	var wide := _wide(words, 20) + 36.0
	_slab(Vector2(middle - wide / 2.0 - 3, 70), Vector2(wide, 28), Color(0.95, 0.55, 0.1, 0.9))
	_write(words, Vector2(middle, 91), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, wide)


## The guardian's health while anybody is fighting it, and who is missing.
func _draw_camp(middle: float) -> void:
	var beast = game.camps.guardian
	if not is_instance_valid(beast) or not beast.alive() or beast.here == 0:
		return
	var top := 104.0 if game.events.kind != "" else 72.0
	var wide := 380.0
	var at := Vector2(middle - wide / 2.0 - 8, top)
	var all_here: bool = beast.here >= beast.needed
	_slab(at, Vector2(wide + 12, 50), DARK)
	_write(beast.info.name.trim_prefix("the ").to_upper(), at + Vector2(18, 21), 19, beast.camp.color.lightened(0.3))
	var words := "TEAM %d/%d" % [beast.here, beast.needed] if all_here else "TEAM %d/%d: GUARDED" % [beast.here, beast.needed]
	_write(words, at + Vector2(wide, 21), 17, Color(0.5, 1.0, 0.55) if all_here else Color(1.0, 0.6, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	_slab(at + Vector2(10, 29), Vector2(wide - 14, 12), Color(0, 0, 0, 0.6))
	_slab(at + Vector2(10, 29), Vector2((wide - 14) * clampf(beast.hp / beast.max_hp, 0.0, 1.0), 12), Color(0.95, 0.3, 0.2) if all_here else Color(0.5, 0.6, 0.75))


## What the team has won from camps, top left.
func _draw_boons() -> void:
	for i in game.boons.size():
		var info: Dictionary = Data.BOONS[game.boons[i]]
		draw_texture_rect(Icons.badge(info.icon, info.color), Rect2(Vector2(12 + i * 46, 10), Vector2(42, 42)), false)


func _draw_boss(middle: float) -> void:
	var boss = game.boss
	var left := middle - BOSS_BAR / 2.0
	_slab(Vector2(left - 14, 6), Vector2(BOSS_BAR + 18, 54), DARK)
	_write(boss.info.name.to_upper(), Vector2(left + 8, 30), 24, UI.ACCENT)
	# A mark per weak point, crossed out once broken.
	var x := left + BOSS_BAR - 8
	for point in boss.weak_points:
		var at := Vector2(x, 21)
		draw_circle(at, 8, Color(0.3, 0.33, 0.4) if point.broken else Color(1.0, 0.45, 0.3), true, -1.0, true)
		draw_arc(at, 8, 0, TAU, 24, Color.WHITE, 2.0, true)
		if point.broken:
			draw_line(at - Vector2(5, 5), at + Vector2(5, 5), Color.WHITE, 2.5, true)
			draw_line(at - Vector2(5, -5), at + Vector2(5, -5), Color.WHITE, 2.5, true)
		x -= 24
	_write("WEAK POINTS", Vector2(x + 8, 27), 15, UI.SOFT, HORIZONTAL_ALIGNMENT_RIGHT, 120)
	var box := Vector2(BOSS_BAR, 15)
	var at := Vector2(left - 6, 38)
	_slab(at, box, Color(0, 0, 0, 0.6))
	_slab(at, Vector2(box.x * clampf(_trail / boss.max_hp, 0.0, 1.0), box.y), Color.WHITE)
	_slab(at, Vector2(box.x * clampf(boss.hp / boss.max_hp, 0.0, 1.0), box.y), Color(0.95, 0.3, 0.2))


## Pops in, then fades. With four views it sits just under the line between the
## top and bottom ones, clear of the top players' health and abilities.
func _draw_announcement(middle: float) -> void:
	var y := size.y / 2.0 + 36.0 if game.humans().size() > 2 else size.y * 0.38
	var text_size := 40
	while text_size > 22 and _wide(_said, text_size) > size.x * 0.8:
		text_size -= 2
	var seen := clampf(game.banner_time / 0.3, 0.0, 1.0)
	var pop := 1.0 + 0.35 * pow(1.0 - clampf(_age / 0.16, 0.0, 1.0), 2.0)
	var wide := _wide(_said, text_size) + 56.0
	var tall := text_size + 18.0
	draw_set_transform(Vector2(middle, y), 0.0, Vector2.ONE * pop)
	var at := Vector2(-wide / 2.0 - tall * SLANT / 2.0, -tall / 2.0)
	_slab(at + Vector2(5, 6), Vector2(wide, tall), Color(UI.INK, 0.7 * seen))
	_slab(at, Vector2(wide, tall), Color(UI.INK, 0.88 * seen))
	_edge(at, Vector2(wide, tall), Color(UI.ACCENT, seen), 3.0)
	_write(_said, Vector2(0, text_size * 0.36), text_size, Color(UI.ACCENT, seen), HORIZONTAL_ALIGNMENT_CENTER, wide)
	draw_set_transform(Vector2.ZERO)
