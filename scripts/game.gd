extends Node3D
## Runs the match: title -> select -> gathering (or tutorial) -> boss -> results.

const Data = preload("res://scripts/data.gd")
const Pad = preload("res://scripts/pad.gd")
const Fx = preload("res://scripts/fx.gd")
const S = preload("res://scripts/shapes.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Menus = preload("res://scripts/menus.gd")
const Icons = preload("res://scripts/icons.gd")
const Hud = preload("res://scripts/hud.gd")
const Board = preload("res://scripts/board.gd")
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Boss = preload("res://scripts/boss.gd")
const Backyard = preload("res://scripts/backyard.gd")

const WAVE_EVERY := 55.0
const AMBIENT := 55
const PODS := 22
const EVENT_EVERY := 80.0

var state := "title"
var pads: Array = []
var players: Array = []
var enemies: Array = []
var boss = null
var boss_id := ""
var last_boss := ""
var sfx: Node
var menus: CanvasLayer
var world: Node3D
var screens: CanvasLayer
var overview: Camera3D
var yard: Node3D
var prep_seconds := 360
var difficulty := "medium"
var time_left := 0.0
var clock := 0.0
var wave := 0
var wave_timer := 20.0
var wave_left := 0
var ambient_timer := 0.0
var pod_timer := 0.0
var event_timer := 70.0
var banner_text := ""
var banner_time := 0.0
var voice_time := 0.0
var intro_time := 0.0
var end_time := -1.0
var won := false
var results: Array = []
var tutorial_pending := false
var tutorial_step := {}
var loot: Array = []
var buried: Array = []  # mounds in the sandbox hiding loot
var _orbit := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	preload("res://scripts/models.gd").warm_up(Data)
	sfx = Sfx.new()
	add_child(sfx)
	overview = Camera3D.new()
	overview.fov = 60.0
	add_child(overview)
	screens = CanvasLayer.new()
	screens.layer = 1
	add_child(screens)
	menus = Menus.new()
	menus.game = self
	add_child(menus)
	_new_world()
	to_title()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prep="):
			prep_seconds = int(arg.trim_prefix("--prep="))


func _new_world() -> void:
	if world:
		remove_child(world)
		world.queue_free()
	world = Node3D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	yard = Backyard.new()
	world.add_child(yard)
	players = []
	enemies = []
	loot = []
	buried = []
	boss = null
	banner_text = ""
	banner_time = 0.0
	end_time = -1.0


func _clear_screens() -> void:
	for child in screens.get_children():
		child.queue_free()
	get_viewport().disable_3d = false
	overview.current = true


# --- states ----------------------------------------------------------------

func to_title() -> void:
	get_tree().paused = false
	_clear_screens()
	_new_world()
	state = "title"
	menus.show_screen("title")


## Rebuilds the yard behind the title in the look just picked.
func restyle() -> void:
	_clear_screens()
	_new_world()


func to_select(tutorial: bool) -> void:
	get_tree().paused = false
	_clear_screens()
	_new_world()
	tutorial_pending = tutorial
	state = "select"
	menus.show_screen("select")


func try_start() -> void:
	if state != "select" or menus.picks.is_empty():
		return
	for pick in menus.picks:
		if not pick.ready:
			return
	start_match(menus.picks, tutorial_pending)


func start_match(picks: Array, tutorial := false) -> void:
	_clear_screens()
	_new_world()
	menus.show_screen("")
	state = "tutorial" if tutorial else "prep"
	for i in picks.size():
		var p = Player.new()
		p.setup(self, pads[i], i, picks[i].bug, picks[i].shared)
		var angle := TAU * i / 4.0 + PI / 4.0
		p.position = Vector3(cos(angle) * 5.0, 0, sin(angle) * 5.0)
		p.yaw = 0.0
		world.add_child(p)
		players.append(p)
	_build_split_screen()
	boss_id = _pick_boss()
	time_left = prep_seconds
	clock = 0.0
	wave = 0
	wave_left = 0
	wave_timer = 25.0
	intro_time = 0.0 if tutorial else 3.0
	if tutorial:
		tutorial_step = {}
		for p in players:
			tutorial_step[p.index] = {"step": 0, "progress": 0.0, "last": p.position}
		for i in 8:
			var a := TAU * i / 8.0
			spawn_enemy("aphid", Vector3(cos(a) * 10.0, 0, sin(a) * 10.0))
	else:
		for i in AMBIENT:
			_spawn_ambient()
		for i in PODS:
			_spawn_pod()
		for i in 10:
			_bury(_open_spot(ZONES[2]))
		event_timer = minf(70.0, prep_seconds * 0.4)  # short matches get one too
		banner(Data.BOSSES[boss_id].forecast, 7.0)
	sfx.play("ok", 0.7)


func _pick_boss() -> String:
	var choices: Array = Data.BOSS_ORDER.filter(func(b: String) -> bool: return b != last_boss)
	last_boss = choices.pick_random()
	return last_boss


func _build_split_screen() -> void:
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screens.add_child(back)
	var count := players.size()
	for i in count:
		var holder := SubViewportContainer.new()
		holder.stretch = true
		# 1: full screen. 2: side by side. 3 and 4: quarters.
		var cols := 1 if count == 1 else 2
		var rows := 1 if count <= 2 else 2
		var col := i % cols
		var line := i / cols
		holder.anchor_left = float(col) / cols
		holder.anchor_right = float(col + 1) / cols
		holder.anchor_top = float(line) / rows
		holder.anchor_bottom = float(line + 1) / rows
		holder.offset_left = 2 if col > 0 else 0
		holder.offset_top = 2 if line > 0 else 0
		screens.add_child(holder)
		var viewport := SubViewport.new()
		viewport.msaa_3d = Viewport.MSAA_2X
		viewport.use_debanding = true  # smooth dusk sky
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		holder.add_child(viewport)
		var camera := Camera3D.new()
		camera.fov = 68.0
		camera.cull_mask &= ~(1 << (10 + i))
		viewport.add_child(camera)
		camera.current = true
		players[i].camera = camera
		players[i].snap_camera()
		var hud = Hud.new()
		hud.setup(self, players[i])
		viewport.add_child(hud)
	if count == 3:
		var map := ColorRect.new()
		map.color = Color(0.09, 0.12, 0.16)
		map.anchor_left = 0.5
		map.anchor_top = 0.5
		map.anchor_right = 1.0
		map.anchor_bottom = 1.0
		screens.add_child(map)
		var text := Label.new()
		text.text = "BOOKER'S\nBUG BASH"
		text.add_theme_font_override("font", preload("res://fonts/title.tres"))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 60)
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map.add_child(text)
	var board := Board.new()
	board.game = self
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screens.add_child(board)
	# The main window only shows the split screens, so don't draw the world twice.
	get_viewport().disable_3d = true


