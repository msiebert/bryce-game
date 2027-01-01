extends "res://scripts/drawn.gd"
## Character select. Each player has one card and two steps: pick a bug, then
## pick an extra move. Only one move is ever explained at a time.

const Motion = preload("res://scripts/motion.gd")

const CARD := Vector2(366, 634)
const TOP := 84.0
const MATE := Vector2(196, 250)
const MODEL := Vector2(366, 262)
const FACE := 62.0
const ROLE_ICONS := {"tank": "cap", "front": "slash", "healer": "wind", "support": "boost"}
# The same four icons as the pickups and the HUD, plus one for helping others.
const STATS := [
	["health", "stat_heart", Color(0.35, 0.88, 0.42)],
	["speed", "stat_wing", Color(0.3, 0.75, 1.0)],
	["damage", "stat_cap", Color(1.0, 0.42, 0.3)],
	["help", "wind", Color(0.85, 0.62, 1.0)],
]

var menus
var _cards := []  # per player: the live model on show
var _faces := {}
var _age := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id in Data.BUG_ORDER:
		_faces[id] = portrait(id, 128)
		add_child(_faces[id])


func _process(delta: float) -> void:
	_age += delta
	while _cards.size() < menus.picks.size():
		_cards.append({"bug": "", "shown": [0.0, 0.0, 0.0, 0.0], "since": 0.0})
	for i in menus.picks.size():
		var pick: Dictionary = menus.picks[i]
		var card: Dictionary = _cards[i]
		if card.bug != pick.bug:
			_show(card, pick.bug)
		card.since += delta
		var info: Dictionary = Data.BUGS[pick.bug]
		for s in 4:
			card.shown[s] = lerpf(card.shown[s], info[STATS[s][0]], minf(1.0, delta * 12.0))
		var model: Node3D = card.stage.bug
		# A slow sway, so the bug is seen from both sides but never from behind.
		model.rotation.y = PI - 0.55 + sin(_age * 0.5 + i) * 0.5
		if pick.ready and not card.get("cheered", false):
			card.motion.cast()
		card.cheered = pick.ready
		card.motion.step(delta, 0.0, false, 0.0, 0.3 if pick.bug in ["firefly", "dragonfly", "honeybee", "luna"] else 0.0)
	queue_redraw()


func _show(card: Dictionary, id: String) -> void:
	if card.has("stage"):
		card.stage.view.queue_free()
	card.bug = id
	card.since = 0.0
	card.stage = stage(id, Vector2i(MODEL * 2.0), true)
	add_child(card.stage.view)
	card.stage.camera.look_at_from_position(Vector3(0, 2.1, 7.2), Vector3(0, 0.95, 0))
	card.motion = Motion.new(card.stage.bug)
	card.motion.leap()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.09, 0.78))
	_write("CHOOSE YOUR BUG", Vector2(size.x / 2.0, 54), 42, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, 700)
	if menus.game.tutorial_pending:
		_write("TUTORIAL", Vector2(40, 50), 24, UI.SOFT)
	var count: int = menus.picks.size()
	if count < 4:
		_write("Press A or Enter to join", Vector2(size.x - 40, 50), 20, UI.SOFT, HORIZONTAL_ALIGNMENT_RIGHT, 320)
	var gap := 20.0
	var mates: Array = [] if menus.game.tutorial_pending else menus.game.helper_picks()
	var wide := count * CARD.x + (count - 1) * gap + mates.size() * (MATE.x + gap)
	var left := (size.x - wide) / 2.0
	for i in count:
		_draw_card(i, Vector2(left + i * (CARD.x + gap), TOP))
	for k in mates.size():
		_draw_mate(count + k, mates[k].bug, menus.picks[0].step == k + 2 and not menus.picks[0].ready, Vector2(left + count * (CARD.x + gap) + k * (MATE.x + gap), TOP + (CARD.y - MATE.y) / 2.0))
	if count < 4 and not menus.game.tutorial_pending:
		_key(menus.game.pads[0].label("ult"), Vector2(52, 44))
		_write("Computer teammates: %d" % mates.size(), Vector2(76, 50), 22, Color.WHITE)
	_draw_roster()


