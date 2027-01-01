extends SceneTree
## Plays through the game without a person. Run with:
##   godot --headless --path . --fixed-fps 60 --script res://tests/smoke.gd
## Add "-- --part=bugs", "bosses" or "rules" to run one part, e.g. side by side.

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
		await _menus()
		await _rules()
	game.queue_free()
	await frames(3)
	print("SMOKE TEST (", part, "): ", "PASS" if failures.is_empty() else "%d FAILURES" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _menus() -> void:
	# Menus by controller: title -> select -> everyone ready -> match.
	await _tap(0, "confirm")
	check(game.state == "select", "Play opens character select")
	for i in 4:
		await _tap(i, "confirm")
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


func _bosses() -> void:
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


func _rules() -> void:
	var two := [{"bug": "stag", "shared": 1, "ready": true}, {"bug": "hornet", "shared": 2, "ready": true}]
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
	check(game.buried.size() < mounds and game.players[0].powerups.size() == 1, "walking over a mound digs it up")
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
	for action in ["basic", "dodge", "a1", "a2", "shared", "ult"]:
		await _tap(0, action)
		await frames(40)
	check(game.tutorial_step[0].step == 7, "tutorial lessons all complete (got %d)" % game.tutorial_step[0].step)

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
		p.hp = p.max_hp * 0.4
		friend.hp = friend.max_hp * 0.4
		var enemy = game.spawn_enemy("grub", Vector3(0, 0, 1.5))
		enemy.hp = 5000.0
		enemy.max_hp = 5000.0
		await frames(2)
		var ability: String = p.ability_list[slot].name
		check(p.try_ability(slot), "%s can use %s" % [id, ability])
		await frames(100)
		check(p.cooldowns[slot] > 0.0, "%s: %s goes on cooldown" % [id, ability])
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
