extends Control
## The viewfinder and album replace the HUD. Only the landscape inside the border is saved.

var album := preload("res://src/garden/photo_album.gd").new()
var _world: World
var _hud: Hud
var _finder := Control.new()
var _book := CenterContainer.new()
var _hint := Label.new()
var _subject := Label.new()
var _print := TextureRect.new()
var _caption := Label.new()
var _number := Label.new()
var _stamps: Array[Button] = []
var _page := 0
var _confirm := false
var _busy := false
var _zoom := false
var _animal := ""
var _back := CozyTheme.button("Camera", _aim)
var _previous := CozyTheme.secondary(CozyTheme.button("Newer", _turn.bind(-1)))
var _next := CozyTheme.secondary(CozyTheme.button("Older", _turn.bind(1)))
var _pin := CozyTheme.button("Frame at cottage", _frame)
var _delete := CozyTheme.secondary(CozyTheme.button("Delete", _remove))


func setup(world: World, hud: Hud) -> void:
	theme = CozyTheme.create()
	mouse_filter = MOUSE_FILTER_IGNORE
	_finder.mouse_filter = MOUSE_FILTER_IGNORE
	_world = world
	_hud = hud
	Controls.changed.connect(_update_hint)
	album.read()
	_world.frame_photo(album.texture(album.favorite))
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_finder)
	_finder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_finder.draw.connect(_draw_finder)
	_finder.resized.connect(_finder.queue_redraw)
	for label in [_hint, _subject]:
		_finder.add_child(label)
		CozyTheme.float_text(label, 22)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_hint.offset_top = -52
	_subject.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_subject.offset_top = 16
	add_child(_book)
	_book.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_make_book()
	Session.day_started.connect(func(_day: int, _notes: Array[String]) -> void: close())
	Session.setting_out.connect(func(_place: Place) -> void: close())
	Session.trip_changed.connect(func() -> void:
		if not Session.trip.is_empty():
			close())


func _make_book() -> void:
	var panel := PanelContainer.new()
	_book.add_child(panel)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	panel.add_child(page)
	var title := HBoxContainer.new()
	page.add_child(title)
	title.add_child(CozyTheme.heading("Garden photographs", 34))
	title.add_spacer(false)
	title.add_child(_number)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 28)
	page.add_child(spread)
	var left := VBoxContainer.new()
	spread.add_child(left)
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override("panel", CozyTheme.slip())
	left.add_child(mat)
	_print.custom_minimum_size = Vector2(606, 404)
	_print.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_print.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mat.add_child(_print)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_caption)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 285
	spread.add_child(right)
	for group in ["Four seasons", "Wildlife portraits"]:
		right.add_child(CozyTheme.heading(group, 27))
		var names: Array = GardenCalendar.SEASON_NAMES if group == "Four seasons" else album.ANIMALS
		for item: String in names:
			var stamp := Button.new()
			stamp.alignment = HORIZONTAL_ALIGNMENT_LEFT
			stamp.flat = true
			for state in ["normal", "disabled", "pressed", "hover", "focus"]:
				stamp.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			stamp.add_theme_font_size_override("font_size", 20)
			stamp.add_theme_color_override("font_hover_color", CozyTheme.INK)
			stamp.add_theme_color_override("font_focus_color", CozyTheme.INK)
			stamp.add_theme_color_override("font_disabled_color", CozyTheme.FADED_INK)
			stamp.add_theme_color_override("font_color", CozyTheme.LEAF)
			stamp.add_theme_color_override("font_pressed_color", CozyTheme.LEAF)
			stamp.pressed.connect(func() -> void:
				_page = stamp.get_meta("page")
				_refresh())
			stamp.draw.connect(_stamp_art.bind(stamp))
			stamp.set_meta("subject", item)
			_stamps.append(stamp)
			right.add_child(stamp)
	var guide := CozyTheme.note("Choose a flower to see its photo.")
	guide.add_theme_font_size_override("font_size", 17)
	right.add_child(guide)
	var actions := HBoxContainer.new()
	page.add_child(actions)
	actions.add_theme_constant_override("separation", 10)
	for button in [_previous, _next, _pin, _delete]:
		actions.add_child(button)
	actions.add_spacer(false)
	actions.add_child(_back)
	actions.add_child(CozyTheme.secondary(CozyTheme.button("Close", close)))


