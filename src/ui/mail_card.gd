class_name MailCard
extends PanelContainer
## The mailbox: the letters of the week, and the gifts that came with them.

signal closed

var _index := 0
var _night := 0
var _title := CozyTheme.heading("", 36)
var _date := CozyTheme.note()
var _body := Label.new()
var _sender := CozyTheme.heading("", 30)
var _gift := CozyTheme.note()
var _bundle := CozyTheme.note()
var _older := CozyTheme.secondary(CozyTheme.button("Older", func() -> void: _turn(1)))
var _newer := CozyTheme.secondary(CozyTheme.button("Newer", func() -> void: _turn(-1)))
var _collect := CozyTheme.button("Collect all", func() -> void: Session.collect_mail(_night))
var _done := CozyTheme.secondary(CozyTheme.button("Back to the garden", close))


func _ready() -> void:
	hide()
	custom_minimum_size.x = 680
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(heading)
	heading.add_child(_date)
	heading.add_child(_title)
	var robin := TextureRect.new()
	robin.texture = CozyTheme.art(CozyTheme.Art.ROBIN, 85)
	top.add_child(robin)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.y = 122
	_body.add_theme_font_size_override("font_size", 24)
	page.add_child(_body)
	var sign := HBoxContainer.new()
	page.add_child(sign)
	_gift.size_flags_horizontal = SIZE_EXPAND_FILL
	_gift.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign.add_child(_gift)
	sign.add_child(_sender)
	var parcel := PanelContainer.new()
	parcel.add_theme_stylebox_override("panel", CozyTheme.slip())
	page.add_child(parcel)
	var row := HBoxContainer.new()
	parcel.add_child(row)
	_bundle.size_flags_horizontal = SIZE_EXPAND_FILL
	_bundle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_bundle)
	row.add_child(_collect)
	var bottom := HBoxContainer.new()
	page.add_child(bottom)
	bottom.add_child(_older)
	bottom.add_child(_newer)
	bottom.add_spacer(false)
	bottom.add_child(_done)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("market"):
			_refresh())
	Session.garden_replaced.connect(func() -> void:
		if visible:
			_refresh())


func open() -> void:
	_index = 0
	Session.is_talking = true
	show()
	_refresh()
	CozyTheme.reveal(self)
	focus_card()


func focus_card() -> void:
	(_collect if _collect.visible else _done).grab_focus()


func close() -> void:
	if visible:
		hide()
		Session.is_talking = false
		closed.emit()


func _turn(step: int) -> void:
	_index += step
	_refresh()
	if _older.disabled or _newer.disabled:
		(_newer if _older.disabled else _older).grab_focus()


static func describe(id: String, count: int) -> String:
	match id:
		"coins": return "%d coins" % count
		"compost": return "%d scoop%s of compost" % [count, "" if count == 1 else "s"]
		_: return Species.find(id).starts_text(count)


func _refresh() -> void:
	var post := Session.garden.market.post
	_night = Session.garden.market.nights
	_index = clampi(_index, 0, maxi(post.letters.size() - 1, 0))
	_older.visible = post.letters.size() > 1
	_newer.visible = _older.visible
	_older.disabled = _index >= post.letters.size() - 1
	_newer.disabled = _index == 0
	var had_focus := _collect.has_focus()
	_collect.visible = not post.pending.is_empty()
	if had_focus and not _collect.visible:
		_done.grab_focus()
	if post.letters.is_empty():
		_date.text = "Garden post"
		_title.text = "An empty mailbox"
		_body.text = "Sleep at the cottage and check back in the morning. When the little red flag goes up, a neighbor has left you something."
		_sender.text = ""
		_gift.text = ""
		_bundle.text = "Gifts will wait here until you collect them."
		return
	var entry := post.letters[_index]
	var letter: Array = post.LETTERS[entry.id]
	_date.text = "%s   ·   %s" % [Place.find(entry.place).title, GardenCalendar.label(entry.day)]
	_title.text = letter[1]
	_body.text = letter[2]
	if entry.id == "welcome" and entry.place == Place.HOME and entry.day == 2:
		_body.text += " I saw a blue feather by your mailbox. Have a peek under the leaves on the way to the gate!"
	_sender.text = "—  " + letter[0]
	_gift.visible = _index > 0 or post.pending.size() != 1 or post.pending.get(letter[3]) != letter[4]
	_gift.text = "Enclosed   ·   " + describe(letter[3], letter[4])
	var gifts: Array[String] = []
	for id in post.pending:
		gifts.append(describe(id, post.pending[id]))
	_bundle.text = "For the garden   ·   " + ", ".join(gifts) if _collect.visible else "All gifts collected for the garden."


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()