func start_boss() -> void:
	state = "boss"
	for e in enemies.duplicate():
		e.queue_free()
	enemies.clear()
	boss = Boss.new()
	boss.position = Vector3(0, 0, -14)
	world.add_child(boss)
	boss.setup_boss(self, boss_id, players.size())
	for i in players.size():
		var p = players[i]
		p.revive(1.0)
		p.hp = p.max_hp
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		p.position = Vector3(-4.5 + i * 3.0, 0, 10)
		p.riding = null
		p.ball_time = 0.0
		p.dash_data = {}
		p.knock = Vector3.ZERO
		p.yaw = 0.0
		p.facing = 0.0
		p.reset_physics_interpolation()
		p.snap_camera()
	intro_time = 3.5
	boss.attack_timer = 5.0
	banner("%s has arrived! Fight together!" % boss.info.name, 4.0)
	sfx.play("boss")


func boss_died() -> void:
	if end_time < 0.0:
		won = true
		end_time = 3.5
		banner("VICTORY!", 4.0)
		sfx.play("win")


func _finish() -> void:
	state = "results"
	_build_results()
	menus.show_screen("results")


func resume() -> void:
	get_tree().paused = false
	menus.show_screen("")


func _pause(pad) -> void:
	get_tree().paused = true
	menus.pauser = pad
	menus.show_screen("pause")


