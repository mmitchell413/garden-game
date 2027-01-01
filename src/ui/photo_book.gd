class_name PhotoBook
extends VBoxContainer
## The photograph album: a page of the menu, and what the camera shows after a picture. Its pages
## of small prints lead to one photograph at a time.

signal camera_requested
## Another photograph or page is open.
signal turned

const ALBUM := preload("res://src/garden/photo_album.gd")
const PRINT := Vector2(645.0, 430.0)
const TILE := Vector2(180.0, 120.0)
## The largest text leaves less room.
const SMALL_PRINT := Vector2(477.0, 318.0)
const SMALL_TILE := Vector2(129.0, 86.0)
const ROOMY := 760.0
const COLUMNS := 4
const PER_PAGE := COLUMNS * 3

var album: ALBUM
var _world: World
var _print := TextureRect.new()
var _caption := Label.new()
var _number := Label.new()
var _prints := VBoxContainer.new()
var _sheet := HBoxContainer.new()
var _grid := GridContainer.new()
var _tiles: Array[Button] = []
var _photo := VBoxContainer.new()
var _first_photo := TextureRect.new()
var _guide := CozyTheme.note("Choose a flower to see its photo.")
var _stamps: Array[Button] = []
## Which photograph is open, or was last. The page of small prints is the one that holds it.
var _page := 0
var _is_sheet := true
## The place of the small print under the mouse, or -1.
var _hovered := -1
## Smooth wheels and trackpads send parts of a notch.
var _wheel := 0.0
var _is_stick_pushed := false
## Whether the photograph was opened from the small prints, which going back then returns to.
var _from_sheet := false
var _confirm := false
var _all := CozyTheme.secondary(CozyTheme.button("All photos", show_sheet))
var _previous := CozyTheme.secondary(CozyTheme.button("Newer", _turn.bind(-1)))
var _next := CozyTheme.secondary(CozyTheme.button("Older", _turn.bind(1)))
var _pin := CozyTheme.secondary(CozyTheme.button("Frame at cottage", _frame))
var _delete := CozyTheme.secondary(CozyTheme.button("Delete", _remove))
var _back := CozyTheme.button("Camera", func() -> void: camera_requested.emit())


func use(new_album: ALBUM, world: World) -> void:
	album = new_album
	_world = world


## Opens on the newest small prints.
func open(message := "") -> void:
	album.read()
	_update_frame()
	_page = 0
	_is_sheet = true
	_refresh()
	_focus_sheet()
	# Last, because the small print that gets the focus describes itself.
	if message != "":
		_caption.text = message


## Shows the photograph that was just taken.
func open_newest(message := "") -> void:
	# Keep the snapshot returned by keep() so this is always our own shot.
	_update_frame()
	_page = 0
	_is_sheet = false
	_from_sheet = false
	_refresh()
	if message != "":
		_caption.text = message
	_back.grab_focus()


## Back to the small prints, on the page with the open photograph.
func show_sheet() -> void:
	_is_sheet = true
	_refresh()
	_focus_sheet()


func _show_photo(index: int) -> void:
	_page = index
	_is_sheet = false
	_from_sheet = true
	_refresh()
	_all.grab_focus()


func _focus_sheet() -> void:
	if album.pictures.is_empty():
		_back.grab_focus()
	else:
		_tiles[_page % PER_PAGE].grab_focus()


