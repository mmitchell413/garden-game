class_name PhotoBook
extends VBoxContainer
## The photograph album: a page of the menu, and what the camera shows after a picture.

signal camera_requested

const ALBUM := preload("res://src/garden/photo_album.gd")
const PRINT := Vector2(540.0, 360.0)
## The largest text leaves less room.
const SMALL_PRINT := Vector2(438.0, 292.0)
const ROOMY := 760.0

var album: ALBUM
var _world: World
var _print := TextureRect.new()
var _caption := Label.new()
var _number := Label.new()
var _stamps: Array[Button] = []
var _page := 0
var _confirm := false
var _previous := CozyTheme.secondary(CozyTheme.button("Newer", _turn.bind(-1)))
var _next := CozyTheme.secondary(CozyTheme.button("Older", _turn.bind(1)))
var _pin := CozyTheme.secondary(CozyTheme.button("Frame at cottage", _frame))
var _delete := CozyTheme.secondary(CozyTheme.button("Delete", _remove))
var _back := CozyTheme.button("Camera", func() -> void: camera_requested.emit())


func use(new_album: ALBUM, world: World) -> void:
	album = new_album
	_world = world


func open(message := "") -> void:
	_page = 0
	_refresh()
	if message != "":
		_caption.text = message
	_back.grab_focus()


## A guest may already be looking at the print when the host confirms it.
func confirm_portrait(animal: String) -> void:
	if _page == 0 and not _confirm and not album.pictures.is_empty() and album.pictures[0].animal == animal:
		_caption.text = "%s   ·   Added to Wildlife" % animal


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var title := HBoxContainer.new()
	add_child(title)
	title.add_child(CozyTheme.heading("Garden photographs", 34))
	title.add_spacer(false)
	title.add_child(_number)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 28)
	add_child(spread)
	var left := VBoxContainer.new()
	spread.add_child(left)
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override("panel", CozyTheme.slip())
	left.add_child(mat)
	var fit := func() -> void:
		_print.custom_minimum_size = PRINT if get_viewport_rect().size.y >= ROOMY else SMALL_PRINT
	get_viewport().size_changed.connect(fit)
	fit.call()
	_print.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_print.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mat.add_child(_print)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_caption)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 285
	right.add_theme_constant_override("separation", 1)
	spread.add_child(right)
	for group in ["Four seasons", "Wildlife portraits"]:
		right.add_child(CozyTheme.heading(group, 26))
		var list := GridContainer.new()
		list.columns = 1 if group == "Four seasons" else 2
		list.add_theme_constant_override("v_separation", 1)
		right.add_child(list)
		var names: Array = GardenCalendar.SEASON_NAMES if group == "Four seasons" else album.ANIMALS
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
				_page = stamp.get_meta("page")
				_refresh())
			stamp.draw.connect(_stamp_art.bind(stamp))
			stamp.set_meta("subject", item)
			_stamps.append(stamp)
			stamp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			list.add_child(stamp)
	var guide := CozyTheme.note("Choose a flower to see its photo.")
	guide.add_theme_font_size_override("font_size", 17)
	right.add_child(guide)
	var actions := HBoxContainer.new()
	add_child(actions)
	actions.add_theme_constant_override("separation", 10)
	for button in [_previous, _next, _pin, _delete]:
		actions.add_child(button)
	actions.add_spacer(false)
	actions.add_child(_back)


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
