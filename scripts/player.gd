extends CharacterBody3D
## A player's bug: movement, camera, attacks, combos, health and levels.

const Data = preload("res://scripts/data.gd")
const Models = preload("res://scripts/models.gd")
const Fx = preload("res://scripts/fx.gd")
const Abilities = preload("res://scripts/abilities.gd")
const Motion = preload("res://scripts/motion.gd")
const UltFx = preload("res://scripts/ultfx.gd")
const Icons = preload("res://scripts/icons.gd")
const Gear = preload("res://scripts/gear.gd")

# How much of each it takes to fill the ultimate bar from empty.
const ULT_DAMAGE := 1800.0
const ULT_HEALING := 600.0
const ULT_BLOCKED := 600.0
const ULT_FASTEST := 35.0  # seconds to fill the bar, however much is going on
const ULT_SECONDS := 150.0  # a slow trickle, so nobody is ever stuck

# A jump peaks about 2.6 up: enough for every rock and twig in the yard.
const JUMP_SPEED := 11.8
const GRAVITY := 27.0
const AIR_SAFE := 0.7  # this high up, attacks along the ground miss

const CAMERA_DISTANCE := 9.5
const EYES := 1.7  # how high a bug sees from in first person
const Paws = preload("res://scripts/paws.gd")
const MAX_LEVEL := 8
const COMBO_LEVELS := [2, 4, 6, 7, 8]  # when each combo unlocks
const PATCHES := 30.0  # pickups it takes to fill a stat

var game: Node
var pad
var index := 0
var bug_id := "mantis"
var info: Dictionary
var role := "front"
var ability_list: Array = []  # [move 1, move 2, shared, ultimate]
var cooldowns := [0.0, 0.0, 0.0, 0.0]
var mended := 0.0  # healing had lately; the more, the less the next one does
var ult_charge := 0.0  # 0 to 1; the ultimate needs a full bar
var ult_stored := 0.0  # charge earned, on its way into the bar
var ult_lock := 0.0  # no charging while an ultimate is still going
var fov_kick := 0.0
var _counted := {"damage": 0.0, "healing": 0.0, "blocked": 0.0}
var model: Node3D
var motion: Motion
var fall := 0.0  # speed up (+) or down (-)
var grounded := true
var jump_wish := 0.0  # remembers a press made just before landing
var climbing := {}  # the ivy this bug is on, from yard.climbs
var climb_wait := 0.0  # after letting go
var lean_up := 0.0  # how far the body has turned to face up a wall
var hinted := {}
var ledge_time := 0.0  # a moment to still jump after stepping off an edge
var camera: Camera3D
var color := Color.WHITE

var hp := 100.0
var base_max_hp := 100.0
var max_hp := 100.0
var level := 1
var xp := 0
var power_bonus := 0.0
var haste_bonus := 0.0
var health_bonus := 0.0
var speed_bonus := 0.0
var powerups: Array = []
var charms: Array = []  # keys of Gear.CHARMS
var charm_count := {}
var plain_abilities: Array = []  # before any charm changed them
var parts := {}  # weapon -> which of its parts this bug has
var weapon := ""  # the legendary weapon, once built
var weapon_wait := 0.0
var weapon_model: Node3D
var air_jumped := false
var area := ""  # the part of the yard this bug is in
var area_age := 99.0
var picked := {}  # when each stat (or "powerup") was last picked up, for the HUD

var yaw := 0.0
var pitch := -0.42
var paws: Paws  # its own legs, while in first person
var hurt_from := Vector3.ZERO
var hurt_age := 99.0
var facing := 0.0
var age := 0.0
var swing_time := 0.0
var basic_timer := 0.0
var dodge_timer := 0.0
var dodge_time := 0.0
var dodge_dir := Vector3.ZERO
var invulnerable := 0.0
var shield_time := 0.0
var speed_time := 0.0
var trail_speed_time := 0.0
var damage_buff_time := 0.0
var boil_time := 0.0
var heat := 0.0  # a shooter's tail, 0 to 1
var overheated := false
var counter_time := 0.0
var stance_time := 0.0
var ball_time := 0.0
var flurry := 0
var flurry_timer := 0.0
var flurry_finale := false  # ends in a blast
var flurry_target: Node3D
var dash_data := {}
var held_enemy: Node3D
var grab_time := 0.0
var riding: Node3D
var knock := Vector3.ZERO
var downed := false
var down_timer := 0.0
var revive_progress := 0.0
var self_revives := 1
var chain: Array = []  # recent actions, used to spot combos
var combos_known := 0
var card_text := ""
var card_time := 0.0
var subtitle := ""
var subtitle_time := 0.0
var said := {}
var score := {"damage": 0.0, "healing": 0.0, "blocked": 0.0, "assists": 0, "revives": 0, "kills": 0,
		"hits_taken": 0, "loot": 0, "casts": 0, "last_hits": 0, "downs": 0, "combos": 0}
var _ring: Node3D
var cpu := false
var cpu_might := 0.6  # teammates help; the humans win it


func setup(p_game: Node, p_pad, p_index: int, p_bug: String, shared: int) -> void:
	game = p_game
	pad = p_pad
	index = p_index
	cpu = pad.cpu
	bug_id = p_bug
	info = Data.BUGS[bug_id]
	role = info.role
	color = Data.PLAYER_COLORS[index]
	ability_list = [info.abilities[0], info.abilities[1], Data.SHARED[shared], info.abilities[2]]
	plain_abilities = ability_list
	base_max_hp = 60.0 + info.health * 20.0
	max_hp = base_max_hp
	hp = max_hp


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 8
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.6
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	add_child(shape)
	model = Models.bug(bug_id)
	add_child(model)
	motion = Motion.new(model)
	motion.heavy = role == "tank"
	_ring = Fx.hoop(self, Vector3.ZERO, 1.25, Color(color, 0.95))
	var label := Label3D.new()
	label.text = tag()
	label.modulate = color
	label.outline_size = 12
	label.font_size = 48
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.9
	# Each camera skips its own player's tag, so it never fills the screen.
	label.layers = 1 << (10 + index)
	add_child(label)


