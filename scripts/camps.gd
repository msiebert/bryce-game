extends RefCounted
## Camps: one at a time, a guardian digs in somewhere in the yard. Beating it
## gives the whole team a bonus that lasts for the rest of the match.

const Data = preload("res://scripts/data.gd")
const Fx = preload("res://scripts/fx.gd")
const S = preload("res://scripts/shapes.gd")
const Gear = preload("res://scripts/gear.gd")
const Guardian = preload("res://scripts/guardian.gd")

const EVERY := 40.0  # seconds from one falling to the next arriving

var game: Node
var guardian = null
var wait := 60.0
var _site: Node3D


func _init(p_game: Node) -> void:
	game = p_game
	wait = minf(60.0, game.prep_seconds * 0.25)


func run(delta: float) -> void:
	if is_instance_valid(guardian) and guardian.alive():
		return
	wait -= delta
	if wait <= 0.0 and game.time_left > 35.0:
		pitch()


## Sets up a camp in an area whose bonus the team doesn't have yet.
func pitch(where := "") -> void:
	var zones: Array = game.ZONES.filter(func(z: Dictionary) -> bool:
		return Data.CAMPS.has(z.name) and not game.boons.has(Data.CAMPS[z.name].boon) and (where == "" or z.name == where))
	if zones.is_empty():
		wait = 9999.0
		return
	var zone: Dictionary = zones.pick_random()
	var spot := Vector3.ZERO
	for room in [7.0, 5.0, 3.6, 2.0]:
		spot = game._open_spot(zone, room)
		if game.yard.open(spot, room):
			break
	guardian = Guardian.new()
	guardian.setup_guardian(game, zone, spot)
	game.world.add_child(guardian)
	game.enemies.append(guardian)
	_mark_out(spot, guardian.camp.color)
	guardian.call_help(3)
	game.banner("CAMP: %s is at %s! Take it alone or together." % [guardian.camp.name, zone.name], 5.0)
	game.sfx.play("wave", 0.8)


## A ring of stakes with little flags, and a column of light to find it by.
func _mark_out(spot: Vector3, color: Color) -> void:
	_site = S.pivot(game.world, spot)
	Gear.beam(_site, Color(color, 1.0))
	Fx.hoop(_site, Vector3.ZERO, Guardian.RING, Color(color, 0.85), 0.35)
	for i in 10:
		var a := TAU * i / 10.0
		var at := Vector3(cos(a), 0, sin(a)) * Guardian.RING
		at.y = game.yard.ground(spot + at)
		var top := at + Vector3(cos(a) * 0.5, 3.0, sin(a) * 0.5)
		S.dress(S.rod(_site, at, top, 0.16, Color(0.4, 0.28, 0.18), 0.05), "bark")
		S.dress(S.box(_site, Vector3(1.1, 0.7, 0.06), color, top - Vector3(0, 0.5, 0) + Vector3(-sin(a), 0, cos(a)) * 0.6), "cloth").rotation.y = -a + PI / 2.0


func fell() -> void:
	var boon: String = guardian.camp.boon
	var info: Dictionary = Data.BOONS[boon]
	guardian = null
	clear()
	wait = EVERY
	game.boons.append(boon)
	for p in game.players:
		if p.downed:
			p.revive(0.5)
		p.gain_boon(boon)
	game.banner("CAMP TAKEN! Whole team, for good: %s" % info.desc, 5.0)
	game.sfx.play("team")


func clear() -> void:
	if is_instance_valid(_site):
		_site.queue_free()
	_site = null
