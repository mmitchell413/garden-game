class_name TodayPage
extends HBoxContainer
## The day at a glance: the weather, what the garden needs, something to find, what the
## neighbors would like and how the other gardens are.

const KINDS_SHOWN := 3

## The day's news as the corner card has it, one thing to a line.
var morning_title := ""
var morning: Array[String] = []
var _left: VBoxContainer
var _right: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 24)
	_left = MenuParts.column(self)
	_right = MenuParts.column(self)


func refresh() -> void:
	MenuParts.clear(_left)
	MenuParts.clear(_right)
	var garden := Session.garden
	var market := garden.market
	var today := Session.today()
	_left.add_child(CozyTheme.heading("%s in %s" % [GardenCalendar.label(Session.clock.day).get_slice(",", 0), Place.here.title], 30))
	var frost := ""
	if today.has_frost():
		frost = " A hard frost tonight." if today.has_hard_frost() else " Frost tonight."
	MenuParts.line(MenuParts.slip(_left, true), ToolIcons.weather(today.kind, 38),
		"%s, %d°F by day and %d°F tonight" % [today.name_text(), roundi(today.high), roundi(today.low)],
		CalendarCard.WEATHER_WORDS[today.kind] + frost)

	# What the corner card shows comes first, so it is found where the card points.
	if not morning.is_empty():
		_left.add_child(CozyTheme.heading(morning_title, 26))
		var report := MenuParts.slip(_left)
		for note in morning:
			MenuParts.line(report, null, Controls.fill(note))

	_left.add_child(CozyTheme.heading("In your garden", 26))
	var needs := MenuParts.slip(_left)
	var is_quiet := true
	for need in garden_needs(garden, today, Session.snow_tonight()):
		is_quiet = false
		MenuParts.line(needs, need["icon"], need["title"], need["note"])
	if is_quiet:
		MenuParts.line(needs, null, "All is well. Nothing needs you just now." if not garden.plants.is_empty() else "Nothing is planted yet.")

	var told := morning.map(func(note: String) -> String: return Controls.fill(note))
	var clues := _clues().filter(func(clue: String) -> bool: return Controls.fill(clue) not in told)
	if not clues.is_empty():
		_left.add_child(CozyTheme.heading("Something to find", 26))
		var finds := MenuParts.slip(_left)
		for clue in clues:
			MenuParts.line(finds, ToolIcons.visitor("clover", 36), clue)

	if not market.requests.is_empty():
		_right.add_child(CozyTheme.heading("Neighbors would like", 26))
		var wishes := MenuParts.slip(_right)
		for who: String in market.requests:
			add_request(wishes, who, market)

	_right.add_child(CozyTheme.heading("Coming up", 26))
	var coming := MenuParts.slip(_right)
	for i in Weather.FORECAST_DAYS:
		var weather := Session.weather.on(Session.clock.day + 1 + i)
		MenuParts.line(coming, ToolIcons.weather(weather.kind, 28),
			"%s: %s" % ["Tomorrow" if i == 0 else CalendarCard.short_date(weather.day), weather.name_text().to_lower() + CalendarCard.frost_words(weather)],
			"", CalendarCard.temperatures(weather))

	var others := Place.all().filter(func(place: Place) -> bool: return market.gardens.has(place.id) and place.id != Place.here.id)
	if not others.is_empty():
		_right.add_child(CozyTheme.heading("Your other gardens", 26))
		var gardens := MenuParts.slip(_right)
		for place: Place in others:
			MenuParts.line(gardens, ToolIcons.plant(Species.find(place.show[0]), 32), place.title, ("%s. %s" % [TravelCard.state_text(place, market), TravelCard.find_text(place)]).strip_edges())


## A neighbor's wish, and whether the basket can grant it.
static func add_request(rows: Control, who: String, market: Market, is_named := true) -> void:
	var request: Dictionary = market.requests[who]
	var species := Species.find(request["species"])
	var reward := "%d coins%s" % [request["coins"], " and some %s" % Species.find(request["gift"]).starts_name() if request["gift"] != "" else ""]
	MenuParts.line(rows, ToolIcons.plant(species, 34),
		"%s %s" % [Neighbor.find(who).title + ":" if is_named else "Would like", species.count_text(request["count"]).to_lower()], reward, "You have %d" % market.count_of(species.id))


## What is ripe, thirsty or afraid of tonight's cold. Each has an icon, a title and a note.
static func garden_needs(garden: Garden, today: DayWeather, snow := 0.0) -> Array[Dictionary]:
	var ripe := {}
	var thirsty := {}
	var chilly := {}
	for id: int in garden.plants:
		var species := garden.species_of(id)
		if garden.is_ready(id):
			ripe[species.title] = ripe.get(species.title, 0) + 1
		if garden.wants_water(id, today):
			thirsty[species.title] = thirsty.get(species.title, 0) + 1
		if garden.fears_frost(id, today, snow):
			chilly[species.title] = chilly.get(species.title, 0) + 1
	var found: Array[Dictionary] = []
	for need: Array in [[ripe, "Ripe and ready", ToolIcons.tool(Garden.Tool.BASKET, 34)],
			[thirsty, "Thirsty", ToolIcons.need("water", 30)], [chilly, "Would like a cover tonight", ToolIcons.need("warmth", 30)]]:
		if not need[0].is_empty():
			found.append({"title": need[1], "icon": need[2], "note": _tally(need[0])})
	return found


## "radish (6), pea (2) and 3 more"
static func _tally(kinds: Dictionary) -> String:
	var names: Array[String] = []
	for title: String in kinds:
		names.append("%s (%d)" % [title, kinds[title]])
	return Species.capitalized(GardenWords.shorten(names, KINDS_SHOWN))


static func _clues() -> Array[String]:
	var clues: Array[String] = []
	var garden := Session.garden
	var day := Session.clock.day
	if Place.here.id == Place.HOME:
		if day < garden.outing.START:
			clues.append(garden.first_days.clue(day, garden.festival_stops))
		clues.append(Session.outing_clue())
		if garden.project.current != "":
			clues.append(garden.project.clue(day))
		if day >= garden.outing.START or not garden.first_days.enabled:
			clues.append(Market.GROUNDS.news(Place.here, garden.market, day, Session.weather))
	else:
		clues.append(Session.outing_clue())
		clues.append(Market.GROUNDS.news(Place.here, garden.market, day, Session.weather))
	clues.append(Controls.fill(GardenWords.next_step(garden, Session.today())))
	return clues.filter(func(clue: String) -> bool: return clue != "")