## What everybody calls this one.
func tag() -> String:
	return "CPU" if cpu else "P%d" % (index + 1)


func standing() -> bool:
	return not downed


func flying() -> bool:
	return info.get("flying", false)


func power_scale() -> float:
	var buff := 1.3 if damage_buff_time > 0.0 else 1.0
	if game.events.kind == "giant":
		buff *= 1.5
	if cpu:
		buff *= cpu_might
	return (0.05 + info.damage * 0.15) * growth() * buff


## How much stronger than at the start, from levels, pickups and camps.
func growth() -> float:
	return (1.0 + 0.07 * (level - 1) + power_bonus) * _might()


func help_scale() -> float:
	# Grows slower than damage, or a full-grown healer makes the team unbeatable.
	return (0.5 + info.help * 0.08) * (1.0 + 0.05 * (level - 1) + power_bonus * 0.7) * _might()


func _might() -> float:
	return 1.15 if game.boons.has("might") else 1.0


## How much of a move's cooldown is left after every bonus.
func cooldown_scale() -> float:
	return maxf(0.5, 1.0 - haste_bonus - 0.03 * (level - 1)) * (0.88 if game.boons.has("focus") else 1.0)


func _full_health() -> float:
	return base_max_hp * (1.0 + 0.07 * (level - 1) + health_bonus + (0.2 if game.boons.has("hearty") else 0.0))


## A bonus the team won from a camp. The lasting part is read from game.boons.
func gain_boon(kind: String) -> void:
	max_hp = _full_health()
	heal(max_hp * 0.5, null)
	picked["boon"] = age
	Fx.ring(get_parent(), position, 4.0, Data.BOONS[kind].color, 0.7)
	_card("%s\n%s, for the rest of the match" % [Data.BOONS[kind].name.to_upper(), Data.BOONS[kind].desc], 5.0)
	pad.rumble(0.6, 0.3)


func airborne() -> bool:
	return not grounded and position.y - game.yard.ground(position) > AIR_SAFE


func move_speed() -> float:
	var speed: float = (3.8 + info.speed * 0.42) * (1.0 + speed_bonus) * (1.1 if game.boons.has("swift") else 1.0) * (1.4 if game.events.kind == "tiny" else 1.0)
	if speed_time > 0.0:
		speed *= 1.5
	if trail_speed_time > 0.0:
		speed *= 1.35
	return speed


func forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


func camera_forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func face(point: Vector3) -> void:
	var offset := point - position
	if Vector2(offset.x, offset.z).length() > 0.05:
		facing = atan2(-offset.x, -offset.z)


func _physics_process(delta: float) -> void:
	age += delta
	_tick_timers(delta)
	_look(delta)
	if downed:
		_update_downed(delta)
		_update_camera(delta)
		return
	if riding:
		_ride()
		_update_camera(delta)
		return
	var wish := Vector3.ZERO
	if not game.inputs_locked():
		var m: Vector2 = pad.move
		wish = Vector3(m.x, 0, m.y).rotated(Vector3.UP, yaw)
		_actions(delta, wish)
	_move(delta, wish)
	_animate(delta, wish)
	_update_camera(delta)


func _tick_timers(delta: float) -> void:
	weapon_wait = maxf(0.0, weapon_wait - delta)
	if game.boons.has("sap") and not downed:
		hp = minf(max_hp, hp + max_hp * 0.01 * delta)
	_note_area(delta)
	for i in 4:
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	_charge_ultimate(delta)
	fov_kick = maxf(0.0, fov_kick - delta * 1.6)
	swing_time -= delta
	basic_timer -= delta
	dodge_timer -= delta
	jump_wish -= delta
	climb_wait -= delta
	ledge_time = 0.1 if grounded else ledge_time - delta
	invulnerable -= delta
	shield_time -= delta
	speed_time -= delta
	trail_speed_time -= delta
	damage_buff_time -= delta
	boil_time -= delta
	if basic_timer < -0.12 or overheated:
		heat = maxf(0.0, heat - delta * 0.6)
		if heat == 0.0:
			overheated = false
	counter_time -= delta
	stance_time -= delta
	card_time -= delta
	subtitle_time -= delta
	if grab_time > 0.0:
		grab_time -= delta
		if grab_time <= 0.0:
			held_enemy = null
	for entry in chain:
		entry.time -= delta
	chain = chain.filter(func(entry: Dictionary) -> bool: return entry.time > 0.0)
	if flurry > 0:
		flurry_timer -= delta
		if flurry_timer <= 0.0:
			Abilities.flurry_hit(self)


