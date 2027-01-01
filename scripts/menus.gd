extends CanvasLayer
## Title, character select, pause and results screens. All work with a controller.

const Data = preload("res://scripts/data.gd")
const UI = preload("res://scripts/ui.gd")
const Icons = preload("res://scripts/icons.gd")

var game: Node
var screen := ""
var root: Control
var cursor := 0
var picks := []  # per joined pad: {bug, shared, ready}
var pauser
var _dirty := true


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_screen(name: String) -> void:
	screen = name
	cursor = 0
	_dirty = true
	if name == "select":
		picks.clear()
		for i in game.pads.size():
			picks.append({"bug": Data.BUG_ORDER[[4, 0, 6, 9][i]], "shared": 0, "ready": false})


func add_pick() -> void:
	picks.append({"bug": Data.BUG_ORDER[[4, 0, 6, 9][picks.size()]], "shared": 0, "ready": false})
	_dirty = true


func refresh() -> void:
	_dirty = true


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		_build()


func _items() -> Array:
	match screen:
		"title":
			return ["Play", "Tutorial", "Gathering time: %d minute%s" % [game.prep_seconds / 60, "" if game.prep_seconds == 60 else "s"], "Difficulty: %s" % Data.DIFFICULTY[game.difficulty].name, "Volume: %d%%" % int(round(game.sfx.volume * 100)), "Quit"]
		"pause":
			var items := ["Resume",
				"Camera speed: %d%%" % int(round(pauser.sensitivity * 100)),
				"Invert camera up/down: %s" % ("on" if pauser.invert_y else "off"),
				"Vibration: %s" % ("on" if pauser.vibration else "off"),
				"Volume: %d%%" % int(round(game.sfx.volume * 100))]
			if game.state == "tutorial":
				items.append("Finish tutorial")
			items.append("Quit to title")
			return items
		"results":
			return ["Play again", "Title screen"]
	return []


## Called once per frame by the game with each joined pad.
func handle(pad, index: int) -> void:
	match screen:
		"title", "pause", "results":
			if screen == "pause" and pad != pauser:
				return
			var items := _items()
			if pad.pressed("up"):
				cursor = posmod(cursor - 1, items.size())
				game.sfx.play("move")
				_dirty = true
			if pad.pressed("down"):
				cursor = posmod(cursor + 1, items.size())
				game.sfx.play("move")
				_dirty = true
			var turn := int(pad.pressed("right")) - int(pad.pressed("left"))
			if turn != 0:
				_adjust(items[cursor], turn)
			if pad.pressed("confirm"):
				game.sfx.play("ok")
				_choose(items[cursor])
			elif screen == "pause" and (pad.pressed("back") or pad.pressed("start")):
				game.resume()
		"select":
			_handle_select(pad, index)


func _adjust(item: String, turn: int) -> void:
	if item.begins_with("Gathering"):
		game.prep_seconds = _step([60, 300, 360, 420], game.prep_seconds, turn)
	elif item.begins_with("Difficulty"):
		game.difficulty = _step(Data.DIFFICULTY_ORDER, game.difficulty, turn)
	elif item.begins_with("Volume"):
		game.sfx.volume = clampf(game.sfx.volume + turn * 0.1, 0.0, 1.0)
	elif item.begins_with("Camera"):
		pauser.sensitivity = clampf(pauser.sensitivity + turn * 0.1, 0.4, 2.0)
	elif item.begins_with("Invert"):
		pauser.invert_y = not pauser.invert_y
	elif item.begins_with("Vibration"):
		pauser.vibration = not pauser.vibration
	else:
		return
	game.sfx.play("move")
	_dirty = true


## The next choice in a list, wrapping round so one button can reach them all.
func _step(choices: Array, current: Variant, turn: int) -> Variant:
	return choices[posmod(choices.find(current) + turn, choices.size())]


func _choose(item: String) -> void:
	match item:
		"Play":
			game.to_select(false)
		"Tutorial":
			game.to_select(true)
		"Quit":
			game.get_tree().quit()
		"Resume":
			game.resume()
		"Finish tutorial", "Quit to title", "Title screen":
			game.to_title()
		"Play again":
			game.to_select(false)
		_:
			_adjust(item, 1)


