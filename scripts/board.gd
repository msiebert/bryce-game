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
	if _said != "":
		_draw_announcement(middle)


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
	var y := size.y / 2.0 + 36.0 if game.players.size() > 2 else size.y * 0.38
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