## Fills the ultimate bar from what this bug has done since the last step. Being
## stronger doesn't fill it faster, and a big moment trickles in rather than
## filling it at once.
func _charge_ultimate(delta: float) -> void:
	mended = maxf(0.0, mended - max_hp * 0.05 * delta)
	var gained := delta / ULT_SECONDS
	for stat in [["damage", ULT_DAMAGE], ["healing", ULT_HEALING], ["blocked", ULT_BLOCKED]]:
		gained += maxf(0.0, score[stat[0]] - _counted[stat[0]]) / stat[1] / growth()
		_counted[stat[0]] = score[stat[0]]
	var fastest := delta / ULT_FASTEST
	if game.boons.has("spirit"):
		gained *= 1.35
		fastest *= 1.35
	ult_lock -= delta
	if ult_lock <= 0.0 and not downed and game.state != "results":
		ult_stored = minf(ult_stored + gained, 0.3)
		var flow := minf(ult_stored, fastest)
		ult_stored -= flow
		add_charge(flow)


func add_charge(amount: float) -> void:
	if ult_charge >= 1.0:
		return
	ult_charge = minf(1.0, ult_charge + amount)
	if ult_charge >= 1.0:
		Fx.text(get_parent(), position, "ULT READY!", Color(1.0, 0.85, 0.2), 80)
		Fx.ring(get_parent(), position, 2.5, Color(1.0, 0.85, 0.2), 0.6)
		game.sfx.play("ult_ready")
		pad.rumble(0.5, 0.2)


func _look(delta: float) -> void:
	yaw -= pad.look.x * 2.8 * pad.sensitivity * delta
	var vertical: float = pad.look.y * (-1.0 if pad.invert_y else 1.0)
	pitch -= vertical * 1.8 * pad.sensitivity * delta
	pitch = clampf(pitch, -1.25, 1.1) if in_first_person() else clampf(pitch, -1.0, -0.12)


## Rolling up or being down is shown from outside, so you can see what goes on.
func in_first_person() -> bool:
	return pad.first_person and not downed and ball_time <= 0.0


## Swaps between the two views when the player, or a move, asks for it.
func _change_view(first: bool) -> void:
	# Its own body goes on the layer its camera skips, and still has a shadow.
	for mesh in model.find_children("*", "GeometryInstance3D", true, false):
		mesh.layers = 1 << (10 + index) if first else 1
	if first:
		paws = Paws.new()
		camera.add_child(paws)
		paws.setup(self)
		camera.near = 0.08
	else:
		paws.queue_free()
		paws = null
	pitch = -0.2 if first else -0.42


func _actions(delta: float, wish: Vector3) -> void:
	if pad.pressed("jump") and not _busy_hands():
		jump_wish = 0.13
	if jump_wish > 0.0 and ledge_time > 0.0:
		_jump()
	elif pad.pressed("jump") and charms.has("seed") and not grounded and not air_jumped and not _busy_hands():
		air_jumped = true
		_jump()
		Fx.burst(get_parent(), position, Gear.CHARMS.seed.color, 8, 1.5)
	if pad.pressed("weapon"):
		use_weapon()
	if pad.pressed("dodge") and dodge_timer <= 0.0 and dash_data.is_empty() and ball_time <= 0.0:
		_dodge(wish)
	if pad.held("basic") and basic_timer <= 0.0 and ball_time <= 0.0:
		_basic()
	var buttons := ["a1", "a2", "shared", "ult"]
	for i in 4:
		if pad.pressed(buttons[i]):
			try_ability(i)
	if pad.pressed("power"):
		use_powerup()
	if pad.held("interact"):
		_help_downed(delta)
	if pad.pressed("interact"):
		_try_ride()


func try_ability(slot: int) -> bool:
	if downed or cooldowns[slot] > 0.0 or flurry > 0 or ball_time > 0.0 or not dash_data.is_empty():
		return false
	if slot == 3 and ult_charge < 1.0:
		return false
	var ability: Dictionary = ability_list[slot]
	var bonus := _combo_for(ability.kind)
	if not Abilities.cast(self, ability, bonus):
		return false
	if bonus != "":
		score.combos += 1
		Fx.text(get_parent(), position, "COMBO!", Color(1.0, 0.75, 0.1), 110)
		chain.clear()
	if slot == 3:
		ult_charge = 0.0
		ult_stored = 0.0
		ult_lock = UltFx.duration(ability)
		fov_kick = 1.0
		UltFx.play(self, ability)
	else:
		cooldowns[slot] = ability.cd * cooldown_scale()
	score.casts += 1
	Gear.on_ability(self, slot)
	swing_time = 0.3
	motion.cast()
	chain.append({"what": ability.kind, "time": 3.0})
	if slot == 3:
		game.sfx.play("ult")
		pad.rumble(0.8, 0.3)
		if info.line_when == "ult":
			say()
	return true


func _count(what: String) -> int:
	return chain.filter(func(entry: Dictionary) -> bool: return entry.what == what).size()


