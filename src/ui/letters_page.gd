class_name LettersPage
extends HBoxContainer
## The week's letters and the keepsake box, to read again anywhere. Gifts still wait at the mailbox.

var _index := 0
var _in_box := false
var _shelf := VBoxContainer.new()
var _week := CozyTheme.tab("This week", _show.bind(false))
var _kept := CozyTheme.tab("Keepsake box", _show.bind(true))
var _list: VBoxContainer
var _answers := VBoxContainer.new()
var _keep := CozyTheme.secondary(CozyTheme.button("", func() -> void: Session.mind_letter("keep", _entries()[_index].day)))
var _title := CozyTheme.heading("", 34)
var _date := CozyTheme.note()
var _body := Label.new()
var _sender := CozyTheme.heading("", 30)
var _gifts := CozyTheme.note()


func _ready() -> void:
	add_theme_constant_override("separation", 28)
	_shelf.custom_minimum_size.x = 316.0
	_shelf.add_theme_constant_override("separation", 10)
	add_child(_shelf)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_shelf.add_child(tabs)
	for tab: Button in [_week, _kept]:
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(tab)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 420.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_shelf.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	var letter := MenuParts.column(self)
	letter.add_theme_constant_override("separation", 14)
	letter.add_child(_date)
	letter.add_child(_title)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 23)
	letter.add_child(_body)
	letter.add_child(_sender)
	letter.add_child(_gifts)
	_answers.add_theme_constant_override("separation", 8)
	letter.add_child(_answers)
	_keep.size_flags_horizontal = SIZE_SHRINK_BEGIN
	letter.add_child(_keep)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("post") and is_visible_in_tree():
			refresh())


func _show(in_box: bool) -> void:
	_in_box = in_box
	_index = 0
	refresh()


func _entries() -> Array[Dictionary]:
	var post := Session.garden.market.post
	return post.keepsakes() if _in_box else post.letters


func refresh() -> void:
	var post := Session.garden.market.post
	var entries := _entries()
	_index = clampi(_index, 0, maxi(0, entries.size() - 1))
	var focused := get_viewport().gui_get_focus_owner()
	var had_focus := focused != null and _list.is_ancestor_of(focused)
	MenuParts.clear(_list)
	_shelf.visible = not post.letters.is_empty() or not post.box.is_empty()
	_week.set_pressed_no_signal(not _in_box)
	_kept.set_pressed_no_signal(_in_box)
	for i in entries.size():
		var entry := entries[i]
		var letter: Dictionary = post.LETTERS[entry.id]
		var button := CozyTheme.tab("%s\n%s, %s" % [letter.title, (letter.from as String).get_slice(",", 0), CalendarCard.short_date(entry.day)], func() -> void:
			_index = i
			refresh())
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 18)
		button.set_pressed_no_signal(i == _index)
		_list.add_child(button)
		if had_focus and i == _index:
			button.grab_focus()
	_keep.visible = not entries.is_empty() and not post.is_keepsake(entries[_index].id)
	_answers.visible = not entries.is_empty()
	if entries.is_empty():
		_date.text = "Garden post"
		_title.text = "Nothing kept yet" if _in_box else "No letters yet"
		_body.text = "Letters about something special stay here for good. You can keep any other letter too." if _in_box else "When the little red flag goes up on your mailbox, a neighbor has left you something."
		_sender.text = ""
		_gifts.text = ""
		return
	var shown := entries[_index]
	var words: Dictionary = post.LETTERS[shown.id]
	_date.text = "%s   ·   %s" % [Place.find(shown.place).title, GardenCalendar.label(shown.day)]
	_title.text = words.title
	_body.text = post.body(shown)
	_sender.text = "—  " + words.from
	_keep.text = "In your keepsake box" if shown.has("keep") else "Keep this letter"
	MailCard.list_answers(_answers, shown)
	_gifts.text = "Enclosed   ·   " + MailCard.describe(words.gift, words.count) if words.has("gift") else ""
	var waiting: Array[String] = []
	for id: String in post.pending:
		waiting.append(MailCard.describe(id, post.pending[id]))
	if not _in_box and post.is_only_gift(_index):
		_gifts.text = "%s %s waiting in your mailbox." % [waiting[0], "is" if int(words.count) == 1 else "are"]
	elif not waiting.is_empty():
		_gifts.text = (_gifts.text + "\nStill in your mailbox   ·   " + ", ".join(waiting)).strip_edges()
	_gifts.visible = _gifts.text != ""
