class_name MainMenu
extends Control
## The first screen: dress your gnome, then garden alone, host friends or visit one.

signal solo_chosen
signal host_chosen
signal join_chosen(address: String)
signal join_canceled
signal start_over_chosen

const MODEL_SPIN := 0.5
const LOGO := preload("res://assets/ui/brand/logo.png")
## The widest the logo is drawn, and the space kept around it.
const LOGO_WIDTH := 680.0
const LOGO_MARGIN := 32.0
## The height that has room for everything.
const FULL_HEIGHT := 880.0
const WARDROBE_SIZE := Vector2(1080.0, 760.0)

var _name_edit := LineEdit.new()
var _address_edit := LineEdit.new()
var _status := CozyTheme.note()
## Buttons that start a session, which rest while a visit is being arranged.
var _start_buttons: Array[Button] = []
var _visit_button: Button
var _start_over_button: Button
var _last_row: HBoxContainer
var _sure_row: HBoxContainer
var _saved_date := ""
var _is_busy := false
var _settings := SettingsCard.new()
var _panel: Control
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
	_logo.texture = LOGO
	_logo.accessibility_name = "Garden Gnomes"
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)

	var panel := PanelContainer.new()
	panel.position = Vector2(64.0, 160.0)
	panel.custom_minimum_size.x = 440.0
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	_profile.add_theme_constant_override("separation", 14)
	column.add_child(_profile)
	_profile.add_child(_portrait)
	var outfit := VBoxContainer.new()
	outfit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outfit.add_theme_constant_override("separation", 12)
	_profile.add_child(outfit)
	_name_edit.accessibility_name = "Gnome name"
	_name_edit.text = Settings.gnome_name
	_name_edit.max_length = GnomeProfile.MAX_NAME_LENGTH
	_name_edit.placeholder_text = "Your gnome's name"
	outfit.add_child(_name_edit)
	_dress_button = _add_button(outfit, "Wardrobe", _open_wardrobe)
	column.add_child(HSeparator.new())

	_start_buttons.append(_add_button(column, "Garden alone", func() -> void: solo_chosen.emit()))
	_start_buttons[0].add_theme_font_size_override("font_size", 24)
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_saved.add_theme_font_size_override("font_size", 17)
	column.add_child(_saved)
	# A gnome on the way to a friend is already dressed.
	_start_buttons.append(_dress_button)
	column.add_child(HSeparator.new())
	_start_buttons.append(_add_button(column, "Host up to three friends", func() -> void: host_chosen.emit()))
	var visit := HBoxContainer.new()
	visit.add_theme_constant_override("separation", 10)
	column.add_child(visit)
	_address_edit.text = Settings.last_address
	_address_edit.accessibility_name = "Invite code or address"
	_address_edit.placeholder_text = "Invite code or address"
	_address_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address_edit.text_submitted.connect(func(_text: String) -> void: _on_visit_pressed())
	visit.add_child(_address_edit)
	_visit_button = _add_button(visit, "Visit", _on_visit_pressed)
	_add_button(column, "Settings", _open_settings)
	_last_row = _add_pair(column, "Start a new garden", func() -> void: _ask_to_start_over(true), "Quit", func() -> void: get_tree().quit())
	_start_over_button = _last_row.get_child(0)
	column.add_child(_status)
	_sure_row = _add_pair(column, "Keep my garden", func() -> void: _ask_to_start_over(false), "Yes, start fresh", func() -> void: start_over_chosen.emit())
	_sure_row.visible = false
	_status.add_theme_color_override("font_color", CozyTheme.INK)
	_status.visible = false
	_start_over_button.visible = false
	_refresh_model()
	# Clothes may have changed in the garden.
	visibility_changed.connect(_refresh_model)
	_panel = panel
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
		_panel.visible = true
		_logo.visible = true
		_shade.visible = false
		focus_first())
	_make_wardrobe_card(middle)


func _open_settings() -> void:
	_panel.visible = false
	_logo.visible = false
	_shade.visible = true
	_settings.open()