## Returns the name of the combo this ability finishes, or "" for none.
func _combo_for(kind: String) -> String:
	var found := ""
	match bug_id:
		"mantis":
			if kind == "slash" and combos_known >= 5 and not grounded:
				found = "dive"
			elif kind == "slash" and combos_known >= 3 and not chain.is_empty() and chain.back().what == "dodge":
				found = "wave"
			elif kind == "flurry" and combos_known >= 4 and _count("slash") >= 1 and _count("basic") >= 1:
				found = "finale"
			elif kind == "slash" and combos_known >= 1 and _count("basic") >= 2:
				found = "spin"
			elif kind == "slash" and combos_known >= 2 and _count("countered") >= 1:
				found = "flurry"
		"ladybug":
			if kind == "healshot" and combos_known >= 5 and not chain.is_empty() and chain.back().what == "dodge":
				found = "rescue"
			elif kind == "lucky" and combos_known >= 4 and _count("healshot") >= 1:
				found = "luckyday"
			elif kind == "healshot" and combos_known >= 3 and _count("cone") >= 1:
				found = "dew"
			elif kind == "cone" and combos_known >= 2 and _count("basic") >= 2:
				found = "burst"
			elif kind == "healshot" and combos_known >= 1 and _count("basic") >= 1:
				found = "pulse"
		"stag":
			if kind == "titan" and combos_known >= 3 and _count("fling") >= 1:
				found = "avalanche"
			elif kind == "grab" and combos_known >= 1 and _count("basic") >= 1:
				found = "longgrab"
			elif kind == "fling" and combos_known >= 2 and held_enemy:
				found = "explode"
		"bombardier":
			if kind == "boil" and combos_known >= 3 and _count("scald") >= 1:
				found = "boilover"
			elif kind == "scald" and combos_known >= 2 and _count("jet") >= 1:
				found = "super"
			elif kind == "scald" and combos_known >= 1 and _count("basic") >= 6:
				found = "puddle"
		_:
			if role == "tank" and combos_known >= 1 and (kind == "guard" or kind == "bulwark") and _count("basic") >= 1:
				found = "bash"
			elif kind == "honey" and combos_known >= 2 and _count("jab") >= 1:
				found = "trap"
			elif kind == "cloud" and combos_known >= 2 and _count("gust") >= 1:
				found = "storm"
			elif role == "healer" and combos_known >= 1 and kind in ["healshot", "honey", "cloud"] and _count("basic") >= 1:
				found = "pulse"
	return found


func combo_cards() -> Array:
	var a: String = pad.label("basic")
	var b: String = pad.label("a1")
	var c: String = pad.label("a2")
	var u: String = pad.label("ult")
	match bug_id:
		"mantis":
			return ["Spin finisher: %s, %s, then %s" % [a, a, b], "Counter flurry: land a Poised Strike, then %s" % b,
					"Flying scythe: %s to dodge, then %s" % [pad.label("dodge"), b], "Grand finale: %s, %s, then %s" % [b, a, u],
					"Dive cut: jump, then %s in the air" % b]
		"ladybug":
			return ["Bonus pulse: %s, then %s" % [a, b], "Sticky burst: %s, %s, then %s" % [a, a, c],
					"Morning dew: %s, then %s" % [c, b], "Lucky day: %s, then %s" % [b, u],
					"Quick rescue: %s to dodge, then %s" % [pad.label("dodge"), b]]
		"stag":
			return ["Long grab: %s, then %s" % [a, b], "Explosive throw: %s, then %s" % [b, c], "Avalanche: %s, then %s" % [c, u]]
		"bombardier":
			return ["Boiling puddle: hold %s, then %s" % [a, b], "Superheated blast: %s, then %s" % [c, b], "Boilover: %s, then %s" % [b, u]]
	if role == "tank":
		return ["Counter bash: %s, then %s" % [a, c]]
	if role == "healer":
		return ["Bonus pulse: %s, then %s" % [a, b], ("Honey trap: %s, then %s" if bug_id == "honeybee" else "Moonstorm: %s, then %s") % [c, b]]
	return []


func _basic() -> void:
	var rate: float = info.get("rate", 0.42)
	if info.has("rate"):
		if boil_time > 0.0:
			rate *= 0.5
		elif overheated:
			return
		else:
			heat += 0.045
			if heat >= 1.0:
				overheated = true
				Fx.text(get_parent(), position, "OVERHEATED", Color(1.0, 0.5, 0.2), 60)
				Fx.burst(get_parent(), position + Vector3(0, 1.8, 0), Color(0.95, 0.95, 0.95, 0.7), 10, 1.6)
				game.sfx.play("steam", 1.7)
	basic_timer = rate
	swing_time = 0.22
	motion.strike(minf(0.32, rate))
	chain.append({"what": "basic", "time": 2.0})
	Abilities.basic(self)
	Gear.on_basic(self)


## On a controller, A also revives and hops on. Those come first.
func _busy_hands() -> bool:
	if ball_time > 0.0 or flurry > 0 or counter_time > 0.0 or not dash_data.is_empty():
		return true
	if not pad.pressed("interact"):
		return false
	for p in game.players:
		if p != self and (p.downed and position.distance_to(p.position) < 2.8 or p.ball_time > 0.0 and position.distance_to(p.position) < 4.0):
			return true
	return false


func _jump() -> void:
	jump_wish = 0.0
	ledge_time = 0.0
	grounded = false
	fall = JUMP_SPEED * (1.65 if game.events.kind == "springy" else 1.0)
	if not climbing.is_empty():
		# Springs off the wall.
		climb_wait = 0.35
		knock = climbing.out * 11.0
		climbing = {}
	motion.leap()
	Fx.ring(get_parent(), position, 1.2, Color(0.9, 0.9, 0.8, 0.5), 0.25)
	game.sfx.play("jump")


## Ivy within reach. Walking into it starts the climb.
func _ivy(going: Vector3) -> Dictionary:
	if climb_wait > 0.0 or not dash_data.is_empty() or ball_time > 0.0 or dodge_time > 0.0 or game.boss:
		return {}
	for wall in game.yard.climbs:
		var offset: Vector3 = position - wall.at
		var away := offset.dot(wall.out)
		var side := absf(offset.dot(wall.out.cross(Vector3.UP)))
		if away < -0.3 or away > 1.3 or side > wall.half or position.y < wall.at.y - 0.3 or position.y > wall.top:
			continue
		if not climbing.is_empty() or going.dot(-wall.out) > 0.5:
			return wall
	return {}