func _stamp_art(stamp: Button) -> void:
	var at := Vector2(14, stamp.size.y / 2)
	if stamp.has_focus() or stamp.is_hovered() and not stamp.disabled:
		stamp.draw_line(Vector2(32, stamp.size.y - 1), Vector2(200, stamp.size.y - 1), CozyTheme.LEAF, 2)
	if stamp.disabled:
		stamp.draw_arc(at, 7, 0, TAU, 20, Color("ae9066"), 1.5, true)
		return
	for i in 6:
		stamp.draw_circle(at + Vector2.from_angle(i * TAU / 6) * 6, 4.5, CozyTheme.LEAF, true, -1, true)
	stamp.draw_circle(at, 4, Palette.MUSTARD, true, -1, true)


func start() -> void:
	var gnome := _world.own_gnome()
	if not gnome or gnome.belt.is_reading or gnome.belt.is_building or gnome.belt._waking_left > 0 or gnome.is_waving():
		return
	if Session.is_in_bed(Session.own_id()) or not Session.trip.is_empty() or _hud.is_calendar_open():
		return
	gnome.taking_photo = true
	gnome.belt.is_reading = true
	_hud.hide()
	show()
	_zoom = false
	_aim()


func close() -> void:
	if not visible:
		return
	hide()
	_busy = false
	Session.is_talking = false
	var gnome := _world.own_gnome()
	if gnome:
		gnome.taking_photo = false
		gnome.belt.is_reading = false
		get_viewport().get_camera_3d().fov = Settings.field_of_view
	_hud.show()
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _aim() -> void:
	_book.hide()
	_finder.show()
	Session.is_talking = false
	Controls.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hint()


func _update_hint() -> void:
	var zoom := "Zoom out" if _zoom else "Zoom in"
	_hint.text = Controls.fill("{use_tool}  Take photo      {right_tool}  %s      {journal}  Album      {camera}  Close" % zoom)


func _crop(extent: Vector2) -> Rect2:
	var h := minf(extent.y * 0.82, extent.x * 0.62)
	var frame := Vector2(h * 1.5, h)
	return Rect2((extent - frame) / 2, frame)


func _draw_finder() -> void:
	var r := _crop(size)
	var shade := Color(0.075, 0.09, 0.045, 0.65)
	for edge in [Rect2(0, 0, size.x, r.position.y), Rect2(0, r.end.y, size.x, r.position.y),
			Rect2(0, r.position.y, r.position.x, r.size.y), Rect2(r.end.x, r.position.y, r.position.x, r.size.y)]:
		_finder.draw_rect(edge, shade)
	_finder.draw_rect(r, CozyTheme.PAPER, false, 3.0)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := r.get_center() + Vector2(x, y) * r.size.y * 0.09
			var points := PackedVector2Array([corner - Vector2(x * 16, 0), corner, corner - Vector2(0, y * 16)])
			_finder.draw_polyline(points, Color(0, 0, 0, 0.45), 5, true)
			_finder.draw_polyline(points, CozyTheme.PAPER, 2.5, true)
	if _animal != "":
		var at := Vector2(size.x / 2 - _subject.get_minimum_size().x / 2 - 23, 31)
		for i in 6:
			_finder.draw_circle(at + Vector2.from_angle(i * TAU / 6) * 7, 5, CozyTheme.PAPER, true, -1, true)
		_finder.draw_circle(at, 5, Palette.MUSTARD, true, -1, true)