## A computer teammate. Player 1 can change them, one after the other.
func _draw_mate(i: int, id: String, choosing: bool, at: Vector2) -> void:
	var info: Dictionary = Data.BUGS[id]
	var role: Dictionary = Data.ROLES[info.role]
	var middle := at.x + MATE.x / 2.0
	draw_rect(Rect2(at, MATE), Color(0.07, 0.1, 0.15, 0.82))
	draw_rect(Rect2(at, Vector2(MATE.x, 5)), Data.PLAYER_COLORS[i])
	_write("CPU", at + Vector2(14, 34), 24, Data.PLAYER_COLORS[i].lightened(0.2))
	var face := Vector2(128, 128)
	draw_rect(Rect2(Vector2(middle - 64, at.y + 48), face), Color(role.color, 0.18))
	draw_texture_rect(_faces[id].get_texture(), Rect2(Vector2(middle - 64, at.y + 48), face), false)
	_write(info.name.to_upper(), Vector2(middle, at.y + 206), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, MATE.x - 10)
	_write(role.name, Vector2(middle, at.y + 232), 18, role.color, HORIZONTAL_ALIGNMENT_CENTER, MATE.x)
	if choosing:
		draw_rect(Rect2(at, MATE).grow(3), UI.ACCENT, false, 4.0)
		_write("<", Vector2(at.x + 10, at.y + 120), 30, UI.ACCENT)
		_write(">", Vector2(at.x + MATE.x - 22, at.y + 120), 30, UI.ACCENT)
		var pad = menus.game.pads[0]
		_write("PICK A TEAMMATE", Vector2(middle, at.y - 16), 20, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, MATE.x + 20)
		_hint(Vector2(middle, at.y + MATE.y + 28), [[pad.label("confirm"), "Choose"], [pad.label("back"), "Back"]])


func _draw_card(i: int, at: Vector2) -> void:
	var pick: Dictionary = menus.picks[i]
	var info: Dictionary = Data.BUGS[pick.bug]
	var role: Dictionary = Data.ROLES[info.role]
	var mine: Color = Data.PLAYER_COLORS[i]
	var middle := at.x + CARD.x / 2.0
	draw_rect(Rect2(at, CARD), Color(0.07, 0.1, 0.15, 0.82))
	draw_rect(Rect2(at, Vector2(CARD.x, 5)), mine)
	_write("P%d" % (i + 1), at + Vector2(16, 36), 26, mine.lightened(0.2))

	# The bug, on a disc in its class color.
	for ring in 5:
		draw_set_transform(Vector2(middle, at.y + 218), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 145.0 - ring * 22.0, Color(role.color, 0.07), true, -1.0, true)
	draw_arc(Vector2.ZERO, 145, 0, TAU, 64, Color(role.color, 0.6), 3.0, true)
	draw_set_transform(Vector2.ZERO)
	if _cards.size() > i and _cards[i].has("stage"):
		draw_texture_rect(_cards[i].stage.view.get_texture(), Rect2(at + Vector2(0, 8), MODEL), false)

	_draw_view(i, at)
	_write(info.name.to_upper(), Vector2(middle, at.y + 302), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 20)
	var wide := _wide(role.name, 20)
	_icon(ROLE_ICONS[info.role], Vector2(middle - wide / 2.0 - 4, at.y + 324), 20, role.color)
	_write(role.name, Vector2(middle - wide / 2.0 + 14, at.y + 331), 20, role.color)

	if _cards.size() > i:
		_draw_stats(at + Vector2(48, 352), _cards[i].shown)
	if pick.ready:
		_draw_ready(i, pick, info, at)
	elif pick.step == 1:
		_draw_moves(i, at, "PICK AN EXTRA MOVE", Data.SHARED, pick.shared, true)
	elif pick.step > 1:
		_draw_ready(i, pick, info, at)
	else:
		_draw_moves(i, at, "", info.abilities, pick.look, false)


## Which way this player sees the yard, in the card's top corner.
func _draw_view(i: int, at: Vector2) -> void:
	var pad = menus.game.pads[i]
	var box := Vector2(56, 28)
	var left := at.x + CARD.x - 2 * box.x - 30
	_key(pad.label("basic"), Vector2(left - 20, at.y + 29))
	for n in 2:
		var on: bool = pad.first_person == (n == 0)
		var spot := Vector2(left + n * (box.x + 5), at.y + 15)
		_slab(spot, box, UI.ACCENT if on else READY * Color(1, 1, 1, 0.6))
		var word: String = ["1ST", "3RD"][n]
		if on:
			draw_string(UI.HUD_FONT, spot + Vector2(0, 21), word, HORIZONTAL_ALIGNMENT_CENTER, box.x + box.y * SLANT, 19, UI.INK)
		else:
			_write(word, spot + Vector2((box.x + box.y * SLANT) / 2.0, 21), 19, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, box.x)
	_write("PERSON", Vector2(left + box.x + 8, at.y + 60), 14, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, 2 * box.x)


## Ten little blocks per stat, so bugs are easy to compare at a glance.
func _draw_stats(at: Vector2, shown: Array) -> void:
	for s in 4:
		var y := at.y + s * 25.0
		var color: Color = STATS[s][2]
		var none: bool = shown[s] < 0.05
		_icon(STATS[s][1], Vector2(at.x, y + 7), 20, DIM if none else color)
		for block in 10:
			var spot := Vector2(at.x + 22 + block * 25.0, y)
			_slab(spot, Vector2(21, 13), Color(1, 1, 1, 0.08))
			var full := clampf(shown[s] - block, 0.0, 1.0)
			if full > 0.02:
				_slab(spot, Vector2(21 * full, 13), color)


