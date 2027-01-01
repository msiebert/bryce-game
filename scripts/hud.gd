extends Control
## One player's heads-up display inside their part of the split screen.

const Dash = preload("res://scripts/dash.gd")
const UI = preload("res://scripts/ui.gd")

var player
var game: Node
var _timer: Label
var _sub_info: Label
var _boss_box: Control
var _boss_name: Label
var _boss_hp: ProgressBar
var _banner: Label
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
	var top := UI.column(self, 2)
	UI.place(top, Vector2(0.5, 0), Vector2(0, 8))
	_timer = UI.label(top, "", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8)
	_sub_info = UI.label(top, "", 16, UI.SOFT, HORIZONTAL_ALIGNMENT_CENTER, 6)
	_boss_box = UI.column(top, 2)
	_boss_box.custom_minimum_size = Vector2(420, 0)
	_boss_name = UI.label(_boss_box, "", 18, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, 6)
	_boss_hp = UI.bar(_boss_box, Color(0.95, 0.3, 0.2), 16)
	_banner = UI.label(top, "", 26, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, 10)

	var dash := Dash.new()
	dash.game = game
	dash.player = player
	add_child(dash)
	UI.full(dash)

	_card = UI.panel(self, UI.PANEL, UI.ACCENT)
	UI.place(_card, Vector2(0.5, 0.62))
	_card_label = UI.label(_card, "", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_center = UI.label(self, "", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 10)
	UI.place(_center, Vector2(0.5, 0.45))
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
	_timer.text = game.timer_text()
	_sub_info.text = game.status_text()
	var boss = game.boss
	_boss_box.visible = boss != null and boss.alive()
	if _boss_box.visible:
		var broken: int = boss.weak_points.filter(func(w: Dictionary) -> bool: return w.broken).size()
		_boss_name.text = "%s   (weak points broken: %d/2)" % [boss.info.name, broken]
		_boss_hp.max_value = boss.max_hp
		_boss_hp.value = boss.hp
	_banner.text = game.banner_text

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