func _physics_process(_delta: float) -> void:
	if not visible or not _finder.visible or _busy:
		return
	var previous := _animal
	_animal = _world.portrait_subject(get_viewport().get_camera_3d(), _crop(size))
	if previous != _animal:
		_finder.queue_redraw()
	_subject.text = "%s    ·    %s" % [GardenCalendar.label(Session.clock.day), _animal if _animal != "" else Place.here.title]


func handle(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _book.visible:
			_aim()
		else:
			close()
	elif event.is_action_pressed("journal"):
		if _book.visible:
			_aim()
		else:
			_open_book()
	elif _finder.visible:
		if event.is_action_pressed("camera"):
			close()
		elif event.is_action_pressed("right_tool"):
			_zoom = not _zoom
			_update_hint()
			get_viewport().get_camera_3d().fov = Settings.field_of_view * (0.48 if _zoom else 1.0)
		elif event.is_action_pressed("use_tool"):
			_take()


func _take() -> void:
	if not album.readable or album.pictures.size() >= album.LIMIT:
		_open_book("Album full. Delete a photo to make room." if album.readable else "Album could not be read.")
		return
	_busy = true
	_finder.hide()
	var day := Session.clock.day
	var place := Place.here.id
	var subject := _animal
	await RenderingServer.frame_post_draw
	if not _busy or not visible:
		return
	_busy = false
	var screen := get_viewport().get_texture().get_image()
	var image := screen.get_region(Rect2i(_crop(screen.get_size())))
	image.resize(album.SIZE.x, album.SIZE.y, Image.INTERPOLATE_LANCZOS)
	if album.keep(image, day, place, subject):
		Sounds.play("page")
		_open_book()
	else:
		_open_book("Could not save the photo.")


func _open_book(message := "") -> void:
	_finder.hide()
	_book.show()
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Session.is_talking = true
	_page = 0
	_refresh()
	if message != "":
		_caption.text = message
	_back.grab_focus()


func _turn(step: int) -> void:
	_page = clampi(_page + step, 0, maxi(0, album.pictures.size() - 1))
	_refresh()
	if _previous.disabled or _next.disabled:
		(_next if _previous.disabled else _previous).grab_focus()


func _refresh() -> void:
	_confirm = false
	_delete.text = "Delete"
	var count := album.pictures.size()
	_number.text = "%d of %d   ·   %d spaces left" % [_page + 1, count, album.LIMIT - count] if count else "Room for %d photos" % album.LIMIT
	_previous.disabled = _page == 0
	_next.disabled = _page >= count - 1
	_pin.disabled = count == 0 or not album.readable
	_delete.disabled = _pin.disabled
	_pin.text = "Unframe" if _page == album.favorite else "Frame at cottage"
	_print.texture = album.texture(_page) if count else CozyTheme.art(CozyTheme.Art.ROBIN, 180)
	_caption.text = "Photograph each season and center wildlife in the frame."
	var earned := {}
	for i in range(count - 1, -1, -1):
		var entry := album.pictures[i]
		earned[GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(entry.day)]] = i
		earned[entry.animal] = i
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
	if count:
		var photo := album.pictures[_page]
		var subject: String = photo.animal + "   ·   " if photo.animal != "" else ""
		_caption.text = "%s%s   ·   %s" % [subject, Place.find(photo.place).title, GardenCalendar.label(photo.day)]


func _frame() -> void:
	if album.frame(-1 if _page == album.favorite else _page):
		_world.frame_photo(album.texture(album.favorite))
		_refresh()
	else:
		_caption.text = "Could not update the frame."


func _remove() -> void:
	if not _confirm:
		_confirm = true
		_delete.text = "Confirm delete"
		var lost := album.lost_stamps(_page)
		_caption.text = "Delete this photo?" if lost.is_empty() else "Deleting removes these stamps — " + ", ".join(lost)
		return
	if album.remove(_page):
		_page = mini(_page, maxi(0, album.pictures.size() - 1))
		_world.frame_photo(album.texture(album.favorite))
		_refresh()
		_back.grab_focus()
	else:
		_caption.text = "Could not delete the photo."
