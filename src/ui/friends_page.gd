class_name FriendsPage
extends VBoxContainer
## Who is in the garden, what they may do, and how to invite more.

## Where friends connect, for opening the way to the internet.
var port := Session.DEFAULT_PORT

var _open_button := CozyTheme.button("Open the garden to friends", _on_open_pressed)
## Everything about friends, while hosting.
var _hosting := VBoxContainer.new()
var _friends_note := CozyTheme.note()
var _invite_button := CozyTheme.button("", _on_invite_pressed)
var _by_hand_button := CozyTheme.secondary(CozyTheme.button("I forwarded the port myself", func() -> void: Session.doorway.open_by_hand()))
var _guests := VBoxContainer.new()
var _code_row := HBoxContainer.new()
var _code := Label.new()
var _copy_button := CozyTheme.button("Copy", _on_copy_pressed)
var _build_switch := CheckButton.new()
var _trade_switch := CheckButton.new()
var _alone := CozyTheme.note()
## The friend whose "Send home" was pressed once, or 0.
var _asked := 0


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	add_child(CozyTheme.heading("Friends in your garden", 30))
	add_child(_alone)
	_guests.add_theme_constant_override("separation", 6)
	add_child(_guests)
	for button: Button in [_open_button, _invite_button, _by_hand_button]:
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_open_button)
	_hosting.add_theme_constant_override("separation", 10)
	add_child(_hosting)
	_add_switch("Friends may build with your coins", "guests_may_build", _build_switch)
	_add_switch("Friends may buy and sell", "guests_may_trade", _trade_switch)
	_hosting.add_child(HSeparator.new())
	_hosting.add_child(CozyTheme.heading("Invite someone", 26))
	_hosting.add_child(_friends_note)
	_code_row.add_theme_constant_override("separation", 14)
	_code.add_theme_font_size_override("font_size", 32)
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_row.add_child(_code)
	_code_row.add_child(_copy_button)
	_hosting.add_child(_code_row)
	_hosting.add_child(_invite_button)
	_hosting.add_child(_by_hand_button)
	Session.doorway.changed.connect(_refresh_open_page)
	Session.roster_changed.connect(_refresh_open_page)


func _refresh_open_page() -> void:
	if is_visible_in_tree():
		_refresh()


func open() -> void:
	_asked = 0
	_open_button.text = "Open the garden to friends"
	_refresh()


func _add_switch(text: String, setting: String, switch: CheckButton) -> void:
	CozyTheme.style_switch(switch, text)
	switch.button_pressed = Settings.get(setting)
	switch.toggled.connect(func(on: bool) -> void:
		Settings.set(setting, on)
		Session.let_guests(Settings.guests_may_build, Settings.guests_may_trade))
	_hosting.add_child(switch)


func _refresh() -> void:
	var is_alone := Session.mode == Session.Mode.SOLO
	_open_button.visible = is_alone
	_hosting.visible = Session.mode == Session.Mode.HOST
	_alone.visible = Session.roster.size() < 2
	_alone.text = "You are gardening alone. Up to three friends can join you here, and may come and go as they please." if is_alone \
		else "Nobody has come by yet."
	_list_guests()
	var addresses := local_addresses()
	var at_home := "At home, friends can visit at %s." % " or ".join(addresses) if not addresses.is_empty() \
		else "Connect to your home network so friends can visit."
	var doorway := Session.doorway
	_code_row.visible = doorway.state == Doorway.State.OPEN and doorway.code != ""
	_by_hand_button.visible = doorway.state == Doorway.State.FAILED and doorway.can_open_by_hand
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


## Everyone else who is here. The host can say goodbye to each.
func _list_guests() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var friend: int = focused.get_meta("friend", 0) if focused and _guests.is_ancestor_of(focused) else 0
	MenuParts.clear(_guests)
	for id: int in Session.roster:
		if id == Session.own_id():
			continue
		var row := HBoxContainer.new()
		var title := Label.new()
		title.text = Session.roster[id]["name"] + (" (host)" if id == Session.HOST_ID else "")
		title.add_theme_font_size_override("font_size", 22)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		_guests.add_child(row)
		if Session.mode != Session.Mode.HOST:
			continue
		var goodbye := CozyTheme.secondary(CozyTheme.button("Yes, say goodbye" if id == _asked else "Send home", _on_goodbye_pressed.bind(id)))
		goodbye.set_meta("friend", id)
		row.add_child(goodbye)
		if id == friend:
			goodbye.grab_focus()
	if friend and not Session.roster.has(friend):
		_invite_button.grab_focus()


## A friend leaves only on the second press.
func _on_goodbye_pressed(id: int) -> void:
	var is_sure := _asked == id
	_asked = 0 if is_sure else id
	if is_sure:
		Session.send_home(id)
	_refresh()


func _on_open_pressed() -> void:
	if Session.open_to_friends(port) != OK:
		_open_button.text = "Could not open. Is another game running?"
		return
	_refresh()
	_invite_button.grab_focus()


func _on_invite_pressed() -> void:
	if Session.doorway.state == Doorway.State.OPEN:
		Session.stop_inviting()
	else:
		Session.doorway.open(port)


func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(Session.doorway.code)
	_copy_button.text = "Copied"


## Addresses that computers on the same home network can reach.
static func local_addresses() -> Array[String]:
	var found: Array[String] = []
	for address in IP.get_local_addresses():
		var is_private_172 := address.begins_with("172.") and address.get_slice(".", 1).to_int() in range(16, 32)
		if address.begins_with("192.168.") or address.begins_with("10.") or is_private_172:
			found.append(address)
	return found
