class_name PauseMenu
extends Control
## Settings and the way out. Time stops behind it only when you are gardening alone.

signal resumed
signal left

const KEYS := [
	["WASD", "walk"], ["Shift", "skip along"], ["Space", "hop"], ["G", "wave"],
	["Click", "use tool"], ["1 to 6", "change tool"], ["Q", "right tool"], ["R", "next seeds"],
	["B", "build"], ["C", "calendar"], ["J", "journal and seeds"], ["E", "sleep, talk or travel"],
]
const HOST_KEY := ["T", "let an hour pass"]

var _friends_note := CozyTheme.note()
var _keys := GridContainer.new()
var _build_switch := CheckButton.new()
var _trade_switch := CheckButton.new()
var _back_button := CozyTheme.button("Back to the garden", close)
var _leave_button := CozyTheme.button("", _on_leave_pressed)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = CozyTheme.create()
	var shade := ColorRect.new()
	shade.color = Color(0.12, 0.09, 0.07, 0.4)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 480.0
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	column.add_child(CozyTheme.heading("Taking a break"))
	column.add_child(_friends_note)
	_add_slider(column, "Look speed", "mouse_sensitivity", 0.2, 3.0)
	_add_slider(column, "Field of view", "field_of_view", 55.0, 100.0)
	_add_slider(column, "Grass", "grass_density", 0.1, 1.0)
	_add_switch(column, "Walking bob", "head_bob")
	_add_switch(column, "Invert up and down", "invert_look")
	_add_switch(column, "Friends may build with your coins", "guests_may_build", _build_switch)
	_add_switch(column, "Friends may buy and sell", "guests_may_trade", _trade_switch)
	for switch: CheckButton in [_build_switch, _trade_switch]:
		switch.toggled.connect(func(_on: bool) -> void:
			Session.let_guests(Settings.guests_may_build, Settings.guests_may_trade))
	column.add_child(HSeparator.new())
	_keys.columns = 4
	_keys.add_theme_constant_override("h_separation", 14)
	_keys.add_theme_constant_override("v_separation", 0)
	column.add_child(_keys)
	column.add_child(_back_button)
	column.add_child(_leave_button)
	visible = false


func open() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = Session.mode == Session.Mode.SOLO
	_friends_note.visible = Session.mode == Session.Mode.HOST
	_build_switch.visible = Session.mode == Session.Mode.HOST
	_trade_switch.visible = _build_switch.visible
	var addresses := local_addresses()
	if addresses.is_empty():
		_friends_note.text = "Connect to your home network so friends can visit."
	else:
		_friends_note.text = "Friends on your network can visit you at %s" % " or ".join(addresses)
	_list_keys(KEYS + [HOST_KEY] if Session.is_host() else KEYS)
	var has_guests := Session.is_host() and Session.roster.size() > 1
	_leave_button.text = "Close the garden for everyone" if has_guests else "Leave the garden"
	_back_button.grab_focus()


## Two keys to a line, each beside what it does.
func _list_keys(keys: Array) -> void:
	for old in _keys.get_children():
		_keys.remove_child(old)
		old.queue_free()
	for entry: Array in keys:
		for i in 2:
			var words := CozyTheme.note(entry[i])
			words.autowrap_mode = TextServer.AUTOWRAP_OFF
			words.add_theme_font_size_override("font_size", 18)
			if i == 0:
				words.add_theme_color_override("font_color", CozyTheme.INK)
			else:
				words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_keys.add_child(words)


func close() -> void:
	if not visible:
		return
	_put_away()
	resumed.emit()


func _put_away() -> void:
	visible = false
	get_tree().paused = false
	Settings.save()


## Addresses that computers on the same home network can reach.
static func local_addresses() -> Array[String]:
	var found: Array[String] = []
	for address in IP.get_local_addresses():
		var is_private_172 := address.begins_with("172.") and address.get_slice(".", 1).to_int() in range(16, 32)
		if address.begins_with("192.168.") or address.begins_with("10.") or is_private_172:
			found.append(address)
	return found


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _on_leave_pressed() -> void:
	_put_away()
	left.emit()


func _add_slider(column: Control, text: String, setting: String, low: float, high: float) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 160.0
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = (high - low) / 40.0
	slider.value = Settings.get(setting)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void:
		Settings.set(setting, value)
		Settings.changed.emit())
	row.add_child(slider)
	column.add_child(row)


func _add_switch(column: Control, text: String, setting: String, switch := CheckButton.new()) -> void:
	switch.text = text
	switch.button_pressed = Settings.get(setting)
	switch.toggled.connect(func(on: bool) -> void: Settings.set(setting, on))
	column.add_child(switch)
