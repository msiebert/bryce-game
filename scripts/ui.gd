extends RefCounted
## Small helpers so every menu and HUD looks the same.

const HUD_FONT = preload("res://fonts/hud.tres")  # slanted, for headings and the HUD
const TITLE_FONT = preload("res://fonts/title.tres")
const INK := Color(0.08, 0.1, 0.14)
const PANEL := Color(0.09, 0.12, 0.16, 0.86)
const ACCENT := Color(1.0, 0.83, 0.25)
const SOFT := Color(0.82, 0.86, 0.92)


static func style(color: Color, border := Color.TRANSPARENT, radius := 12, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(3)
	return s


static func panel(parent: Node, color := PANEL, border := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(color, border))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


static func label(parent: Node, text: String, size := 20, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	if size >= 18 or outline > 0:
		l.add_theme_font_override("font", HUD_FONT)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	parent.add_child(l)
	return l


static func bar(parent: Node, color: Color, height := 14.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("background", style(Color(0, 0, 0, 0.55), Color.TRANSPARENT, 6, 0))
	b.add_theme_stylebox_override("fill", style(color, Color.TRANSPARENT, 6, 0))
	parent.add_child(b)
	return b


static func column(parent: Node, gap := 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	parent.add_child(box)
	return box


static func row(parent: Node, gap := 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	parent.add_child(box)
	return box


## Pins a control to a spot on its parent. anchor is 0..1 in each direction.
static func place(control: Control, anchor: Vector2, offset := Vector2.ZERO) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = offset.x
	control.offset_right = offset.x
	control.offset_top = offset.y
	control.offset_bottom = offset.y
	control.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(round(anchor.x * 2))]
	control.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(round(anchor.y * 2))]


static func full(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
