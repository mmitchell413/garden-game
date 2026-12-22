class_name SettingsCard
extends PanelContainer
## Everything a player can set to their liking, on four pages. Opened from the main menu and
## while taking a break.

signal closed

const PAGES: Array[String] = ["Sound", "View", "Comfort", "Controls"]
const PAGE_SIZE := Vector2(890.0, 388.0)
const LABEL_WIDTH := 300.0
const TEXT_SIZES := {"Usual": 1.0, "Large": 1.12, "Largest": 1.25}

var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _key_buttons: Dictionary[String, Button] = {}
## The action waiting for a new key, or "".
var _asking := ""
var _key_note := CozyTheme.note()
var _previous_keys: Variant = null
var _restore := CozyTheme.button("Restore default keys", _restore_keys)
var _done := CozyTheme.button("Done", close)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var header := HBoxContainer.new()
	var title := CozyTheme.heading("Settings", 62)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var robin := TextureRect.new()
	robin.texture = CozyTheme.art(CozyTheme.Art.ROBIN, 162)
	robin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	robin.custom_minimum_size.x = 174
	robin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(robin)
	column.add_child(header)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	for i in PAGES.size():
		var tab := CozyTheme.tab(PAGES[i], _turn_to.bind(i))
		tab.add_theme_font_size_override("font_size", 23)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tab)
		_tabs.append(tab)
	var stack := Control.new()
	stack.custom_minimum_size = PAGE_SIZE
	column.add_child(stack)
	for page: Control in [_make_sound(), _make_view(), _make_comfort(), _make_controls()]:
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(page)
		_pages.append(page)
	_done.custom_minimum_size.x = 222
	_done.size_flags_horizontal = Control.SIZE_SHRINK_END
	_done.add_theme_font_size_override("font_size", 24)
	column.add_child(_done)
	var fit := func() -> void:
		var compact := get_viewport_rect().size.y < 690
		title.add_theme_font_size_override("font_size", 42 if compact else 62)
		column.add_theme_constant_override("separation", 7 if compact else 14)
	get_viewport().size_changed.connect(fit)
	fit.call()
	Controls.changed.connect(_name_keys)
	visible = false


func open() -> void:
	visible = true
	_turn_to(0)
	_tabs[0].grab_focus()


func close() -> void:
	if not visible:
		return
	_stop_asking()
	_previous_keys = null
	_restore.text = "Restore default keys"
	visible = false
	Settings.save()
	closed.emit()


func _turn_to(page: int) -> void:
	_stop_asking()
	for i in PAGES.size():
		_tabs[i].set_pressed_no_signal(i == page)
		_pages[i].visible = i == page


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _asking != "":
		var click := event as InputEventMouseButton
		var under := get_viewport().gui_get_hovered_control()
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and under is BaseButton and under != _key_buttons[_asking]:
			# On the way to another button, so the question is dropped.
			_stop_asking()
			return
		if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
			if event.is_pressed() and not event.is_echo():
				_take_key(event)
	elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _make_page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 9)
	return page


func _make_sound() -> Control:
	var page := _make_page()
	page.add_theme_constant_override("separation", 21)
	_add_slider(page, "Everything", "main_volume", 0.0, 1.0)
	_add_slider(page, "Tools and footsteps", "effects_volume", 0.0, 1.0)
	_add_slider(page, "Birds and weather", "nature_volume", 0.0, 1.0)
	_add_slider(page, "Music", "music_volume", 0.0, 1.0)
	page.add_child(HSeparator.new())
	_add_switch(page, "Quiet in the background", "quiet_in_background")
	return page


func _make_view() -> Control:
	var page := _make_page()
	_add_choice(page, "Text size", "text_size", TEXT_SIZES)
	_add_slider(page, "Field of view", "field_of_view", 55.0, 100.0)
	_add_slider(page, "Grass density", "grass_density", 0.1, 1.0)
	_add_switch(page, "Lighter drawing, for older computers", "light_detail")
	page.add_child(CozyTheme.note("If the garden feels slow, try this first and then less grass. Small windows always use large text."))
	_add_switch(page, "Fill the whole screen", "full_screen")
	_add_switch(page, "Words on paper, easier to read", "words_on_paper")
	return page


func _make_comfort() -> Control:
	var page := _make_page()
	_add_switch(page, "Walking bob", "head_bob")
	_add_switch(page, "Less motion for plants, view and weather", "less_motion")
	_add_switch(page, "One press instead of holding a button down", "tap_to_hold")
	_add_switch(page, "Press once to skip along", "skip_toggle")
	_add_switch(page, "Show the first-day guide", "show_guide")
	page.add_child(CozyTheme.note("There is no hurry in the garden. When you garden alone, time stops while you take a break, read the journal or stand talking."))
	return page


