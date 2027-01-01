extends Node
## Plays the sounds in sounds/. They are made by tools/make_sounds.gd; the list
## of what each one is lives in tools/sound_book.gd.

const VOICES := 24
const GAP := 45  # ms before the same sound can start again, so crowds don't blare

var volume := 0.8
var missing := {}  # names asked for that don't exist, for the tests
var _takes := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _last_take := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# A limiter keeps big fights from crackling when many sounds pile up.
	var bus := AudioServer.get_bus_index("Sounds")
	if bus < 0:
		bus = AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, "Sounds")
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.0
		AudioServer.add_bus_effect(bus, limit)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Sounds"
		add_child(p)
		_players.append(p)
	# Loaded now, so the first hit of a match doesn't stutter.
	for file in ResourceLoader.list_directory("res://sounds"):
		if file.ends_with(".res"):
			var name := file.get_basename().rsplit("_", true, 1)[0]
			_takes.get_or_add(name, []).append(load("res://sounds/" + file))


func has(sound: String) -> bool:
	return _takes.has(sound)


func play(sound: String, pitch := 1.0) -> void:
	if not _takes.has(sound):
		missing[sound] = true
		push_warning("No sound called " + sound)
		return
	var now := Time.get_ticks_msec()
	if volume <= 0.0 or now - int(_last.get(sound, -1000)) < GAP:
		return
	_last[sound] = now
	# Never the same take twice running, and never at quite the same pitch.
	var takes: Array = _takes[sound]
	var take := randi() % takes.size()
	if takes.size() > 1 and take == _last_take.get(sound, -1):
		take = (take + 1) % takes.size()
	_last_take[sound] = take
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = takes[take]
	p.pitch_scale = pitch * (randf_range(0.96, 1.04) if takes.size() > 1 else 1.0)
	p.volume_db = linear_to_db(volume) + 4.0
	p.play()
