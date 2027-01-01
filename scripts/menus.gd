extends CanvasLayer
## Title, character select, pause and results screens. All work with a controller.

const Data = preload("res://scripts/data.gd")
const UI = preload("res://scripts/ui.gd")
const S = preload("res://scripts/shapes.gd")
const Select = preload("res://scripts/select.gd")
const Title = preload("res://scripts/title.gd")

var game: Node
var screen := ""
var root: Control
var cursor := 0
var picks := []  # per joined pad: {bug, shared, ready, step: 0 bug, 1 extra move, 2 and up computer teammates, look: move being read}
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
		for pad in game.pads:
			add_pick()


func add_pick() -> void:
	picks.append({"bug": Data.BUG_ORDER[0], "shared": 0, "ready": false, "step": 0, "look": 0})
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
			return ["Play", "Tutorial", "Gathering time: %d minute%s" % [game.prep_seconds / 60, "" if game.prep_seconds == 60 else "s"], "Difficulty: %s" % Data.DIFFICULTY[game.difficulty].name, "Sounds: %d%%" % int(round(game.sfx.volume * 100)), "Music: %d%%" % int(round(game.music.volume * 100)), "Look: %s" % ("Comic" if S.comic else "Realistic"), "Quit"]
		"pause":
			var items := ["Resume",
				"View: %s" % ("1st person" if pauser.first_person else "3rd person"),
				"Camera speed: %d%%" % int(round(pauser.sensitivity * 100)),
				"Invert camera up/down: %s" % ("on" if pauser.invert_y else "off"),
				"Vibration: %s" % ("on" if pauser.vibration else "off"),
				"Sounds: %d%%" % int(round(game.sfx.volume * 100)), "Music: %d%%" % int(round(game.music.volume * 100))]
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
	elif item.begins_with("Sounds"):
		game.sfx.volume = clampf(game.sfx.volume + turn * 0.1, 0.0, 1.0)
	elif item.begins_with("Music"):
		game.music.volume = clampf(game.music.volume + turn * 0.1, 0.0, 1.0)
	elif item.begins_with("Look"):
		S.set_comic(not S.comic)
		game.restyle()
	elif item.begins_with("View"):
		pauser.first_person = not pauser.first_person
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


## Computer teammates waiting to be picked. Player 1 does that.
func mates_to_pick(index: int) -> int:
	return game.helper_picks().size() if index == 0 and not game.tutorial_pending else 0


func _handle_select(pad, index: int) -> void:
	var pick: Dictionary = picks[index]
	# There may be fewer teammates than a moment ago, if somebody joined.
	pick.step = mini(pick.step, 1 + mates_to_pick(index))
	if pad.pressed("ult") and not game.tutorial_pending and picks.size() < 4:
		game.helpers = (mini(game.helpers, 4 - picks.size()) + 1) % (5 - picks.size())
		game.sfx.play("ok")
		return
	if pad.pressed("basic"):
		pad.first_person = not pad.first_person
		game.sfx.play("move")
		return
	if pad.pressed("back"):
		if pick.ready:
			pick.ready = false
		elif pick.step > 0:
			pick.step -= 1
		else:
			game.to_title()
			return
		game.sfx.play("move")
		return
	if pick.ready:
		if pad.pressed("start"):
			game.try_start()
		return
	var turn := int(pad.pressed("right")) - int(pad.pressed("left"))
	var look := int(pad.pressed("next")) - int(pad.pressed("prev"))
	if pick.step == 1:
		if turn + look != 0:
			pick.shared = posmod(pick.shared + signi(turn + look), Data.SHARED.size())
			game.sfx.play("move")
		if pad.pressed("confirm"):
			_next_step(pick, index)
		return
	if pick.step > 1:
		var slot: int = pick.step - 2
		var id: String = game.helper_picks()[slot].bug
		turn += look + 3 * (int(pad.pressed("down")) - int(pad.pressed("up")))
		if turn != 0:
			id = Data.BUG_ORDER[posmod(Data.BUG_ORDER.find(id) + turn, Data.BUG_ORDER.size())]
			game.helper_choice[slot] = id
			game.sfx.play("move")
		if pad.pressed("confirm"):
			game.helper_choice[slot] = id  # so later picks don't change it
			_next_step(pick, index)
		return
	# Left and right go through every bug; up and down jump to another class.
	turn += 3 * (int(pad.pressed("down")) - int(pad.pressed("up")))
	if turn != 0:
		pick.bug = Data.BUG_ORDER[posmod(Data.BUG_ORDER.find(pick.bug) + turn, Data.BUG_ORDER.size())]
		pick.look = 0
		game.sfx.play("move")
	elif look != 0:
		pick.look = posmod(pick.look + look, 3)
		game.sfx.play("move")
	if pad.pressed("confirm"):
		pick.step = 1
		game.sfx.play("ok")


func _next_step(pick: Dictionary, index: int) -> void:
	game.sfx.play("ok")
	if pick.step <= mates_to_pick(index):
		pick.step += 1
	else:
		pick.ready = true
		game.try_start()


## The combos of whoever paused, with the level that unlocks each.
func _combo_list() -> String:
	var index: int = game.pads.find(pauser)
	if index < 0 or index >= game.players.size():
		return ""
	var p = game.players[index]
	var cards: Array = p.combo_cards()
	if cards.is_empty():
		return ""
	var text := "\n\nYOUR COMBOS"
	for i in cards.size():
		text += "\n%s%s" % ["" if p.combos_known > i else "(level %d)  " % p.COMBO_LEVELS[i], cards[i]]
	return text


func _build() -> void:
	# These two draw themselves every frame, so they need no rebuilding.
	var shown: Node = root.get_child(0) if root and root.get_child_count() > 0 else null
	if screen == "select" and shown is Select or screen == "title" and shown is Title and shown.look == S.comic:
		return
	if root:
		root.queue_free()
	root = Control.new()
	UI.full(root)
	add_child(root)
	match screen:
		"title":
			var title := Title.new()
			title.menus = self
			root.add_child(title)
			UI.full(title)
		"select":
			var select := Select.new()
			select.menus = self
			root.add_child(select)
			UI.full(select)
		"pause":
			_build_list("Paused  (P%d)" % (game.pads.find(pauser) + 1), "Up/down to choose, left/right to change" + _combo_list())
		"results":
			_build_results()


func _menu_rows(parent: Node) -> void:
	var items := _items()
	for i in items.size():
		var chosen := i == cursor
		var box := UI.panel(parent, UI.ACCENT if chosen else UI.PANEL)
		box.custom_minimum_size = Vector2(440, 0)
		UI.label(box, items[i], 24, UI.INK if chosen else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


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
		UI.label(inner, "%s  %s" % [entry.tag, entry.bug], 22, entry.color.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(inner, str(entry.points), 48, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		for title in entry.titles:
			UI.label(inner, title, 18, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(inner, entry.detail, 15, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	var menu := UI.column(column, 8)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_rows(menu)