func _climb(wall: Dictionary, going: Vector3) -> void:
	climbing = wall
	air_jumped = false
	var into := going.dot(-wall.out)
	var rate := 4.2 + move_speed() * 0.25
	fall = rate * clampf(into / move_speed(), -1.0, 1.0)
	if into > 0.0 and position.y > wall.top - 0.5:
		fall = maxf(fall, 6.5)  # a last push up over the edge
	var along: Vector3 = wall.out.cross(Vector3.UP)
	velocity = along * going.dot(along) * 0.6 - wall.out * 3.0 + Vector3(0, fall, 0)
	move_and_slide()
	position.y = maxf(position.y, 0.0)
	facing = atan2(wall.out.x, wall.out.z)
	grounded = false
	ledge_time = 0.1
	if into < -0.2 and position.y <= wall.at.y + 0.05:
		climbing = {}


## Bouncy mushrooms throw a bug up to the high places.
func _bounce() -> void:
	if fall > 0.0 or game.boss:
		return
	for spring in game.yard.springs:
		if Vector2(position.x - spring.at.x, position.z - spring.at.z).length() < spring.radius and position.y < spring.at.y + 1.7:
			fall = spring.speed
			grounded = false
			ledge_time = 0.0
			motion.leap()
			game.sfx.play("boing")
			pad.rumble(0.3, 0.15)
			Fx.ring(get_parent(), position, 2.4, Color(1.0, 0.75, 0.3), 0.35)
			if spring.get("wet", false):
				game.sfx.play("splash")
				Fx.burst(get_parent(), position, Color(0.6, 0.9, 1.0), 12, 2.5)
				return
			var cap: Node3D = spring.cap
			cap.scale = Vector3(4.6, 0.8, 4.6)
			cap.create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).tween_property(cap, "scale", Vector3(4.0, 1.5, 4.0), 0.7)
			return


## Bugs can't swim: the edge stops them, and a fall flings them to the shore.
func _pond() -> void:
	if position.y > 1.0 or game.boss:
		return
	var out: Vector3 = game.yard.shore(position)
	if out == Vector3.ZERO or fall > 0.0:
		return
	if out.length() < 1.3 and position.y < 0.05:
		position += out
	elif position.y < 0.3:
		fall = 13.0
		grounded = false
		knock = out.normalized() * sqrt(110.0 * (out.length() + 1.5))
		motion.leap()
		game.sfx.play("splash")
		Fx.burst(get_parent(), position, Color(0.5, 0.8, 1.0), 14, 2.5)
		Fx.ring(get_parent(), position, 2.5, Color(0.6, 0.85, 1.0), 0.5)


## Falls, lands and slides along whatever is solid.
func _slide(delta: float, motion_wanted: Vector3) -> void:
	var wall := _ivy(motion_wanted)
	if not wall.is_empty():
		_climb(wall, motion_wanted)
		return
	climbing = {}
	_bounce()
	# Fliers flutter down more gently.
	fall = maxf(fall - GRAVITY * (0.75 if flying() and fall < 0.0 else 1.0) * delta, -30.0)
	velocity = Vector3(motion_wanted.x, fall, motion_wanted.z)
	move_and_slide()
	position.y = maxf(position.y, 0.0)
	grounded = is_on_floor() or position.y <= 0.001
	if grounded and fall < 0.0:
		if fall < -7.0:
			game.sfx.play("land")
		fall = 0.0
	if grounded:
		air_jumped = false


## Bodies are solid: small bugs get shoved aside, a boss has to be walked round.
func _bump() -> void:
	if not dash_data.is_empty() or ball_time > 0.0 or dodge_time > 0.0 or flurry > 0:
		return
	for e in game.targets():
		if e == held_enemy or position.y > e.position.y + e.body_height() or e.position.y > position.y + 2.0:
			continue
		var away := Vector3(position.x - e.position.x, 0, position.z - e.position.z)
		var gap: float = e.body_radius() + 0.5
		var distance := away.length()
		if distance >= gap or distance < 0.01:
			continue
		var shove := away / distance * (gap - distance)
		if e.is_boss or e.info.get("static", false):
			move_and_collide(shove)
		else:
			e.position -= shove * 0.7
			move_and_collide(shove * 0.3)


func _dodge(wish: Vector3) -> void:
	var nimble := bug_id == "mantis"
	var heavy := role == "tank"
	dodge_timer = 1.1
	dodge_time = 0.22 if heavy else (0.26 if nimble else 0.2)
	invulnerable = maxf(invulnerable, 0.4 if heavy else (0.5 if nimble else 0.35))
	dodge_dir = (wish if wish.length() > 0.2 else forward()).normalized() * (18.0 if heavy else (20.0 if nimble else 17.0))
	chain.append({"what": "dodge", "time": 1.2})
	Gear.on_dodge(self)
	motion.roll(dodge_dir.normalized().rotated(Vector3.UP, -facing))
	game.sfx.play("dodge_heavy" if heavy else "dodge")
	if heavy:
		for e in game.targets():
			if not e.is_boss and e.position.distance_to(position) < e.radius + 2.5:
				e.push((e.position - position).normalized() * 14.0)


func dash(data: Dictionary) -> void:
	# data: dir, distance, speed, dmg, stop_on_hit, drag, trail
	data["left"] = data.distance
	data["hit"] = []
	data["stuck"] = 0.0
	dash_data = data
	facing = atan2(-data.dir.x, -data.dir.z)


