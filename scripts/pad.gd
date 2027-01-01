extends RefCounted
## One player's input. device >= 0 is a controller, -1 is the keyboard,
## -2 and below are scripted (used by the automated tests).

const KEYBOARD := -1

var device := KEYBOARD
var cpu := false  # a computer teammate, see cpu.gd
var move := Vector2.ZERO
var look := Vector2.ZERO
var sensitivity := 1.0
var invert_y := false
var first_person := false
var vibration := true
var scripted := {}
var scripted_move := Vector2.ZERO
var _now := {}
var _before := {}

const BUTTONS := {
	"confirm": [JOY_BUTTON_A], "interact": [JOY_BUTTON_A], "jump": [JOY_BUTTON_A], "back": [JOY_BUTTON_B], "dodge": [JOY_BUTTON_B],
	"basic": [JOY_BUTTON_X], "ult": [JOY_BUTTON_Y], "a1": [JOY_BUTTON_RIGHT_SHOULDER],
	"a2": [JOY_BUTTON_LEFT_SHOULDER], "start": [JOY_BUTTON_START],
	"weapon": [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_DPAD_UP],
}
const KEYS := {
	"confirm": [KEY_ENTER, KEY_E], "interact": [KEY_E], "back": [KEY_BACKSPACE], "jump": [KEY_SPACE], "dodge": [KEY_SHIFT],
	"basic": [KEY_J], "a1": [KEY_K], "a2": [KEY_L], "shared": [KEY_U], "ult": [KEY_I], "power": [KEY_Q], "weapon": [KEY_F],
	"start": [KEY_ESCAPE], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
	"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "prev": [KEY_Z], "next": [KEY_C],
}


func _init(p_device := KEYBOARD) -> void:
	device = p_device
	# Whatever is held when the pad appears doesn't count as a fresh press.
	poll()
	_before = _now.duplicate()


func _stick(x_axis: int, y_axis: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(device, x_axis), Input.get_joy_axis(device, y_axis))
	var length := v.length()
	if length < 0.22:
		return Vector2.ZERO
	return v / length * minf(1.0, (length - 0.22) / 0.73)


func _key(code: int) -> bool:
	return Input.is_physical_key_pressed(code)


func poll() -> void:
	_before = _now
	_now = {}
	if device <= -2:
		move = scripted_move
		look = Vector2.ZERO
		_now = scripted.duplicate()
		return
	if device == KEYBOARD:
		for action in KEYS:
			for code in KEYS[action]:
				if _key(code):
					_now[action] = true
		move = Vector2(float(_key(KEY_D)) - float(_key(KEY_A)), float(_key(KEY_S)) - float(_key(KEY_W))).limit_length(1.0)
		look = Vector2(float(_key(KEY_RIGHT)) - float(_key(KEY_LEFT)), float(_key(KEY_DOWN)) - float(_key(KEY_UP)))
		return
	for action in BUTTONS:
		for button in BUTTONS[action]:
			if Input.is_joy_button_pressed(device, button):
				_now[action] = true
	if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.5:
		_now["shared"] = true
	if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.5:
		_now["power"] = true
	move = _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	look = _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	var dirs := {"up": [JOY_BUTTON_DPAD_UP, move.y < -0.6], "down": [JOY_BUTTON_DPAD_DOWN, move.y > 0.6],
		"left": [JOY_BUTTON_DPAD_LEFT, move.x < -0.6], "right": [JOY_BUTTON_DPAD_RIGHT, move.x > 0.6]}
	for action in dirs:
		if dirs[action][1] or Input.is_joy_button_pressed(device, dirs[action][0]):
			_now[action] = true
	if Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_SHOULDER):
		_now["prev"] = true
	if Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER):
		_now["next"] = true


func held(action: String) -> bool:
	return _now.has(action)


func pressed(action: String) -> bool:
	return _now.has(action) and not _before.has(action)


func rumble(strength: float, seconds: float) -> void:
	if vibration and device >= 0:
		Input.start_joy_vibration(device, strength * 0.6, strength, seconds)


func label(action: String) -> String:
	if device == KEYBOARD:
		return {"basic": "J", "a1": "K", "a2": "L", "shared": "U", "ult": "I", "dodge": "Shift", "jump": "Space", "prev": "Z", "next": "C",
			"interact": "E", "power": "Q", "weapon": "F", "confirm": "Enter", "back": "Backspace", "start": "Esc"}.get(action, action)
	return {"basic": "X", "a1": "RB", "a2": "LB", "shared": "RT", "ult": "Y", "dodge": "B", "jump": "A", "prev": "LB", "next": "RB",
		"interact": "A", "power": "LT", "weapon": "R3", "confirm": "A", "back": "B", "start": "Start"}.get(action, action)