## A guest may already be looking at the print when the host confirms it.
func confirm_portrait(animal: String) -> void:
	if _page == 0 and not _is_sheet and not _confirm and not album.pictures.is_empty() and album.pictures[0].animal == animal:
		_caption.text = "%s   ·   Added to Wildlife" % animal


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var title := HBoxContainer.new()
	add_child(title)
	title.add_child(CozyTheme.heading("Garden photographs", 34))
	title.add_spacer(false)
	title.add_child(_number)
	add_child(_prints)
	_first_photo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_prints.add_child(_first_photo)
	_prints.add_child(_sheet)
	_sheet.add_theme_constant_override("separation", 28)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_grid.gui_input.connect(_on_wheel)
	_sheet.add_child(_grid)
	for i in PER_PAGE:
		_grid.add_child(_make_tile(i))
	_prints.add_child(_photo)
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override("panel", CozyTheme.slip())
	mat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mat.gui_input.connect(_on_wheel)
	_photo.add_child(mat)
	_print.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_print.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_print.mouse_filter = Control.MOUSE_FILTER_PASS
	mat.add_child(_print)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_caption)
	get_viewport().size_changed.connect(_fit)
	_fit()
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 285
	right.add_theme_constant_override("separation", 1)
	_sheet.add_child(right)
	for group in ["Four seasons", "Wildlife portraits"]:
		right.add_child(CozyTheme.heading(group, 26))
		var list := GridContainer.new()
		list.columns = 2
		list.add_theme_constant_override("v_separation", 1)
		right.add_child(list)
		var names: Array = GardenCalendar.SEASON_NAMES if group == "Four seasons" else ALBUM.ANIMALS
		for item: String in names:
			var stamp := Button.new()
			stamp.alignment = HORIZONTAL_ALIGNMENT_LEFT
			stamp.flat = true
			for state in ["normal", "disabled", "pressed", "hover", "focus"]:
				stamp.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			stamp.add_theme_font_size_override("font_size", 19)
			stamp.add_theme_color_override("font_hover_color", CozyTheme.INK)
			stamp.add_theme_color_override("font_focus_color", CozyTheme.INK)
			stamp.add_theme_color_override("font_disabled_color", CozyTheme.FADED_INK)
			stamp.add_theme_color_override("font_color", CozyTheme.LEAF)
			stamp.add_theme_color_override("font_pressed_color", CozyTheme.LEAF)
			stamp.pressed.connect(func() -> void:
				_show_photo(stamp.get_meta("page")))
			stamp.draw.connect(_stamp_art.bind(stamp))
			stamp.set_meta("subject", item)
			_stamps.append(stamp)
			stamp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			list.add_child(stamp)
	_guide.add_theme_font_size_override("font_size", 17)
	right.add_child(_guide)
	var actions := HBoxContainer.new()
	add_child(actions)
	actions.add_theme_constant_override("separation", 10)
	for button in [_all, _previous, _next, _pin, _delete]:
		actions.add_child(button)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_child(_back)
	_delete.focus_exited.connect(_cancel_delete)


func _fit() -> void:
	var is_roomy := get_viewport_rect().size.y >= ROOMY
	_print.custom_minimum_size = PRINT if is_roomy else SMALL_PRINT
	for tile in _tiles:
		tile.custom_minimum_size = (TILE if is_roomy else SMALL_TILE) + Vector2.ONE * 12.0


func _make_tile(place: int) -> Button:
	var tile := Button.new()
	for state in ["normal", "hover", "pressed", "disabled"]:
		tile.add_theme_stylebox_override(state, CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 6,
			Color("f1e1cb") if state == "normal" else Color.WHITE))
	var image := TextureRect.new()
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(image)
	var pin := TextureRect.new()
	pin.texture = CozyTheme.art(CozyTheme.Art.PIN, 26)
	pin.position = Vector2(8, 4)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(pin)
	tile.pressed.connect(func() -> void: _show_photo(_first() + place))
	tile.focus_entered.connect(func() -> void: _point_at(_first() + place))
	tile.mouse_entered.connect(func() -> void:
		_hovered = place
		_caption.text = _sheet_caption())
	tile.mouse_exited.connect(func() -> void:
		if _hovered == place:
			_hovered = -1
			_caption.text = _sheet_caption())
	tile.gui_input.connect(_on_wheel)
	_tiles.append(tile)
	return tile


func _point_at(index: int) -> void:
	_page = index
	_caption.text = _describe(index)


## Describes the small print under the mouse, or else the one with the focus.
func _sheet_caption() -> String:
	var index := _first() + _hovered
	if _hovered >= 0 and index < album.pictures.size():
		return _describe(index)
	if album.pictures.is_empty() and album.readable:
		return "A flower, a friend or a favorite corner of the garden can start your album."
	if album.pictures.is_empty() or _tiles.any(func(tile: Button) -> bool: return tile.has_focus()):
		return _describe(_page)
	return "Choose a photo to see it large."


## The first photograph on the open page of small prints.
func _first() -> int:
	return _page - _page % PER_PAGE