func _move(delta: float, wish: Vector3) -> void:
	var going := wish * move_speed()
	if in_first_person():
		if dash_data.is_empty() and flurry <= 0 and climbing.is_empty():
			facing = lerp_angle(facing, yaw, minf(1.0, delta * 20.0))
	elif wish.length() > 0.15:
		facing = lerp_angle(facing, atan2(-wish.x, -wish.z), minf(1.0, delta * 14.0))
	if ball_time > 0.0:
		going = _ball(delta, wish)
	if counter_time > 0.0 or flurry > 0:
		going *= 0.1
	if dodge_time > 0.0:
		dodge_time -= delta
		going = dodge_dir
	if not dash_data.is_empty():
		going = dash_data.dir * dash_data.speed
	var push_by := knock
	knock = knock.move_toward(Vector3.ZERO, 55.0 * delta)
	var before := position
	_slide(delta, going + push_by)
	_bump()
	_pond()
	position.x = clampf(position.x, -98.5, 98.5)
	position.z = clampf(position.z, -98.5, 98.5)
	if game.in_arena_lock():
		var flat := Vector2(position.x, position.z).limit_length(25.0)
		position = Vector3(flat.x, position.y, flat.y)
	if not dash_data.is_empty():
		var moved := Vector2(position.x - before.x, position.z - before.z).length()
		dash_data.left -= dash_data.speed * delta
		dash_data.stuck = dash_data.stuck + delta if moved < 0.02 else 0.0
		Abilities.dash_step(self, delta)
		if not dash_data.is_empty() and (dash_data.left <= 0.0 or dash_data.stuck > 0.15):
			Abilities.dash_end(self)


func _ball(delta: float, wish: Vector3) -> Vector3:
	ball_time -= delta
	var dir := wish.normalized() if wish.length() > 0.2 else forward()
	Abilities.ball_step(self, delta)
	if ball_time <= 0.0:
		model.scale = Vector3.ONE
		for p in game.players:
			if p.riding == self:
				p.riding = null
				p.position = position + Vector3(randf_range(-1.5, 1.5), 0, 1.5)
	return dir * ability_list[3].dash / ability_list[3].dur


func _try_ride() -> void:
	for p in game.players:
		if p != self and p.ball_time > 0.0 and position.distance_to(p.position) < 4.0:
			riding = p
			return


func _ride() -> void:
	if not is_instance_valid(riding) or riding.ball_time <= 0.0 or pad.pressed("dodge"):
		riding = null
		fall = 0.0
		return
	var seat := index * TAU / 4.0
	position = riding.position + Vector3(cos(seat) * 0.6, 2.3, sin(seat) * 0.6)
	invulnerable = maxf(invulnerable, 0.2)
	if pad.held("basic") and basic_timer <= 0.0:
		_basic()


func _animate(delta: float, wish: Vector3) -> void:
	model.rotation.y = facing
	if flurry > 0 and motion.strike_age > 0.14:
		motion.strike(0.16)
	var hover := 0.35 if bug_id in ["firefly", "dragonfly", "honeybee", "luna"] else 0.0
	var hanging := not climbing.is_empty()
	motion.step(delta, wish.length() * move_speed(), not grounded and not hanging, fall, 0.0 if hanging else hover)
	if weapon_model:
		weapon_model.rotation = Vector3(0.25 + sin(age * 2.0) * 0.05, facing, 0.0)
		weapon_model.position = Vector3(0, 2.3 + sin(age * 2.6) * 0.1, 0) + Basis(Vector3.UP, facing) * Vector3(0.55, 0, 0.4)
		weapon_model.visible = ball_time <= 0.0
	lean_up = move_toward(lean_up, 1.35 if hanging else 0.0, delta * 7.0)
	if lean_up > 0.0 and ball_time <= 0.0:
		model.rotation.x += lean_up
		model.position += Vector3(0, 0.5, 0) * lean_up
	if ball_time > 0.0:
		model.scale = Vector3.ONE * 2.1
		model.rotation.x = -age * 9.0
		model.position = Vector3(0, 1.6, 0) - Basis.from_euler(model.rotation) * Vector3(0, 0.75, 0) * 2.1
	elif stance_time > 0.0:
		model.scale *= 1.35 + sin(age * 8.0) * 0.03


