extends Node
## Plays the season's music (made by tools/make_music.gd). Two layers run in
## step: a calm one, and a battle one that is faded in for camps and bosses.
## The music leans back whenever sound effects play, so they stay clear.

const LAYERS := ["calm", "battle"]
const SILENT := -60.0

var volume := 0.6
var season := ""
var battle := 0.0  # how far in the battle layer is, 0 to 1
var game: Node
var _player: AudioStreamPlayer
var _stream: AudioStreamSynchronized
var _fade := 0.0
var _wanted := ""
var _home := ""  # the season out in the yard


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bus := AudioServer.get_bus_index("Music")
	if bus < 0:
		bus = AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, "Music")
		var lean := AudioEffectCompressor.new()
		lean.sidechain = "Sounds"
		lean.threshold = -26.0
		lean.ratio = 3.0
		lean.attack_us = 8000.0
		lean.release_ms = 320.0
		AudioServer.add_bus_effect(bus, lean)
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	add_child(_player)


func play(which: String) -> void:
	_home = which


func _process(delta: float) -> void:
	# In winter the bells ring all through the match; the menus get a cozy waltz.
	_wanted = "snowfall" if _home == "winter" and game and game.state in ["title", "select"] else _home
	if _wanted != season:
		# The old season bows out before the new one starts.
		_fade = maxf(0.0, _fade - delta * 1.8)
		if _fade == 0.0:
			_start(_wanted)
	else:
		_fade = minf(1.0, _fade + delta * 0.9)
	var fighting := 0.0
	var share := 1.0
	if game:
		if game.state == "boss":
			fighting = 1.0
		elif game.state == "prep" and game.players.any(game.near_camp):
			fighting = 0.8
		if game.state == "results" or game.end_time >= 0.0:
			fighting = 0.0
			share = 0.45  # leaves room for the fanfare
		elif game.get_tree().paused:
			share = 0.5
	battle = move_toward(battle, fighting, delta * (0.9 if fighting > battle else 0.35))
	if _stream:
		_stream.set_sync_stream_volume(1, linear_to_db(battle) if battle > 0.001 else SILENT)
	var loud := volume * _fade * share
	_player.volume_db = move_toward(_player.volume_db, linear_to_db(loud) if loud > 0.001 else SILENT, delta * 60.0)


func _start(which: String) -> void:
	season = which
	_stream = AudioStreamSynchronized.new()
	_stream.stream_count = LAYERS.size()
	for i in LAYERS.size():
		_stream.set_sync_stream(i, load("res://music/%s_%s.res" % [season, LAYERS[i]]))
	_stream.set_sync_stream_volume(1, SILENT)
	battle = 0.0
	_player.stream = _stream
	_player.volume_db = SILENT
	_player.play()