func _make_controls() -> Control:
	var page := _make_page()
	page.add_theme_constant_override("separation", 12)
	_add_slider(page, "Mouse look speed", "mouse_sensitivity", 0.2, 3.0)
	_add_slider(page, "Controller look speed", "stick_speed", 0.3, 2.0)
	_add_switch(page, "Invert up and down", "invert_look")
	var foot := HBoxContainer.new()
	_key_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_key_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_key_note)
	foot.add_child(CozyTheme.secondary(_restore))
	page.add_child(foot)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	for action: String in Controls.CHANGEABLE:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = Controls.CHANGEABLE[action]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := CozyTheme.tab("", _ask_for_key.bind(action))
		button.custom_minimum_size.x = 190.0
		_key_buttons[action] = button
		row.add_child(button)
		var margin := Control.new()
		margin.custom_minimum_size.x = 14.0
		row.add_child(margin)
		list.add_child(row)
	_name_keys()
	return page


func _restore_keys() -> void:
	_stop_asking()
	if _previous_keys == null:
		_previous_keys = Settings.keys.duplicate()
		Controls.reset_keys()
	else:
		Controls.reset_keys(_previous_keys)
		_previous_keys = null
	_restore.text = "Restore default keys" if _previous_keys == null else "Undo reset"


func _name_keys() -> void:
	for action in _key_buttons:
		var button := _key_buttons[action]
		button.set_pressed_no_signal(action == _asking)
		button.text = "Press a key" if action == _asking else Controls.key_name(action)
	_key_note.text = ("Press it on the keyboard, or any button here to keep the old one." if Controls.is_pad else "Esc keeps the old key.") if _asking != "" \
		else "Choose a key to change it."


func _ask_for_key(action: String) -> void:
	_asking = action
	_name_keys()


func _stop_asking() -> void:
	_asking = ""
	_name_keys()


func _take_key(event: InputEvent) -> void:
	var action := _asking
	if event is InputEventJoypadButton or event.is_action("pause"):
		_stop_asking()
		return
	if Controls.rebind(action, event):
		_previous_keys = null
		_restore.text = "Restore default keys"
		_stop_asking()
	else:
		_key_note.text = "That one always does something else. Try another."


func _add_slider(page: Control, text: String, setting: String, low: float, high: float) -> void:
	var row := HBoxContainer.new()
	row.add_child(_make_label(text))
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 1.0 if setting == "field_of_view" else 0.05
	slider.custom_minimum_size.y = 44
	slider.accessibility_name = text
	slider.value = Settings.get(setting)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Label.new()
	number.add_theme_font_size_override("font_size", 23)
	number.custom_minimum_size.x = 90
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.text = _display_value(setting, slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		number.text = _display_value(setting, value)
		_put(setting, value)
		if setting == "effects_volume":
			Sounds.play("snip"))
	row.add_child(slider)
	row.add_child(number)
	page.add_child(row)


static func _display_value(setting: String, value: float) -> String:
	match setting:
		"field_of_view":
			return "%d°" % roundi(value)
		"mouse_sensitivity", "stick_speed":
			return "%.2f×" % value
		_:
			return "%d%%" % roundi(value * 100)


static func _toggle_texture(on: bool) -> Texture2D:
	return CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="94" height="36"><rect width="94" height="36" rx="18" fill="#%s"/><circle cx="%d" cy="18" r="14" fill="#f7ebd3"/></svg>'
		% ["445c32" if on else "796250", 76 if on else 18])


func _add_switch(page: Control, text: String, setting: String) -> void:
	var switch := CheckButton.new()
	switch.text = text
	switch.button_pressed = Settings.get(setting)
	switch.add_theme_font_size_override("font_size", 22)
	switch.custom_minimum_size.y = 40
	switch.add_theme_icon_override("checked", _toggle_texture(true))
	switch.add_theme_icon_override("unchecked", _toggle_texture(false))
	var state := Label.new()
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	state.grow_vertical = Control.GROW_DIRECTION_BOTH
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.add_theme_color_override("font_color", CozyTheme.PAPER)
	switch.add_child(state)
	var show_state := func(on: bool) -> void:
		state.text = "On" if on else "Off"
		state.offset_left = -94 if on else -62
		state.offset_right = state.offset_left + 54
	show_state.call(switch.button_pressed)
	switch.toggled.connect(func(on: bool) -> void:
		show_state.call(on)
		_put(setting, on))
	page.add_child(switch)


func _add_choice(page: Control, text: String, setting: String, choices: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_make_label(text))
	var group := ButtonGroup.new()
	for choice: String in choices:
		var button := CozyTheme.tab(choice, _put.bind(setting, choices[choice]))
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.button_pressed = is_equal_approx(Settings.get(setting), choices[choice])
		row.add_child(button)
	page.add_child(row)


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 23)
	label.custom_minimum_size.x = LABEL_WIDTH
	return label


func _put(setting: String, value: Variant) -> void:
	Settings.set(setting, value)
	Settings.changed.emit()
