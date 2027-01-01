extends Control
## One player's heads-up display inside their part of the split screen. Only
## what is theirs alone; text that everyone shares is in board.gd.

const Dash = preload("res://scripts/dash.gd")
const UI = preload("res://scripts/ui.gd")

var player
var game: Node
var _card: PanelContainer
var _card_label: Label
var _subtitle: Label
var _center: Label
var _tutorial: PanelContainer
var _tutorial_label: Label


func setup(p_game: Node, p_player) -> void:
	game = p_game
	player = p_player


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	var dash := Dash.new()
	dash.game = game
	dash.player = player
	add_child(dash)
	UI.full(dash)

	_card = UI.panel(self, UI.PANEL, UI.ACCENT)
	UI.place(_card, Vector2(0.5, 0.62))
	_card_label = UI.label(_card, "", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_center = UI.label(self, "", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 10)
	UI.place(_center, Vector2(0.5, 0.5))
	_subtitle = UI.label(self, "", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 9)
	UI.place(_subtitle, Vector2(0.5, 0.7))
	_tutorial = UI.panel(self, UI.PANEL, player.color)
	UI.place(_tutorial, Vector2(0.5, 0), Vector2(0, 70))
	_tutorial_label = UI.label(_tutorial, "", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


## Shrinks the whole display in small split-screen views so it stays out of the way.
func _fit() -> void:
	var view := get_viewport_rect().size
	var s := clampf(view.y / 620.0, 0.72, 1.0)
	scale = Vector2.ONE * s
	size = view / s


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	_fit()
	_card.visible = player.card_time > 0.0
	_card_label.text = player.card_text
	_subtitle.text = player.subtitle if player.subtitle_time > 0.0 else ""

	_center.text = ""
	if player.downed:
		_center.text = "You're down!"
		if game.boss:
			_center.text += "\nA friend can hold %s next to you" % player.pad.label("interact")
			if player.revive_progress > 0.0:
				_center.text += "\nGetting up... %d%%" % int(player.revive_progress * 100)
		else:
			_center.text += "\nBack up in %d" % maxi(1, int(ceil(8.0 - player.down_timer)))
	else:
		for p in game.players:
			if p != player and p.downed and player.position.distance_to(p.position) < 2.8:
				_center.text = "Hold %s to revive P%d" % [player.pad.label("interact"), p.index + 1]
			elif p != player and p.ball_time > 0.0 and player.riding != p and player.position.distance_to(p.position) < 4.0:
				_center.text = "Press %s to ride" % player.pad.label("interact")

	var tip: String = game.tutorial_text(player)
	_tutorial.visible = tip != ""
	_tutorial_label.text = tip
