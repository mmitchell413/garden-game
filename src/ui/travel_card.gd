class_name TravelCard
extends PanelContainer
## At the round door: the gardens the group can go to, what each is good for, and how things
## stand there. New ones are opened here with coins.

signal closed

const WIDTH := 1090.0
const PICTURE := 34
const DESTINATIONS := {
	"hollow": preload("res://assets/ui/destinations/hollow.jpg"),
	"prairie": preload("res://assets/ui/destinations/prairie.jpg"),
	"mossy": preload("res://assets/ui/destinations/mossy.jpg"),
	"seaside": preload("res://assets/ui/destinations/seaside.jpg"),
	"alpine": preload("res://assets/ui/destinations/alpine.jpg"),
	"lagoon": preload("res://assets/ui/destinations/lagoon.jpg"),
}
## What the title, the words under it and the last button take, with a margin.
const ROOM_AROUND := 235.0

## The garden that was clicked once. Coins go only on the second click.
var _asked := ""
var _price := 0
var _balance := 0
var _purse := Label.new()
var _speech := Label.new()
var _rows := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _stay := CozyTheme.secondary(CozyTheme.button("Back to the garden", close))


func _ready() -> void:
	add_child(CardFocus.new())
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	column.add_child(top)
	var title := CozyTheme.heading("The Mole Road", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var coin := TextureRect.new()
	coin.texture = ToolIcons.coin(30)
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(coin)
	_purse.add_theme_font_size_override("font_size", 26)
	top.add_child(_purse)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.add_theme_font_size_override("font_size", 20)
	column.add_child(_speech)
	_rows.add_theme_constant_override("separation", 6)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.add_child(_rows)
	column.add_child(_scroll)
	column.add_child(preload("res://src/ui/trip_strip.gd").new())
	_stay.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_stay)
	visible = false
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if visible and patch.has("market"):
			refresh())
	Session.garden_replaced.connect(func() -> void:
		if visible:
			refresh())
	Session.permissions_changed.connect(func() -> void:
		if visible:
			refresh())


func open() -> void:
	_speech.text = "The moles dug these tunnels long ago. It is the same day and hour in every garden, and one sleep brings the morning to them all. Ripe plants wait for you, and gardens you looked after that day grow best."
	if GardenCalendar.festival_open(Session.clock.day):
		_speech.text += " The %s is on in every garden." % GardenCalendar.FESTIVALS[GardenCalendar.season_of(Session.clock.day)]
	_asked = ""
	visible = true
	CozyTheme.reveal(self)
	Session.is_talking = true
	refresh()
	_stay.grab_focus()


## The list scrolls only when the window is too low for all of it.
func _process(_delta: float) -> void:
	if not visible:
		return
	var chrome := get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	var room := maxf(120.0, get_viewport_rect().size.y - maxf(ROOM_AROUND, chrome + 28.0))
	var height := minf(_rows.get_combined_minimum_size().y, room)
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height
		reset_size()


func close() -> void:
	if not visible:
		return
	_asked = ""
	visible = false
	Session.is_talking = false
	closed.emit()


func say(text: String) -> void:
	_speech.text = text


func refresh() -> void:
	var market := Session.garden.market
	if _asked != "" and not _can_confirm(Place.find(_asked)):
		_asked = ""
	_purse.text = grouped(market.coins)
	var focused := get_viewport().gui_get_focus_owner()
	var kept := str(focused.get_meta("deal", "")) if focused and is_ancestor_of(focused) else ""
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	for place in Place.all():
		_rows.add_child(make_row(place, market, null if place.id == Place.here.id else _make_button(place, market)))
	# Buttons are made anew after every deal, so keep the keyboard where it was.
	for button: Button in _rows.find_children("*", "Button", true, false):
		if kept != "" and button.get_meta("deal", "") == kept and not button.disabled:
			button.grab_focus()
			return
	if kept != "":
		_stay.grab_focus()


