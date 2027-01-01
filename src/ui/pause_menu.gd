class_name PauseMenu
extends Control
## Settings and the way out. Time stops behind it only when you are gardening alone.

signal resumed
signal left

const KEYS := [
	["{walk}", "walk"], ["{look}", "look"], ["{skip_along}", "skip along"], ["{jump}", "hop"],
	["{use_tool}", "use tool"], ["{tools}", "change tool"], ["{right_tool}", "right tool"], ["{next_seed}", "next seeds"],
	["{build}", "build"], ["{calendar}", "calendar"], ["{journal}", "journal and seeds"], ["{inventory}", "inventory and crafting"], ["{interact}", "sleep, talk, travel or brush flowers"],
	["{wave}", "wave"],
]
const HOST_KEY := ["{pass_hour}", "wait one hour alone"]

## Where friends connect, for opening the way to the internet.
var port := Session.DEFAULT_PORT

var _panel := PanelContainer.new()
var _settings := SettingsCard.new()
var _keys := GridContainer.new()
var _shortcuts := CozyTheme.tab("Shortcuts", _toggle_shortcuts)
## Everything about friends, while hosting.
var _friends := VBoxContainer.new()
var _friends_note := CozyTheme.note()
var _open_button := CozyTheme.button("Open the garden to friends", _on_open_pressed)
var _invite_button := CozyTheme.button("", _on_invite_pressed)
var _by_hand_button := CozyTheme.button("I forwarded the port myself", func() -> void: Session.doorway.open_by_hand())
var _guests := VBoxContainer.new()
var _code_row := HBoxContainer.new()
var _code := Label.new()
var _copy_button := CozyTheme.button("Copy", _on_copy_pressed)
var _build_switch := CheckButton.new()
var _trade_switch := CheckButton.new()
var _back_button := CozyTheme.button("Back to the garden", close)
var _leave_button := CozyTheme.button("", _on_leave_pressed)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = CozyTheme.create()
	var shade := ColorRect.new()
	shade.color = Color("38264466")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel.custom_minimum_size.x = 560.0
	center.add_child(_panel)
	center.add_child(_settings)
	_settings.closed.connect(func() -> void:
		_panel.visible = true
		_back_button.grab_focus())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_panel.add_child(scroll)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var fit := func() -> void:
		scroll.custom_minimum_size.y = minf(column.get_combined_minimum_size().y, get_viewport_rect().size.y - 84)
	column.minimum_size_changed.connect(fit)
	get_viewport().size_changed.connect(fit)

	column.add_child(CozyTheme.heading("Taking a break", 42))
	column.add_child(_back_button)
	column.add_child(CozyTheme.secondary(CozyTheme.button("Settings", _on_settings_pressed)))
	column.add_child(CozyTheme.secondary(_open_button))
	column.add_child(_make_friends())
	column.add_child(HSeparator.new())
	column.add_child(_shortcuts)
	_keys.columns = 4
	_keys.add_theme_constant_override("h_separation", 14)
	_keys.add_theme_constant_override("v_separation", 1)
	column.add_child(_keys)
	column.add_child(HSeparator.new())
	column.add_child(CozyTheme.secondary(_leave_button))
	Session.doorway.changed.connect(_refresh_friends)
	Session.roster_changed.connect(_refresh_friends)
	Controls.changed.connect(_list_keys)
	visible = false


func _make_friends() -> Control:
	_friends.add_theme_constant_override("separation", 8)
	_friends.add_child(HSeparator.new())
	_friends.add_child(_friends_note)
	_code_row.add_theme_constant_override("separation", 14)
	_code.add_theme_font_size_override("font_size", 32)
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_row.add_child(_code)
	_code_row.add_child(_copy_button)
	_friends.add_child(_code_row)
	_friends.add_child(_invite_button)
	_friends.add_child(_by_hand_button)
	_guests.add_theme_constant_override("separation", 6)
	_friends.add_child(_guests)
	_add_switch("Friends may build with your coins", "guests_may_build", _build_switch)
	_add_switch("Friends may buy and sell", "guests_may_trade", _trade_switch)
	return _friends


func _add_switch(text: String, setting: String, switch: CheckButton) -> void:
	CozyTheme.style_switch(switch, text)
	switch.button_pressed = Settings.get(setting)
	switch.toggled.connect(func(on: bool) -> void:
		Settings.set(setting, on)
		Session.let_guests(Settings.guests_may_build, Settings.guests_may_trade))
	_friends.add_child(switch)


