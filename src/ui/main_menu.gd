class_name MainMenu
extends Control
## The first screen: dress your gnome, then garden alone, host friends or visit one.

signal solo_chosen
signal host_chosen
signal join_chosen(address: String)
signal join_canceled
signal garden_chosen(slot: int)

const MODEL_SPIN := 0.5
const LOGO := preload("res://assets/ui/brand/logo.png")
const CREDITS := preload("res://src/ui/credits.gd")
const WARDROBE_SIZE := Vector2(1080.0, 828.0)

var _name_edit := LineEdit.new()
var _address_edit := LineEdit.new()
var _status := CozyTheme.note()
var _home := VBoxContainer.new()
var _friends := VBoxContainer.new()
var _gardens := VBoxContainer.new()
var _player := CozyTheme.heading("", 31)
var _garden := CozyTheme.heading("", 31)
var _weather := TextureRect.new()
var _play := CozyTheme.button("Start gardening", func() -> void: solo_chosen.emit())
var _host := CozyTheme.button("Host up to three friends", _on_host_pressed)
var _play_together: Button
var _choose: Button
var _options: Button
var _back: Button
var _visit_button: Button
var _slots := OptionButton.new()
var _rename := preload("res://src/ui/paper_dialog.gd").new()
var _credits := CREDITS.new()
var _save_name := CozyTheme.button("Save name", _save_garden_name)
var _name_hint := CozyTheme.note()
var _garden_name := LineEdit.new()
var _rename_button: Button
var _new_button: Button
var _next_slot := 1
var _naming_slot := 0
var _previous_slot := 0
var _is_busy := false
var _settings := SettingsCard.new()
var _title := VBoxContainer.new()
var _panel := PanelContainer.new()
var _shade := ColorRect.new()
var _logo := TextureRect.new()
var _portrait := GnomePortrait.new()
var _saved := CozyTheme.note()
var _wardrobe := Wardrobe.new()
var _wardrobe_card := PanelContainer.new()
var _dress_button: Button
var _profile := BoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = CozyTheme.create()
	_title.add_theme_constant_override("separation", 18)
	add_child(_title)
	_logo.texture = LOGO
	_logo.accessibility_name = "Gnomegrown"
	_logo.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(_logo)

	_panel.custom_minimum_size.x = 440.0
	_title.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)

	_profile.add_theme_constant_override("separation", 14)
	column.add_child(_profile)
	var divider := HSeparator.new()
	_profile.visibility_changed.connect(func() -> void: divider.visible = _profile.visible)
	_portrait.custom_minimum_size = Vector2(108, 124)
	_profile.add_child(_portrait)
	var outfit := MenuParts.column(_profile)
	outfit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_player.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_player.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outfit.add_child(_player)
	_dress_button = _add_button(outfit, "Name & wardrobe", _open_wardrobe)
	column.add_child(divider)

	var place := HBoxContainer.new()
	place.add_theme_constant_override("separation", 14)
	column.add_child(place)
	_weather.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	place.add_child(_weather)
	var details := MenuParts.column(place)
	details.add_theme_constant_override("separation", 0)
	_garden.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(_garden)
	_saved.add_theme_font_size_override("font_size", 18)
	details.add_child(_saved)

	for page in [_home, _friends, _gardens]:
		column.add_child(page)
		page.add_theme_constant_override("separation", 14)
		page.visible = page == _home
	_home.add_child(_play)
	_play.add_theme_font_size_override("font_size", 24)
	_play_together = _add_button(_home, "Play with friends", _open_friends)
	_choose = _add_button(_home, "Choose or start a garden", _open_gardens)
	_home.add_child(HSeparator.new())
	var row := _add_pair(_home, "Settings", _open_settings, "Quit", func() -> void: get_tree().quit())
	_options = row.get_child(0)
	var credits := _add_button(row, "Credits", func() -> void: _credits.open(_title))
	credits.size_flags_horizontal = SIZE_EXPAND_FILL
	row.move_child(credits, 1)
	var build := CozyTheme.note(CREDITS.build_label())
	build.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build.add_theme_font_size_override("font_size", 16)
	_home.add_child(build)

	_friends.add_child(_host)
	_friends.add_child(HSeparator.new())
	_friends.add_child(CozyTheme.heading("Visit a friend", 26))
	_address_edit.text = Settings.last_address
	_address_edit.accessibility_name = "Invite code or address"
	_address_edit.placeholder_text = "Invite code or address"
	_address_edit.text_submitted.connect(func(_text: String) -> void: _on_visit_pressed())
	_friends.add_child(_address_edit)
	_visit_button = _add_button(_friends, "Visit", _on_visit_pressed)

	_slots.accessibility_name = "Saved garden"
	_slots.fit_to_longest_item = false
	_slots.clip_text = true
	_slots.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_slots.item_selected.connect(_select_slot)
	_gardens.add_child(_slots)
	_rename_button = _add_button(_gardens, "Rename", _edit_garden_name)
	_gardens.add_child(HSeparator.new())
	_gardens.add_child(CozyTheme.note("Each garden has its own page. Starting another keeps your saved gardens safe."))
	_new_button = _add_button(_gardens, "Start a new garden", _new_garden)
	_gardens.add_child(CozyTheme.button("Choose this garden", focus_first))
	_make_rename()
	column.add_child(_status)
	_status.add_theme_color_override("font_color", CozyTheme.INK)
	_status.visible = false
	_back = _add_button(column, "Back", _back_home)
	_back.visible = false
	_refresh_model()
	# Clothes may have changed in the garden.
	visibility_changed.connect(_refresh_model)
	_shade.color = Color("38264466")
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_settings)
	add_child(middle)
	_settings.closed.connect(func() -> void:
		_title.visible = true
		_shade.visible = false
		_options.grab_focus())
	_make_wardrobe_card(middle)
	add_child(_credits)


