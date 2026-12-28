extends PanelContainer
## The day's news in the corner: a title, the first two things in short, and the key that
## opens the rest on the Today page. After a while it folds down to that one line, and it stays
## there until the news has been read.

const WIDTH := 330.0
const OPEN_SECONDS := 30.0
const ITEMS_SHOWN := 2

var lines: Array[String] = []
var _title := Label.new()
var _items := VBoxContainer.new()
var _footer := Label.new()
var _picture := TextureRect.new()
var _folded_title := ""
var _is_unread := false
var _left := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_stylebox_override("panel", CozyTheme.slip())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	_title.add_theme_font_override("font", CozyTheme.strong_font())
	_title.add_theme_font_size_override("font_size", 19)
	column.add_child(_title)
	_items.add_theme_constant_override("separation", 6)
	column.add_child(_items)
	_footer.add_theme_font_override("font", CozyTheme.strong_font())
	_footer.add_theme_font_size_override("font_size", 17)
	_footer.add_theme_color_override("font_color", CozyTheme.FADED_INK)
	var row := HBoxContainer.new()
	column.add_child(row)
	row.add_child(_picture)
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(_footer)
	visible = false


## Fresh news, shown open.
func show_news(title: String, news: Array[String]) -> void:
	_folded_title = ""
	_title.text = title
	_is_unread = not news.is_empty()
	_left = OPEN_SECONDS
	set_lines(news)


## The same news, told afresh after something in it changed.
func set_lines(news: Array[String]) -> void:
	lines = news
	for old in _items.get_children():
		_items.remove_child(old)
		old.queue_free()
	for line in lines.slice(0, ITEMS_SHOWN):
		var item := Label.new()
		item.text = Controls.fill(line)
		item.custom_minimum_size.x = WIDTH
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.max_lines_visible = 5
		item.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		item.add_theme_font_size_override("font_size", 17)
		_items.add_child(item)
	_refresh()


## Leave the garden in sight while a new friend arrives.
func fold_note(title: String, icon: Texture2D) -> void:
	_folded_title = title
	_picture.texture = icon
	_is_unread = true
	_left = 0.0
	_refresh()


func is_unread() -> bool:
	return _is_unread


## Whether the items are showing, and not only the line that says there are some.
func is_open() -> bool:
	return _is_unread and _left > 0.0


func mark_read() -> void:
	_is_unread = false


func clear() -> void:
	_is_unread = false
	lines = []
	visible = false


## Counts down only while the card can be seen.
func pass_time(delta: float) -> void:
	if visible and _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_refresh()


func _refresh() -> void:
	var is_folded := _left <= 0.0
	_title.visible = not is_folded
	_items.visible = not is_folded
	var count := "1 note" if lines.size() == 1 else "%d notes" % lines.size()
	_picture.visible = _folded_title != "" and _picture.texture != null
	if _folded_title != "":
		_footer.text = Controls.fill(_folded_title + "   ·   {menu}  Today")
	else:
		_footer.text = Controls.fill("{menu}   Read %s" % (count if is_folded or lines.size() > ITEMS_SHOWN else "in Today"))
	reset_size()
