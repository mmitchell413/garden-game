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
var _purse := Label.new()
var _speech := Label.new()
var _rows := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _stay := CozyTheme.secondary(CozyTheme.button("Back to the garden", close))


func _ready() -> void:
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
	_rows.minimum_size_changed.connect(_fit)
	get_viewport().size_changed.connect(_fit)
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
	_speech.text = "The moles dug these tunnels long ago. When you sleep, every garden wakes to a new morning. Ripe plants wait for you, and gardens you looked after that day grow best."
	_asked = ""
	visible = true
	CozyTheme.reveal(self)
	Session.is_talking = true
	refresh()
	_stay.grab_focus()


## The list scrolls only when the window is too low for all of it.
func _fit() -> void:
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, get_viewport_rect().size.y - ROOM_AROUND)
	reset_size()


func close() -> void:
	if not visible:
		return
	visible = false
	Session.is_talking = false
	closed.emit()


func say(text: String) -> void:
	_speech.text = text


func refresh() -> void:
	var market := Session.garden.market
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
static func make_row(place: Place, market: Market, button: Button = null) -> Control:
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
	state.autowrap_mode = TextServer.AUTOWRAP_OFF
	state.add_theme_font_size_override("font_size", 17)
	state.size_flags_vertical = Control.SIZE_SHRINK_END
	heading.add_child(state)
	words.add_child(heading)
	var about := Label.new()
	var find := find_text(place)
	about.text = "%s\nGood for %s." % [find, place.suits] if find != "" else "%s Good for %s." % [place.about, place.suits]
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


## What this morning has brought to a garden the group knows.
static func find_text(place: Place) -> String:
	var is_here := place.id == Place.here.id
	if not is_here and not Session.visits.has(place.id):
		return ""
	var news: String = Session.outing_clue() if is_here else str(Session.visits[place.id].get("find", ""))
	var day: int = Session.clock.day if is_here else Session.visits[place.id]["day"]
	if news != "" and not news.begins_with("Found today"):
		news = "This morning: " + news
	if GardenCalendar.festival_open(day):
		news = ("%s The %s is on." % [news, GardenCalendar.FESTIVALS[GardenCalendar.season_of(day)]]).strip_edges()
	return news


## The date there and what is waiting, or how far off it still is.
static func state_text(place: Place, market: Market) -> String:
	if place.id == Place.here.id:
		return "You are here"
	if Session.visits.has(place.id):
		var visit: Dictionary = Session.visits[place.id]
		var text := GardenCalendar.label(visit["day"])
		if visit["ready"]:
			return "%s, %d ready to pick" % [text, visit["ready"]]
		return "%s, %d plant%s waiting" % [text, visit["plants"], "" if visit["plants"] == 1 else "s"] if visit["plants"] else "%s, nothing planted" % text
	if market.gardens.has(place.id):
		return "Open, and not visited yet"
	return "%s coins to go" % grouped(place.cost - market.coins) if market.coins < place.cost else ""


func _make_button(place: Place, market: Market) -> Button:
	var is_open := market.gardens.has(place.id)
	var button := CozyTheme.button("Go" if is_open else ("Yes, spend %s" if place.id == _asked else "Open for %s") % grouped(place.cost), func() -> void:
		if Session.garden.market.gardens.has(place.id):
			Session.suggest_trip(place.id)
			close()
		elif _asked == place.id:
			_asked = ""
			Session.trade("garden", place.id)
		else:
			_asked = place.id
			say("Open the way to %s for %s coins? It stays open for good." % [place.title, grouped(place.cost)])
			refresh())
	button.custom_minimum_size.x = 190.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not is_open:
		CozyTheme.price(button)
	button.disabled = not is_open and (market.coins < place.cost or not Session.may_trade(Session.own_id()))
	button.set_meta("deal", place.id)
	return button


## 5500 as "5,500".
static func grouped(number: int) -> String:
	return "%d,%03d" % [number / 1000, number % 1000] if number >= 1000 else str(number)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()
