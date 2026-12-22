class_name SettingsCard
extends PanelContainer
## Everything a player can set to their liking, on four pages. Opened from the main menu and
## while taking a break.

signal closed

const PAGES: Array[String] = ["Sound", "View", "Comfort", "Controls"]
const PAGE_SIZE := Vector2(640.0, 420.0)
const LABEL_WIDTH := 250.0
const TEXT_SIZES := {"Usual": 1.0, "Large": 1.12, "Largest": 1.25}

var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _key_buttons: Dictionary[String, Button] = {}
## The action waiting for a new key, or "".
var _asking := ""
var _key_note := CozyTheme.note()
var _done := CozyTheme.button("Done", close)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	column.add_child(CozyTheme.heading("Settings"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	for i in PAGES.size():
		var tab := CozyTheme.tab(PAGES[i], _turn_to.bind(i))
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
	column.add_child(_done)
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
	page.add_theme_constant_override("separation", 12)
	return page


func _make_sound() -> Control:
	var page := _make_page()
	_add_slider(page, "Everything", "main_volume", 0.0, 1.0)
	_add_slider(page, "Tools and footsteps", "effects_volume", 0.0, 1.0)
	_add_slider(page, "Birds and weather", "nature_volume", 0.0, 1.0)
	_add_slider(page, "Music", "music_volume", 0.0, 1.0)
	_add_switch(page, "Quiet while another window is in front", "quiet_in_background")
	return page


func _make_view() -> Control:
	var page := _make_page()
	_add_choice(page, "Text size", "text_size", TEXT_SIZES)
	_add_slider(page, "Field of view", "field_of_view", 55.0, 100.0)
	_add_slider(page, "Grass", "grass_density", 0.1, 1.0)
	_add_switch(page, "Lighter drawing, for older computers", "light_detail")
	page.add_child(CozyTheme.note("If the garden feels slow, try this first and then less grass. Small windows always use large text."))
	_add_switch(page, "Fill the whole screen", "full_screen")
	_add_switch(page, "Words on paper, easier to read", "words_on_paper")
	return page


func _make_comfort() -> Control:
	var page := _make_page()
	_add_switch(page, "Walking bob", "head_bob")
	_add_switch(page, "Less motion: calmer plants, view and weather", "less_motion")
	_add_switch(page, "One press instead of holding a button down", "tap_to_hold")
	_add_switch(page, "Press once to skip along", "skip_toggle")
	_add_switch(page, "Show the first-day guide", "show_guide")
	page.add_child(CozyTheme.note("There is no hurry in the garden. When you garden alone, time stops while you take a break, read the journal or stand talking."))
	return page


func _make_controls() -> Control:
	var page := _make_page()
	_add_slider(page, "Look speed, mouse", "mouse_sensitivity", 0.2, 3.0)
	_add_slider(page, "Look speed, controller", "stick_speed", 0.3, 2.0)
	_add_switch(page, "Invert up and down", "invert_look")
	var foot := HBoxContainer.new()
	_key_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_key_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_key_note)
	foot.add_child(CozyTheme.button("Usual keys", func() -> void:
		_stop_asking()
		Controls.reset_keys()))
	page.add_child(foot)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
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


func _name_keys() -> void:
	for action in _key_buttons:
		var button := _key_buttons[action]
		button.set_pressed_no_signal(action == _asking)
		button.text = "Press a key" if action == _asking else Controls.key_name(action)
	_key_note.text = ("Press it on the keyboard, or any button here to keep the old one." if Controls.is_pad else "Esc keeps the old key.") if _asking != "" \
		else "Choose a key of the keyboard to change it."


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
		_stop_asking()
	else:
		_key_note.text = "That one always does something else. Try another."


func _add_slider(page: Control, text: String, setting: String, low: float, high: float) -> void:
	var row := HBoxContainer.new()
	row.add_child(_make_label(text))
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = (high - low) / 20.0
	slider.value = Settings.get(setting)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void:
		_put(setting, value)
		if setting == "effects_volume":
			Sounds.play("snip"))
	row.add_child(slider)
	page.add_child(row)


func _add_switch(page: Control, text: String, setting: String) -> void:
	var switch := CheckButton.new()
	switch.text = text
	switch.button_pressed = Settings.get(setting)
	switch.toggled.connect(func(on: bool) -> void: _put(setting, on))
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
	label.custom_minimum_size.x = LABEL_WIDTH
	return label


func _put(setting: String, value: Variant) -> void:
	Settings.set(setting, value)
	Settings.changed.emit()
