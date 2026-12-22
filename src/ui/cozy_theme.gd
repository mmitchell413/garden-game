class_name CozyTheme
extends RefCounted
## Colours, font and control styles shared by every menu.

const FONT := preload("res://assets/fonts/Fredoka.ttf")
const INK := Color("4a3527")
const FADED_INK := Color("7d6551")
const PAPER := Color("fbf2dd")
const PAPER_EDGE := Color("dcc59b")
const LEAF := Color("55803d")
const LEAF_BRIGHT := Color("6a9a4c")


static func create() -> Theme:
	var theme := Theme.new()
	theme.default_font = _font(500)
	theme.default_font_size = 20
	theme.set_color("font_color", "Label", INK)
	theme.set_stylebox("panel", "PanelContainer", _box(PAPER, PAPER_EDGE, 22, 28))

	theme.set_stylebox("normal", "Button", _box(LEAF, LEAF.darkened(0.22), 14, 12))
	theme.set_stylebox("hover", "Button", _box(LEAF_BRIGHT, LEAF.darkened(0.22), 14, 12))
	theme.set_stylebox("pressed", "Button", _box(LEAF.darkened(0.12), LEAF.darkened(0.3), 14, 12))
	theme.set_stylebox("disabled", "Button", _box(PAPER_EDGE, PAPER_EDGE.darkened(0.1), 14, 12))
	theme.set_stylebox("focus", "Button", _outline())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", PAPER)
	theme.set_color("font_disabled_color", "Button", FADED_INK)

	theme.set_stylebox("normal", "LineEdit", _box(Color("fffaf0"), PAPER_EDGE, 12, 10))
	theme.set_stylebox("focus", "LineEdit", _outline())
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color(FADED_INK, 0.7))
	theme.set_color("caret_color", "LineEdit", INK)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "CheckButton", INK)
	return theme


static func heading(text: String, size := 30) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


static func note(text := "") -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", FADED_INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func button(text: String, action: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.pressed.connect(action)
	return made


## Text drawn straight over the game, readable against both sky and grass.
static func float_text(label: Label, size: int) -> void:
	label.add_theme_font_override("font", _font(600))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", PAPER)
	label.add_theme_color_override("font_outline_color", Color(INK, 0.85))
	label.add_theme_constant_override("outline_size", 7)


static func _font(weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font


static func _box(fill: Color, edge: Color, corner: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.border_width_bottom = 4
	box.set_corner_radius_all(corner)
	box.set_content_margin_all(padding)
	return box


static func _outline() -> StyleBoxFlat:
	var box := _box(Color.TRANSPARENT, Color("e0a03c"), 14, 10)
	box.draw_center = false
	box.set_border_width_all(3)
	return box