func _update_camera(delta: float) -> void:
	if not camera:
		return
	hurt_age += delta
	var first := in_first_person()
	if first != (paws != null):
		_change_view(first)
		if first:
			snap_camera()
	if weapon_model:
		for mesh in weapon_model.find_children("*", "GeometryInstance3D", true, false):
			mesh.layers = 1 << (10 + index) if first else 1
	if first:
		var eyes := _eyes()
		# Hops and steps are eased a little; going along is not.
		camera.position = Vector3(eyes.x, lerpf(camera.position.y, eyes.y, minf(1.0, delta * 22.0)), eyes.z)
		camera.rotation = Vector3(pitch, yaw, 0)
		camera.fov = 80.0 + sin(fov_kick * PI) * 10.0
		paws.step(delta, clampf(Vector2(velocity.x, velocity.z).length() / 6.0, 0.0, 1.0) if grounded else 0.0)
		return
	var back := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, 1)
	var distance := CAMERA_DISTANCE * (1.6 if game.boss else (1.35 if game.events.kind == "giant" or game.near_camp(self) else (0.75 if game.events.kind == "tiny" else 1.0)))
	var pivot := position + Vector3(0, 2.0, 0)
	var wanted := pivot + back * distance
	var query := PhysicsRayQueryParameters3D.create(pivot, wanted, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		wanted = pivot + (hit.position - pivot) * 0.9
		# Pushed in close by a wall: rise to look over the bug instead.
		wanted.y += maxf(0.0, 5.0 - pivot.distance_to(wanted))
	camera.position = camera.position.lerp(wanted, minf(1.0, delta * 14.0))
	var aim := pivot + camera_forward() * 1.0
	# A quick widening of the view sells the moment an ultimate goes off.
	camera.fov = 68.0 + sin(fov_kick * PI) * 10.0
	if camera.position.distance_to(aim) > 0.1:
		camera.look_at(aim)


func _eyes() -> Vector3:
	return position + Vector3(0, EYES * motion.size.y, 0) + camera_forward() * 0.35


func snap_camera() -> void:
	if camera and pad.first_person:
		camera.position = _eyes()
		camera.rotation = Vector3(pitch, yaw, 0)
		camera.reset_physics_interpolation()
	elif camera:
		camera.position = position + Vector3(0, 6, 10).rotated(Vector3.UP, yaw)
		camera.look_at(position + Vector3(0, 2, 0))
		camera.reset_physics_interpolation()


func push(velocity_change: Vector3) -> void:
	if ball_time <= 0.0 and stance_time <= 0.0:
		knock = velocity_change


## Returns true if the hit landed.
func take_damage(amount: float, from: Vector3, kind: String, attacker: Node) -> bool:
	if downed or invulnerable > 0.0 or riding:
		return false
	if kind == "ground" and (flying() or airborne()):
		return false
	if flying() and kind == "air":
		amount *= 1.25
	if counter_time > 0.0:
		Abilities.counter(self, attacker)
		return false
	var blocker: Node = game.blocker_for(self, from)
	if blocker:
		blocker.score.blocked += amount
		Fx.text(get_parent(), position, "BLOCKED", Color(0.6, 0.8, 1.0), 56)
		game.sfx.play("block")
		return false
	if shield_time > 0.0:
		score.blocked += amount
		return false
	var reduction := 1.0
	if stance_time > 0.0:
		reduction = 0.35
	elif ball_time > 0.0:
		reduction = 0.3
	reduction *= game.veil_factor(position)
	if game.boons.has("shell"):
		reduction *= 0.85
	if game.events.kind in ["giant", "tiny"]:
		reduction *= 0.6
	var from_boss: bool = is_instance_valid(attacker) and attacker.is_boss
	if role == "tank" and from_boss:
		reduction *= 0.7  # tanks are armoured against bosses
	if role == "tank":
		score.blocked += amount * (1.0 - reduction) + amount * 0.25
	amount *= reduction
	hp -= amount
	score.hits_taken += 1
	# A longer breather after a boss hit, so attacks can't chain into an instant knockout.
	invulnerable = 0.6 if from_boss else 0.25
	Gear.on_hurt(self, attacker)
	motion.flinch()
	hurt_from = from
	hurt_age = 0.0
	game.sfx.play("hurt")
	pad.rumble(0.4, 0.15)
	Fx.text(get_parent(), position, "-%d" % int(amount), Color(1.0, 0.35, 0.3), 56)
	if hp <= 0.0:
		_go_down()
	elif hp < max_hp * 0.3 and info.line_when == "low":
		say()
	return true


func _go_down() -> void:
	hp = 0.0
	downed = true
	down_timer = 0.0
	revive_progress = 0.0
	flurry = 0
	counter_time = 0.0
	stance_time = 0.0
	ball_time = 0.0
	dash_data = {}
	held_enemy = null
	score.downs += 1
	game.sfx.play("down")


func _update_downed(delta: float) -> void:
	down_timer += delta
	_slide(delta, Vector3.ZERO)
	motion.step_downed(delta, facing, down_timer)
	# Gathering phase: get back up on your own. Boss fight: a friend must help,
	# except that a solo player gets one free recovery.
	if not game.boss and down_timer > 8.0:
		revive(0.6)
	elif game.boss and game.players.size() == 1 and self_revives > 0 and down_timer > 4.0:
		self_revives -= 1
		revive(0.5)


func _help_downed(delta: float) -> void:
	for p in game.players:
		if p != self and p.downed and position.distance_to(p.position) < 2.8:
			p.revive_progress += delta / 2.5
			if p.revive_progress >= 1.0:
				p.revive(0.5)
				score.revives += 1
				if info.line_when == "revive":
					say()
			return


func revive(fraction: float) -> void:
	if not downed:
		return
	downed = false
	hp = max_hp * fraction
	invulnerable = 2.0
	model.rotation = Vector3(0, facing, 0)
	model.position.y = 0.0
	Fx.ring(get_parent(), position, 2.5, Color(0.5, 1.0, 0.6))
	game.sfx.play("revive")


## Heals this bug; `healer` gets the credit. Healing that comes again and again
## does less and less, down to half, until the bug has had a rest from it.
func heal(amount: float, healer: Node) -> void:
	if downed or hp >= max_hp:
		return
	if healer:
		amount *= 1.0 - 0.5 * clampf(mended / max_hp, 0.0, 1.0)
	var gained := minf(amount, max_hp - hp)
	hp += gained
	if healer:
		mended += gained
		healer.score.healing += gained
	if gained >= 8.0:
		Fx.text(get_parent(), position, "+%d" % int(gained), Color(0.45, 1.0, 0.5), 52)


func dealt_damage(target: Node3D, amount: float, _combo: bool) -> void:
	score.damage += amount
	if charms.has("fang"):
		heal(amount * 0.05, null)
	if target.is_boss and info.line_when == "first":
		say(20.0)


## Says one of this bug's lines, never the same one twice running.
func say(wait := 12.0) -> void:
	if said.get("at", -100.0) + wait > age:
		return
	if game.claim_voice():
		var choices: Array = info.lines.filter(func(l: String) -> bool: return l != said.get("last", ""))
		var line: String = choices.pick_random()
		said["at"] = age
		said["last"] = line
		subtitle = '%s: "%s"' % [info.name, line]
		subtitle_time = 2.8
		game.sfx.play("chirp", 0.7 + Data.BUG_ORDER.find(bug_id) * 0.06)


func xp_needed() -> int:
	return 40 + 30 * (level - 1)


func gain_xp(amount: int) -> void:
	if level >= MAX_LEVEL:
		return
	xp += amount * (2 if game.events.kind == "lesson" else 1)
	while xp >= xp_needed() and level < MAX_LEVEL:
		xp -= xp_needed()
		level += 1
		max_hp = _full_health()
		hp = minf(max_hp, hp + max_hp * 0.35)
		Fx.ring(get_parent(), position, 3.0, Color(1.0, 0.9, 0.3))
		game.sfx.play("levelup")
		var cards := combo_cards()
		var unlock: int = COMBO_LEVELS.find(level) + 1
		if unlock > 0 and unlock <= cards.size() and unlock > combos_known:
			combos_known = unlock
			card_text = "LEVEL %d - NEW COMBO\n%s" % [level, cards[unlock - 1]]
		else:
			card_text = "LEVEL %d\nStronger, tougher, quicker cooldowns" % level
		card_time = 5.0


## How much of a stat this bug has collected, 0 to 1.
func stat_share(kind: String) -> float:
	var have: float = {"cap": power_bonus, "dew": haste_bonus, "heart": health_bonus, "wing": speed_bonus}[kind]
	return clampf(have / Icons.STATS[kind].max, 0.0, 1.0)


## Says, once for each stat, what would break this faster.
func hint_stat(kind: String) -> void:
	if hinted.has(kind):
		return
	hinted[kind] = true
	card_text = "TOUGH!\nMore %s breaks this faster" % Icons.STATS[kind].name
	card_time = 3.0


## City Trial style patches picked up around the yard.
func add_patch(kind: String) -> void:
	score.loot += 1
	picked[kind] = age
	match kind:
		"cap":
			power_bonus = minf(0.6, power_bonus + 0.6 / PATCHES)
		"dew":
			haste_bonus = minf(0.3, haste_bonus + 0.3 / PATCHES)
			heal(15.0, null)
		"heart":
			health_bonus = minf(0.5, health_bonus + 0.5 / PATCHES)
			max_hp = _full_health()
			hp = minf(max_hp, hp + base_max_hp * 0.05)
		_:
			speed_bonus = minf(0.3, speed_bonus + 0.3 / PATCHES)


func add_powerup(kind: String) -> void:
	if powerups.size() < 3:
		powerups.append(kind)
		picked["powerup"] = age


func _card(text: String, seconds: float) -> void:
	card_text = text
	card_time = seconds


func add_charm(kind: String) -> void:
	charms.append(kind)
	picked["charm"] = age
	Gear.reshape(self)
	_card("%s\n%s" % [Gear.CHARMS[kind].name.to_upper(), Gear.CHARMS[kind].desc], 4.0)


func wants_part(which: String, number: int) -> bool:
	return weapon == "" and not parts.get(which, []).has(number)


## The third part of a set builds the weapon.
func add_part(which: String, number: int) -> void:
	if not parts.has(which):
		parts[which] = []
	parts[which].append(number)
	picked["part"] = age
	var info_now: Dictionary = Gear.WEAPONS[which]
	if parts[which].size() < 3:
		_card("%s\n%s: %d of 3" % [info_now.parts[number].to_upper(), info_now.name, parts[which].size()], 4.0)
		return
	weapon = which
	weapon_wait = 0.0
	weapon_model = Gear.wear(self)
	_card("%s BUILT!\n%s. Press %s" % [info_now.name.to_upper(), info_now.desc, pad.label("weapon")], 6.0)
	Fx.ring(get_parent(), position, 5.0, info_now.color, 0.9)
	Fx.burst(get_parent(), position + Vector3(0, 1.5, 0), info_now.color, 26, 4.0)
	game.banner("%s built the %s!" % [tag(), info_now.name], 3.5)
	game.sfx.play("build")
	pad.rumble(1.0, 0.5)


func use_weapon() -> void:
	if weapon == "" or weapon_wait > 0.0 or downed or ball_time > 0.0 or flurry > 0:
		return
	Gear.fire(self)


func _note_area(delta: float) -> void:
	area_age += delta
	var here: String = game.area_at(position).get("name", "") if game.state == "prep" else ""
	if here != area:
		area = here
		area_age = 0.0


func use_powerup() -> void:
	if powerups.is_empty() or downed:
		return
	var kind: String = powerups.pop_front()
	match kind:
		"nectar":
			heal(max_hp * 0.6, null)
		"cap":
			shield_time = 6.0
			Fx.ring(get_parent(), position, 2.0, Color(0.8, 0.85, 1.0), 0.8)
		"sugar":
			cooldowns = [0.0, 0.0, 0.0, 0.0]
			add_charge(0.3)
			speed_time = 6.0
	Fx.text(get_parent(), position, Data.POWERUPS[kind].name + "!", Data.POWERUPS[kind].color, 72)
	game.sfx.play("drink")


func total_score() -> int:
	# Each class scores best for its own job: front liners hit, tanks block.
	return int(score.damage * (0.8 if role == "front" else 1.0)
			+ score.healing * 1.25 + score.blocked * (3.0 if role == "tank" else 1.2)
			+ score.assists * 60 + score.revives * 200 + score.combos * 25 + score.casts * (6 if role == "support" else 2))
