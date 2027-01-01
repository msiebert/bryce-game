extends SceneTree
## Saves pictures of the game for visual checks. Run (with a window) with:
##   godot --path . --script res://tests/screenshots.gd -- --out=C:/some/folder

const Data = preload("res://scripts/data.gd")
const Models = preload("res://scripts/models.gd")
const S = preload("res://scripts/shapes.gd")
const Atmosphere = preload("res://scripts/atmosphere.gd")

var game
var out := "user://shots"
var only := ""  # "ults" pictures just the ultimate animations


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(name: String) -> void:
	await frames(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("saved ", name)


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	if only == "ults":
		await _ults()
		quit()
		return
	await _lineup("bugs", Data.BUG_ORDER, 3, 3.4, func(id: String) -> Node3D: return Models.bug(id))
	var minions := Data.MINIONS.keys()
	await _lineup("minions", minions, 5, 2.6, func(id: String) -> Node3D: return Models.minion(id, Data.MINIONS[id].color, Data.MINIONS[id].size))
	await _lineup("bosses", Data.BOSS_ORDER, 4, 11.0, func(id: String) -> Node3D: return Models.boss(id))

	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	await shot("title")
	for i in 4:
		game.join(-2 - i)
	game.to_select(false)
	await frames(10)
	await shot("select")

	var picks := []
	for id in ["mantis", "rhino", "ladybug", "firefly"]:
		picks.append({"bug": id, "shared": 0, "ready": true})
	game.start_match(picks)
	await frames(90)
	await shot("gather_4p")
	game.start_match([picks[0]])
	await frames(60)
	await shot("gather_1p")
	# A look at each zone from above head height.
	var p = game.players[0]
	var spots := {"flowers": [Vector3(0, 0, -30), 0.0], "grass": [Vector3(24, 0, 0), -PI / 2], "sand": [Vector3(0, 0, 30), PI],
			"puddle": [Vector3(-24, 0, 6), PI / 2]}
	for zone in spots:
		p.position = spots[zone][0]
		p.yaw = spots[zone][1]
		p.facing = p.yaw
		p.snap_camera()
		await frames(20)
		await shot("zone_" + zone)
	p.position = Vector3(0, 0, -30)
	p.yaw = 0.0
	p.snap_camera()
	game._spawn_wave()
	game.start_event("rain")
	await frames(150)
	p.try_ability(0)
	await frames(8)
	await shot("combat")

	for id in Data.BOSS_ORDER:
		game.start_match(picks)
		game.boss_id = id
		game.start_boss()
		game.intro_time = 0.0
		game.boss.attack_timer = 0.3
		await frames(60)
		await shot("boss_" + id)
	game.boss.take_hit(9999999.0, game.players[0])
	await frames(320)
	await shot("results")

	game.to_title()
	game.start_match([picks[0], picks[1]], true)
	await frames(60)
	await shot("tutorial_2p")
	game._pause(game.pads[0])
	await frames(8)
	await shot("pause")
	quit()


## Each ultimate mid-animation, gathered into two contact sheets.
func _ults() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.join(-2)
	var sheet: Image
	var late := {"titan": 14, "flurry": 45, "nova": 16, "lucky": 34, "stampede": 22, "web": 70, "whirl": 60}
	for i in Data.BUG_ORDER.size():
		var id: String = Data.BUG_ORDER[i]
		game.start_match([{"bug": id, "shared": 0}])
		var p = game.players[0]
		for e in game.enemies.duplicate():
			e.queue_free()
		game.enemies.clear()
		game.banner("", 0.0)
		p.position = Vector3(0, 0, 6)
		p.snap_camera()
		var enemy = game.spawn_enemy("grub", Vector3(0, 0, 0))
		enemy.max_hp = 99999.0
		enemy.hp = 99999.0
		for k in 10:
			await physics_frame
		p.ult_charge = 1.0
		p.try_ability(3)
		for k in late.get(p.ability_list[3].kind, 60):
			await physics_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.save_png("%s/ult_%s.png" % [out, id])
		image.resize(533, 300)
		if i % 6 == 0:
			sheet = Image.create(1066, 900, false, image.get_format())
		sheet.blit_rect(image, Rect2i(0, 0, 533, 300), Vector2i((i % 2) * 533, ((i % 6) / 2) * 300))
		if i % 6 == 5:
			sheet.save_png("%s/ults_%d.png" % [out, i / 6 + 1])
			print("saved ults sheet ", i / 6 + 1)


## Models side by side on a plain floor.
func _lineup(name: String, ids: Array, columns: int, spacing: float, make: Callable) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var rows := int(ceil(ids.size() / float(columns)))
	var wide := columns
	# Bugs read best as one column per role.
	if name == "bugs":
		wide = 4
		rows = 3
	for i in ids.size():
		var model: Node3D = make.call(ids[i])
		var col := i % wide
		var line := i / wide
		if name == "bugs":
			col = i / 3
			line = i % 3
		model.position = Vector3((col - (wide - 1) / 2.0) * spacing, 0, (line - (rows - 1) / 2.0) * spacing * 1.05)
		model.rotation.y = PI - 0.6
		stage.add_child(model)
	S.dress(S.box(stage, Vector3(200, 0.2, 200), Color(0.45, 0.55, 0.45), Vector3(0, -0.1, 0)), "stone")
	stage.add_child(Atmosphere.new())
	var camera := Camera3D.new()
	camera.fov = 40.0
	stage.add_child(camera)
	var extent := maxf(wide * spacing, rows * spacing * 1.7)
	camera.position = Vector3(0, extent * 0.72, extent * 1.02)
	camera.look_at(Vector3(0, spacing * 0.15, 0))
	camera.current = true
	await frames(10)
	await shot(name)
	root.remove_child(stage)
	stage.free()
