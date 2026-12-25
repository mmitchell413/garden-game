extends RefCounted
## Small labelled controls for the gallery's panels, in the look of the game's own menus.

const SMALL := 18
const NOTE := 16


static func theme() -> Theme:
	var made := CozyTheme.create()
	made.default_font_size = SMALL
	made.set_stylebox("panel", "PanelContainer", _paper(14))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := made.get_stylebox(state, "Button").duplicate() as StyleBox
		box.content_margin_top = 5.0
		box.content_margin_bottom = 5.0
		made.set_stylebox(state, "Button", box)
		made.set_stylebox(state, "OptionButton", _row(state == "hover"))
	made.set_stylebox("focus", "OptionButton", made.get_stylebox("focus", "Button"))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		made.set_color(state, "OptionButton", CozyTheme.INK)
		made.set_color(state, "CheckBox", CozyTheme.INK)
	var bare := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		made.set_stylebox(state, "CheckBox", bare)
	made.set_stylebox("focus", "CheckBox", made.get_stylebox("focus", "Button"))
	made.set_icon("checked", "CheckBox", _box(true))
	made.set_icon("unchecked", "CheckBox", _box(false))
	made.set_icon("grabber", "HSlider", CozyTheme.art(CozyTheme.Art.KNOB, 24))
	made.set_icon("grabber_highlight", "HSlider", CozyTheme.art(CozyTheme.Art.KNOB, 28))
	made.set_stylebox("panel", "PopupMenu", _paper(8))
	var pointed := StyleBoxFlat.new()
	pointed.bg_color = CozyTheme.PAPER_EDGE
	pointed.set_corner_radius_all(5)
	made.set_stylebox("hover", "PopupMenu", pointed)
	made.set_color("font_color", "PopupMenu", CozyTheme.INK)
	made.set_color("font_hover_color", "PopupMenu", CozyTheme.INK)
	made.set_stylebox("panel", "Tree", _row(false))
	made.set_color("font_color", "Tree", CozyTheme.INK)
	made.set_color("font_hovered_color", "Tree", CozyTheme.INK)
	made.set_color("font_selected_color", "Tree", CozyTheme.PAPER)
	made.set_color("font_hovered_selected_color", "Tree", CozyTheme.PAPER)
	made.set_color("guide_color", "Tree", Color.TRANSPARENT)
	var marked := StyleBoxFlat.new()
	marked.bg_color = CozyTheme.LEAF
	marked.set_corner_radius_all(5)
	made.set_stylebox("selected", "Tree", marked)
	made.set_stylebox("selected_focus", "Tree", marked)
	made.set_stylebox("hovered_selected", "Tree", marked)
	made.set_stylebox("hovered_selected_focus", "Tree", marked)
	made.set_constant("v_separation", "Tree", 1)
	return made


static func _box(is_on: bool) -> Texture2D:
	return CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20"><rect x="2" y="2" width="16" height="16" rx="4" fill="#%s" stroke="#796250" stroke-width="2"/>%s</svg>' % [
		"445c32" if is_on else "fffaf0", '<path d="M6 10l3 3 5-6" fill="none" stroke="#f7ebd3" stroke-width="2.4"/>' if is_on else ""])


## A narrow strip of paper for one line of words.
static func strip() -> StyleBoxFlat:
	var box := _paper(5)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	return box


static func _paper(padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = CozyTheme.PAPER
	box.border_color = CozyTheme.PAPER_EDGE
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(padding)
	return box


static func _row(is_bright: bool) -> StyleBoxFlat:
	var box := _paper(6)
	box.bg_color = Color("fffaf0") if is_bright else Color("fbf1df")
	box.set_corner_radius_all(7)
	return box


static func title(parent: Control, text: String) -> Label:
	var label := CozyTheme.heading(text, 21)
	label.add_theme_font_override("font", CozyTheme.strong_font())
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


static func note(parent: Control, text: String) -> Label:
	var label := CozyTheme.note(text)
	label.add_theme_font_size_override("font_size", NOTE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


static func button(parent: Control, text: String, action: Callable) -> Button:
	var made := CozyTheme.button(text, action)
	parent.add_child(made)
	return made


## The words tell the value too. "show" turns it into text and may be left out.
static func slider(parent: Control, text: String, lowest: float, highest: float, now: float, change: Callable, show := Callable(), step := 0.01) -> HSlider:
	var label := Label.new()
	label.text = text
	parent.add_child(label)
	var made := HSlider.new()
	made.accessibility_name = text
	made.min_value = lowest
	made.max_value = highest
	made.step = step
	made.value = now
	made.custom_minimum_size.y = 22.0
	made.focus_mode = Control.FOCUS_CLICK
	parent.add_child(made)
	var tell := func(value: float) -> void:
		label.text = "%s: %s" % [text, show.call(value) if show.is_valid() else String.num(value, 2)]
	tell.call(now)
	made.value_changed.connect(func(value: float) -> void:
		tell.call(value)
		change.call(value))
	return made


static func options(parent: Control, text: String, names: Array, now: int, change: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 80.0
	row.add_child(label)
	var made := OptionButton.new()
	made.accessibility_name = text
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.clip_text = true
	made.focus_mode = Control.FOCUS_CLICK
	for name: String in names:
		made.add_item(name)
	made.select(now)
	made.item_selected.connect(change)
	row.add_child(made)
	return made


static func check(parent: Control, text: String, now: bool, change: Callable) -> CheckBox:
	var made := CheckBox.new()
	made.text = text
	made.button_pressed = now
	made.focus_mode = Control.FOCUS_CLICK
	made.toggled.connect(change)
	parent.add_child(made)
	return made