func _on_wheel(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_wheel += (button.factor if button.factor > 0.0 else 1.0) * (1.0 if button.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
		if absf(_wheel) >= 0.99:
			_turn(signi(roundi(_wheel)))
			_wheel = 0.0
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventJoypadMotion:
		if _push_stick(event):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_home") or event.is_action_pressed("ui_end"):
		_page = 0 if event.is_action_pressed("ui_home") else maxi(0, album.pictures.size() - 1)
		_refresh()
		if _is_sheet:
			_focus_sheet()
	elif event.is_action_pressed("ui_page_down", true) or event.is_action_pressed("ui_page_up", true):
		_turn(1 if event.is_action_pressed("ui_page_down", true) else -1)
	elif event.is_action_pressed("ui_cancel") and _confirm:
		_cancel_delete()
	elif event.is_action_pressed("ui_cancel") and has_way_back():
		show_sheet()
	else:
		return
	get_viewport().set_input_as_handled()


func _stamp_art(stamp: Button) -> void:
	var at := Vector2(14, stamp.size.y / 2)
	if stamp.has_focus() or stamp.is_hovered() and not stamp.disabled:
		stamp.draw_line(Vector2(32, stamp.size.y - 1), Vector2(minf(200.0, stamp.size.x - 8.0), stamp.size.y - 1), CozyTheme.LEAF, 2)
	if stamp.disabled:
		stamp.draw_arc(at, 7, 0, TAU, 20, Color("ae9066"), 1.5, true)
		return
	for i in 6:
		stamp.draw_circle(at + Vector2.from_angle(i * TAU / 6) * 6, 4.5, CozyTheme.LEAF, true, -1, true)
	stamp.draw_circle(at, 4, Palette.MUSTARD, true, -1, true)


## The right stick turns once for each push.
func _push_stick(event: InputEvent) -> bool:
	if not event.is_action("look_down") and not event.is_action("look_up"):
		return false
	var push := event.get_action_strength("look_down") - event.get_action_strength("look_up")
	if absf(push) < 0.3:
		_is_stick_pushed = false
	elif absf(push) > 0.6 and not _is_stick_pushed:
		_is_stick_pushed = true
		_turn(1 if push > 0.0 else -1)
	return true


## One photograph further, or one page of small prints.
func _turn(step: int) -> void:
	var last := maxi(0, album.pictures.size() - 1)
	var had_focus := _tiles.any(func(tile: Button) -> bool: return tile.has_focus())
	if not _is_sheet:
		_page = clampi(_page + step, 0, last)
	elif _first() + step * PER_PAGE >= 0 and _first() + step * PER_PAGE <= last:
		_page = _first() + step * PER_PAGE
	else:
		return
	var held: Button = _previous if _previous.has_focus() else _next if _next.has_focus() else null
	_refresh()
	if had_focus:
		_focus_sheet()
	elif held and held.disabled:
		(_next if held == _previous else _previous).grab_focus()


## Whether leaving goes back to the small prints first.
func has_way_back() -> bool:
	return not _is_sheet and _from_sheet


func _refresh() -> void:
	_confirm = false
	turned.emit()
	_delete.text = "Delete"
	var count := album.pictures.size()
	_sheet.visible = _is_sheet and count > 0
	_first_photo.visible = count == 0
	if count == 0:
		_first_photo.texture = ToolIcons.companion("clover", 124, Session.garden.market.has_companion("clover"))
	_back.text = "Take your first photo" if album.pictures.is_empty() else "Camera"
	_photo.visible = not _is_sheet
	for button in [_all, _pin, _delete]:
		button.visible = not _is_sheet
	if _is_sheet:
		_refresh_sheet(count)
		_skip_disabled()
		_caption.text = _sheet_caption()
		return
	_hovered = -1
	_caption.text = _describe(_page)
	_number.text = "%d of %d" % [_page + 1, count] if count else ""
	_previous.disabled = _page == 0
	_next.disabled = _page >= count - 1
	_pin.disabled = count == 0 or not album.readable
	_delete.disabled = _pin.disabled
	_pin.text = "Unframe" if count and _page == album.favorite else "Frame at cottage"
	_print.texture = album.texture(_page)
	_skip_disabled()


## A controller would otherwise stop at buttons that do nothing.
func _skip_disabled() -> void:
	for button in [_previous, _next]:
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL


## Whether there is more than fits on one page.
func has_more() -> bool:
	return album != null and album.pictures.size() > (PER_PAGE if _is_sheet else 1)


func _refresh_sheet(count: int) -> void:
	var pages := maxi(1, ceili(float(count) / PER_PAGE))
	var open_page := _page / PER_PAGE
	_number.text = "" if count == 0 else "1 photo" if count == 1 else "%d photos" % count
	if pages > 1:
		_number.text += "   ·   Page %d of %d" % [open_page + 1, pages]
	_previous.visible = pages > 1
	_next.visible = pages > 1
	_previous.disabled = open_page == 0
	_next.disabled = open_page >= pages - 1
	for i in PER_PAGE:
		var tile := _tiles[i]
		var index := _first() + i
		var is_taken := index < count
		# An empty place keeps its room, so that the page never changes size.
		tile.disabled = not is_taken
		tile.focus_mode = Control.FOCUS_ALL if is_taken else Control.FOCUS_NONE
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_taken else Control.CURSOR_ARROW
		tile.self_modulate.a = 1.0 if is_taken else 0.35
		tile.get_child(0).texture = album.thumbnail(index)
		tile.get_child(1).visible = is_taken and index == album.favorite
		tile.accessibility_name = _describe(index) if is_taken else ""
	_refresh_stamps()
	_guide.visible = _stamps.any(func(stamp: Button) -> bool: return not stamp.disabled)


func _refresh_stamps() -> void:
	var earned := {}
	for i in range(album.pictures.size() - 1, -1, -1):
		var entry := album.pictures[i]
		earned[GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(entry.day)]] = i
		earned[ALBUM.stamp(entry.animal)] = i
	for stamp in _stamps:
		var item: String = stamp.get_meta("subject")
		var done := earned.has(item)
		stamp.text = "       " + item
		stamp.disabled = not done
		stamp.set_meta("page", earned.get(item, 0))
		stamp.queue_redraw()
		if done:
			stamp.add_theme_font_override("font", CozyTheme.strong_font())
		else:
			stamp.remove_theme_font_override("font")


func _describe(index: int) -> String:
	if not album.readable:
		return "Your photos are safe, but there is no room to open the album. Free some disk space and start the game again." if album.needs_room else "Album could not be read."
	if index >= album.pictures.size():
		return "Photograph each season and center wildlife in the frame."
	var photo := album.pictures[index]
	var subject: String = photo.animal + "   ·   " if photo.animal != "" else ""
	var framed := "   ·   Framed at cottage" if index == album.favorite else ""
	return "%s%s   ·   %s%s" % [subject, Place.find(photo.place).title, GardenCalendar.label(photo.day), framed]


func _frame() -> void:
	var file := album.name_at(_page)
	var saved := album.frame(-1 if _page == album.favorite else _page)
	_after_edit(file)
	if not saved:
		_caption.text = "Could not update the frame."


func _update_frame() -> void:
	if _world and album.readable:
		_world.frame_photo(album.texture(album.favorite))


## Another window can change the order while a full-size print is open.
func _after_edit(file: String) -> void:
	_update_frame()
	if album.pictures.is_empty():
		_page = 0
		show_sheet()
		return
	var at := album.index_of(file)
	_page = at if at >= 0 else mini(_page, album.pictures.size() - 1)
	_refresh()


func _cancel_delete() -> void:
	if _confirm:
		_confirm = false
		_delete.text = "Delete"
		_caption.text = _describe(_page)


func _remove() -> void:
	if not _confirm:
		_confirm = true
		_delete.text = "Confirm delete"
		var lost := album.lost_stamps(_page)
		_caption.text = "Delete this photo?" if lost.is_empty() else "Deleting removes these stamps — " + ", ".join(lost)
		return
	var target := album.name_at(_page)
	var neighbor := album.name_at(_page + 1 if _page + 1 < album.pictures.size() else _page - 1)
	var saved := album.remove(_page)
	_after_edit(neighbor if saved else target)
	if not saved:
		_caption.text = "Could not delete the photo."
	elif not _is_sheet:
		_delete.grab_focus()
