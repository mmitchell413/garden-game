class_name FestivalCard
extends PanelContainer
## What you bring to a festival evening: something from the basket, or a few words for a lantern.

signal closed
signal brought(what: String)

const MOST_SHOWN := 8

var _title := CozyTheme.heading("", 36)
var _date := CozyTheme.note()
var _ask := Label.new()
var _choices := GridContainer.new()
var _entries := VBoxContainer.new()
var _more := CozyTheme.note()
var _done := CozyTheme.secondary(CozyTheme.button("Back to the evening", close))


func _ready() -> void:
	add_child(CardFocus.new())
	hide()
	custom_minimum_size.x = 680
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	add_child(page)
	page.add_child(_date)
	page.add_child(_title)
	_ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ask.add_theme_font_size_override("font_size", 22)
	page.add_child(_ask)
	_entries.add_theme_constant_override("separation", 10)
	var table := FittedScroll.new(self)
	page.add_child(table)
	table.content.add_child(_entries)
	_more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	table.content.add_child(_more)
	_choices.columns = 2
	_choices.add_theme_constant_override("h_separation", 10)
	_choices.add_theme_constant_override("v_separation", 10)
	table.content.add_child(_choices)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	page.add_child(bottom)
	bottom.add_child(_done)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("folk"):
			refresh())


func open() -> void:
	Session.is_talking = true
	show()
	refresh()
	CozyTheme.reveal(self)


func close() -> void:
	if visible:
		hide()
		Session.is_talking = false
		closed.emit()


func refresh() -> void:
	var day := Session.clock.day
	var folk := Session.garden.market.folk
	var kind := FestivalEvening.about(day)
	var mine := FestivalEvening.entries_of(folk, Session.own_id())
	var is_open := FestivalEvening.may_add(folk, day, Session.own_id())
	_date.text = "%s   ·   %s" % [kind["title"], GardenCalendar.label(day)]
	_title.text = kind["card"]
	_ask.text = kind["ask"] if mine.is_empty() else kind["done"]
	MenuParts.clear(_entries)
	MenuParts.clear(_choices)
	for entry: Dictionary in mine:
		_show_entry(kind, day, entry)
	_choices.visible = is_open
	var left: int = int(kind["most"]) - mine.size()
	_more.visible = is_open and not mine.is_empty()
	_more.text = "Room for %s more, if you like." % ["none", "one", "two", "three"][mini(left, 3)]
	if is_open:
		if kind["asks"] == "words":
			_choices.columns = 1
			for choice: Array in kind["choices"]:
				_offer(choice[1], choice[0])
		else:
			_choices.columns = 2
			_list_basket(kind, mine)
	reset_size()
	var first: Control = _done
	for button: Control in _choices.get_children():
		if button is Button and not button.is_queued_for_deletion() and mine.is_empty():
			first = button
			break
	first.grab_focus()


## The prettiest things in the basket, biggest medals first.
func _list_basket(kind: Dictionary, mine: Array) -> void:
	var market := Session.garden.market
	var crops := market.stores.keys().filter(func(id: String) -> bool:
		return market.count_of(id) > 0 and not mine.any(func(entry: Dictionary) -> bool: return entry["what"] == id))
	crops.sort_custom(func(a: String, b: String) -> bool:
		return [market.size_tier(Species.find(a)), market.quality_of(a)] > [market.size_tier(Species.find(b)), market.quality_of(b)])
	for id: String in crops.slice(0, MOST_SHOWN):
		var species := Species.find(id)
		var tier := market.size_tier(species)
		_offer(Species.capitalized(species.title) + ("   ·   %s medal" % CropSize.TIER_NAMES[tier].to_lower() if tier else ""), id)
	if kind["empty"] != "":
		_offer(kind["empty"], FestivalEvening.NOBODY)
	elif crops.is_empty() and mine.is_empty():
		_choices.columns = 1
		var note := CozyTheme.note("Your basket is empty just now. Anything you pick will do, and the table is out until bedtime.")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 600
		_choices.add_child(note)


func _offer(text: String, what: String) -> void:
	var button := CozyTheme.button(text, func() -> void: brought.emit(what))
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	_choices.add_child(button)


func _show_entry(kind: Dictionary, day: int, entry: Dictionary) -> void:
	var slip := PanelContainer.new()
	slip.add_theme_stylebox_override("panel", CozyTheme.slip(true))
	_entries.add_child(slip)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	slip.add_child(lines)
	var name := FestivalEvening.name_of(day, entry["what"])
	if entry.has("prize"):
		var award: Array = kind["awards"][entry["prize"]]
		lines.add_child(CozyTheme.heading("%s   ·   %s" % [award[1], Species.capitalized(Species.find(entry["what"]).title)], 26))
		var words := Label.new()
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.text = "%s: “%s”" % [Neighbor.find(award[0]).title, FestivalEvening.fill(award[2], name)]
		lines.add_child(words)
		var species := Species.find(entry["what"])
		var tier := Session.garden.market.size_tier(species)
		if tier:
			lines.add_child(CozyTheme.note("%s medal for size" % CropSize.TIER_NAMES[tier]))
	else:
		lines.add_child(CozyTheme.heading(name.left(1).to_upper() + name.substr(1), 26))


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()