func _open_friends() -> void:
	_home.hide()
	_profile.hide()
	_friends.show()
	_back.show()
	show_status()
	if Settings.prefer_visiting:
		_address_edit.grab_focus()
	else:
		_host.grab_focus()


func _open_gardens() -> void:
	_previous_slot = _slots.get_selected_metadata()
	_home.hide()
	_profile.hide()
	_gardens.show()
	_back.show()
	show_status()
	_slots.grab_focus()


func _select_slot(index: int) -> void:
	garden_chosen.emit(_slots.get_item_metadata(index))
	_slots.grab_focus()


func _new_garden() -> void:
	_naming_slot = _next_slot
	_name_hint.text = "Cottage Hollow · Spring 1\nYour other gardens will stay safe."
	_garden_name.text = GardenStore.slot_name(_naming_slot)
	_save_name.disabled = false
	_save_name.text = "Create garden"
	_rename.present(_panel, "A fresh page", _garden_name)
	_garden_name.select_all()


func _back_home() -> void:
	if _is_busy:
		join_canceled.emit()
		return
	if _gardens.visible and _previous_slot != _slots.get_selected_metadata():
		garden_chosen.emit(_previous_slot)
	var button := _play_together if _friends.visible else _choose
	focus_first()
	button.grab_focus()


func _open_settings() -> void:
	_title.visible = false
	_shade.visible = true
	_settings.open()


