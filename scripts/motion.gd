extends RefCounted
## Brings a model to life: walking, jumping, striking, rolling, flinching and
## the bosses' attack moves. Only ever moves the model, never the character.

const CENTER := Vector3(0, 0.8, 0)

var model: Node3D
var legs: Array
var wings: Array
var arms: Array
var heads: Array
var tails: Array
var size := Vector3.ONE  # the model's own scale
var jaws := false  # arms that pinch sideways instead of chopping
var heavy := false
var time := 0.0
var stride := 0.0
var bank := 0.0
var tilt := 0.0
var squash := 1.0
var squash_speed := 0.0
var in_air := false
var strike_age := 10.0
var strike_time := 0.3
var strike_side := 1.0
var cast_age := 10.0
var roll_age := 10.0
var roll_way := Vector3.FORWARD
var hurt := 0.0
var rage := 0.0  # drawn back, about to bite
var _last_yaw := 0.0


func _init(p_model: Node3D) -> void:
	model = p_model
	size = model.scale
	legs = model.get_meta("legs")
	wings = model.get_meta("wings")
	arms = model.get_meta("arms")
	heads = model.get_meta("heads", [])
	tails = model.get_meta("tails", [])
	jaws = model.get_meta("jaws", false)
	time = randf() * 10.0


func strike(seconds := 0.3) -> void:
	strike_age = 0.0
	strike_time = seconds
	strike_side = -strike_side


func cast() -> void:
	cast_age = 0.0


## `way` is the roll's direction as seen by the bug: -Z is straight ahead.
func roll(way: Vector3) -> void:
	roll_age = 0.0
	roll_way = way


func flinch() -> void:
	hurt = 1.0


func leap() -> void:
	squash_speed = 5.0


func _tick(delta: float) -> void:
	time += delta
	strike_age += delta
	cast_age += delta
	roll_age += delta
	hurt = maxf(0.0, hurt - delta * 5.0)
	squash_speed += ((1.0 - squash) * 260.0 - squash_speed * 17.0) * delta
	squash = clampf(squash + squash_speed * delta, 0.6, 1.4)


## Wind back, snap forward, settle. Peaks at 1; dips below 0 during the wind-up.
func _snap(t: float) -> float:
	if t >= 1.0:
		return 0.0
	if t < 0.28:
		return -0.45 * sin(t / 0.28 * PI / 2.0)
	if t < 0.48:
		return lerpf(-0.45, 1.0, (t - 0.28) / 0.2)
	return cos((t - 0.48) / 0.52 * PI / 2.0)


