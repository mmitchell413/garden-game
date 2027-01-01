extends Control
## The viewfinder and album replace the HUD. Only the landscape inside the border is saved.

var album := preload("res://src/garden/photo_album.gd").new()
var _world: World
var _hud: Hud
var _finder := Control.new()
var _book := CenterContainer.new()
var _pages := PhotoBook.new()
var _hint := Label.new()
var _subject := Label.new()
var _busy := false
var _saved := false
var _zoom := false
var _animal := ""
var _pending: Wildlife.Guest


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
	var panel := PanelContainer.new()
	_book.add_child(panel)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	panel.add_child(page)
	_pages.use(album, world)
	_pages.camera_requested.connect(_aim)
	page.add_child(_pages)
	var leave := CozyTheme.secondary(CozyTheme.button("Back to the garden", close))
	leave.size_flags_horizontal = SIZE_SHRINK_END
	page.add_child(leave)
	Session.garden_changed.connect(func(_patch: Dictionary) -> void:
		if _pending and _pending.recorded():
			_pages.confirm_portrait(_pending.title())
			_pending = null)
	Session.day_started.connect(func(_day: int, _notes: Array[String]) -> void: close())
	Session.setting_out.connect(func(_place: Place) -> void: close())
	Session.trip_changed.connect(func() -> void:
		if not Session.trip.is_empty():
			close())


## False when this is no moment for pictures.
func start() -> bool:
	var gnome := _world.own_gnome()
	if not gnome or gnome.belt.is_reading or gnome.belt.is_building or gnome.belt._waking_left > 0 or gnome.is_waving():
		return false
	if Session.is_in_bed(Session.own_id()) or not Session.trip.is_empty() or _hud.is_card_open():
		return false
	gnome.taking_photo = true
	gnome._place_camera(0.0)
	gnome.belt.is_reading = true
	_hud.hide()
	show()
	_zoom = false
	_aim()
	return true


func close() -> void:
	if not visible:
		return
	hide()
	_pending = null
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
	_pending = null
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
	var focus := _world.photo_focus(get_viewport().get_camera_3d(), _crop(size))
	_animal = focus.get("animal", "")
	var label: String = focus.get("hint", Place.here.title)
	if focus.has("guest"):
		label = "New day to record" if focus.again else "In journal" if focus.known else "Ready for journal"
		label = "%s    ·    %s" % [_animal, label]
	elif _animal != "":
		label = _animal
	var caption := "%s    ·    %s" % [GardenCalendar.label(Session.clock.day), label]
	if _subject.text != caption:
		_subject.text = caption
		_finder.queue_redraw()


func handle(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _book.visible:
			_aim()
		else:
			close()
	elif event.is_action_pressed("journal") or (Controls.is_pad and event.is_action_pressed("menu")):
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
	if not album.readable:
		_open_book()
		return
	_busy = true
	Sounds.play("shutter")
	_finder.hide()
	var day := Session.clock.day
	var place := Place.here.id
	await RenderingServer.frame_post_draw
	if not _busy or not visible:
		return
	_busy = false
	var screen := get_viewport().get_texture().get_image()
	var image := screen.get_region(Rect2i(_crop(screen.get_size())))
	image.resize(album.SIZE.x, album.SIZE.y, Image.INTERPOLATE_LANCZOS)
	var message := _keep(image, day, place)
	# A garden save error during registration can have closed the camera.
	if visible:
		_open_book(message, _saved)


func _keep(image: Image, day: int, place: String) -> String:
	# Sample the actual rendered frame. A fast flier may have left the
	# viewfinder since the last physics tick, or the player may have zoomed.
	var camera := get_viewport().get_camera_3d()
	var focus := _world.photo_focus(camera, _crop(size))
	var animal: String = focus.get("animal", "")
	_saved = album.keep(image, day, place, animal)
	if not _saved:
		return "Could not save the photo. The disk may be full."
	if focus.has("guest"):
		Session.wildlife_photo(focus.guest, day, place, Session.clock.hour, camera.global_position, -camera.global_basis.z)
		if not focus.known:
			var visitor := _world.wildlife.subject(focus.guest)
			if visitor.recorded():
				return "%s   ·   Added to Wildlife" % (animal if not visitor is Roamer else "%s   ·   %s" % [animal, Fauna.rarity((visitor as Roamer).id)])
			if not Session.is_host():
				_pending = visitor
		elif focus.again and Session.is_host():
			return "%s   ·   Met on %d days" % [animal, Session.garden.market.finds[Fauna.named(animal)]]
	elif focus.has("hint"):
		return "Photo saved   ·   %s for the journal" % focus.hint.get_slice("   ·   ", 0).to_lower()
	return ""


func _open_book(message := "", is_new := false) -> void:
	_finder.hide()
	_book.show()
	Controls.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Session.is_talking = true
	if is_new:
		_pages.open_newest(message)
	else:
		_pages.open(message)