func _make_wardrobe_card(parent: Control) -> void:
	_wardrobe_card.visible = false
	parent.add_child(_wardrobe_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_wardrobe_card.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	header.add_child(CozyTheme.heading("My gnome", 32))
	_name_edit.accessibility_name = "Gnome name"
	_name_edit.text = Settings.gnome_name
	_name_edit.max_length = GnomeProfile.MAX_NAME_LENGTH
	_name_edit.placeholder_text = "Your gnome’s name"
	_name_edit.custom_minimum_size.x = 300
	_name_edit.text_submitted.connect(func(_text: String) -> void: _close_wardrobe())
	header.add_child(_name_edit)
	header.add_spacer(false)
	header.add_child(CozyTheme.heading("Changes save as you go.", 20))
	_wardrobe.with_tabs = true
	column.add_child(_wardrobe)
	var done := CozyTheme.button("Done", _close_wardrobe)
	column.add_child(done)
	_wardrobe.connect_focus(null, done)
	# Nothing behind the card can take the focus.
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		done.set_focus_neighbor(side, done.get_path_to(done))


func _open_wardrobe() -> void:
	_title.visible = false
	_shade.visible = true
	_wardrobe_card.custom_minimum_size = WARDROBE_SIZE.min(size - Vector2(40.0, 40.0))
	_wardrobe_card.visible = true
	_wardrobe.refresh()
	_wardrobe.focus_first()


func _close_wardrobe() -> void:
	_wardrobe_card.visible = false
	take_profile()
	_name_edit.text = Settings.gnome_name
	_title.visible = true
	_shade.visible = false
	_refresh_model()
	_dress_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		return
	if _title.visible and not _home.visible:
		get_viewport().set_input_as_handled()
		_back_home()
	elif _wardrobe_card.visible:
		get_viewport().set_input_as_handled()
		_close_wardrobe()


func _process(delta: float) -> void:
	if not Settings.less_motion and visible and _title.visible:
		_portrait.model.rotation.y += delta * MODEL_SPIN
	_fit()


func _fit() -> void:
	_title.reset_size()
	# Long names and status messages can make the column taller at Largest.
	var fit := minf(1.0, (size.y - 32.0) / _title.size.y)
	_title.scale = Vector2.ONE * fit
	_title.position = Vector2(64.0, roundf((size.y - _title.size.y * fit) * 0.5))


func show_status(text := "", busy := false) -> void:
	if busy and not _friends.visible:
		_open_friends()
	_status.text = text
	if _friends.visible and text == "":
		_status.text = "Your friend’s invite code is in their Friends menu."
	_status.visible = _friends.visible or text != ""
	_status.custom_minimum_size.y = 86 if _friends.visible else 0
	_is_busy = busy
	_host.disabled = busy
	_address_edit.editable = not busy
	_back.disabled = busy
	_visit_button.text = "Cancel" if busy else "Visit"
	if busy:
		_visit_button.grab_focus()


## Saves the name typed so far and returns the finished profile.
func take_profile() -> Dictionary:
	Settings.gnome_name = _name_edit.text
	var profile := Settings.profile()
	Settings.gnome_name = profile["name"]
	Settings.save()
	return profile


func _make_rename() -> void:
	add_child(_rename)
	_rename.body.add_child(_name_hint)
	_garden_name.accessibility_name = "Garden name"
	_garden_name.max_length = GardenStore.NAME_LIMIT
	_garden_name.custom_minimum_size.x = 360
	_rename.body.add_child(_garden_name)
	_rename.actions.add_child(CozyTheme.secondary(CozyTheme.button("Cancel", _rename.dismiss)))
	_rename.actions.add_child(_save_name)
	_rename.canceled.connect(_rename.dismiss)
	_garden_name.text_submitted.connect(func(_text: String) -> void: _save_garden_name())
	_garden_name.text_changed.connect(func(value: String) -> void:
		_save_name.disabled = value.strip_edges().is_empty())


func _edit_garden_name() -> void:
	_naming_slot = _slots.get_selected_metadata()
	_save_name.text = "Save name"
	_name_hint.text = _saved.text
	_garden_name.text = _garden.text
	_save_name.disabled = false
	_rename.present(_panel, "Name your garden", _garden_name)
	_garden_name.select_all()


func _save_garden_name() -> void:
	var slot := _naming_slot
	var label := _garden_name.text.strip_edges()
	if label.is_empty():
		return
	if GardenStore.rename_slot(slot, label) != OK:
		_name_hint.text = "Couldn’t save this name. Please try again."
		return
	if slot == _next_slot:
		_rename.dismiss()
		garden_chosen.emit(slot)
		focus_first()
		return
	_garden.text = label
	_slots.set_item_text(_slots.selected, "%d · %s" % [slot, label])
	_rename_button.text = "Rename"
	_new_button.visible = true
	_rename.dismiss()


## Tells the menu which garden is waiting, such as "Spring 5, Year 1", or "" for none.
func set_saved_garden(slots: Array[int], current: int, date: String) -> void:
	_slots.clear()
	for slot in slots:
		var label := GardenStore.slot_name(slot)
		_slots.add_item("%d · %s" % [slot, label] if GardenStore.has_slot_name(slot) else label)
		_slots.set_item_metadata(_slots.item_count - 1, slot)
	_slots.select(slots.find(current))
	var fresh := date == "" and not GardenStore.has_slot_name(current)
	_rename_button.text = "Name garden" if fresh else "Rename"
	_next_slot = slots.back() + 1
	_play.text = "Start gardening" if date == "" else "Continue alone"
	_garden.text = GardenStore.slot_name(current)
	_weather.texture = ToolIcons.weather(Session.today().kind, 54) if date != "" else CozyTheme.art(CozyTheme.Art.SUN, 54)
	_weather.accessibility_name = Session.today().name_text() if date != "" else "Spring"
	_saved.text = date if date != "" else "Cottage Hollow · Spring 1"
	_host.text = "Host this garden for friends" if date != "" else "Host up to three friends"
	_new_button.visible = not fresh


func focus_first() -> void:
	_home.show()
	_profile.show()
	_friends.hide()
	_gardens.hide()
	_back.hide()
	show_status()
	_play.grab_focus()


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := CozyTheme.secondary(CozyTheme.button(text, action))
	parent.add_child(button)
	return button


func _add_pair(column: Control, first: String, on_first: Callable, second: String, on_second: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for button: Button in [_add_button(row, first, on_first), _add_button(row, second, on_second)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


func _on_host_pressed() -> void:
	Settings.prefer_visiting = false
	host_chosen.emit()


func _on_visit_pressed() -> void:
	if _is_busy:
		join_canceled.emit()
		return
	Settings.prefer_visiting = true
	var address := _address_edit.text.strip_edges()
	if address == "":
		show_status("Type the invite code or address your friend sent you. They can find it in their menu, under Friends.")
		return
	Settings.last_address = address
	join_chosen.emit(address)


func _refresh_model() -> void:
	_player.text = Settings.profile()["name"]
	_portrait.model.dress(Settings.profile())
	_portrait.model.rotation.y = 0.0