## One frame for a bug or minion. `speed` is ground speed; `rise` is how fast it
## is going up or down; `hover` lifts fliers off the grass.
func step(delta: float, speed: float, airborne := false, rise := 0.0, hover := 0.0, dazed := false) -> void:
	_tick(delta)
	if in_air and not airborne:
		squash_speed = -6.5  # landing
	in_air = airborne
	var moving := clampf(speed / 3.0, 0.0, 1.0)
	stride += delta * (4.0 + speed * 2.2) * (1.0 if moving > 0.05 else 0.0)
	var yaw := model.global_rotation.y
	var turning := clampf(wrapf(yaw - _last_yaw, -PI, PI) / maxf(delta, 0.001), -6.0, 6.0)
	_last_yaw = yaw
	bank = lerpf(bank, turning * 0.05 * moving, minf(1.0, delta * 10.0))
	tilt = lerpf(tilt, clampf(rise * 0.045, -0.4, 0.45) if airborne else -0.09 * moving, minf(1.0, delta * 12.0))

	# Legs: three feet down, three swinging, like a real insect.
	var spread := 0.0
	if airborne:
		spread = 0.55 if rise > 0.0 else -0.15
	for i in legs.size():
		var leg: Node3D = legs[i]
		var side := signf(leg.position.x + 0.0001)
		var beat := stride + (PI if (i + (1 if side > 0.0 else 0)) % 2 == 0 else 0.0)
		var swing := sin(beat) * 0.42 * moving
		var lift := maxf(0.0, cos(beat)) * 0.34 * moving
		if hover > 0.0 and not airborne:
			swing = sin(time * 3.0 + i) * 0.08
			lift = -0.25 - moving * 0.15  # fliers trail their legs
		if airborne:
			swing = 0.3 * signf(leg.position.z + 0.0001) * (-1.0 if rise > 0.0 else 1.0)
			lift = spread
		elif moving < 0.05 and hover <= 0.0:
			lift += maxf(0.0, sin(time * 1.1 + i * 2.1) - 0.93) * 2.0  # an idle foot tap
		if dazed:
			swing = sin(time * 9.0 + i * 1.7) * 0.25
			lift = 0.1
		var ease := minf(1.0, delta * 22.0)
		leg.rotation = Vector3(0, lerpf(leg.rotation.y, side * swing, ease), lerpf(leg.rotation.z, side * lift, ease))

	var flap := 1.0 if hover > 0.0 or airborne else 0.25
	for i in wings.size():
		var wing: Node3D = wings[i]
		var side: float = wing.get_meta("side")
		var slow: bool = wing.get_meta("slow", false)
		var beat: float = time * (9.0 if slow else 41.0) - (i / 2) * 0.7
		wing.rotation.z = side * (0.18 + sin(beat) * (0.5 if slow else 0.55) * flap)
		wing.rotation.y = side * cos(beat) * 0.1

	var guns: Array = model.get_meta("gun", [])
	var hit := _snap(strike_age / strike_time) if guns.is_empty() else 0.0
	for gun in guns:
		# Shooters stay put, and the tail kicks back.
		var kick := exp(-strike_age * 16.0)
		gun.rotation = Vector3(0.22 * kick + sin(time * 2.1) * 0.03, sin(time * 1.3) * 0.05 * (1.0 - kick), 0)
	for i in arms.size():
		var arm: Node3D = arms[i]
		var side := signf(arm.position.x + 0.0001)
		if jaws:
			arm.rotation.y = side * (0.1 * sin(time * 2.0) - hit * 0.55)
			continue
		# One arm leads, the other follows through.
		var reach := _snap((strike_age - (0.0 if side == strike_side else 0.07)) / strike_time)
		arm.rotation.x = -reach * 1.25 + sin(time * 1.7 + i) * 0.05 + (0.35 if airborne else 0.0)
		arm.rotation.y = side * (sin(time * 1.3) * 0.04 - reach * 0.25)

	for head in heads:
		var look := sin(time * 0.7) * sin(time * 0.31) * 0.45 * (1.0 - moving)
		head.rotation = Vector3(sin(time * 1.9) * 0.05 - tilt * 0.6 - hit * 0.2, look - bank * 0.8, sin(time * 0.9) * 0.07 * (1.0 - moving))
	for tail in tails:
		var breath := 1.0 + sin(time * 2.6) * 0.022
		tail.scale = Vector3(breath, breath, 1.0)
		tail.rotation = Vector3(sin(time * 2.6) * 0.03 + tilt * 0.35 - hit * 0.12, sin(stride) * 0.09 * moving - bank, 0)

	# The whole body.
	var pitch := tilt - hit * (0.16 if arms.size() > 0 and not jaws else 0.3)
	var lean := bank + sin(stride) * 0.035 * moving
	var up := hover + (sin(time * 4.0) * 0.1 if hover > 0.0 else absf(sin(stride)) * 0.07 * moving)
	if cast_age < 0.5:
		var rear := sin(cast_age / 0.5 * PI)
		pitch += rear * 0.42
		up += rear * 0.16
	lean += sin(time * 60.0) * 0.12 * hurt
	pitch += rage * 0.5
	up += rage * 0.18
	if dazed:
		lean += sin(time * 7.0) * 0.14
	model.rotation.x = pitch - hurt * 0.15
	model.rotation.z = lean
	model.position = Vector3(0, up, 0) + Basis(Vector3.UP, model.rotation.y) * Vector3(0, 0, -hit * 0.5)
	if roll_age < 0.36:
		_roll(roll_age / 0.36)
	model.scale = size * Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash)) * (1.0 + hurt * 0.15 + rage * 0.16)


func _roll(t: float) -> void:
	var turn := 1.0 - pow(1.0 - t, 2.0)
	if heavy:
		# Big bugs barge with a shoulder instead of tumbling.
		model.rotation.z += sin(t * PI) * 0.45 * signf(roll_way.x + 0.001)
		model.rotation.x -= sin(t * PI) * 0.25
		return
	if absf(roll_way.x) > absf(roll_way.z):
		model.rotation.z = -TAU * turn * signf(roll_way.x)
	else:
		model.rotation.x = TAU * turn * signf(roll_way.z)
	# Spin around the middle of the body, not the feet.
	model.position += CENTER - model.basis.orthonormalized() * CENTER + Vector3(0, sin(t * PI) * 0.35, 0)


