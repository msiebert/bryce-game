extends Control
## Drawing helpers shared by the HUD and the character select, so their boxes,
## lettering and icons all lean the same way.

const Data = preload("res://scripts/data.gd")
const UI = preload("res://scripts/ui.gd")
const Icons = preload("res://scripts/icons.gd")
const Atmosphere = preload("res://scripts/atmosphere.gd")
const S = preload("res://scripts/shapes.gd")
const Models = preload("res://scripts/models.gd")

const SLANT := 0.2  # how far boxes lean, matching the lettering
const DARK := Color(0.05, 0.07, 0.11, 0.72)
const READY := Color(0.93, 0.96, 1.0, 0.24)
const DIM := Color(1, 1, 1, 0.3)
const GOLD := Color(1.0, 0.8, 0.2)


## A viewport with a bug standing in it and its own light. Point `camera` as needed.
static func stage(bug_id: String, pixels: Vector2i, live: bool) -> Dictionary:
	var view := SubViewport.new()
	view.size = pixels
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_ONCE
	var bug := Models.bug(bug_id)
	bug.rotation.y = PI - 0.6
	view.add_child(bug)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	sun.light_energy = 1.6
	view.add_child(sun)
	var around := WorldEnvironment.new()
	around.environment = Environment.new()
	around.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	around.environment.ambient_light_color = Color(0.75, 0.82, 1.0)
	around.environment.ambient_light_energy = 0.8
	view.add_child(around)
	if S.comic:
		around.environment.ambient_light_color = Color(0.5, 0.5, 0.95)
		view.add_child(Atmosphere.ink_lines())
	var camera := Camera3D.new()
	camera.fov = 30.0
	view.add_child(camera)
	return {"view": view, "bug": bug, "camera": camera}


## A still picture of a bug's face.
static func portrait(bug_id: String, pixels := 192) -> SubViewport:
	var made := stage(bug_id, Vector2i(pixels, pixels), false)
	var bug: Node3D = made.bug
	var heads: Array = bug.get_meta("heads")
	var aim: Vector3 = bug.basis * heads[0].position if not heads.is_empty() else Vector3(0, 1, 0)
	made.camera.look_at_from_position(aim + Vector3(0, 0.5, 3.6), aim + Vector3(0, 0.02, 0))
	return made.view


## A leaning box. `from` and `to` (0 to 1) fill only part of its height.
func _slab(at: Vector2, box: Vector2, color: Color, from := 0.0, to := 1.0) -> void:
	draw_colored_polygon(_corners(at, box, from, to), color)


func _corners(at: Vector2, box: Vector2, from := 0.0, to := 1.0) -> PackedVector2Array:
	var low := at.y + box.y * (1.0 - from)
	var high := at.y + box.y * (1.0 - to)
	var left := at.x + box.y * SLANT * from
	var left_up := at.x + box.y * SLANT * to
	return PackedVector2Array([Vector2(left_up, high), Vector2(left_up + box.x, high), Vector2(left + box.x, low), Vector2(left, low)])


func _edge(at: Vector2, box: Vector2, color: Color, width := 2.0) -> void:
	var line := _corners(at, box)
	line.append(line[0])
	draw_polyline(line, color, width, true)


func _write(text: String, at: Vector2, text_size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	draw_string_outline(UI.HUD_FONT, at, text, align, width, text_size, maxi(4, text_size / 5), Color(UI.INK, 0.85 * color.a))
	draw_string(UI.HUD_FONT, at, text, align, width, text_size, color)


func _wide(text: String, text_size: int) -> float:
	return UI.HUD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x


func _icon(id: String, middle: Vector2, across: float, color := Color.WHITE) -> void:
	var box := Rect2(middle - Vector2.ONE * across / 2.0, Vector2.ONE * across)
	draw_texture_rect(Icons.icon(id), box, false, color)


func _key_wide(text: String) -> float:
	return maxf(22.0, _wide(text, 15) + 12.0)


## The button to press, on a little white key.
func _key(text: String, middle: Vector2) -> void:
	var wide := _key_wide(text)
	_slab(middle - Vector2(wide / 2.0 + 2.0, 9), Vector2(wide, 18), Color(0.95, 0.97, 1.0, 0.92))
	draw_string(UI.HUD_FONT, middle + Vector2(-wide / 2.0, 5.5), text, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, UI.INK)
