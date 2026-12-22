class_name CozyTheme
extends RefCounted
## Colours, font and control styles shared by every menu.

const FONT := preload("res://assets/fonts/Fredoka.ttf")
const INK := Palette.BARK_INK
const FADED_INK := Color("75615a")
const PAPER := Palette.CREAM
const PAPER_EDGE := Color("dcc59b")
const LEAF := Color("4f7343")
const LEAF_BRIGHT := Color("5f8650")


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
	var row := StyleBoxEmpty.new()
	row.set_content_margin_all(4)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "CheckButton", row)
	theme.set_stylebox("focus", "CheckButton", _outline())
	theme.set_icon("checked", "CheckButton", _switch_icon(true))
	theme.set_icon("unchecked", "CheckButton", _switch_icon(false))
	theme.set_stylebox("slider", "HSlider", _bar(PAPER_EDGE))
	theme.set_stylebox("grabber_area", "HSlider", _bar(LEAF_BRIGHT))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _bar(LEAF_BRIGHT))
	for state: String in ["grabber", "grabber_disabled"]:
		theme.set_icon(state, "HSlider", _disc(24, LEAF))
	theme.set_icon("grabber_highlight", "HSlider", _disc(32, LEAF, Palette.MUSTARD))
	theme.set_stylebox("background", "ProgressBar", _bar(PAPER_EDGE))
	theme.set_stylebox("fill", "ProgressBar", _bar(LEAF_BRIGHT))
	return theme


## A small paper slip, for things that stay on screen while you play.
static func slip(is_chosen := false) -> StyleBoxFlat:
	var box := _box(Color(PAPER, 1.0 if is_chosen else 0.86), Palette.MUSTARD if is_chosen else PAPER_EDGE, 14, 9)
	if is_chosen:
		box.set_border_width_all(4)
	return box


static func heading(text: String, size := 30) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


static func note(text := "") -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", FADED_INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func button(text: String, action: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.pressed.connect(action)
	return made


## A page tab: green while its page is open, and paper otherwise.
static func tab(text: String, action: Callable) -> Button:
	var made := button(text, action)
	made.toggle_mode = true
	made.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	for state: String in ["normal", "hover"]:
		made.add_theme_stylebox_override(state, _box(PAPER.lightened(0.3) if state == "hover" else PAPER, PAPER_EDGE.darkened(0.12), 14, 12))
	made.add_theme_stylebox_override("pressed", _box(LEAF, LEAF.darkened(0.22), 14, 12))
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		made.add_theme_color_override(state, INK)
	made.add_theme_color_override("font_hover_pressed_color", PAPER)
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


static func _bar(fill: Color) -> StyleBoxFlat:
	var bar := StyleBoxFlat.new()
	bar.bg_color = fill
	bar.set_corner_radius_all(4)
	bar.content_margin_top = 4.0
	bar.content_margin_bottom = 4.0
	return bar


static func _disc(size: int, fill: Color, ring := PAPER) -> Texture2D:
	return svg('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="#%s" stroke="#%s" stroke-width="3"/></svg>'
		% [size, size, fill.to_html(false), ring.to_html(false)])


## A slider switch with a tick when on, so it does not rely on color.
static func _switch_icon(on: bool) -> Texture2D:
	var tick := '<path d="M10 14l4 4 8-9" fill="none" stroke="#%s" stroke-width="3"/>' % PAPER.to_html(false)
	return svg('<svg xmlns="http://www.w3.org/2000/svg" width="52" height="28"><rect x="1" y="1" width="50" height="26" rx="13" fill="#%s"/>%s<circle cx="%d" cy="14" r="10" fill="#%s"/></svg>'
		% [(LEAF if on else Color("a8927a")).to_html(false), tick if on else "", 38 if on else 14, PAPER.to_html(false)])


static func svg(markup: String) -> Texture2D:
	var image := Image.new()
	image.load_svg_from_string(markup)
	return ImageTexture.create_from_image(image)


static func _outline() -> StyleBoxFlat:
	var box := _box(Color.TRANSPARENT, Palette.MUSTARD, 14, 10)
	box.draw_center = false
	box.set_border_width_all(3)
	return box