## Knocked out: on its back, legs twitching.
func step_downed(delta: float, yaw: float, down_time: float) -> void:
	_tick(delta)
	var t := minf(1.0, down_time / 0.45)
	model.rotation = Vector3(0, yaw, PI * t)
	model.scale = size
	model.position = Vector3(0, sin(t * PI) * 0.9 + 1.15 * t, 0)
	var weak := maxf(0.15, 1.0 - down_time * 0.2)
	for i in legs.size():
		var side := signf(legs[i].position.x + 0.0001)
		legs[i].rotation = Vector3(0, sin(time * 11.0 + i * 1.9) * 0.25 * weak, side * (0.5 + sin(time * 8.0 + i) * 0.2 * weak))
	for wing in wings:
		wing.rotation.z = wing.get_meta("side") * -0.15


# --- bosses ------------------------------------------------------------------

## `act` is the attack under way (-1 for none), `wind` runs 0 to 1 up to the
## hit, and `after` counts seconds since it landed.
func step_boss(delta: float, id: String, speed: float, act: int, wind: float, after: float, swipe: float, beaten: bool) -> void:
	_tick(delta)
	var moving := clampf(speed / 2.0, 0.0, 1.0)
	stride += delta * (1.5 + speed * 1.1) * moving
	var up := smoothstep(0.0, 1.0, wind) if act >= 0 and after < 0.0 else 0.0
	var hit := exp(-after * 4.0) if act >= 0 and after >= 0.0 else 0.0
	var spot := Vector3.ZERO
	var turn := Vector3.ZERO
	var stretch := 1.0
	match id:
		"winter", "autumn":
			spot.y = 0.4 + sin(time * 2.0) * 0.35
			turn = Vector3(-0.1 * moving + sin(time * 1.3) * 0.03, sin(time * 0.8) * 0.08, sin(time * 1.1) * 0.05)
			for arm in arms:
				var side := signf(arm.position.x)
				var sweep := Vector3(sin(time * 1.6 + side) * 0.12, 0, side * sin(time * 1.9) * 0.1)
				if act == 0 or act == 1 and id == "winter":
					sweep += Vector3(up * 0.4 - hit * 1.1, 0, side * (up * 1.5 - hit * 0.5))  # raise both, then bring them down
				elif act >= 0:
					sweep += Vector3(up * 0.5 + hit * 1.1, side * (hit * 0.9 - up * 0.9), side * up * 0.3)  # draw back, then thrust
				arm.rotation = sweep
			turn.x += up * 0.2 - hit * 0.35
			spot.y += up * 0.9 - hit * 0.5
			if id == "autumn" and act == 1:
				turn.y += up * up * TAU + hit * 1.5  # whips round to throw the cyclone
			if id == "autumn" and act == 2:
				stretch = maxf(0.05, 1.0 - up * 1.0) if after < 0.0 else 1.0 + hit * 0.3
		"dog":
			for i in legs.size():
				var front: bool = legs[i].position.z < 0.0
				var beat := stride * 1.6 + (PI if i in [1, 2] else 0.0)
				var swing := sin(beat) * 0.45 * moving
				if act == 1:
					swing = (0.5 if front else -0.5) * up - hit * 0.3
					if wind > 0.5 and after < 0.0:
						swing = 1.1 if front else -1.0  # stretched out mid-leap
				elif act == 2 and front:
					swing = sin(time * 30.0 + i * PI) * 0.9 * (1.0 if after < 0.25 else 0.0)  # digging
				legs[i].rotation.x = lerpf(legs[i].rotation.x, swing, minf(1.0, delta * 18.0))
			spot.y = absf(sin(stride * 1.6)) * 0.25 * moving + sin(time * 2.4) * 0.05
			turn.z = sin(stride * 1.6) * 0.03 * moving
			if act == 0:
				turn.x = up * 0.18 - hit * 0.1
				spot.z = up * 0.6 - hit * 1.0
			elif act == 1:
				stretch = 1.0 - up * 0.18 if wind < 0.5 else 1.08 - hit * 0.3
				turn.x = 0.3 * sin(clampf((wind - 0.5) * 2.0, 0.0, 1.0) * TAU) if after < 0.0 else 0.0
			elif act == 2:
				turn.x = -0.22 * maxf(up, hit)
			for head in heads:
				head.rotation = Vector3(sin(time * 2.4) * 0.05 + (up * 0.35 - hit * 0.5 if act == 0 else -0.35 * up if act == 2 else 0.0), sin(time * 0.9) * 0.15 * (1.0 - up), sin(time * 0.6) * 0.1)
			for jaw in model.get_meta("jaw", []):
				jaw.rotation.x = -0.1 - absf(sin(time * 5.0)) * 0.08 - (hit * 0.7 if act == 0 else 0.0)
			for tail in tails:
				tail.rotation = Vector3(0.1 * sin(time * 3.0), sin(time * (16.0 if act >= 0 else 8.0)) * 0.55, 0)
			for paw in model.get_meta("paws", []):
				paw[0].transform = paw[1].transform * Transform3D(Basis.IDENTITY, paw[2])
		"chicken":
			var stormy := act == 2 and (after < 0.0 or after < 0.6)
			for i in legs.size():
				var beat := stride * 2.2 + (PI if i == 1 else 0.0)
				legs[i].rotation.x = lerpf(legs[i].rotation.x, sin(beat) * 0.6 * moving, minf(1.0, delta * 20.0))
			spot.y = absf(sin(stride * 2.2)) * 0.3 * moving + sin(time * 2.2) * 0.05
			turn.z = sin(stride * 2.2) * 0.07 * moving
			for wing in arms:
				var side := signf(wing.position.x)
				var open := 0.06 + 0.04 * sin(time * 2.0) + 0.35 * moving * absf(sin(stride * 2.2))
				if stormy:
					open = up * 1.7 + (sin(time * 26.0) * 0.8 + 0.2 if after >= 0.0 else sin(time * 14.0) * 0.25 * up)
				elif act == 0:
					open += up * (0.9 + sin(time * 22.0) * 0.5)  # a flutter while it lays
				elif speed > 9.0:
					open = 1.0 + sin(time * 24.0) * 0.7
				wing.rotation = Vector3(0, side * 0.15 * open, side * open)
			for head in heads:
				# The head stays put while the body catches up, as real ones do.
				var bob := fmod(stride * 0.7, 1.0)
				head.position.z = -1.6 + (smoothstep(0.0, 0.7, bob) - smoothstep(0.7, 1.0, bob)) * 0.55 * moving
				head.rotation = Vector3(sin(time * 2.0) * 0.04, sin(time * 0.8) * sin(time * 2.7) * 0.4 * (1.0 - up), 0)
				if act == 1:
					head.rotation = Vector3(0.45 * up - 1.25 * hit, 0, 0)
			if act == 0:
				spot.y += up * 0.5 + absf(sin(time * 12.0)) * 0.3 * up - hit * 0.3
				turn.x = -0.12 * up
			elif act == 1:
				turn.x = 0.2 * up - 0.5 * hit
			elif act == 2:
				turn.x = 0.22 * up
				spot.y += up * 0.5
			for jaw in model.get_meta("jaw", []):
				jaw.rotation.x = -0.06 - maxf(0.0, sin(time * 7.0) * sin(time * 1.9)) * 0.4 - maxf(up, hit) * 0.35
			for tail in tails:
				tail.rotation = Vector3(sin(time * 2.2) * 0.05 + up * 0.25, sin(stride * 2.2) * 0.12 * moving, 0)
		"mower":
			var rev := 1.0 + up * 2.5
			spot = Vector3(sin(time * 45.0) * 0.035 * rev, absf(sin(time * 38.0)) * 0.035 * rev, 0)
			var roll_speed := speed * 0.8 + (16.0 if act == 1 and (up > 0.5 or after >= 0.0 and after < 0.8) else 0.0)
			for wheel in model.get_meta("wheels", []):
				wheel.rotation.x -= roll_speed * delta
			for blade in model.get_meta("spin", []):
				blade.rotation.y += delta * (4.0 if beaten else 14.0 + up * 30.0)
			if act == 1:
				spot.z = up * 0.9  # rocks back on its wheels before the charge
				turn.x = up * 0.14 if after < 0.0 else -0.05 * hit
			elif act == 2:
				turn = Vector3(sin(time * 9.0) * 0.05 * up, 0, cos(time * 9.0) * 0.05 * up)
			elif act == 0:
				turn.x = up * 0.2 - hit * 0.25
			if beaten:
				spot = Vector3(sin(time * 20.0) * 0.05, -0.12, 0)
				turn = Vector3(-0.06, 0, sin(time * 3.0) * 0.04)
	for ring in model.get_meta("orbit", []):
		ring.rotation.y += delta * (0.7 + up * 5.0)
		ring.scale = Vector3.ONE * (1.0 + up * 0.25 + hit * 0.4)
	if swipe > 0.0:
		turn.y += sin((1.0 - swipe) * PI) * 1.0  # a swat with the whole body
		turn.z += sin((1.0 - swipe) * TAU) * 0.15
	if id in ["winter", "autumn"]:
		for head in heads:
			head.rotation = Vector3(up * 0.25 - hit * 0.3, sin(time * 0.9) * 0.15, sin(time * 1.2) * 0.08)
	turn.z += sin(time * 50.0) * 0.025 * hurt
	model.position = spot
	model.rotation = turn
	model.scale = size * Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)) * (1.0 + hurt * 0.03)
