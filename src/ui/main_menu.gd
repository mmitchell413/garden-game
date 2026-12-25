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
var _model := GnomeModel.new()
var _settings := SettingsCard.new()
var _panel: Control
var _shade := ColorRect.new()
var _logo := TextureRect.new()
var _portrait: Control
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
	_portrait = _make_portrait()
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
	outfit.add_child(_make_swatches("Hat", GnomeProfile.HAT_COLORS, GnomeProfile.HAT_NAMES, "hat"))
	outfit.add_child(_make_swatches("Coat", GnomeProfile.COAT_COLORS, GnomeProfile.COAT_NAMES, "coat"))
	column.add_child(HSeparator.new())

	_start_buttons.append(_add_button(column, "Garden alone", func() -> void: solo_chosen.emit()))
	_start_buttons[0].add_theme_font_size_override("font_size", 24)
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


func _open_settings() -> void:
	_panel.visible = false
	_logo.visible = false
	_shade.visible = true
	_settings.open()


func _process(delta: float) -> void:
	if not Settings.less_motion:
		_model.rotation.y += delta * MODEL_SPIN
	_model.animate(delta, 0.0, 0.0)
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
	_start_buttons[0].text = "Garden alone" if date == "" else "Garden alone (%s)" % date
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


func _make_portrait() -> Control:
	var frame := SubViewportContainer.new()
	frame.custom_minimum_size = Vector2(0.0, 150.0)
	frame.stretch = true
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	frame.add_child(viewport)
	var camera := Camera3D.new()
	camera.fov = 32.0
	camera.position = Vector3(0.0, 0.95, -3.1)
	camera.rotation_degrees = Vector3(-4.0, 180.0, 0.0)
	viewport.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, 150.0, 0.0)
	light.light_color = Color("fff0d8")
	viewport.add_child(light)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("a798b9")
	surroundings.environment.ambient_light_energy = 0.8
	viewport.add_child(surroundings)
	viewport.add_child(_model)
	return frame


func _make_swatches(label_text: String, colors: Array[Color], names: Array[String], setting: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 60.0
	row.add_child(label)
	var group := ButtonGroup.new()
	for i in colors.size():
		var swatch := Button.new()
		swatch.toggle_mode = true
		swatch.button_group = group
		swatch.custom_minimum_size = Vector2(44.0, 36.0)
		swatch.tooltip_text = names[i]
		swatch.accessibility_name = names[i]
		swatch.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var shapes := ["M3 26L16 2L29 26Z", "M2 26Q5 -3 30 10L25 16L19 12L27 26Z",
			"M1 26L3 21L7 20L15 7L24 20L30 21L31 26Z", "M3 26Q13 -8 27 7Q30 17 18 12Q27 9 20 7L29 26Z"]
		if setting == "hat":
			swatch.icon = CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="30" height="30" viewBox="0 0 32 32"><path d="%s" fill="#%s"/></svg>' % [shapes[i], colors[i].to_html(false)])
		else:
			var tick := CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><path d="M5 12L10 18L20 6" stroke="#fff6df" stroke-width="4" fill="none"/></svg>')
			swatch.toggled.connect(func(on: bool) -> void: swatch.icon = tick if on else null)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = colors[i].lightened(0.1) if state == "hover" else colors[i]
			if setting == "hat":
				box.bg_color = CozyTheme.PAPER if state == "hover" else CozyTheme.PAPER_EDGE
			box.set_content_margin_all(2)
			box.set_corner_radius_all(12)
			box.set_border_width_all(4 if state.contains("pressed") else 0)
			box.border_color = CozyTheme.INK
			swatch.add_theme_stylebox_override(state, box)
		swatch.button_pressed = Settings.get(setting) == i
		swatch.pressed.connect(_on_swatch_pressed.bind(setting, i))
		row.add_child(swatch)
	return row


func _on_swatch_pressed(setting: String, index: int) -> void:
	Settings.set(setting, index)
	_ask_to_start_over(false)
	_refresh_model()


func _refresh_model() -> void:
	_model.dress(Settings.profile())
	if _model.rotation.y == 0.0:
		_model.rotation.y = 0.4
