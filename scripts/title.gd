extends "res://scripts/drawn.gd"
## The title screen, laid out like a comic cover: logo and menu on the left,
## three bugs in the same look as the game on the right.

const Motion = preload("res://scripts/motion.gd")
const LETTERS := preload("res://shaders/comic_text.gdshader")

const LEFT := 110.0
const ROW := Vector2(430, 46)
# Who is on the cover: where they stand, which way they face, and their size.
const CAST := [
	["mantis", Vector3(0.45, 0, -0.9), 0.35, 1.25],
	["rhino", Vector3(-1.25, 0, 0.9), 0.5, 0.72],
	["ladybug", Vector3(1.45, 0, 1.3), 0.3, 0.75],
]

var menus
var look: bool  # the look it was built in
var _view: SubViewport
var _motions := []
var _logo: Control
var _age := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	look = S.comic
	var made := stage("mantis", Vector2i(1100, 1000), true)
	_view = made.view
	add_child(_view)
	made.camera.look_at_from_position(Vector3(0, 1.9, 8.6), Vector3(0, 1.25, 0))
	for i in CAST.size():
		var bug: Node3D = made.bug if i == 0 else Models.bug(CAST[i][0])
		# Idling moves the model about, so its place belongs to a stand.
		var stand := S.pivot(_view, CAST[i][1])
		stand.scale = Vector3.ONE * CAST[i][3]
		stand.rotation.y = PI + CAST[i][2]
		if bug.get_parent():
			bug.get_parent().remove_child(bug)
		bug.rotation = Vector3.ZERO
		stand.add_child(bug)
		_motions.append(Motion.new(bug))

	_logo = Control.new()
	_logo.position = Vector2(LEFT, 150)
	_logo.rotation = -0.06
	add_child(_logo)
	_letters("BOOKER'S", Vector2(8, 0), 74, Color.WHITE, Color(0.62, 0.74, 1.0))
	_letters("BUG BASH", Vector2(0, 62), 142, UI.ACCENT, Color(1.0, 0.45, 0.12))


func _letters(text: String, at: Vector2, text_size: int, color: Color, low: Color) -> void:
	for layer in 2:
		var label := UI.label(_logo, text, text_size, color if layer == 1 else UI.INK, HORIZONTAL_ALIGNMENT_LEFT, int(text_size * 0.26))
		label.add_theme_font_override("font", UI.TITLE_FONT)
		# The back copy is a hard ink shadow.
		label.position = at + (Vector2.ZERO if layer == 1 else Vector2(9, 10))
		if layer == 1:
			var paint := ShaderMaterial.new()
			paint.shader = LETTERS
			paint.set_shader_parameter("low", low)
			paint.set_shader_parameter("top", text_size * 0.1)
			paint.set_shader_parameter("bottom", text_size * 1.0)
			label.material = paint


func _process(delta: float) -> void:
	_age += delta
	for motion in _motions:
		motion.step(delta, 0.0)
	queue_redraw()


func _draw() -> void:
	# Printed dots fade in behind the menu, so it reads over any yard.
	var gap := 15.0
	for column in int(size.x * 0.56 / gap):
		var x := column * gap
		var dot := gap * 0.78 * (1.0 - x / (size.x * 0.56))
		for row in int(size.y / gap) + 2:
			draw_circle(Vector2(x + (gap / 2.0 if row % 2 else 0.0), row * gap), dot, Color(0.1, 0.09, 0.26, 0.8))

	var tall := size.y * 1.02
	var wide := tall * 1.1
	draw_texture_rect(_view.get_texture(), Rect2(size.x - wide + 60, size.y - tall, wide, tall), false)

	_write("Gather. Grow. Defend home together.", Vector2(LEFT + 20, 392), 25)
	var items: Array = menus._items()
	for i in items.size():
		var chosen: bool = i == menus.cursor
		var at := Vector2(LEFT + (16.0 if chosen else 0.0), 418 + i * (ROW.y + 9))
		_slab(at + Vector2(5, 5), ROW, UI.INK)
		_slab(at, ROW, UI.ACCENT if chosen else Color(0.13, 0.17, 0.27))
		_edge(at, ROW, UI.INK, 3.0)
		var words := at + Vector2(30, 32)
		if chosen:
			draw_string(UI.HUD_FONT, words, items[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.INK)
		else:
			_write(items[i], words, 26)
	_write("%d of 4 players joined   -   press A or Enter to join" % menus.game.pads.size(), Vector2(LEFT, size.y - 34), 19, UI.SOFT)
