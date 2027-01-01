extends Node3D
## A bug's own front legs, as it sees them in first person. They hang from its
## camera and no other camera draws them.

const S = preload("res://scripts/shapes.gd")

# Leg, then tip.
const COLORS := {
	"mantis": [Color(0.36, 0.72, 0.24), Color(0.75, 0.9, 0.45)], "ladybug": [Color(0.13, 0.12, 0.14), Color(0.85, 0.16, 0.12)],
	"firefly": [Color(0.24, 0.17, 0.14), Color(1.0, 0.85, 0.3)], "dragonfly": [Color(0.12, 0.42, 0.55), Color(0.4, 0.85, 0.95)],
	"bombardier": [Color(0.85, 0.34, 0.08), Color(0.95, 0.55, 0.2)], "honeybee": [Color(0.3, 0.19, 0.08), Color(1.0, 0.75, 0.25)],
	"spider": [Color(0.2, 0.14, 0.27), Color(0.6, 0.4, 0.85)], "goliath": [Color(0.14, 0.12, 0.13), Color(0.85, 0.83, 0.78)],
	"rolypoly": [Color(0.42, 0.45, 0.52), Color(0.65, 0.68, 0.75)], "stag": [Color(0.42, 0.12, 0.07), Color(0.7, 0.28, 0.12)],
	"luna": [Color(0.9, 0.95, 0.85), Color(0.6, 0.9, 0.65)],
}

var player
var _arms := []
var _gun: Node3D
var _bob := 0.0


func setup(p_player) -> void:
	player = p_player
	var colors: Array = COLORS.get(player.bug_id, [Color(0.36, 0.22, 0.13), Color(0.6, 0.4, 0.22)])
	var heavy: float = 1.5 if player.role == "tank" else 1.0
	for side in [-1.0, 1.0]:
		var arm := S.pivot(self, Vector3(side * 0.62, -0.62, -0.55))
		var elbow := Vector3(side * 0.12, 0.3, -0.35)
		var wrist := Vector3(-side * 0.16, 0.16, -0.95)
		S.rod(arm, Vector3(0, -0.2, 0.3), elbow, 0.075 * heavy, colors[0], 0.06 * heavy)
		S.ball(arm, Vector3.ONE * 0.14 * heavy, colors[0], elbow)
		S.rod(arm, elbow, wrist, 0.065 * heavy, colors[0], 0.04 * heavy)
		S.rod(arm, wrist, wrist + Vector3(-side * 0.1, 0.1, -0.24), 0.04 * heavy, colors[1], 0.006)
		for i in 3:
			var at := elbow.lerp(wrist, 0.35 + i * 0.22)
			S.rod(arm, at, at + Vector3(-side * 0.09, -0.08, -0.05), 0.018 * heavy, colors[1], 0.003)
		_arms.append(arm)
	if player.bug_id == "bombardier":
		# The tail curls over its shoulder and points where it looks.
		_gun = S.pivot(self, Vector3(0.3, -0.34, -0.5))
		for i in 5:
			S.ball(_gun, Vector3(0.3 - i * 0.03, 0.27 - i * 0.03, 0.3), Color(0.12, 0.24, 0.4).lerp(Color(0.9, 0.38, 0.1), i / 4.0), Vector3(0, 0.03 - i * 0.008, 0.1 - i * 0.16))
		S.rod(_gun, Vector3(0, 0, -0.55), Vector3(0, 0.01, -0.82), 0.075, Color(0.25, 0.12, 0.08), 0.095)
		S.ball(_gun, Vector3(0.13, 0.13, 0.05), Color(1.0, 0.75, 0.35), Vector3(0, 0.01, -0.83), 1.5)
	for mesh in find_children("*", "GeometryInstance3D", true, false):
		mesh.layers = 1 << (14 + player.index)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func step(delta: float, moving: float) -> void:
	_bob += delta * (2.0 + 9.0 * moving)
	var age: float = player.motion.strike_age
	var hit := maxf(0.0, 1.0 - age / 0.28) if age >= 0.0 else 0.0
	if _gun:
		var kick := exp(-age * 16.0)
		_gun.position = Vector3(0.3, -0.34 + 0.03 * kick + sin(_bob) * 0.012 * moving, -0.5 + 0.12 * kick)
		_gun.rotation.x = 0.1 * kick
		hit = 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var arm: Node3D = _arms[i]
		var swing := sin(_bob + i * PI) * (0.012 + 0.045 * moving)
		arm.position = Vector3(side * (0.62 - 0.22 * hit), -0.62 + swing + 0.2 * sin(hit * PI), -0.55 - 0.45 * sin(hit * PI))
		arm.rotation = Vector3(0.35 * hit, side * 0.5 * hit, 0)