func _handle_select(pad, index: int) -> void:
	var pick: Dictionary = picks[index]
	if pad.pressed("back"):
		if pick.ready:
			pick.ready = false
			_dirty = true
		else:
			game.to_title()
		return
	if pick.ready:
		if pad.pressed("start"):
			game.try_start()
		return
	var at: int = Data.BUG_ORDER.find(pick.bug)
	var moved := false
	# The grid is 3 wide (bugs of one role) and 4 tall.
	if pad.pressed("left"):
		at = at - at % 3 + posmod(at % 3 - 1, 3)
		moved = true
	if pad.pressed("right"):
		at = at - at % 3 + posmod(at % 3 + 1, 3)
		moved = true
	if pad.pressed("up"):
		at = posmod(at - 3, 12)
		moved = true
	if pad.pressed("down"):
		at = posmod(at + 3, 12)
		moved = true
	if moved:
		pick.bug = Data.BUG_ORDER[at]
		game.sfx.play("move")
		_dirty = true
	var turn := int(pad.pressed("next")) - int(pad.pressed("prev"))
	if turn != 0:
		pick.shared = posmod(pick.shared + turn, Data.SHARED.size())
		game.sfx.play("move")
		_dirty = true
	if pad.pressed("confirm"):
		pick.ready = true
		game.sfx.play("ok")
		_dirty = true
		game.try_start()


func _build() -> void:
	if root:
		root.queue_free()
	root = Control.new()
	UI.full(root)
	add_child(root)
	match screen:
		"title":
			_build_title()
		"select":
			_build_select()
		"pause":
			_build_list("Paused  (P%d)" % (game.pads.find(pauser) + 1), "Up/down to choose, left/right to change")
		"results":
			_build_results()


