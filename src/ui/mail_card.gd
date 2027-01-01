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
var _parcel: PanelContainer
var _answers := VBoxContainer.new()
var _keep := CozyTheme.secondary(CozyTheme.button("", func() -> void: Session.mind_letter("keep", Session.garden.market.post.letters[_index].day)))
var _done := CozyTheme.secondary(CozyTheme.button("Back to the garden", close))


func _ready() -> void:
	add_child(CardFocus.new())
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
	var paper := FittedScroll.new(self)
	page.add_child(paper)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.y = 122
	_body.add_theme_font_size_override("font_size", 24)
	paper.content.add_child(_body)
	var sign := HBoxContainer.new()
	paper.content.add_child(sign)
	_gift.size_flags_horizontal = SIZE_EXPAND_FILL
	_gift.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign.add_child(_gift)
	sign.add_child(_sender)
	_answers.add_theme_constant_override("separation", 8)
	paper.content.add_child(_answers)
	var parcel := PanelContainer.new()
	_parcel = parcel
	parcel.add_theme_stylebox_override("panel", CozyTheme.slip())
	page.add_child(parcel)
	var row := HBoxContainer.new()
	parcel.add_child(row)
	_bundle.size_flags_horizontal = SIZE_EXPAND_FILL
	_bundle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_bundle)
	row.add_child(_collect)
	page.add_child(preload("res://src/ui/trip_strip.gd").new())
	var bottom := HBoxContainer.new()
	page.add_child(bottom)
	bottom.add_child(_older)
	bottom.add_child(_newer)
	bottom.add_spacer(false)
	bottom.add_child(_keep)
	bottom.add_child(_done)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and (patch.has("market") or patch.has("post") or patch.has("circle")):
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
	Session.mind_letter("read")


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


static func describe(id: String, amount: float) -> String:
	var count := int(amount)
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
		_keep.hide()
		_answers.hide()
		return
	var entry := post.letters[_index]
	var letter: Dictionary = post.LETTERS[entry.id]
	_date.text = "%s   ·   %s" % [Place.find(entry.place).title, GardenCalendar.label(entry.day)]
	_title.text = letter.title
	_body.text = post.body(entry)
	_sender.text = "—  " + letter.from
	_gift.text = "Enclosed   ·   " + describe(letter.gift, letter.count) if letter.has("gift") and not post.is_only_gift(_index) else ""
	var gifts: Array[String] = []
	for id in post.pending:
		gifts.append(describe(id, post.pending[id]))
	_parcel.visible = _collect.visible or letter.has("gift")
	_bundle.text = "For the garden   ·   " + ", ".join(gifts) if _collect.visible else "All gifts collected for the garden."
	_keep.visible = not post.is_keepsake(entry.id)
	_keep.text = "In your keepsake box" if entry.has("keep") else "Keep this letter"
	var focused := get_viewport().gui_get_focus_owner()
	var option := str(focused.get_meta("option", "")) if focused else ""
	list_answers(_answers, entry)
	if option != "":
		for button: Button in _answers.find_children("*", "Button", true, false):
			if button.get_meta("option", "") == option and not button.is_queued_for_deletion():
				button.grab_focus.call_deferred()
	reset_size()
	# The buttons of the replies are gone once one is sent.
	_restore_focus.call_deferred()


func _restore_focus() -> void:
	if not is_visible_in_tree():
		return
	reset_size()
	if not get_viewport().gui_get_focus_owner():
		focus_card()


## Two short replies to choose from, or the one that was sent.
static func list_answers(into: VBoxContainer, entry: Dictionary) -> void:
	var post := Session.garden.market.post
	MenuParts.clear(into)
	var letter: Dictionary = post.LETTERS[entry.id]
	var open := post.replies(entry)
	into.visible = not open.is_empty() or entry.has("reply") or letter.has("catalog")
	if letter.has("catalog"):
		_list_catalog(into, entry)
		return
	if entry.has("reply"):
		into.add_child(CozyTheme.note("You wrote back   ·   “%s”" % letter.replies[entry.reply]))
		return
	if open.is_empty():
		return
	into.add_child(CozyTheme.note("Write back"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	into.add_child(row)
	for i in open.size():
		row.add_child(CozyTheme.button("“%s”" % open[i], func() -> void:
			Sounds.play("page", -4.0)
			Session.mind_letter("answer", entry.day, i)))


## Pip's page of seeds. A click draws a circle round one, or rubs it out.
static func _list_catalog(into: VBoxContainer, entry: Dictionary) -> void:
	var folk := Session.garden.market.folk
	var day := Session.clock.day
	if folk.catalog.is_empty() or folk.catalog["year"] != GardenCalendar.year_of(entry.day):
		into.hide()
		return
	var circles: Array = folk.catalog["circles"]
	var is_open := WinterEvening.is_open_catalog(folk, day)
	var left := WinterEvening.CIRCLES - circles.size()
	into.add_child(CozyTheme.note(("Circle %s%s. They come with the first mail of spring." % [["none", "one", "two", "three"][left], "" if circles.is_empty() else " more"] if left else "All three circled! They come with the first mail of spring.") if is_open else "The order has gone out."))
	var page := GridContainer.new()
	page.columns = 2
	page.add_theme_constant_override("h_separation", 12)
	page.add_theme_constant_override("v_separation", 8)
	into.add_child(page)
	for id: String in folk.catalog["on"]:
		var button := CatalogEntry.new()
		button.show_seed(Species.find(id), id in circles)
		button.disabled = not is_open or (left == 0 and id not in circles)
		button.set_meta("option", id)
		button.pressed.connect(func() -> void:
			Sounds.play("brush", -6.0)
			Session.homely("circle", id))
		page.add_child(button)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()
