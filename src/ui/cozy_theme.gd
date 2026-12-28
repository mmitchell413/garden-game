class_name CozyTheme
extends RefCounted
## Colours, font and control styles shared by every menu.

const FONT := preload("res://assets/fonts/Fredoka.ttf")
const BUTTONS := preload("res://assets/fonts/GardenButtons.ttf")
const SCRIPT := preload("res://assets/fonts/Courgette.ttf")
const JOURNAL := preload("res://assets/ui/journal.png")
const GARDEN := preload("res://assets/ui/garden.png")
enum Art { BOOK, PAPER_SLIP, GREEN, STITCH, ROBIN, KNOB, RADISH, PIN,
	SHOVEL, HOE, TROWEL, CAN, SHEARS, BASKET, LETTUCE, SUN,
	BED, PATH, SPRINKLER, TRELLIS, COVER, DROP, THERMOMETER, SOIL, CLOUD }
const REGIONS := [
	Rect2i(34, 50, 263, 248), Rect2i(331, 68, 282, 215),
	Rect2i(636, 92, 294, 171), Rect2i(952, 68, 289, 214),
	Rect2i(10, 362, 300, 220), Rect2i(375, 379, 188, 191),
	Rect2i(644, 336, 278, 278), Rect2i(1006, 383, 178, 182),
	Rect2i(19, 637, 295, 295), Rect2i(341, 646, 278, 278),
	Rect2i(649, 661, 257, 257), Rect2i(942, 635, 302, 302),
	Rect2i(44, 975, 240, 240), Rect2i(344, 968, 250, 250),
	Rect2i(640, 950, 282, 282), Rect2i(962, 962, 265, 265),
	# The remaining sprites are on the garden sheet.
	Rect2i(58, 60, 360, 360), Rect2i(447, 80, 338, 338), Rect2i(839, 70, 350, 350),
	Rect2i(69, 457, 335, 335), Rect2i(423, 429, 392, 392), Rect2i(875, 481, 280, 280),
	Rect2i(69, 843, 330, 330), Rect2i(471, 861, 297, 297), Rect2i(842, 832, 346, 346),
]
static var _textures := {}
static var _sheets := {}

const INK := Palette.BARK_INK
const FADED_INK := Color("685046")
const PAPER := Palette.CREAM
const PAPER_EDGE := Color("dcc59b")
const LEAF := Color("445c32")
const LEAF_BRIGHT := Color("5d763e")
const CLAY := Color("8d4021")


static func create() -> Theme:
	var theme := Theme.new()
	theme.default_font = _font(500)
	theme.default_font_size = 20
	theme.set_color("font_color", "Label", INK)
	theme.set_stylebox("panel", "PanelContainer", painted(Art.BOOK, 28))

	theme.set_stylebox("normal", "Button", painted(Art.GREEN, 12))
	theme.set_stylebox("hover", "Button", painted(Art.GREEN, 12, Color(1.24, 1.23, 1.1)))
	theme.set_stylebox("pressed", "Button", painted(Art.GREEN, 12, Color("cbccbc")))
	theme.set_stylebox("disabled", "Button", painted(Art.PAPER_SLIP, 12, Color("e5d8c5")))
	theme.set_stylebox("focus", "Button", _outline())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", PAPER)
	theme.set_color("font_disabled_color", "Button", FADED_INK)

	# Pickers are choices on the page, including their drop-down lists.
	theme.set_stylebox("normal", "OptionButton", painted(Art.PAPER_SLIP, 12, Color("f1e1cb")))
	theme.set_stylebox("hover", "OptionButton", painted(Art.PAPER_SLIP, 12))
	theme.set_stylebox("pressed", "OptionButton", painted(Art.STITCH, 12))
	theme.set_stylebox("focus", "OptionButton", _outline())
	theme.set_stylebox("panel", "PopupMenu", painted(Art.BOOK, 16))
	theme.set_stylebox("hover", "PopupMenu", painted(Art.STITCH, 8))
	theme.set_constant("v_separation", "PopupMenu", 14)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "OptionButton", INK)
		theme.set_color(state, "PopupMenu", INK)
		theme.set_color(state.replace("font", "icon"), "OptionButton", INK)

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
	var track := _bar(Color("dec69c"))
	track.content_margin_left = 14
	theme.set_stylebox("scroll", "VScrollBar", track)
	theme.set_stylebox("scroll_focus", "VScrollBar", track)
	theme.set_stylebox("grabber", "VScrollBar", _bar(LEAF))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _bar(LEAF_BRIGHT))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _bar(INK))
	theme.set_stylebox("slider", "HSlider", _bar(Color("cfac78")))
	theme.set_stylebox("focus", "HSlider", _outline())
	theme.set_stylebox("grabber_area", "HSlider", _bar(LEAF_BRIGHT))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _bar(LEAF_BRIGHT))
	theme.set_icon("grabber", "HSlider", art(Art.KNOB, 36))
	theme.set_icon("grabber_highlight", "HSlider", art(Art.KNOB, 42))
	theme.set_icon("grabber_disabled", "HSlider", _disc(32, FADED_INK))
	theme.set_stylebox("separator", "HSeparator", _bar(Color("c59f71"), 1))
	theme.set_stylebox("background", "ProgressBar", _bar(PAPER_EDGE))
	theme.set_stylebox("fill", "ProgressBar", _bar(LEAF_BRIGHT))
	return theme