# --- frame -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	# New players join from the title or select screens.
	if state != "title" and state != "select":
		return
	var device := -99
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		device = event.device
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ENTER:
		device = Pad.KEYBOARD
	if device != -99:
		join(device)


func join(device: int):
	for pad in pads:
		if pad.device == device:
			return pad
	if pads.size() >= 4:
		return null
	var pad = Pad.new(device)
	pads.append(pad)
	if state == "select":
		menus.add_pick()
	menus.refresh()
	sfx.play("ok", 1.3)
	return pad


func _physics_process(delta: float) -> void:
	for pad in pads:
		pad.poll()
	if state in ["title", "select", "results"] or get_tree().paused:
		var before: String = menus.screen
		for i in pads.size():
			menus.handle(pads[i], i)
			if menus.screen != before:
				break
		if state == "title" or state == "select":
			_orbit += delta * 0.06
			overview.position = Vector3(cos(_orbit) * 46.0, 24.0, sin(_orbit) * 46.0)
			overview.look_at(Vector3(0, 2, 0))
		return
	for pad in pads:
		if pad.pressed("start"):
			_pause(pad)
			return
	clock += delta
	intro_time -= delta
	voice_time -= delta
	banner_time -= delta
	if banner_time <= 0.0:
		banner_text = ""
	if end_time >= 0.0:
		end_time -= delta
		if end_time < 0.0:
			_finish()
		return
	enemies = enemies.filter(func(e) -> bool: return is_instance_valid(e) and e.alive())
	match state:
		"prep":
			_run_prep(delta)
		"boss":
			if standing_players().is_empty() and not _solo_can_recover():
				won = false
				end_time = 2.5
				banner("The team is down...", 3.0)
				sfx.play("lose")
		"tutorial":
			_run_tutorial(delta)


func _solo_can_recover() -> bool:
	return players.size() == 1 and players[0].self_revives > 0