func _menu_rows(parent: Node) -> void:
	var items := _items()
	for i in items.size():
		var chosen := i == cursor
		var box := UI.panel(parent, UI.ACCENT if chosen else UI.PANEL)
		box.custom_minimum_size = Vector2(440, 0)
		UI.label(box, items[i], 24, UI.INK if chosen else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _build_title() -> void:
	var column := UI.column(root, 10)
	UI.place(column, Vector2(0.5, 0.5))
	UI.label(column, "BOOKER'S", 64, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 22).add_theme_font_override("font", UI.TITLE_FONT)
	UI.label(column, "BUG BASH", 120, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, 30).add_theme_font_override("font", UI.TITLE_FONT)
	UI.label(column, "Gather. Grow. Defend home together.", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 10)
	_menu_rows(column)
	var joined := UI.label(root, "%d of 4 players joined\nPress A on a controller, or Enter on the keyboard, to join" % game.pads.size(), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8)
	UI.place(joined, Vector2(0.5, 1), Vector2(0, -20))


func _build_list(title: String, hint: String) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	UI.full(shade)
	root.add_child(shade)
	var column := UI.column(root, 10)
	UI.place(column, Vector2(0.5, 0.5))
	UI.label(column, title, 44, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, 12)
	_menu_rows(column)
	UI.label(column, hint, 18, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, 6)


func _stat(parent: Node, title: String, value: float, color: Color, art: String) -> void:
	var line := UI.row(parent, 6)
	Icons.picture(line, Icons.icon(art), 18, color)
	var l := UI.label(line, title, 14, UI.SOFT)
	l.custom_minimum_size = Vector2(58, 0)
	var b := UI.bar(line, color, 10)
	b.max_value = 10.0
	b.value = value
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var n := UI.label(line, str(value).trim_suffix(".0"), 14)
	n.custom_minimum_size = Vector2(28, 0)


func _build_select() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.07, 0.1, 0.62)
	UI.full(shade)
	root.add_child(shade)
	var column := UI.column(root, 8)
	UI.place(column, Vector2(0.5, 0), Vector2(0, 10))
	UI.label(column, "TUTORIAL - choose your bug" if game.tutorial_pending else "Choose your bug", 32, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, 8)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	# One column per role, three bugs each.
	for row in 3:
		for role in 4:
			var id: String = Data.BUG_ORDER[role * 3 + row]
			var info: Dictionary = Data.BUGS[id]
			var who := []
			var border := Color.TRANSPARENT
			for i in picks.size():
				if picks[i].bug == id:
					who.append("P%d%s" % [i + 1, " ok" if picks[i].ready else ""])
					border = Data.PLAYER_COLORS[i]
			var box := UI.panel(grid, UI.PANEL, border)
			box.custom_minimum_size = Vector2(240, 50)
			var inner := UI.column(box, 0)
			UI.label(inner, info.name, 18, Data.ROLES[info.role].color, HORIZONTAL_ALIGNMENT_CENTER)
			UI.label(inner, "  ".join(who) if not who.is_empty() else Data.ROLES[info.role].name, 13, Color.WHITE if not who.is_empty() else UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER)

	var cards := UI.row(column, 10)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 4:
		var color: Color = Data.PLAYER_COLORS[i]
		var card := UI.panel(cards, UI.PANEL, color if i < picks.size() else Color(1, 1, 1, 0.15))
		card.custom_minimum_size = Vector2(365, 392)
		var inner := UI.column(card, 3)
		if i >= picks.size():
			UI.label(inner, "P%d\n\nPress A or Enter\nto join" % (i + 1), 20, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var pick: Dictionary = picks[i]
		var info: Dictionary = Data.BUGS[pick.bug]
		var pad = game.pads[i]
		UI.label(inner, "P%d  %s" % [i + 1, info.name], 22, color.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(inner, Data.ROLES[info.role].name, 15, Data.ROLES[info.role].color, HORIZONTAL_ALIGNMENT_CENTER)
		_stat(inner, "Health", info.health, Color(0.4, 0.85, 0.4), "stat_heart")
		_stat(inner, "Speed", info.speed, Color(0.4, 0.75, 1.0), "stat_wing")
		_stat(inner, "Damage", info.damage, Color(1.0, 0.5, 0.35), "stat_cap")
		if info.help > 0.0:
			_stat(inner, "Healing" if info.role == "healer" else "Support", info.help, Color(0.85, 0.65, 1.0), "nectar")
		else:
			UI.label(inner, " ", 14)
		var list := [["a1", info.abilities[0]], ["a2", info.abilities[1]], ["shared", Data.SHARED[pick.shared]], ["ult", info.abilities[2]]]
		for entry in list:
			var ability: Dictionary = entry[1]
			var extra := "  < %s / %s >" % ["Z" if pad.device == -1 else "LB", "C" if pad.device == -1 else "RB"] if entry[0] == "shared" else ""
			var heading := UI.row(inner, 6)
			Icons.picture(heading, Icons.icon(ability.kind), 18, UI.ACCENT)
			UI.label(heading, "%s  %s%s" % [pad.label(entry[0]), ability.name, extra], 15, UI.ACCENT)
			var d := UI.label(inner, ability.desc, 12, UI.SOFT)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(335, 0)
		UI.label(inner, "READY!" if pick.ready else "%s when ready" % pad.label("confirm"), 18,
				Color(0.5, 1.0, 0.55) if pick.ready else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(column, "Move to pick a bug, then confirm. The match starts when everyone is ready.", 16, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, 6)


func _build_results() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.65)
	UI.full(shade)
	root.add_child(shade)
	var column := UI.column(root, 12)
	UI.place(column, Vector2(0.5, 0.5))
	UI.label(column, "VICTORY!" if game.won else "The yard was overrun...", 56, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, 16)
	UI.label(column, "%s %s" % [game.boss_name(), "has been driven off." if game.won else "won this time."], 20, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var cards := UI.row(column, 12)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for entry in game.results:
		var card := UI.panel(cards, UI.PANEL, entry.color)
		card.custom_minimum_size = Vector2(300, 0)
		var inner := UI.column(card, 4)
		UI.label(inner, "P%d  %s" % [entry.index + 1, entry.bug], 22, entry.color.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(inner, str(entry.points), 48, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		for title in entry.titles:
			UI.label(inner, title, 18, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(inner, entry.detail, 15, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	var menu := UI.column(column, 8)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_rows(menu)
