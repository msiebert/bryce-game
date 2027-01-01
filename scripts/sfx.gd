extends Node
## All sound effects are synthesized at startup.

const RATE := 22050

# name: [start Hz, end Hz, seconds, noise amount, volume]
const SOUNDS := {
	"swing": [500.0, 180.0, 0.09, 0.6, 0.25],
	"hit": [220.0, 90.0, 0.10, 0.35, 0.45],
	"dodge": [300.0, 700.0, 0.14, 0.7, 0.2],
	"cast": [420.0, 640.0, 0.16, 0.05, 0.3],
	"heal": [520.0, 1040.0, 0.35, 0.0, 0.28],
	"shield": [180.0, 260.0, 0.30, 0.1, 0.35],
	"ult": [160.0, 880.0, 0.60, 0.15, 0.45],
	"levelup": [440.0, 1320.0, 0.50, 0.0, 0.35],
	"pickup": [880.0, 1500.0, 0.12, 0.0, 0.25],
	"hurt": [260.0, 140.0, 0.12, 0.2, 0.35],
	"down": [400.0, 70.0, 0.70, 0.05, 0.4],
	"revive": [300.0, 900.0, 0.55, 0.0, 0.35],
	"move": [600.0, 620.0, 0.05, 0.0, 0.2],
	"ok": [600.0, 900.0, 0.12, 0.0, 0.3],
	"boss": [110.0, 55.0, 1.10, 0.35, 0.55],
	"boom": [120.0, 40.0, 0.45, 0.7, 0.5],
	"win": [523.0, 1568.0, 1.20, 0.0, 0.4],
	"lose": [330.0, 82.0, 1.20, 0.0, 0.4],
	"chirp": [1200.0, 1700.0, 0.09, 0.0, 0.18],
}

var volume := 0.8
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SOUNDS:
		_streams[key] = _make(SOUNDS[key])
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func _make(spec: Array) -> AudioStreamWAV:
	var count := int(spec[2] * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec[0])
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * lerpf(spec[0], spec[1], t) / RATE
		var envelope := minf(1.0, t * 20.0) * (1.0 - t)
		var value: float = lerpf(sin(phase), rng.randf_range(-1.0, 1.0), spec[3])
		data.encode_s16(i * 2, int(value * envelope * spec[4] * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func play(sound: String, pitch := 1.0) -> void:
	if volume <= 0.0 or not _streams.has(sound):
		return
	# Many hits at once would clip, so each sound has a tiny gap.
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, -1000)) < 45:
		return
	_last[sound] = now
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(volume)
	p.play()