func _run_prep(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		start_boss()
		return
	wave_timer -= delta
	if wave_timer <= 0.0 and time_left > 20.0:
		wave_timer = WAVE_EVERY
		_spawn_wave()
	ambient_timer -= delta
	if ambient_timer <= 0.0:
		ambient_timer = 1.2
		if enemies.filter(func(e) -> bool: return e.wave == 0).size() < AMBIENT:
			_spawn_ambient()
	pod_timer -= delta
	if pod_timer <= 0.0:
		pod_timer = 7.0
		if enemies.filter(func(e) -> bool: return e.id == "pod").size() < PODS:
			_spawn_pod()
	event_timer -= delta
	if event_timer <= 0.0 and time_left > 30.0:
		event_timer = EVENT_EVERY
		start_event(["rain", "golden", "feast"].pick_random())
	_dig()
	for item in loot.duplicate():
		item.node.get_child(0).position.y = sin(Time.get_ticks_msec() / 350.0 + item.node.position.x) * 0.15
		for p in players:
			if not p.downed and p.position.distance_to(Vector3(item.node.position.x, 0, item.node.position.z)) < 1.8:
				_collect(p, item)
				break


# Zone centres: flower bed, tall grass, sandbox, puddle crossing, open lawn.
const ZONES := [
	[Vector3(0, 0, -52), Vector2(27, 15)], [Vector3(50, 0, 0), Vector2(19, 24)],
	[Vector3(0, 0, 52), Vector2(21, 14)], [Vector3(-48, 0, 0), Vector2(18, 3)],
	[Vector3(-30, 0, -30), Vector2(20, 20)], [Vector3(30, 0, 30), Vector2(20, 20)],
]


func _spot_in(zone: Array) -> Vector3:
	return zone[0] + Vector3(randf_range(-zone[1].x, zone[1].x), 0, randf_range(-zone[1].y, zone[1].y))


func _spawn_ambient() -> void:
	var zone: Array = ZONES.pick_random()
	var special: Array = Data.BOSSES[boss_id].minions
	var kind := "aphid"
	var roll := randf()
	if zone == ZONES[0]:
		kind = "aphid" if roll < 0.8 else "grub"
	elif zone == ZONES[1]:
		kind = special.pick_random() if roll < 0.55 else ("wasp" if roll < 0.65 else "grub")
	else:
		kind = "aphid" if roll < 0.5 else ("grub" if roll < 0.62 else special.pick_random())
	var spot := _spot_in(zone)
	if nearest_player(spot, 14.0):
		return
	spawn_enemy(kind, spot)


func _spawn_pod() -> void:
	spawn_enemy("pod", _open_spot(ZONES.pick_random()), -1)


## A spot with nothing solid on it, for things that stay put.
func _open_spot(zone: Array) -> Vector3:
	var spot := _spot_in(zone)
	for i in 20:
		if yard.ground(spot) <= 0.0 and yard.push_out(spot, 1.2, false).is_equal_approx(spot):
			break
		spot = _spot_in(zone)
	return spot


## Buried loot: a low mound with a glint. Walk over it to dig it up.
func _bury(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	world.add_child(node)
	S.ball(node, Vector3(1.8, 0.7, 1.8), Color(0.72, 0.55, 0.32), Vector3(0, 0.1, 0))
	S.ball(node, Vector3.ONE * 0.28, Color(1.0, 0.95, 0.5), Vector3(0.2, 0.5, 0.1), 2.0)
	buried.append(node)


func _dig() -> void:
	for mound in buried.duplicate():
		for p in players:
			if not p.downed and p.position.distance_to(Vector3(mound.position.x, 0, mound.position.z)) < 1.6:
				buried.erase(mound)
				mound.queue_free()
				Fx.burst(world, mound.position + Vector3(0, 0.6, 0), Color(0.92, 0.81, 0.55), 16, 3.5)
				p.add_patch(Icons.STATS.keys().pick_random())
				p.add_powerup(Data.POWERUPS.keys().pick_random())
				sfx.play("pickup", 0.7)
				break


## Surprise events during gathering, like City Trial's.
func start_event(kind: String) -> void:
	match kind:
		"rain":
			for p in players:
				for i in 5:
					_drop_loot(p.position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
			banner("Event: Nectar rain! Grab the goodies.", 4.0)
		"golden":
			var a := randf() * TAU
			spawn_enemy("golden", Vector3(cos(a) * 26.0, 0, sin(a) * 26.0), -1)
			banner("Event: A golden beetle is loose! Catch it.", 4.0)
		"feast":
			for i in 12:
				spawn_enemy("aphid", _spot_in([Vector3(0, 0, -24), Vector2(8, 5)]))
				spawn_enemy("pod", _spot_in([Vector3(0, 0, -24), Vector2(10, 6)]), -1)
			banner("Event: Feast by the flower bed!", 4.0)
	sfx.play("levelup", 0.6)


func spawn_enemy(kind: String, spot: Vector3, wave_number := 0):
	var e = Enemy.new()
	e.setup(self, kind)
	e.position = spot
	e.wave = wave_number
	world.add_child(e)
	enemies.append(e)
	return e


func _spawn_wave() -> void:
	wave += 1
	var special: Array = Data.BOSSES[boss_id].minions
	var count := 4 + wave * 2 + players.size() * 2
	var standing := standing_players()
	if standing.is_empty():
		return
	var target = standing.pick_random()
	var angle := randf() * TAU
	for i in count:
		var kind: String = "aphid"
		if i % 3 == 1:
			kind = special[0]
		elif i % 3 == 2:
			kind = special[1] if wave > 1 else "grub"
		if wave > 2 and i % 7 == 0:
			kind = "wasp"
		var spot: Vector3 = target.position + Vector3(cos(angle) * 18.0, 0, sin(angle) * 18.0) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		spot = Vector3(clampf(spot.x, -72, 72), 0, clampf(spot.z, -72, 72))
		spawn_enemy(kind, spot, wave)
	wave_left = count
	banner("Wave %d is coming! Clear it for a power-up." % wave, 3.5)
	sfx.play("boss", 2.2)


func enemy_died(e, attacker) -> void:
	enemies.erase(e)
	for p in players:
		if p == attacker:
			p.gain_xp(e.info.xp)
			p.score.kills += 1
			if e.hitters.size() > 1:
				p.score.last_hits += 1
		elif e.hitters.has(p) or p.position.distance_to(e.position) < 14.0:
			# Nearby teammates share experience so healers keep up.
			p.gain_xp(int(e.info.xp * 0.7))
			if e.hitters.has(p):
				p.score.assists += 1
	if state == "tutorial":
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			if state == "tutorial" and enemies.size() < 8:
				var a := randf() * TAU
				spawn_enemy("aphid", Vector3(cos(a) * 10.0, 0, sin(a) * 10.0)))
		return
	if e.id == "golden":
		for i in 6:
			_drop_loot(e.position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
		for p in players:
			p.add_powerup(Data.POWERUPS.keys().pick_random())
		banner("Golden beetle caught! Power-ups for everyone.", 3.5)
	elif e.id == "pod" or randf() < (0.3 if e.info.xp > 10 else 0.12):
		_drop_loot(e.position)
	if e.wave == wave and e.wave > 0:
		wave_left -= 1
		if wave_left == 0:
			for p in players:
				p.add_powerup(Data.POWERUPS.keys().pick_random())
			banner("Wave cleared! Everyone gets a power-up. Save it or use it.", 3.5)
			sfx.play("levelup", 0.8)


func _drop_loot(at: Vector3) -> void:
	var kind: String = Icons.STATS.keys().pick_random()
	var tint: Color = Icons.STATS[kind].color
	var node := Node3D.new()
	at = yard.push_out(Vector3(clampf(at.x, -72, 72), 0, clampf(at.z, -72, 72)), 0.8, true)
	node.position = Vector3(at.x, yard.ground(at) + 1.1, at.z)
	world.add_child(node)
	# A badge with the stat's icon that always faces the player.
	var badge := Sprite3D.new()
	badge.texture = Icons.badge("stat_" + kind, tint)
	badge.pixel_size = 1.5 / badge.texture.get_width()
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	badge.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	node.add_child(badge)
	loot.append({"node": node, "kind": kind})


func _collect(p, item: Dictionary) -> void:
	loot.erase(item)
	item.node.queue_free()
	p.add_patch(item.kind)
	Fx.ring(world, p.position, 1.6, Icons.STATS[item.kind].color, 0.3)
	sfx.play("pickup")


# --- tutorial --------------------------------------------------------------

const STEPS := [
	["move", "Move with the left stick (WASD)"],
	["basic", "Attack: press %s near a practice aphid"],
	["jump", "Jump: press %s. Hop over rocks, twigs and ground slams"],
	["dodge", "Dodge: press %s"],
	["a1", "First move: press %s"],
	["a2", "Second move: press %s"],
	["shared", "Shared move: press %s"],
	["ult", "Ultimate: press %s"],
]


func _run_tutorial(delta: float) -> void:
	for p in players:
		var t: Dictionary = tutorial_step[p.index]
		if t.step >= STEPS.size():
			continue
		var action: String = STEPS[t.step][0]
		var done := false
		if action == "move":
			t.progress += Vector2(p.position.x - t.last.x, p.position.z - t.last.z).length()
			done = t.progress > 8.0
		else:
			done = p.pad.pressed(action)
		t.last = p.position
		t.progress += delta if action != "move" else 0.0
		if done:
			t.step += 1
			t.progress = 0.0
			# Every ability is ready for the next lesson.
			p.cooldowns = [0.0, 0.0, 0.0, 0.0]
			p.ult_charge = 1.0
			sfx.play("pickup", 1.2)


func tutorial_text(p) -> String:
	if state != "tutorial" or not tutorial_step.has(p.index):
		return ""
	var step: int = tutorial_step[p.index].step
	if step >= STEPS.size():
		return "Training done! Keep practicing, or press %s to finish." % p.pad.label("start")
	var text: String = STEPS[step][1]
	if text.contains("%s"):
		text = text % p.pad.label(STEPS[step][0])
	return "Lesson %d/%d\n%s" % [step + 1, STEPS.size(), text]


# --- questions other scripts ask -------------------------------------------

func inputs_locked() -> bool:
	return intro_time > 0.0 and state == "boss"


func in_arena_lock() -> bool:
	return boss != null


func targets() -> Array:
	var list := enemies.filter(func(e) -> bool: return is_instance_valid(e) and e.alive())
	if boss and boss.alive():
		list.append(boss)
	return list


func standing_players() -> Array:
	return players.filter(func(p) -> bool: return not p.downed)


func nearest_player(from: Vector3, within: float):
	var best = null
	var best_distance := within
	for p in players:
		if p.downed or p.riding:
			continue
		var d: float = Vector2(p.position.x - from.x, p.position.z - from.z).length()
		if d < best_distance:
			best_distance = d
			best = p
	return best


func roles_in_play() -> int:
	var roles := {}
	for p in players:
		roles[p.role] = true
	return roles.size()


## The tank whose guard or wall stops a hit on `victim` coming from `from`.
func blocker_for(victim, from: Vector3):
	var to_source := Vector3(from.x - victim.position.x, 0, from.z - victim.position.z)
	for z in get_tree().get_nodes_in_group("guards"):
		var owner_player = z.get_meta("owner")
		if not is_instance_valid(owner_player) or owner_player.downed or not z.covers(victim.position):
			continue
		if not z.get_meta("front") or to_source.length() < 0.5 or owner_player.forward().dot(to_source.normalized()) > 0.2:
			return owner_player
	for z in get_tree().get_nodes_in_group("walls"):
		var normal: Vector3 = z.get_meta("normal")
		var side_victim := normal.dot(victim.position - z.position)
		var side_source := normal.dot(from - z.position)
		var across := absf(normal.cross(Vector3.UP).dot(victim.position - z.position))
		if side_victim < 0.0 and side_source > 0.0 and across < z.radius * 0.6:
			return z.get_meta("owner")
	return null


func veil_factor(at: Vector3) -> float:
	for z in get_tree().get_nodes_in_group("veils"):
		if z.covers(at):
			return 0.45
	return 1.0


func claim_voice() -> bool:
	if voice_time > 0.0:
		return false
	voice_time = 3.0
	return true


func banner(text: String, seconds: float) -> void:
	banner_text = text
	banner_time = seconds


func boss_name() -> String:
	return Data.BOSSES[boss_id].name if boss_id != "" else ""


func timer_text() -> String:
	match state:
		"prep":
			var seconds := int(ceil(time_left))
			return "%d:%02d" % [seconds / 60, seconds % 60]
		"boss":
			return "BOSS FIGHT"
		"tutorial":
			return "TUTORIAL"
	return ""


func status_text() -> String:
	if state == "prep":
		return "Get ready for %s  -  wave %d" % [boss_name(), wave]
	return ""


# --- results ---------------------------------------------------------------

func _build_results() -> void:
	results = []
	var titles := {}
	for p in players:
		titles[p.index] = []
	# [title, score key, minimum to earn it]
	for rule in [["Ambulance", "healing", 1], ["Doormat", "hits_taken", 1], ["Dung Beetle", "loot", 1],
			["Cicada", "casts", 1], ["Mosquito", "last_hits", 1], ["Moth to a Flame", "downs", 1],
			["Best Guardian", "blocked", 1], ["Hive Hero", "assists", 1]]:
		var best = null
		for p in players:
			if p.score[rule[1]] >= rule[2] and (not best or p.score[rule[1]] > best.score[rule[1]]):
				best = p
		if best and titles[best.index].size() < 3:
			titles[best.index].append(rule[0])
	for p in players:
		results.append({"index": p.index, "bug": p.info.name, "color": p.color, "points": p.total_score(),
				"titles": titles[p.index],
				"detail": "Damage %d\nHealing %d\nBlocked %d\nAssists %d   Revives %d" % [
					int(p.score.damage), int(p.score.healing), int(p.score.blocked), p.score.assists, p.score.revives]})