func _make_wardrobe_card(parent: Control) -> void:
	_wardrobe_card.visible = false
	parent.add_child(_wardrobe_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_wardrobe_card.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	header.add_child(CozyTheme.heading("Wardrobe", 36))
	header.add_spacer(false)
	header.add_child(CozyTheme.heading("Changes save as you go.", 20))
	column.add_child(_wardrobe)
	var done := CozyTheme.button("Done", _close_wardrobe)
	column.add_child(done)
	_wardrobe.connect_focus(null, done)
	# Nothing behind the card can take the focus.
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		done.set_focus_neighbor(side, done.get_path_to(done))


func _open_wardrobe() -> void:
	_ask_to_start_over(false)
	_panel.visible = false
	_logo.visible = false
	_shade.visible = true
	_wardrobe_card.custom_minimum_size = WARDROBE_SIZE.min(size - Vector2(40.0, 40.0))
	_wardrobe_card.visible = true
	_wardrobe.refresh()
	_wardrobe.focus_first()


func _close_wardrobe() -> void:
	_wardrobe_card.visible = false
	_panel.visible = true
	_logo.visible = true
	_shade.visible = false
	_refresh_model()
	_dress_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _wardrobe_card.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_close_wardrobe()


func _process(delta: float) -> void:
	if not Settings.less_motion:
		_portrait.model.rotation.y += delta * MODEL_SPIN
	_fit()


## Keep the gnome beside the outfit controls when there is less room above them.
func _fit() -> void:
	var stacked := size.y >= FULL_HEIGHT and not _status.visible
	_profile.vertical = stacked
	_portrait.custom_minimum_size = Vector2(0, 150) if stacked else Vector2(130, 150)
	_panel.reset_size()
	_panel.position.y = clampf(size.y - _panel.size.y - 12.0, 8.0, 160.0)
	# The logo hangs in the middle of the open garden to the right of the panel.
	var left := _panel.position.x + _panel.size.x + LOGO_MARGIN
	var room := size.x - left - LOGO_MARGIN
	var width := clampf(room, 0.0, LOGO_WIDTH)
	_logo.size = Vector2(width, width * LOGO.get_height() / LOGO.get_width())
	_logo.position = Vector2(left + (room - width) / 2.0, LOGO_MARGIN)


func show_status(text := "", busy := false) -> void:
	_status.text = text
	_status.visible = text != ""
	_is_busy = busy
	for button in _start_buttons:
		button.disabled = busy
	_visit_button.text = "Cancel" if busy else "Visit"


## Saves the name typed so far and returns the finished profile.
func take_profile() -> Dictionary:
	Settings.gnome_name = _name_edit.text
	var profile := Settings.profile()
	Settings.gnome_name = profile["name"]
	Settings.save()
	return profile


## Tells the menu which garden is waiting, such as "Spring 5, Year 1", or "" for none.
func set_saved_garden(date: String) -> void:
	_start_buttons[0].text = "Garden alone" if date == "" else "Continue alone"
	_saved.visible = date != ""
	_saved.text = date
	_start_buttons[2].text = "Host this garden for friends" if date != "" else "Host up to three friends"
	_start_over_button.visible = date != ""
	_saved_date = date
	_ask_to_start_over(false)


func focus_first() -> void:
	_start_buttons[0].grab_focus()


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := CozyTheme.button(text, action)
	if text != "Garden alone" and text != "Keep my garden":
		CozyTheme.secondary(button)
	parent.add_child(button)
	return button


## Swaps in a clear choice, with the safe answer where the pointer already is.
func _ask_to_start_over(asking: bool) -> void:
	if asking == _sure_row.visible:
		return
	_sure_row.visible = asking
	_last_row.visible = not asking
	show_status("Replace your garden from %s with a new one on Spring 1?" % _saved_date if asking else "")
	(_sure_row if asking else _last_row).get_child(0).grab_focus()


func _add_pair(column: Control, first: String, on_first: Callable, second: String, on_second: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for button: Button in [_add_button(row, first, on_first), _add_button(row, second, on_second)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


func _on_visit_pressed() -> void:
	_ask_to_start_over(false)
	if _is_busy:
		join_canceled.emit()
		return
	var address := _address_edit.text.strip_edges()
	if address == "":
		show_status("Type the invite code or address your friend sent you. They can find it in their menu, under Friends.")
		return
	Settings.last_address = address
	join_chosen.emit(address)


func _refresh_model() -> void:
	_portrait.model.dress(Settings.profile())