func open() -> void:
	visible = true
	CozyTheme.reveal(self)
	_panel.visible = true
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_friends()
	_list_keys()
	_back_button.grab_focus()


func _refresh_friends() -> void:
	if not visible or not is_inside_tree():
		return
	get_tree().paused = Session.mode == Session.Mode.SOLO
	_open_button.visible = Session.mode == Session.Mode.SOLO
	_friends.visible = Session.mode == Session.Mode.HOST
	var has_guests := Session.is_host() and Session.roster.size() > 1
	_leave_button.text = "Close the garden for everyone" if has_guests else "Leave the garden"
	var addresses := local_addresses()
	var at_home := "At home, friends can visit at %s." % " or ".join(addresses) if not addresses.is_empty() \
		else "Connect to your home network so friends can visit."
	var doorway := Session.doorway
	_code_row.visible = doorway.state == Doorway.State.OPEN and doorway.code != ""
	_by_hand_button.visible = doorway.state == Doorway.State.FAILED and doorway.can_open_by_hand
	_keys.visible = _shortcuts.button_pressed
	_list_guests()
	_code.text = doorway.code
	_copy_button.text = "Copy"
	_invite_button.disabled = doorway.state == Doorway.State.ASKING
	match doorway.state:
		Doorway.State.SHUT:
			_friends_note.text = at_home
			_invite_button.text = "Invite friends over the internet"
		Doorway.State.ASKING:
			_friends_note.text = at_home
			_invite_button.text = "Asking your router..."
		Doorway.State.OPEN:
			_friends_note.text = "%s\nAnywhere else, they type this code. Share it only with friends: it leads to your home's internet address, and works until you close the garden." % at_home if doorway.code != "" \
				else "%s\nAnywhere else, they type your internet address. So can anyone who finds it, so stop inviting once your friends are here." % at_home
			_invite_button.text = "Stop inviting"
		Doorway.State.FAILED:
			_friends_note.text = "%s\n%s" % [at_home, doorway.trouble]
			_invite_button.text = "Try again"


## Everyone who is visiting, each with a way to say goodbye.
func _list_guests() -> void:
	for old in _guests.get_children():
		_guests.remove_child(old)
		old.queue_free()
	if Session.mode != Session.Mode.HOST:
		return
	for id in Session.roster:
		if id == Session.HOST_ID:
			continue
		var row := HBoxContainer.new()
		var title := Label.new()
		title.text = Session.roster[id]["name"]
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var goodbye := CozyTheme.button("Send home", Session.send_home.bind(id))
		row.add_child(goodbye)
		_guests.add_child(row)


func _on_settings_pressed() -> void:
	_panel.visible = false
	_settings.open()


func _on_open_pressed() -> void:
	if Session.open_to_friends(port) != OK:
		_open_button.text = "Could not open. Is another game running?"
		return
	_refresh_friends()
	_invite_button.grab_focus()


func _on_invite_pressed() -> void:
	if Session.doorway.state == Doorway.State.OPEN:
		Session.stop_inviting()
	else:
		Session.doorway.open(port)


func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(Session.doorway.code)
	_copy_button.text = "Copied"


## Two keys to a line, each beside what it does.
func _toggle_shortcuts() -> void:
	_keys.visible = _shortcuts.button_pressed


func _list_keys() -> void:
	var keys: Array = KEYS + [HOST_KEY] if Session.is_host() and Session.roster.size() <= 1 else KEYS
	for old in _keys.get_children():
		_keys.remove_child(old)
		old.queue_free()
	for entry: Array in keys:
		if entry == HOST_KEY and Controls.name_of("pass_hour") == "?":
			# Controllers have no button to spare for it.
			continue
		for i in 2:
			var words := CozyTheme.note(Controls.fill(entry[i]))
			words.autowrap_mode = TextServer.AUTOWRAP_OFF
			words.add_theme_font_size_override("font_size", 18)
			if i == 0:
				words.add_theme_color_override("font_color", CozyTheme.INK)
				words.add_theme_stylebox_override("normal", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 4, Color("eadac0")))
				words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			else:
				words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_keys.add_child(words)


func close() -> void:
	if not visible:
		return
	_put_away()
	resumed.emit()


func _put_away() -> void:
	_settings.close()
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
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _on_leave_pressed() -> void:
	_put_away()
	left.emit()