## The menu lists the gardens too, without a button, since the way there is through the round door.
static func make_row(place: Place, market: Market, button: Control = null) -> Control:
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", CozyTheme.slip(place.id == Place.here.id))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	paper.add_child(row)
	var view := TextureRect.new()
	view.texture = DESTINATIONS.get(place.id)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size = Vector2(128, 72)
	row.add_child(view)
	var pictures := HBoxContainer.new()
	pictures.add_theme_constant_override("separation", 0)
	for species_id in place.show:
		var picture := TextureRect.new()
		picture.texture = ToolIcons.plant(Species.find(species_id), PICTURE)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pictures.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -3)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 14)
	var title := CozyTheme.heading(place.title, 23)
	heading.add_child(title)
	var state := CozyTheme.note(state_text(place, market))
	# In Places there is no purchase button to carry the price.
	if button == null and place.id != Place.here.id and not market.gardens.has(place.id):
		state.text = "%s coins" % grouped(place.cost) + ("   ·   " + state.text if state.text != "" else "")
	state.autowrap_mode = TextServer.AUTOWRAP_OFF
	state.add_theme_font_size_override("font_size", 17)
	state.size_flags_vertical = Control.SIZE_SHRINK_END
	heading.add_child(state)
	words.add_child(heading)
	var about := Label.new()
	var find := find_text(place)
	about.text = "%s\nGood for %s." % [find, place.suits] if find != "" else "%s Good for %s." % [place.about, place.suits]
	for material in RawMaterial.all():
		if material.garden == place.id:
			about.text += " Only here: %s." % material.title
	var grounds: String = Market.GROUNDS.summary(place, market)
	if grounds != "" and market.gardens.has(place.id):
		about.text += "\n" + grounds
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_theme_font_size_override("font_size", 17)
	words.add_child(about)
	row.add_child(words)
	row.add_child(pictures)
	if button:
		row.add_child(button)
	return paper


## What today has brought to a garden the group knows.
static func find_text(place: Place) -> String:
	var is_here := place.id == Place.here.id
	if not is_here and not Session.visits.has(place.id):
		return ""
	var news: String = Session.outing_clue() if is_here else str(Session.visits[place.id].get("find", ""))
	if news != "" and not news.begins_with("Found today"):
		news = "Today: " + news
	return news


## What is waiting there, or how far off it still is.
static func state_text(place: Place, market: Market) -> String:
	if place.id == Place.here.id:
		return "You are here"
	if Session.visits.has(place.id):
		var visit: Dictionary = Session.visits[place.id]
		if visit["ready"]:
			return "%d ready to pick" % visit["ready"]
		return "%d plant%s growing" % [visit["plants"], "" if visit["plants"] == 1 else "s"] if visit["plants"] else "Nothing planted"
	if market.gardens.has(place.id):
		return "Open, and not visited yet"
	return "%s coins to go" % grouped(place.cost - market.coins) if market.coins < place.cost else ""


func _make_button(place: Place, market: Market) -> Control:
	if place.id == _asked:
		var question := VBoxContainer.new()
		question.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var note := CozyTheme.note("Open %s for good?\nYou’ll have %s coins left." % [place.title, grouped(_balance - _price)])
		note.autowrap_mode = TextServer.AUTOWRAP_OFF
		question.add_child(note)
		var replies := HBoxContainer.new()
		replies.add_theme_constant_override("separation", 12)
		question.add_child(replies)
		var back := CozyTheme.secondary(CozyTheme.button("Not yet", _cancel_purchase))
		var buy := CozyTheme.button("Spend " + grouped(_price), _buy.bind(place))
		CozyTheme.price(buy)
		for reply in [back, buy]:
			reply.set_meta("deal", place.id)
			reply.focus_exited.connect(_check_focus.bind(question), CONNECT_DEFERRED)
			replies.add_child(reply)
		return question
	var is_open := market.gardens.has(place.id)
	var button := CozyTheme.secondary(CozyTheme.button("Go" if is_open else "Open for %s" % grouped(place.cost), func() -> void:
		if Session.garden.market.gardens.has(place.id):
			Session.suggest_trip(place.id)
			close()
		else:
			_asked = place.id
			_price = place.cost
			_balance = market.coins
			refresh()))
	button.custom_minimum_size.x = 190.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not is_open:
		CozyTheme.price(button)
	button.disabled = not is_open and (market.coins < place.cost or not Session.may_trade(Session.own_id()))
	button.set_meta("deal", place.id)
	return button


func _can_confirm(place: Place) -> bool:
	var market := Session.garden.market
	return (_asked == place.id and place.cost == _price and market.coins == _balance
		and _balance >= _price and not market.gardens.has(place.id) and Session.may_trade(Session.own_id()))


func _buy(place: Place) -> void:
	var allowed := _can_confirm(place)
	_cancel_purchase()
	if allowed:
		Session.trade("garden", place.id)


func _check_focus(question: Control) -> void:
	if visible and _asked != "" and is_instance_valid(question) and question.is_inside_tree():
		var focused := get_viewport().gui_get_focus_owner()
		if not focused or not question.is_ancestor_of(focused):
			_cancel_purchase()


func _cancel_purchase() -> void:
	_asked = ""
	refresh()


## 5500 as "5,500".
static func grouped(number: int) -> String:
	return "%d,%03d" % [number / 1000, number % 1000] if number >= 1000 else str(number)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		if _asked != "":
			_cancel_purchase()
		else:
			close()