## A row of icons with the chosen one explained underneath.
func _draw_moves(i: int, at: Vector2, title: String, moves: Array, chosen: int, choosing: bool) -> void:
	var pad = menus.game.pads[i]
	var middle := at.x + CARD.x / 2.0
	var box := Vector2(60, 48)
	var step := box.x + 16
	var top := at.y + 480
	if title != "":
		_write(title, Vector2(middle, top - 9), 18, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, CARD.x)
	var left := middle - (moves.size() * step - 16 + box.y * SLANT) / 2.0
	for m in moves.size():
		var spot := Vector2(left + m * step, top)
		var on := m == chosen
		_slab(spot, box, (UI.ACCENT if choosing else Color(0.95, 0.97, 1.0)) if on else READY * Color(1, 1, 1, 0.5))
		_icon(moves[m].kind, spot + Vector2(box.x + box.y * SLANT, box.y) / 2.0, 34, UI.INK if on else Color(1, 1, 1, 0.75))
	if choosing:
		_write("<", Vector2(left - 20, top + 33), 26, UI.ACCENT)
		_write(">", Vector2(left + moves.size() * step + 2, top + 33), 26, UI.ACCENT)
	else:
		_key(pad.label("prev"), Vector2(left - 24, top + box.y / 2.0))
		_key(pad.label("next"), Vector2(left + moves.size() * step + 18, top + box.y / 2.0))

	var move: Dictionary = moves[chosen]
	var ultimate := not choosing and chosen == 2
	_write(move.name + ("  (ultimate)" if ultimate else ""), Vector2(middle, top + 74), 21, GOLD if ultimate else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 20)
	draw_multiline_string(get_theme_default_font(), Vector2(at.x + 22, top + 95), move.desc, HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 44, 16, 2, UI.SOFT)
	_hint(Vector2(middle, at.y + CARD.y - 15), [[pad.label("confirm"), "Ready" if choosing else "Choose"], [pad.label("back"), "Back"]])


func _draw_ready(i: int, pick: Dictionary, info: Dictionary, at: Vector2) -> void:
	var middle := at.x + CARD.x / 2.0
	var mine: Color = Data.PLAYER_COLORS[i]
	var box := Vector2(56, 44)
	var moves := [info.abilities[0], info.abilities[1], Data.SHARED[pick.shared], info.abilities[2]]
	var left := middle - (4 * 68.0 - 12 + box.y * SLANT) / 2.0
	for m in 4:
		var spot := Vector2(left + m * 68.0, at.y + 474)
		_slab(spot, box, Color(GOLD, 0.85) if m == 3 else READY)
		_icon(moves[m].kind, spot + Vector2(box.x + box.y * SLANT, box.y) / 2.0, 32, UI.INK if m == 3 else Color.WHITE)
	_slab(Vector2(at.x + 40, at.y + 538), Vector2(CARD.x - 90, 50), mine)
	draw_string(UI.HUD_FONT, Vector2(at.x, at.y + 575), "READY!" if pick.ready else "PICK TEAM", HORIZONTAL_ALIGNMENT_CENTER, CARD.x, 34, UI.INK)
	if pick.ready:
		_hint(Vector2(middle, at.y + CARD.y - 15), [[menus.game.pads[i].label("back"), "Change"]])


## Buttons and what they do, centred on one line.
func _hint(middle: Vector2, parts: Array) -> void:
	var total := -18.0
	for part in parts:
		total += _key_wide(part[0]) + 8 + _wide(part[1], 16) + 18
	var x := middle.x - total / 2.0
	for part in parts:
		var key := _key_wide(part[0])
		_key(part[0], Vector2(x + key / 2.0, middle.y - 5))
		_write(part[1], Vector2(x + key + 8, middle.y), 16, UI.SOFT)
		x += key + 8 + _wide(part[1], 16) + 18


## Every bug's face along the bottom, grouped by class.
func _draw_roster() -> void:
	var step := FACE + 8.0
	var group := 3 * step + 34.0
	var left := (size.x - 4 * group + 42.0) / 2.0
	var top := size.y - 88.0
	for n in Data.BUG_ORDER.size():
		var id: String = Data.BUG_ORDER[n]
		var role: Dictionary = Data.ROLES[Data.BUGS[id].role]
		var at := Vector2(left + (n / 3) * group + (n % 3) * step, top)
		if n % 3 == 0:
			_icon(ROLE_ICONS[Data.BUGS[id].role], at + Vector2(9, -15), 18, role.color)
			_write(role.name, at + Vector2(24, -8), 17, role.color)
		var who := []
		for i in menus.picks.size():
			if menus.picks[i].bug == id:
				who.append(i)
		var box := Rect2(at, Vector2(FACE, FACE))
		draw_rect(box, Color(role.color, 0.32 if not who.is_empty() else 0.12))
		draw_texture_rect(_faces[id].get_texture(), box, false, Color.WHITE if not who.is_empty() else Color(1, 1, 1, 0.6))
		# One colored frame inside another when players share a bug.
		for k in who.size():
			draw_rect(box.grow(2.0 - k * 4.0), Data.PLAYER_COLORS[who[k]], false, 4.0)
