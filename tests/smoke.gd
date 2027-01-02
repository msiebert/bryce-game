extends SceneTree
## Plays through the game without a person. Run with:
##   godot --headless --path . --fixed-fps 60 --script res://tests/smoke.gd
## Add "-- --part=bugs", "bosses" or "rules" to run one part, e.g. side by side.

const Fx = preload("res://scripts/fx.gd")
const Data = preload("res://scripts/data.gd")

var game
var failures := []
var part := "all"


func check(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)
		print("FAIL: ", what)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = arg.trim_prefix("--part=")
	_run.call_deferred()


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(5)
	for i in 4:
		game.join(-2 - i)
	check(game.pads.size() == 4, "four players can join")
	check(game.join(-9) == null, "a fifth player is turned away")

	if part in ["all", "bugs"]:
		await _bugs()
	if part in ["all", "bosses"]:
		await _bosses()
	if part in ["all", "rules"]:
		await _moves()
		await _seasons()
		await _camps()
		await _events()
		game.to_title()
		await frames(2)
		_sounds()
		await _music()
		await _teammates()
		await _views()
		await _menus()
		await _rules()
	check(game.sfx.missing.is_empty(), "sounds that do not exist: %s" % [game.sfx.missing.keys()])
	game.queue_free()
	await frames(3)
	print("SMOKE TEST (", part, "): ", "PASS" if failures.is_empty() else "%d FAILURES" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Jumping, and solid things to jump over or walk round.
func _moves() -> void:
	game.next_boss = "dog"  # summer, with the pond unfrozen
	game.start_match([{"bug": "mantis", "shared": 0}, {"bug": "stag", "shared": 0}])
	game.event_timer = 999.0
	game.camps.wait = 99999.0
	game.wave_timer = 999.0
	for e in game.enemies.duplicate():
		e.queue_free()
	game.enemies.clear()
	var p = game.players[0]
	p.yaw = 0.0
	p.position = Vector3(0, 0, 4)
	await frames(5)
	check(p.grounded and p.position.y < 0.05, "a bug stands on the ground")
	game.pads[0].scripted = {"jump": true}
	var top := 0.0
	var air := 0
	for i in 90:
		await physics_frame
		top = maxf(top, p.position.y)
		air += 0 if p.grounded else 1
	game.pads[0].scripted = {}
	check(top > 2.2 and top < 3.2, "a jump rises about 2.6 (got %.2f)" % top)
	check(air < 70 and p.grounded, "one press is one jump (in the air %d frames)" % air)
	print("jump: height %.2f, %.2f s in the air" % [top, air / 60.0])

	# In the air, attacks along the ground miss and others still hit.
	await frames(2)
	p.invulnerable = 0.0
	await _tap(0, "jump")
	await frames(12)
	check(not p.take_damage(5.0, Vector3.ZERO, "ground", null), "jumping clears a ground attack")
	check(p.take_damage(5.0, Vector3.ZERO, "air", null), "other attacks still hit a jumping bug")
	await frames(60)

	# Every low obstacle stops a walking bug, and every one can be jumped.
	var things := {}
	for cell in game.yard._low.values():
		for thing in cell:
			things[thing.at] = thing
	var walked := 0
	var stuck := 0
	for thing in things.values():
		p.hp = p.max_hp
		var way: Vector2 = Vector2(0, 1).rotated(-thing.turn) if thing.half.y <= thing.half.x else Vector2(1, 0).rotated(-thing.turn)
		var half: float = minf(thing.half.x, thing.half.y)
		for jump in [false, true]:
			var from: Vector2 = thing.at - way * (half + 2.2)
			p.position = Vector3(from.x, 0, from.y)
			p.knock = Vector3.ZERO
			p.fall = 0.0
			await frames(2)
			game.pads[0].scripted_move = way
			for i in 50:
				game.pads[0].scripted = {"jump": true} if jump and i == 3 else {}
				await physics_frame
			game.pads[0].scripted_move = Vector2.ZERO
			var past: float = (Vector2(p.position.x, p.position.z) - thing.at).dot(way)
			if not jump and past > 0.0:
				walked += 1
				print("walked through ", thing, ", ended at ", p.position)
			if jump and past < -half:
				stuck += 1
	print("low obstacles: ", things.size(), ", walked through: ", walked, ", could not be jumped: ", stuck)
	check(things.size() > 50 and walked == 0, "low obstacles stop a walking bug")
	check(stuck <= 4, "low obstacles can be jumped")

	# Tall things cannot be jumped.
	p.position = Vector3(game.yard._tall[0].at.x, 0, game.yard._tall[0].at.y + 4.5)
	game.pads[0].scripted_move = Vector2(0, -1)
	await frames(20)
	await _tap(0, "jump")
	game.pads[0].scripted_move = Vector2(0, -1)
	await frames(60)
	game.pads[0].scripted_move = Vector2.ZERO
	check(p.position.z > game.yard._tall[0].at.y, "a flowerpot is too tall to jump")

	# Small bugs reach a player behind a rock, and never end up inside anything.
	var rock: Dictionary = things.values().filter(func(t: Dictionary) -> bool: return t.top > 1.0 and t.half.x < 2.0 and t.at.length() > 31.0)[0]
	p.position = Vector3(rock.at.x, 0, rock.at.y + 5.0)
	var bugs := []
	for kind in ["aphid", "grub", "wasp"]:
		bugs.append(game.spawn_enemy(kind, Vector3(rock.at.x, 0, rock.at.y - 5.0)))
	for i in 420:
		p.hp = p.max_hp
		await physics_frame
	for e in bugs:
		check(e.position.distance_to(p.position) < 4.0, "%s gets past a rock (%.1f away)" % [e.id, e.position.distance_to(p.position)])
		check(Vector2(e.position.x - p.position.x, e.position.z - p.position.z).length() > 0.5, e.id + " doesn't stand inside the player")
		e.queue_free()
	game.enemies.clear()

	await _heights(p)
	await _breakables(p)
	await _gear(p)
	await _locals(p)

	# A boss is solid.
	game.start_boss()
	game.intro_time = 0.0
	game.boss.attack_timer = 999.0
	game.boss.swipe_timer = 999.0
	game.boss.root_time = 999.0
	p.position = game.boss.position + Vector3(0, 0, 8)
	game.pads[0].scripted_move = Vector2(0, -1)
	await frames(120)
	game.pads[0].scripted_move = Vector2.ZERO
	check(Vector2(p.position.x - game.boss.position.x, p.position.z - game.boss.position.z).length() > game.boss.body_radius(), "a boss can't be walked through")


## Every high place can be reached, using only moves a player has.
func _heights(p) -> void:
	p.yaw = 0.0
	for place in game.yard.routes:
		var way: Array = game.yard.routes[place]
		p.position = way[0]
		p.fall = 0.0
		p.knock = Vector3.ZERO
		await frames(3)
		var reached := true
		for k in range(1, way.size()):
			var goal: Vector3 = way[k]
			var there := false
			for i in 420:
				p.hp = p.max_hp
				var off := Vector2(goal.x - p.position.x, goal.z - p.position.z)
				var on_ivy: bool = not p.climbing.is_empty()
				game.pads[0].scripted_move = Vector2(-p.climbing.out.x, -p.climbing.out.z) if on_ivy else off.normalized() * minf(1.0, off.length())
				var hop: bool = p.grounded and not on_ivy and goal.y > p.position.y + 0.5 and off.length() < 5.5 and i % 12 == 5
				game.pads[0].scripted = {"jump": true} if hop else {}
				await physics_frame
				there = off.length() < 1.2 and absf(p.position.y - goal.y) < 0.6 and p.grounded
				if there:
					break
			reached = reached and there
			if not there:
				break
		check(reached, "%s can be climbed (got to %s)" % [place, p.position])
	game.pads[0].scripted = {}
	game.pads[0].scripted_move = Vector2.ZERO
	check(game.yard.routes.size() >= 11, "there are eleven ways up")
	for spring in game.yard.springs:
		p.position = spring.at + Vector3(4.5 if spring.get("wet", false) else 0.0, 2.5, 0)
		p.fall = 0.0
		p.knock = Vector3.ZERO
		var top := 0.0
		for i in 60:
			await physics_frame
			top = maxf(top, p.position.y)
		check(top > 8.0, "a springy mushroom throws a bug up (%.1f)" % top)
	if game.yard.frozen():
		p.position = Vector3(-46, 0, 14)
		p.fall = 0.0
		await frames(60)
		check(p.position.distance_to(Vector3(-46, 0, 14)) < 1.0, "the frozen pond holds a bug")
		return
	# Bugs can't stay in the pond.
	p.position = Vector3(-46, 7.0, 14)
	p.knock = Vector3.ZERO
	p.position.x += 3.0
	await frames(200)
	check(game.yard.shore(p.position) == Vector3.ZERO, "the pond throws a bug back to the shore")


## Each boss brings its season, and every season's yard can be climbed.
func _seasons() -> void:
	var wanted := {"winter": "winter", "autumn": "autumn", "dog": "summer", "mower": "spring", "chicken": "spring"}
	for boss in wanted:
		game.next_boss = boss
		game.start_match([{"bug": "rhino", "shared": 0}])
		check(game.boss_id == boss and game.yard.season == wanted[boss], "%s comes in %s" % [boss, wanted[boss]])
		game.time_left = 9999.0
		game.event_timer = 9999.0
		game.camps.wait = 99999.0
		await frames(5)
		for e in game.enemies.duplicate():
			e.queue_free()
		game.enemies.clear()
		game.ambient_timer = 9999.0
		await _heights(game.players[0])
	game.next_boss = ""


## First person is picked on the select screen and can be changed when paused.
func _views() -> void:
	game.to_select(false)
	await frames(2)
	await _tap(0, "basic")
	check(game.pads[0].first_person and not game.pads[1].first_person, "each player picks their own view")
	game.start_match([{"bug": "mantis", "shared": 0}, {"bug": "rhino", "shared": 0}])
	for e in game.enemies.duplicate():
		e.queue_free()
	game.enemies.clear()
	game.ambient_timer = 999.0
	game.wave_timer = 999.0
	var p = game.players[0]
	var other = game.players[1]
	await frames(5)
	check(p.paws != null and other.paws == null, "first person shows your own legs")
	check(p.camera.position.distance_to(p.position) < 2.5 and other.camera.position.distance_to(other.position) > 5.0, "the camera sits at the eyes")
	var body: Node = p.model.find_children("*", "GeometryInstance3D", true, false)[0]
	check(p.camera.cull_mask & body.layers == 0 and other.camera.cull_mask & body.layers != 0, "only others see your body")
	var leg: Node = p.paws.find_children("*", "GeometryInstance3D", true, false)[0]
	check(p.camera.cull_mask & leg.layers != 0 and other.camera.cull_mask & leg.layers == 0, "only you see your legs")
	p.yaw = 1.0
	game.pads[0].scripted_move = Vector2(1, 0)
	await frames(40)
	check(absf(angle_difference(p.facing, 1.0)) < 0.1, "a bug sidesteps in first person")
	game.pads[0].scripted_move = Vector2.ZERO
	p.invulnerable = 0.0
	p.take_damage(99999.0, p.position, "air", null)
	await frames(3)
	check(p.downed and p.paws == null, "being down is shown from outside")
	p.revive(1.0)
	await frames(3)
	check(p.paws != null, "and back to first person after")
	# Biters rear up first, which leaves time to get away.
	var foe = game.spawn_enemy("worker", p.position + Vector3(0, 0, 1.3))
	foe.bite_timer = 0.0
	p.invulnerable = 0.0
	p.hp = p.max_hp
	await frames(6)
	check(foe.winding_up() and p.hp == p.max_hp, "a biter draws back before it hurts")
	await frames(40)
	check(p.hp < p.max_hp, "staying put gets you bitten")
	foe.bite_timer = 0.0
	p.hp = p.max_hp
	await frames(6)
	p.position += Vector3(0, 0, -4)
	p.invulnerable = 0.0
	await frames(25)
	check(p.hp == p.max_hp, "stepping away in time gets you out of it")
	foe.queue_free()
	game.enemies.erase(foe)
	game.pads[0].first_person = false
	await frames(3)
	check(p.paws == null and body.layers == 1, "back to third person")
	game.to_title()
	await frames(2)


## Computer teammates share one screen with the human and pull their weight.
func _teammates() -> void:
	var everyone: Array = game.pads
	game.pads = everyone.slice(0, 1)  # the rest have gone home
	game.to_select(false)
	await frames(2)
	game.helpers = 0
	await _tap(0, "ult")
	check(game.helpers == 1 and game.helper_picks().size() == 1, "a button on the select screen adds a teammate")
	game.helpers = 3
	game.menus.picks[0].bug = "mantis"
	var mates: Array = game.helper_picks()
	var roles := {}
	for mate in mates:
		roles[Data.BUGS[mate.bug].role] = true
	check(mates.size() == 4 - game.pads.size() and roles.size() == mates.size(), "teammates bring different roles")
	var pick: Dictionary = game.menus.picks[0]
	await _tap(0, "confirm")
	await _tap(0, "confirm")
	check(pick.step == 2 and not pick.ready, "player 1 goes on to pick the teammates")
	var was: String = game.helper_picks()[0].bug
	await _tap(0, "right")
	var now: String = game.helper_picks()[0].bug
	check(now != was, "a teammate's bug can be changed")
	await _tap(0, "confirm")
	await _tap(0, "down")
	check(pick.step == 3 and game.helper_picks()[0].bug == now, "picking the next one leaves the first alone")
	await _tap(0, "back")
	check(pick.step == 2, "back returns to the teammate before")
	game.helpers = 0
	await _tap(0, "left")
	check(pick.step == 1, "no teammates, nothing to pick")
	game.helpers = 3
	game.next_boss = "chicken"
	for i in 4:
		await _tap(0, "confirm")
	check(game.state != "select" and game.players.size() == 4 and game.players[1].bug_id == now, "the match starts with the teammates picked")
	game.helper_choice = ["", "", ""]
	await _combos()
	game.next_boss = "dog"
	game.start_match([{"bug": "mantis", "shared": 0}, {"bug": "ladybug", "shared": 0, "cpu": true}, {"bug": "stag", "shared": 1, "cpu": true}, {"bug": "firefly", "shared": 0, "cpu": true}])
	check(game.players[0].camera != null and game.players.slice(1).all(func(m) -> bool: return m.camera == null), "one human gets the whole screen")
	game.event_timer = 999.0
	game.wave_timer = 999.0
	game.ambient_timer = 999.0
	for e in game.enemies.duplicate():
		e.queue_free()
	game.enemies.clear()
	var me = game.players[0]
	me.position = Vector3(18, 0, 0)
	await frames(420)
	for mate in game.players.slice(1):
		check(mate.position.distance_to(me.position) < 12.0, mate.bug_id + " keeps up with its human")
	for i in 3:
		game.spawn_enemy("grub", me.position + Vector3(6, 0, i * 2 - 2))
	await frames(600)
	check(not game.enemies.any(func(e) -> bool: return e.id == "grub"), "teammates deal with bugs nearby")
	me.take_damage(99999.0, me.position, "air", null)
	check(me.downed, "the human goes down")
	await frames(330)
	check(not me.downed, "a teammate gets them back up")
	Fx.warn_circle(game.world, game.players[2].position, 4.0, 2.0)
	var spot: Vector3 = game.players[2].position
	await frames(110)
	check(game.players[2].position.distance_to(spot) > 3.0, "a teammate steps out of a marked spot")
	game.start_boss()
	var full: float = game.boss.hp
	for step in 1500:
		me.hp = me.max_hp
		await physics_frame
	check(game.boss.hp < full * 0.97, "teammates hurt the boss (%d%% left)" % int(100.0 * game.boss.hp / full))
	game.helpers = 0
	game.next_boss = ""
	game.pads = everyone
	game.to_title()
	await frames(2)


## Each front liner and healer combo goes off, and does what its card says.
func _combos() -> void:
	game.next_boss = ""
	var winters := 0
	for i in 4000:
		winters += int(game._pick_boss() == "winter")
	check(absf(winters / 4000.0 - 0.25) < 0.04, "winter comes a quarter of the time (%d in 4000)" % winters)
	game.next_boss = "dog"
	var book := {
		"mantis": {"spin": ["basic", "basic", 0], "flurry": ["countered", 0], "wave": ["dodge", 0], "finale": [0, "basic", 3], "dive": ["jump", 0]},
		"stag": {"longgrab": ["basic", 0], "explode": [0, 1], "avalanche": [1, 3]},
		"bombardier": {"puddle": ["basic", "basic", "basic", "basic", "basic", "basic", 0], "super": [1, 0], "boilover": [0, 3]},
		"ladybug": {"pulse": ["basic", 0], "burst": ["basic", "basic", 1], "dew": [1, 0], "luckyday": [0, 3], "rescue": ["dodge", 0]},
		"honeybee": {"pulse": ["basic", 0], "trap": [1, 0]},
		"luna": {"pulse": ["basic", 0], "storm": [1, 0]},
	}
	for id in book:
		game.start_match([{"bug": id, "shared": 0}, {"bug": "rhino", "shared": 0, "cpu": true}])
		game.event_timer = 999.0
		game.wave_timer = 999.0
		game.ambient_timer = 999.0
		var p = game.players[0]
		var friend = game.players[1]
		p.combos_known = 5
		check(p.combo_cards().size() == book[id].size(), id + " has a card for each combo")
		for name in book[id]:
			for e in game.enemies.duplicate():
				e.queue_free()
			game.enemies.clear()
			p.position = Vector3(18, 0, 0)
			p.yaw = 0.0
			p.facing = 0.0
			friend.position = p.position + Vector3(3, 0, 2)
			p.invulnerable = 99.0
			friend.invulnerable = 99.0
			friend.hp = friend.max_hp * 0.3
			var far = game.spawn_enemy("grub", p.position + Vector3(0, 0, -11 if name == "wave" else -2.5))
			far.hp = 9000.0
			far.max_hp = 9000.0
			p.chain.clear()
			p.dash_data = {}
			p.flurry = 0
			p.held_enemy = null
			p.heat = 0.0
			p.overheated = false
			await frames(2)
			p.ult_charge = 1.0
			var made: int = p.score.combos
			for step in book[id][name]:
				p.cooldowns = [0.0, 0.0, 0.0, 0.0]
				if step is int:
					check(p.try_ability(step), "%s: %s can be cast" % [id, name])
				elif step == "basic":
					p._basic()
				elif step == "jump":
					p._jump()
				elif step == "dodge":
					p._dodge(Vector3.ZERO)
				else:
					p.chain.append({"what": step, "time": 3.0})
				await frames(25 if step is int and id in ["bombardier", "stag"] else 3)
			check(p.score.combos == made + 1, "%s: %s counts as one combo" % [id, name])
			if name == "luckyday":
				check(friend.shield_time > 2.0, "a lucky day shields friends")
			await frames(90)
			if name in ["wave", "burst", "finale", "dive", "avalanche", "boilover", "trap"]:
				check(far.hp < 9000.0, "%s hurts" % name)
	game.next_boss = ""
	game.to_title()


## Every season has both layers of its music, in step, going round for ever.
func _music() -> void:
	for boss in Data.BOSSES:
		var season: String = Data.BOSSES[boss].season
		var calm: AudioStreamWAV = load("res://music/%s_calm.res" % season)
		var battle: AudioStreamWAV = load("res://music/%s_battle.res" % season)
		for layer in [calm, battle]:
			check(layer.loop_mode == AudioStreamWAV.LOOP_FORWARD and layer.loop_begin > 0, season + " music loops")
			# A loop that ends on the very last sample clicks.
			check(float(layer.loop_end) / layer.mix_rate < layer.get_length() - 0.05, season + " music goes on a little past the loop")
		check(calm.loop_begin == battle.loop_begin and calm.loop_end == battle.loop_end, season + " layers stay in step")
	game.next_boss = "winter"
	game.start_match([{"bug": "mantis", "shared": 0}])
	await create_timer(1.5).timeout
	check(game.music.season == "winter" and game.music.battle == 0.0, "the bells ring while gathering in winter")
	game.start_boss()
	await create_timer(1.5).timeout
	check(game.music.season == "winter", "the bells go on for the winter boss")
	check(game.music.battle > 0.5, "the battle layer comes in for the boss")
	game.to_title()
	game.music.play("winter")
	await create_timer(1.5).timeout
	check(game.music.season == "snowfall", "the winter title plays the waltz")
	game.next_boss = ""


## A guardian needs the whole team, and its bonus lasts into the boss fight.
func _camps() -> void:
	game.next_boss = "dog"
	for zone in Data.CAMPS:
		game.start_match([{"bug": "mantis", "shared": 0}, {"bug": "rhino", "shared": 0}])
		game.event_timer = 999.0
		game.wave_timer = 999.0
		game.ambient_timer = 999.0
		for e in game.enemies.duplicate():
			e.queue_free()
		game.enemies.clear()
		game.camps.pitch(zone)
		var beast = game.camps.guardian
		var one = game.players[0]
		var two = game.players[1]
		check(beast.camp == Data.CAMPS[zone], "a camp opens at " + zone)
		check(game.yard.ground(beast.home) < 0.1, "the camp at %s is on the ground" % zone)
		for e in game.enemies.duplicate():
			if e != beast:
				e.queue_free()
		game.enemies = [beast]
		two.position = beast.home + Vector3(60, 0, 0) * (-1.0 if beast.home.x > 0.0 else 1.0)
		one.position = game.yard.push_out(beast.home + Vector3(0, 0, 6), 1.0, false)
		await frames(3)
		var was: float = beast.hp
		beast.take_hit(100.0, one)
		var alone: float = was - beast.hp
		two.position = game.yard.push_out(beast.home + Vector3(3, 0, 6), 1.0, false)
		await frames(2)
		was = beast.hp
		beast.take_hit(100.0, one)
		var both: float = was - beast.hp
		check(alone > 80.0 and both < alone * 0.6, "%s: one bug can take it alone, two meet a tougher one (%.0f, then %.0f)" % [zone, alone, both])
		one.position = beast.home + Vector3(0, 0, beast.RING + 4.0) * (-1.0 if beast.home.z > 0.0 else 1.0)  # away from the fence
		two.position = one.position
		await frames(2)
		was = beast.hp
		beast.take_hit(100.0, one)
		check(was - beast.hp < both * 0.3, "%s: hits from outside the ring hardly count" % zone)
		one.position = game.yard.push_out(beast.home + Vector3(0, 0, 6), 1.0, false)
		two.position = game.yard.push_out(beast.home + Vector3(3, 0, 6), 1.0, false)
		var hurt := 0.0
		for i in 600:
			var before: float = one.hp + two.hp
			await physics_frame
			hurt += maxf(0.0, before - one.hp - two.hp)
			one.hp = one.max_hp
			two.hp = two.max_hp
		check(beast.attacks >= 4 and hurt > 20.0, "%s: the guardian fights back (%d attacks, %.0f hurt)" % [zone, beast.attacks, hurt])
		check(Vector2(beast.position.x - beast.home.x, beast.position.z - beast.home.z).length() < beast.RING, "the guardian stays in its ring")
		var boon: String = beast.camp.boon
		var old := [one.power_scale(), one.max_hp, one.move_speed(), one.cooldown_scale()]
		beast.take_hit(1000000.0, one)
		await frames(3)
		check(game.boons == [boon] and game.camps.guardian == null, "%s gives %s" % [zone, boon])
		var now := [one.power_scale(), one.max_hp, one.move_speed(), one.cooldown_scale()]
		match boon:
			"might":
				check(now[0] > old[0], "might makes hits harder")
			"hearty":
				check(now[1] > old[1], "hearty gives health")
			"swift":
				check(now[2] > old[2], "swift makes bugs faster")
			"focus":
				check(now[3] < old[3], "focus shortens cooldowns")
		game.start_boss()
		check(game.boons == [boon], "the bonus is kept for the boss")
	# Each camp is a new one, until the team has them all.
	game.start_match([{"bug": "mantis", "shared": 0}])
	game.camps.wait = 0.0
	await frames(3)
	check(is_instance_valid(game.camps.guardian), "a camp turns up by itself")
	for i in Data.CAMPS.size():
		if not is_instance_valid(game.camps.guardian):
			game.camps.pitch()
		game.camps.guardian.take_hit(10000000.0, game.players[0])
	check(game.boons.size() == Data.BOONS.size(), "every camp gives a different bonus")
	# The Firefly's mark.
	game.start_match([{"bug": "firefly", "shared": 0}, {"bug": "mantis", "shared": 0}])
	for e in game.enemies.duplicate():
		e.queue_free()
	game.enemies.clear()
	var fly = game.players[0]
	var target = game.spawn_enemy("grub", fly.position + Vector3(0, 0, -5))
	target.max_hp = 9999.0
	target.hp = 9999.0
	target.stun(99.0)
	fly.facing = 0.0
	await frames(2)
	target.take_hit(100.0, game.players[1])
	check(is_equal_approx(target.hp, 9899.0), "a plain hit")
	check(fly.try_ability(0), "Glow Mark finds the enemy")
	await frames(2)
	target.take_hit(100.0, game.players[1])
	check(is_equal_approx(target.hp, 9749.0), "a marked enemy takes 50% more from a friend")
	check(target._beam != null and game.goals().any(func(goal: Dictionary) -> bool: return goal.name == "Marked!"), "a marked enemy is a beacon for everyone")
	target.mark_time = 0.01
	await frames(5)
	check(target._mark_ring == null and not target.beacon, "the beacon goes out again")
	game.next_boss = ""


func _events() -> void:
	game.next_boss = "dog"
	var seen := {}
	game.events._bag.clear()
	for i in Data.EVENTS.size():
		seen[game.events.pick()] = true
	check(seen.size() == Data.EVENTS.size(), "no event comes back before all the others have been")
	for kind in Data.EVENTS:
		game.start_match([{"bug": "mantis", "shared": 0}, {"bug": "rhino", "shared": 0}])
		game.event_timer = 999.0
		game.camps.wait = 999.0
		var p = game.players[0]
		var old := [p.power_scale(), game.loot.size(), game.buried.size(), p.xp]
		game.start_event(kind)
		check(game.events.kind == (kind if Data.EVENTS[kind].seconds > 0.0 else ""), kind + " starts")
		match kind:
			"giant":
				check(p.power_scale() > old[0] * 1.4, "giants hit harder")
			"treasure":
				check(game.buried.size() > old[2] + 8, "treasure is buried")
			"lesson":
				p.gain_xp(10)
				check(p.xp == old[3] + 20, "experience counts double")
			"tiny":
				check(p.motion.size.x < 0.7, "tiny bugs are tiny")
			"parade":
				check(game.events._things.size() > 8, "ants march")
				var ant = game.events._things[0]
				var was: Vector3 = ant.position
				await frames(60)
				check(ant.position.distance_to(was) > 1.5, "an ant parade moves")
				ant.take_hit(9999.0, p)
				check(game.loot.size() > old[1], "a marching ant drops its prize")
			"sprinkler":
				var head: Node3D = game.events._things[0]
				p.position = head.position + Vector3(8, 1.5, 0)
				for i in 150:
					p.position = head.position + Vector3(8, 1.5, 0)
					p.fall = 0.0
					await physics_frame
				check(game.events._hops.get(p, 0) > 0, "jumping a jet counts")
			"wisps":
				p.ult_charge = 0.0
				p.position = game.events._things[0].position - Vector3(0, 1.2, 0)
				await frames(3)
				check(p.ult_charge > 0.1, "a wisp charges the ultimate")
			"bird":
				game.events._strike(Vector3(30, 0, 0))
				check(game.loot.size() > old[1], "a missed peck leaves something")
			"bounty":
				var outlaw = game.events._things[0]
				check(not game.goals().is_empty() and outlaw.max_hp > 500.0, "an outlaw is pointed out")
				outlaw.take_hit(99999.0, p)
				await frames(3)
				check(game.loot.size() > old[1] + 2, "catching the outlaw pays")
			"hill":
				var before_it: float = p.power_bonus + p.haste_bonus + p.health_bonus + p.speed_bonus
				for i in 330:
					p.position = game.events.goal.at
					p.hp = p.max_hp
					await physics_frame
				check(p.power_bonus + p.haste_bonus + p.health_bonus + p.speed_bonus > before_it, "holding the hill pays")
			"springy":
				await frames(3)
				await _tap(0, "jump")
				var top := 0.0
				for i in 60:
					await physics_frame
					top = maxf(top, p.position.y)
				check(top > 5.5, "a springy lawn throws bugs up (%.1f)" % top)
			"race":
				p.position = game.events.goal.at
				await frames(3)
				check(game.events.arrived == [p] and p.charms.size() + game.loot.size() > old[1], "the first one there wins")
			"jackpot":
				for e in game.enemies.duplicate():
					if e.id == "pod":
						e.take_hit(9999.0, p)
						break
				check(game.loot.slice(old[1]).all(func(item: Dictionary) -> bool: return item.kind == game.events.stat), "a jackpot drops one stat")
		game.events.left = minf(game.events.left, 8.0)
		for i in 600:
			p.hp = p.max_hp
			game.players[1].hp = game.players[1].max_hp
			await physics_frame
		check(game.events.kind == "", kind + " ends")
		check(p.motion.size == Vector3.ONE, kind + " leaves bugs their own size")
		check(game.events._things.is_empty(), kind + " tidies up")
		if kind == "fruit":
			check(game.loot.size() > old[1] or p.score.loot > 0, "falling fruit leaves loot")
	game.next_boss = ""


## Tough things break, and break sooner with more of their stat.
func _breakables(p) -> void:
	for kind in Data.PROPS:
		var prop = game.spawn_enemy(kind, Vector3(0, 0, -12), -1)
		await frames(1)
		var before: int = game.loot.size()
		prop.take_hit(5000.0, p)
		check(not prop.alive() and game.loot.size() == before + (3 if Data.PROPS[kind].has("stat") else 1), kind + " breaks and drops loot")
		await frames(1)
	var hits := []
	for share in [0.0, 1.0]:
		p.power_bonus = 0.6 * share
		var prop = game.spawn_enemy("log", Vector3(0, 0, -12), -1)
		var count := 0
		while prop.alive():
			prop.take_hit(18.0 * p.power_scale(), p)
			count += 1
		hits.append(count)
		await frames(1)
	p.power_bonus = 0.0
	print("hits to break a log: ", hits[0], " with no Power, ", hits[1], " with full Power")
	check(hits[0] < 40, "a tough thing can still be broken without the stat")
	check(hits[0] >= hits[1] * 4, "tough things break sooner with the right stat")


## Charms change moves, and three parts build a weapon.
func _gear(p) -> void:
	var Gear = load("res://scripts/gear.gd")
	p.position = Vector3(0, 0, 4)
	p.yaw = 0.0
	p.facing = 0.0
	p.knock = Vector3.ZERO
	p.charms = []
	p.ability_list = p.plain_abilities
	p.parts = {}
	p.weapon = ""
	game.parts_timer = 9999.0
	game.heights_timer = 9999.0
	# Every weapon part starts out in the yard, in the open or inside something.
	for item in game.loot.duplicate():
		item.node.queue_free()
	game.loot.clear()
	for e in game.enemies:
		e.queue_free()
	game.enemies.clear()
	for zone in game.ZONES:
		if zone.has("small"):
			game._stock(zone, 1, 1)
	game._stock_parts()
	for e in game.enemies.duplicate():
		if e.info.has("stat"):
			e.take_hit(100000.0, p)
	var kinds: Array = game.loot.map(func(item: Dictionary) -> String: return item.kind)
	for weapon in Gear.WEAPONS:
		for number in 3:
			check(kinds.has("%s %d" % [weapon, number]), "%s part %d is in the yard" % [weapon, number])
	for item in game.loot.duplicate():
		item.node.queue_free()
	game.loot.clear()
	for e in game.enemies:
		e.queue_free()
	game.enemies.clear()
	await frames(2)

	for kind in Gear.CHARMS:
		game._drop_loot(p.position, kind, "charm")
		await frames(2)
		check(p.charms.has(kind), "picks up the charm " + kind)
	game._drop_loot(p.position, "lens", "charm")
	await frames(2)
	check(game.loot.size() == 1, "a charm it already has is left for friends")
	game.loot[0].node.queue_free()
	game.loot.clear()
	check(p.ability_list[0].reach > Data.BUGS.mantis.abilities[0].reach * 1.2, "the lens makes moves reach further")
	check(p.ability_list[1].dur > Data.BUGS.mantis.abilities[1].dur * 1.4, "amber makes moves last longer")
	game._drop_loot(p.position + Vector3(7, 0, 0), "cap")
	await frames(60)
	check(game.loot.is_empty(), "the lodestone pulls pickups in")

	# Jump, and jump again in the air.
	await _tap(0, "jump")
	await frames(18)
	await _tap(0, "jump")
	var top := 0.0
	for i in 60:
		await physics_frame
		top = maxf(top, p.position.y)
	check(top > 3.6, "the spring seed gives a second jump (%.1f)" % top)
	await frames(40)
	var dummy = game.spawn_enemy("grub", p.position + Vector3(0, 0, -2.0))
	dummy.max_hp = 100000.0
	dummy.hp = dummy.max_hp
	dummy.stun(99.0)
	var hurt := func(act: Callable) -> float:
		var was: float = dummy.hp
		act.call()
		return was - dummy.hp
	var hits := []
	for i in 4:
		hits.append(hurt.call(p._basic))
	check(hits[3] > hits[0] * 1.5, "the fourth basic attack explodes")
	check(hurt.call(func() -> void: p._dodge(Vector3.ZERO)) > 0.0, "a dodge shocks what is close")
	await frames(30)
	p.invulnerable = 0.0
	check(hurt.call(func() -> void: p.take_damage(5.0, dummy.position, "ground", dummy)) > 0.0, "thorns hurt the attacker")
	p.hp = 20.0
	dummy.take_hit(200.0, p)
	check(p.hp > 20.0, "the fang heals from hits")
	p.hp = p.max_hp
	for i in 3:
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		p.charm_count.moves = i
		p.counter_time = 0.0
		p.try_ability(1)
	check(p.cooldowns[1] < 1.0, "the third move echoes")
	p.counter_time = 0.0

	for weapon in Gear.WEAPONS:
		p.weapon = ""
		p.parts = {}
		for number in 3:
			check(p.weapon == "", "no weapon before the last part")
			game._drop_loot(p.position, "%s %d" % [weapon, number], "part")
			await frames(2)
		check(p.weapon == weapon, "three parts build the " + weapon)
		dummy.position = p.position + Vector3(0, 0, -8)
		p.yaw = 0.0
		var was: float = dummy.hp
		await _tap(0, "weapon")
		await frames(40)
		check(was - dummy.hp > 200.0 and p.weapon_wait > 5.0, weapon + " hits hard, then needs a rest")
		p.weapon_model.queue_free()
		p.weapon_model = null
	p.charms = []
	p.weapon = ""
	p.parts = {}
	p.ability_list = p.plain_abilities
	dummy.queue_free()
	game.enemies.clear()


## The bugs of each area live there, and act the way they should.
func _locals(p) -> void:
	p.hp = p.max_hp
	p.position = Vector3(0, 0, 4)
	p.knock = Vector3.ZERO
	p.invulnerable = 0.0
	for zone in game.ZONES:
		for kind in zone.bugs:
			check(Data.MINIONS.has(kind), "no such bug: " + kind)
	# An antlion stays buried until someone comes near, then pounces.
	var lion = game.spawn_enemy("antlion", Vector3(0, 0, -6))
	await frames(40)
	check(lion._buried and lion.position.distance_to(Vector3(0, 0, -6)) < 0.1, "an antlion waits buried")
	p.position = Vector3(0, 0, -1.5)
	await frames(50)
	check(not lion._buried and lion.position.distance_to(p.position) < 3.5, "an antlion bursts out and pounces")
	lion.queue_free()
	game.enemies.erase(lion)
	# One hurt ant calls the others from further than they can see.
	p.position = Vector3(0, 0, 14)
	var ants := []
	for i in 3:
		ants.append(game.spawn_enemy("soldier", Vector3(i * 2.0 - 2.0, 0, -3)))
	await frames(5)
	ants[0].take_hit(1.0, p)
	await frames(120)
	for ant in ants:
		check(ant.position.z > 1.0, "ants come to help each other")
		ant.queue_free()
	game.ambient_timer = 999.0  # no strangers, nor any left over from earlier
	game.wave_timer = 999.0
	for other in game.world.get_children():
		if "roused" in other:
			other.queue_free()
	game.enemies.clear()
	await frames(2)
	# A bumblebee minds its own business until it is hit.
	var bee = game.spawn_enemy("bumble", p.position + Vector3(0, 0, -5))
	p.hp = p.max_hp
	await frames(90)
	check(p.hp == p.max_hp and bee.roused <= 0.0, "a bumblebee leaves bugs alone (health %.1f of %.1f, roused %.1f)" % [p.hp, p.max_hp, bee.roused])
	bee.take_hit(1.0, p)
	check(bee.roused > 0.0, "a hit bumblebee fights back")
	bee.queue_free()
	# A stinkbug leaves a cloud behind.
	var stinker = game.spawn_enemy("stinkbug", p.position + Vector3(0, 0, -1.5))
	await frames(2)
	p.hp = p.max_hp
	p.invulnerable = 0.0
	stinker.take_hit(100000.0, p)
	await frames(60)
	check(p.hp < p.max_hp, "a stinkbug's cloud stings")
	p.hp = p.max_hp
	# A water strider crosses the pond; an aphid can't.
	check(game.yard.push_out(Vector3(-48, 0, 14), 0.5, true) == Vector3(-48, 0, 14), "swimmers can cross the pond")
	check(game.yard.push_out(Vector3(-47, 0, 14), 0.5, false) != Vector3(-47, 0, 14), "others go round it")
	game.enemies.clear()


## Every sound the code names exists, and every sound made is used somewhere.
func _sounds() -> void:
	var book: Dictionary = load("res://tools/sound_book.gd").BOOK
	var code := ""
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd"):
			code += FileAccess.get_file_as_string("res://scripts/" + file)
	for name in book:
		check(game.sfx.has(name), "sound file missing: " + name)
		var ending: String = name.get_slice("_", 1) if name.contains("_") else name
		check(code.contains("\"%s\"" % name) or code.contains("\"_%s\"" % ending), "sound never used: " + name)
	var calls := RegEx.create_from_string("sfx\\.play\\(\"(\\w+)\"")
	for found in calls.search_all(code):
		check(book.has(found.get_string(1)), "no such sound: " + found.get_string(1))


func _menus() -> void:
	# Title settings: a 1 minute match and three difficulties.
	game.menus.cursor = 2
	await _tap(0, "right")
	await _tap(0, "right")
	check(game.prep_seconds == 60, "gathering time can be 1 minute (got %d)" % game.prep_seconds)
	await _tap(0, "left")
	await _tap(0, "left")
	game.menus.cursor = 3
	await _tap(0, "right")
	check(game.difficulty == "hard", "difficulty can be changed")
	await _tap(0, "left")
	game.menus.cursor = 0

	# Menus by controller: title -> select -> everyone ready -> match.
	await _tap(0, "confirm")
	check(game.state == "select", "Play opens character select")
	var first: String = game.menus.picks[0].bug
	await _tap(0, "right")
	check(game.menus.picks[0].bug != first, "right picks another bug")
	await _tap(0, "next")
	check(game.menus.picks[0].look == 1, "RB reads the next move")
	await _tap(0, "confirm")
	check(game.menus.picks[0].step == 1 and not game.menus.picks[0].ready, "choosing a bug leads to the extra move")
	await _tap(0, "right")
	check(game.menus.picks[0].shared == 1, "right picks another extra move")
	await _tap(0, "back")
	check(game.state == "select" and game.menus.picks[0].step == 0, "B goes back to the bugs")
	for i in 4:
		await _tap(i, "confirm")
		await _tap(i, "confirm")
	check(game.players.size() == 4 and game.players[0].ability_list[2].name == Data.SHARED[1].name, "the extra move comes into the match")
	check(game.state == "prep", "match starts when all are ready")
	check(game.players.size() == 4, "four bugs spawn")

	await _tap(0, "start")
	check(paused, "Start pauses")
	await _tap(0, "back")
	check(not paused, "B resumes")


func _bugs() -> void:
	# Every bug uses every ability with enemies and friends around it.
	for id in Data.BUG_ORDER:
		for shared in (3 if id == "mantis" else 1):
			await _try_bug(id, shared)
	await _ult_on_dying_enemy()
	await _overheat()


## A bombardier held on the trigger has to stop and cool, except in its ultimate.
func _overheat() -> void:
	game.start_match([{"bug": "bombardier", "shared": 0}])
	var p = game.players[0]
	game.intro_time = 0.0
	game.pads[0].scripted = {"basic": true}
	var hot := 0
	for step in 300:
		await physics_frame
		if p.overheated:
			hot = step
			break
	check(hot > 120, "the tail overheats after %d steps of firing" % hot)
	await frames(130)
	check(not p.overheated, "and fires again once cool")
	p.ult_charge = 1.0
	check(p.try_ability(3), "Boiling Point can be used")
	await frames(300)
	check(p.heat == 0.0, "Boiling Point never overheats")
	game.pads[0].scripted = {}


## The target dying partway through an ultimate must not leave the bug stuck.
func _ult_on_dying_enemy() -> void:
	game.start_match([{"bug": "mantis", "shared": 0}])
	var p = game.players[0]
	for e in game.enemies.duplicate():
		e.queue_free()
	game.enemies.clear()
	p.position = Vector3(0, 0, 4)
	var enemy = game.spawn_enemy("aphid", Vector3(0, 0, 1.5))
	await frames(2)
	p.ult_charge = 0.5
	check(not p.try_ability(3), "the ultimate needs a full bar")
	p.score.damage += 5000.0
	await frames(2)
	check(p.ult_charge > 0.5, "dealing damage charges the ultimate")
	p.ult_charge = 1.0
	check(p.try_ability(3), "mantis can use Thousand Cuts on an aphid")
	await frames(120)
	check(not is_instance_valid(enemy), "the aphid dies during Thousand Cuts")
	check(p.flurry == 0, "Thousand Cuts ends when its target dies (left: %d)" % p.flurry)
	check(p.try_ability(0), "abilities work again after Thousand Cuts")


func _bosses() -> void:
	# The web holds each boss in place.
	for boss_id in Data.BOSS_ORDER:
		game.start_match([{"bug": "spider", "shared": 0}])
		game.boss_id = boss_id
		game.start_boss()
		game.intro_time = 0.0
		var spider = game.players[0]
		spider.position = game.boss.position + Vector3(0, 0, 12)
		await frames(2)
		spider.ult_charge = 1.0
		check(spider.try_ability(3), "spider can use Web Trap on " + boss_id)
		await frames(30)
		var held: Vector3 = game.boss.position
		game.boss.attack_count = 1 if boss_id in ["dog", "mower"] else 2
		game.boss.attack_timer = 0.1
		spider.position += Vector3(10, 0, 0)
		for step in 240:
			spider.hp = spider.max_hp
			await physics_frame
		check(game.boss.position.distance_to(held) < 0.5, "Web Trap holds " + boss_id)

	# Each difficulty is tougher than the one before.
	var easier := [0.0, 0.0]
	for mode in Data.DIFFICULTY_ORDER:
		game.difficulty = mode
		game.start_match([{"bug": "mantis", "shared": 0}])
		game.boss_id = "winter"
		game.start_boss()
		print(mode, ": health ", game.boss.max_hp, ", hit ", game.boss.power)
		check(game.boss.max_hp > easier[0] and game.boss.power > easier[1], mode + " is harder than the one below")
		easier = [game.boss.max_hp, game.boss.power]
	game.difficulty = "medium"

	# More players means a tougher, harder hitting, busier boss.
	var last := [0.0, 0.0, 2.0]
	for count in [1, 2, 3, 4]:
		var picks_n := []
		for i in count:
			picks_n.append({"bug": "mantis", "shared": 0})
		game.start_match(picks_n)
		game.boss_id = "winter"  # compare the same boss each time
		game.start_boss()
		var b = game.boss
		print(count, " players: health ", b.max_hp, ", hit ", b.power, ", wait x", b.haste)
		check(b.max_hp > last[0] and b.power > last[1] and b.haste < last[2], "the boss is harder with %d players" % count)
		last = [b.max_hp, b.power, b.haste]
	# Every boss gets through its attacks and can be beaten.
	for boss_id in Data.BOSS_ORDER:
		var picks := []
		for i in 4:
			picks.append({"bug": ["rhino", "mantis", "ladybug", "firefly"][i], "shared": 0, "ready": true})
		game.start_match(picks)
		game.boss_id = boss_id
		game.start_boss()
		for step in 1100:
			await physics_frame
			for p in game.players:
				p.hp = p.max_hp
		check(game.boss.attack_count >= 3, boss_id + " attacks")
		var full: float = game.boss.hp
		game.boss.vanish_time = 0.0
		game.boss.take_hit(100.0, game.players[1], true)
		check(game.boss.hp < full, boss_id + " takes damage")
		game.boss.overheat_time = 0.0
		game.boss.take_hit(1000000.0, game.players[1])
		await frames(300)
		check(game.state == "results" and game.won, boss_id + " can be beaten")
		check(game.results.size() == 4, boss_id + " shows four scores")

		# A front liner that just stands and attacks must not survive.
		game.start_match([{"bug": "mantis", "shared": 0}])
		game.boss_id = boss_id
		game.start_boss()
		var p = game.players[0]
		var spent := 0
		for step in 2400:
			if p.score.downs > 0:
				break
			p.position = game.boss.position + Vector3(0, 0, game.boss.radius + 1.0)
			if step % 30 == 0:
				p._basic()
			spent = step
			await physics_frame
		print(boss_id, ": standing still, a Mantis lasts ", spent / 60.0, " s")
		check(p.score.downs > 0, boss_id + " downs a Mantis that stands and trades")


func _rules() -> void:
	var two := [{"bug": "stag", "shared": 1, "ready": true}, {"bug": "bombardier", "shared": 2, "ready": true}]
	# Timer runs into the boss, and a wiped team loses.
	game.start_match(two)
	game.time_left = 0.1
	await frames(30)
	check(game.state == "boss" and game.boss != null, "the gathering timer starts the boss")
	var first: String = game.boss_id
	await frames(240)
	for p in game.players:
		p.invulnerable = 0.0
		p.shield_time = 0.0
		p.take_damage(100000.0, Vector3.ZERO, "any", null)
	await frames(240)
	check(game.state == "results" and not game.won, "a wiped team loses")
	game.start_match(two)
	check(game.boss_id != first, "the same boss never comes twice in a row")

	# Waves give power-ups that can be saved and used.
	game._spawn_wave()
	for e in game.enemies.duplicate():
		if e.wave > 0:
			e.take_hit(100000.0, game.players[0])
	await frames(3)
	check(game.players[1].powerups.size() == 1, "clearing a wave gives everyone a power-up")
	game.players[0].hp = 10.0
	game.players[0].powerups = ["nectar"]
	await _tap(0, "power")
	check(game.players[0].hp > 10.0, "a saved power-up can be used")

	# Buried loot and voice lines.
	var mounds: int = game.buried.size()
	game.players[0].position = game.buried[0].position
	game.players[0].powerups = []
	await frames(3)
	check(game.buried.size() < mounds and game.players[0].powerups.size() >= 1, "walking over a mound digs it up")
	game.voice_time = 0.0
	game.players[0].said.clear()
	game.players[0].say()
	check(game.players[0].subtitle != "", "a bug says a line with a subtitle")

	# Events and patches.
	var before: int = game.loot.size()
	game.start_event("rain")
	check(game.loot.size() > before, "nectar rain drops patches")
	game.start_event("golden")
	game.start_event("feast")
	var bug = game.players[0]
	var fast: float = bug.move_speed()
	bug.add_patch("wing")
	check(bug.move_speed() > fast, "speed patch makes a bug faster")
	await frames(60)

	# Reviving a friend during the boss fight.
	game.start_boss()
	await frames(240)
	game.boss.pending.clear()
	game.boss.attack_timer = 999.0
	var down = game.players[0]
	down.invulnerable = 0.0
	down.take_damage(100000.0, Vector3.ZERO, "any", null)
	game.players[1].position = down.position + Vector3(1.5, 0, 0)
	game.pads[1].scripted = {"interact": true}
	await frames(220)
	game.pads[1].scripted = {}
	check(not down.downed, "holding A revives a friend")

	# Tutorial lessons advance.
	game.to_title()
	await frames(2)
	game.start_match(two, true)
	game.pads[0].scripted_move = Vector2(0, -1)
	await frames(150)
	game.pads[0].scripted_move = Vector2.ZERO
	for action in ["basic", "jump", "dodge", "a1", "a2", "shared", "ult"]:
		await _tap(0, action)
		await frames(40)
	check(game.tutorial_step[0].step == 8, "tutorial lessons all complete (got %d)" % game.tutorial_step[0].step)

	# Three players get three views.
	game.start_match([two[0], two[1], two[0]])
	await frames(30)
	check(game.players.size() == 3, "three player split screen")


func _tap(index: int, action: String) -> void:
	game.pads[index].scripted = {action: true}
	await frames(2)
	game.pads[index].scripted = {}
	await frames(2)


func _try_bug(id: String, shared: int) -> void:
	game.start_match([{"bug": id, "shared": shared}, {"bug": "goliath", "shared": 0}])
	game.intro_time = 0.0
	var p = game.players[0]
	var friend = game.players[1]
	for slot in 4:
		for e in game.enemies.duplicate():
			e.queue_free()
		game.enemies.clear()
		p.position = Vector3(0, 0, 4)
		friend.position = Vector3(2.5, 0, 2)
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		p.ult_charge = 1.0
		p.hp = p.max_hp * 0.4
		friend.hp = friend.max_hp * 0.4
		var enemy = game.spawn_enemy("grub", Vector3(0, 0, 1.5))
		enemy.hp = 5000.0
		enemy.max_hp = 5000.0
		await frames(2)
		var ability: String = p.ability_list[slot].name
		check(p.try_ability(slot), "%s can use %s" % [id, ability])
		await frames(100)
		check(p.cooldowns[slot] > 0.0 if slot < 3 else p.ult_charge < 1.0, "%s: %s is used up" % [id, ability])
		await frames(320 if slot == 3 else 60)
	p.combos_known = 2
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	p._basic()
	p._basic()
	p.try_ability(0)
	p.try_ability(1)
	await frames(40)
	p.gain_xp(5000)
	check(p.level == 8, id + " levels up")
