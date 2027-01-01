extends SceneTree
## Saves pictures of the game for visual checks. Run (with a window) with:
##   godot --path . --script res://tests/screenshots.gd -- --out=C:/some/folder

const Data = preload("res://scripts/data.gd")
const Models = preload("res://scripts/models.gd")
const S = preload("res://scripts/shapes.gd")

var game
var out := "user://shots"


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
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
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
	S.box(stage, Vector3(200, 0.2, 200), Color(0.45, 0.55, 0.45), Vector3(0, -0.1, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 25, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.75, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.6
	stage.add_child(env)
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
