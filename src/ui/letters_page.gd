class_name LettersPage
extends HBoxContainer
## The week's letters, to read again anywhere. Their gifts still wait at the mailbox.

var _index := 0
var _list: VBoxContainer
var _title := CozyTheme.heading("", 34)
var _date := CozyTheme.note()
var _body := Label.new()
var _sender := CozyTheme.heading("", 30)
var _gifts := CozyTheme.note()


func _ready() -> void:
	add_theme_constant_override("separation", 28)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 300.0
	_list.add_theme_constant_override("separation", 8)
	add_child(_list)
	var letter := MenuParts.column(self)
	letter.add_theme_constant_override("separation", 14)
	letter.add_child(_date)
	letter.add_child(_title)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 23)
	letter.add_child(_body)
	letter.add_child(_sender)
	letter.add_child(_gifts)


func refresh() -> void:
	var post := Session.garden.market.post
	_index = clampi(_index, 0, maxi(0, post.letters.size() - 1))
	var focused := get_viewport().gui_get_focus_owner()
	var had_focus := focused != null and _list.is_ancestor_of(focused)
	MenuParts.clear(_list)
	_list.visible = not post.letters.is_empty()
	for i in post.letters.size():
		var entry := post.letters[i]
		var letter: Array = post.LETTERS[entry.id]
		var button := CozyTheme.tab("%s\n%s, %s" % [letter[1], letter[0], CalendarCard.short_date(entry.day)], func() -> void:
			_index = i
			refresh())
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 18)
		button.set_pressed_no_signal(i == _index)
		_list.add_child(button)
		if had_focus and i == _index:
			button.grab_focus()
	if post.letters.is_empty():
		_date.text = "Garden post"
		_title.text = "No letters yet"
		_body.text = "When the little red flag goes up on your mailbox, a neighbor has left you something."
		_sender.text = ""
		_gifts.text = ""
		return
	var shown := post.letters[_index]
	var words: Array = post.LETTERS[shown.id]
	_date.text = "%s   ·   %s" % [Place.find(shown.place).title, GardenCalendar.label(shown.day)]
	_title.text = words[1]
	_body.text = post.body(shown)
	_sender.text = "—  " + words[0]
	_gifts.text = "Enclosed   ·   " + MailCard.describe(words[3], words[4])
	var waiting: Array[String] = []
	for id: String in post.pending:
		waiting.append(MailCard.describe(id, post.pending[id]))
	if post.is_only_gift(_index):
		_gifts.text = "%s %s waiting in your mailbox." % [waiting[0], "is" if words[4] == 1 else "are"]
	elif not waiting.is_empty():
		_gifts.text += "\nStill in your mailbox   ·   " + ", ".join(waiting)