## Each region is sampled once per requested size, even when a HUD label refreshes every frame.
static func art(part: Art, width: int) -> Texture2D:
	var key := Vector2i(part, width)
	if not _textures.has(key):
		var sheet := GARDEN if part >= Art.BED else JOURNAL
		if not _sheets.has(sheet):
			_sheets[sheet] = sheet.get_image()
		var region: Rect2i = REGIONS[part]
		var image: Image = _sheets[sheet].get_region(region)
		if part in [Art.BOOK, Art.PAPER_SLIP, Art.GREEN, Art.STITCH]:
			# Nine-patch margins are measured in source pixels.
			image.fix_alpha_edges()
			image.resize(width, roundi(width * float(region.size.y) / region.size.x), Image.INTERPOLATE_LANCZOS)
			_textures[key] = ImageTexture.create_from_image(image)
		else:
			_textures[key] = icon_texture(image, width)
	return _textures[key]


## Keep the original pixels for larger windows. Only the layout uses logical units.
## Mipmaps let the canvas sample a smaller image when the icon is drawn small.
static func icon_texture(image: Image, width: int) -> ImageTexture:
	image.fix_alpha_edges()
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	var height := roundi(width * float(image.get_height()) / image.get_width())
	texture.set_size_override(Vector2i(width, height))
	return texture


static func painted(part: Art, padding: int, tint := Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = art(part, 188 if part == Art.BOOK else 96)
	var edge := 35 if part == Art.BOOK else 16
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_texture_margin(side, edge)
	box.set_content_margin_all(padding)
	box.modulate_color = tint
	if part == Art.BOOK:
		box.set_expand_margin_all(9)
	if part == Art.STITCH:
		box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return box


static func slip(is_chosen := false) -> StyleBoxTexture:
	return painted(Art.STITCH if is_chosen else Art.PAPER_SLIP, 10)


## Fade in without moving the controls under the pointer or delaying input.
static func reveal(card: Control) -> void:
	if Settings.less_motion:
		return
	card.modulate.a = 0.65
	card.create_tween().tween_property(card, "modulate:a", 1.0, 0.12)


static func heading(text: String, size := 30) -> Label:
	var label := Label.new()
	label.text = text
	if size >= 26:
		label.add_theme_font_override("font", SCRIPT)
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


static func price(control: Button) -> void:
	control.icon = ToolIcons.coin(20)
	control.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	control.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.7))
	control.accessibility_name = control.text + " coins"


static func secondary(button_control: Button) -> Button:
	button_control.add_theme_stylebox_override("normal", painted(Art.PAPER_SLIP, 12, Color("f1e1cb")))
	button_control.add_theme_stylebox_override("hover", painted(Art.PAPER_SLIP, 12))
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		button_control.add_theme_color_override(state, INK)
	return button_control


## A stitched ribbon marks the open page. Green is for taking action.
static func tab(text: String, action: Callable) -> Button:
	var made := button(text, action)
	made.toggle_mode = true
	made.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	secondary(made)
	var selected := painted(Art.STITCH, 12, Color("e5edca"))
	made.add_theme_stylebox_override("pressed", selected)
	made.add_theme_stylebox_override("hover_pressed", selected)
	made.add_theme_color_override("font_pressed_color", INK)
	made.add_theme_color_override("font_hover_pressed_color", INK)
	return made


## Text drawn straight over the game, readable against both sky and grass.
static func float_text(label: Label, size: int) -> void:
	label.add_theme_font_override("font", strong_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", PAPER)
	label.add_theme_color_override("font_outline_color", Color(INK, 0.85))
	label.add_theme_constant_override("outline_size", 7)


static func strong_font() -> FontVariation:
	return _font(600)


static func _font(weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = FONT
	font.fallbacks = [BUTTONS, Controls.KEYCAPS]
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


static func _bar(fill: Color, half_height := 7) -> StyleBoxFlat:
	var bar := StyleBoxFlat.new()
	bar.bg_color = fill
	bar.set_corner_radius_all(half_height)
	bar.content_margin_top = half_height
	bar.content_margin_bottom = half_height
	return bar


static func _disc(size: int, fill: Color, ring := PAPER) -> Texture2D:
	return svg('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="#%s" stroke="#%s" stroke-width="3"/></svg>'
		% [size, size, fill.to_html(false), ring.to_html(false)])


static func _toggle_texture(on: bool) -> Texture2D:
	return CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="94" height="36"><rect width="94" height="36" rx="18" fill="#%s"/><circle cx="%d" cy="18" r="14" fill="#f7ebd3"/></svg>'
		% ["445c32" if on else "796250", 76 if on else 18])


static func style_switch(switch: CheckButton, text: String) -> void:
	switch.text = text
	switch.add_theme_font_size_override("font_size", 22)
	switch.custom_minimum_size.y = 40
	switch.add_theme_icon_override("checked", _toggle_texture(true))
	switch.add_theme_icon_override("unchecked", _toggle_texture(false))
	var state := Label.new()
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	state.grow_vertical = Control.GROW_DIRECTION_BOTH
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.add_theme_color_override("font_color", PAPER)
	switch.add_child(state)
	var show_state := func(on: bool) -> void:
		state.text = "On" if on else "Off"
		state.offset_left = -94 if on else -62
		state.offset_right = state.offset_left + 54
	show_state.call(switch.button_pressed)
	switch.toggled.connect(show_state)


static func svg(markup: String) -> Texture2D:
	var image := Image.new()
	# Resolve small curves and diagonal strokes at twice their display size.
	image.load_svg_from_string(markup, 2.0)
	image.fix_alpha_edges()
	image.resize(image.get_width() >> 1, image.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)


static func _outline() -> StyleBoxFlat:
	var box := _box(Color.TRANSPARENT, INK, 14, 0)
	box.draw_center = false
	box.set_expand_margin_all(4)
	box.set_border_width_all(3)
	return box
